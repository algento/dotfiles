#!/bin/bash
# Tart VM에서 macOS 설치를 시험합니다. 사용 순서: docs/platforms/macos.md의 "가상머신으로 설치 시험"
# VM은 지우지 않습니다. 이름을 바꾸려면 VM_CLEAN, VM_RUN 환경 변수를 씁니다.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
VM_CLEAN="${VM_CLEAN:-dotfiles-macos-clean}"   # 첫 설정 직후 상태로 보존
VM_RUN="${VM_RUN:-dotfiles-macos-run}"         # 설치를 시험하는 복제본
VM_USER="${VM_USER:-tester}"
VM_STATE="${VM_STATE:-$HOME/.local/state/dotfiles-vm}"
VM_REPO="Github/dev-env/dotfiles"              # VM 홈 기준

usage() {
    cat <<EOF
사용법: bash scripts/macos-vm.sh <명령>

  create   Apple 공식 이미지로 보존용 VM($VM_CLEAN)을 만듭니다.
  setup    보존용 VM을 켭니다. 창에서 macOS 첫 설정을 마치고 시스템 종료합니다.
  clone    보존용 VM을 시험용 VM($VM_RUN)으로 복제합니다.
  start    시험용 VM을 켭니다. 창을 닫거나 VM을 종료할 때까지 명령이 끝나지 않습니다.
  key      시험 전용 SSH 키를 만들어 시험용 VM에 등록합니다(VM 계정 암호 입력).
  push     현재 작업 폴더를 VM에 복사합니다. VM에서는 App Store 앱을 목록에서 뺍니다.
  check    설치한 뒤 패키지·로그인 셸·Neovim·에이전트 폴더를 확인합니다.
  ssh      시험용 VM에 접속합니다. 뒤에 명령을 붙일 수 있습니다.
EOF
}

die() { printf '[ERROR] %s\n' "$*" >&2; exit 1; }
vm_exists() { tart get "$1" >/dev/null 2>&1; }

# 복제할 때마다 IP가 바뀌므로 호스트 키는 VM 이름으로 기억합니다.
ssh_options() {
    SSH_OPTS=(-i "$VM_STATE/id_ed25519" -o IdentitiesOnly=yes -o "HostKeyAlias=$VM_RUN"
              -o "UserKnownHostsFile=$VM_STATE/known_hosts" -o StrictHostKeyChecking=accept-new)
    VM_HOST="$VM_USER@$(tart ip --wait 60 "$VM_RUN")"
}
vm_ssh() { ssh "${SSH_OPTS[@]}" -o BatchMode=yes "$VM_HOST" "$@"; }

command -v tart >/dev/null || die 'Tart가 없습니다. brew install --cask tart 를 먼저 실행하세요.'

case "${1:-}" in
    create)
        ! vm_exists "$VM_CLEAN" || die "이미 있는 VM입니다: $VM_CLEAN"
        # MacTeX·Office를 포함한 전체 설치에 약 90GB를 씁니다.
        tart create "$VM_CLEAN" --from-ipsw latest --disk-size 150
        tart set "$VM_CLEAN" --cpu 6 --memory 16384
        ;;
    setup) tart run "$VM_CLEAN" ;;
    clone)
        ! vm_exists "$VM_RUN" || die "이미 있는 VM입니다: $VM_RUN (다시 시작하려면 직접 확인하고 tart delete $VM_RUN)"
        [[ "$(tart list | awk -v n="$VM_CLEAN" '$2 == n {print $NF}')" == stopped ]] ||
            die "$VM_CLEAN 을 정상 종료한 뒤 복제하세요."
        tart clone "$VM_CLEAN" "$VM_RUN"
        ;;
    start) tart run "$VM_RUN" ;;
    key)
        mkdir -p "$VM_STATE"; chmod 700 "$VM_STATE"
        [[ -f "$VM_STATE/id_ed25519" ]] ||
            ssh-keygen -q -t ed25519 -N '' -C dotfiles-vm-test -f "$VM_STATE/id_ed25519"
        ssh_options
        ssh-copy-id -i "$VM_STATE/id_ed25519.pub" -o "HostKeyAlias=$VM_RUN" \
            -o "UserKnownHostsFile=$VM_STATE/known_hosts" -o StrictHostKeyChecking=accept-new "$VM_HOST"
        ;;
    push)
        ssh_options
        cd "$REPO_ROOT"
        # .gitignore 대상(인증 정보 등)은 보내지 않습니다.
        git ls-files -z --cached --others --exclude-standard |
            while IFS= read -r -d '' path; do
                if [[ -e "$path" || -L "$path" ]]; then printf '%s\0' "$path"; fi
            done |
            COPYFILE_DISABLE=1 tar --null -T - -czf - |
            vm_ssh "mkdir -p $VM_REPO && tar -xzf - -C $VM_REPO &&
                    sed -i '' '/^mas /d' $VM_REPO/platform-configs/packages/Brewfile.macos"
        printf '[OK] VM에 복사했습니다: ~/%s\n' "$VM_REPO"
        ;;
    check)
        ssh_options
        # bash -s로 바로 넘기면 안쪽 명령이 남은 스크립트를 읽어 가므로 파일로 저장해 실행합니다.
        vm_ssh 'cat > /tmp/dotfiles-check.sh && bash /tmp/dotfiles-check.sh </dev/null' <<'REMOTE'
cd ~/Github/dev-env/dotfiles || exit 1
failed=0
report() { if [ "$2" = 0 ]; then echo "[OK] $1"; else echo "[FAIL] $1"; failed=1; fi; }
login() { env -i HOME="$HOME" USER="$USER" TERM=xterm-256color SHELL=/bin/zsh /bin/zsh -lic "$1" 2>/dev/null; }

/opt/homebrew/bin/brew bundle check --verbose --file=platform-configs/packages/Brewfile.macos
report 'Brewfile 패키지' $?
for name in brew stow nvim tmux starship uv pixi cargo node claude codex; do
    login "command -v $name" >/dev/null; report "로그인 셸에서 $name 찾기" $?
done
login '(( ${+functions[prompt_starship_precmd]} && ${+functions[_zsh_autosuggest_start]} && ${+functions[_zsh_highlight]} ))'
report 'zsh 프롬프트·자동 제안·문법 강조' $?
login 'nvim --headless +qa'; report 'Neovim 시작' $?
for name in .agents .claude .gemini; do
    [ -d ~/"$name" ] && [ ! -L ~/"$name" ]; report "~/$name 실제 폴더" $?
done
[ -e ~/.agents/skills ] && [ -e ~/.claude/statusline-command.sh ]; report '공용 스킬·상태줄 연결' $?
exit "$failed"
REMOTE
        ;;
    ssh) ssh_options; shift; exec ssh "${SSH_OPTS[@]}" "$VM_HOST" "$@" ;;
    -h|--help) usage ;;
    *) usage >&2; exit 2 ;;
esac
