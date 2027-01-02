#!/bin/bash
# Apply stored configuration only; package installation belongs to install.sh.
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
source "$SCRIPT_DIR/lib/paths.sh"

die() { printf '[ERROR] %s\n' "$*" >&2; exit 1; }
usage() {
    cat <<'EOF'
사용법:
  bash scripts/setup.sh profile <이름> [--target DIR] [--package NAME] [--dry-run]
  bash scripts/setup.sh platform <이름> [--target DIR] [--package NAME] [--dry-run]
  bash scripts/setup.sh app <이름> --target DIR [--file PATH] [--dry-run]

profile:  macos, linux-desktop, wsl, spark 프로필의 계층(os -> common -> profile -> desktop)을
          순서대로 홈 구조에 맞춰 연결합니다(--no-folding). 충돌하면 중단합니다.
platform: macos, ubuntu-arm-2404, spark, wsl의 Stow 패키지를 홈 구조에 맞춰 연결합니다.
          --target 기본값은 HOME입니다. 충돌하면 기존 파일을 보존하고 중단합니다.
app:      app-configs/<이름>의 파일을 지정한 디렉터리에 복사합니다.
          --file은 앱 폴더 안의 상대 파일 경로이며 여러 번 지정할 수 있습니다.
          생략하면 해당 앱 폴더의 모든 파일을 복사합니다.
          변경할 기존 파일은 대상 안의 .dotfiles-backup/에 먼저 보관합니다.

대상 디렉터리는 미리 생성해 주세요. --package와 --file은 각 모드에서만 사용합니다.
--dry-run은 대상과 백업을 변경하지 않습니다.
EOF
}
[[ $# -gt 0 ]] || { usage; exit 1; }
case "$1" in -h|--help) usage; exit 0 ;; esac
[[ $# -ge 2 ]] || die '적용 종류와 이름을 지정해 주세요.'
mode=$1
name=$2
shift 2
[[ "$mode" == profile || "$mode" == platform || "$mode" == app ]] || die "알 수 없는 적용 종류: $mode"
[[ "$name" =~ ^[a-zA-Z0-9][a-zA-Z0-9._-]*$ ]] || die '설정 이름에 경로를 넣을 수 없습니다.'
target=${HOME:?}
explicit_target=0
dry_run=0
packages=()
files=()
while [[ $# -gt 0 ]]; do
    case "$1" in
        --target|--package|--file)
            [[ $# -ge 2 && -n "$2" && "$2" != --* ]] || die "$1 값이 필요합니다."
            case "$1" in
                --target) target=$2; explicit_target=1 ;;
                --package) packages+=("$2") ;;
                --file) files+=("$2") ;;
            esac
            shift 2 ;;
        --dry-run) dry_run=1; shift ;;
        *) die "알 수 없는 옵션: $1" ;;
    esac
done
[[ -d "$target" ]] || die "대상 디렉터리를 먼저 생성해 주세요: $target"
target="$(cd "$target" && pwd -P)"
case "$target/" in "$DOTFILES_ROOT/"*) die '설정 원본 저장소 안에는 적용할 수 없습니다.' ;; esac

if [[ "$mode" == profile ]]; then
    [[ ${#files[@]} -eq 0 ]] || die '--file은 app 적용에서만 사용합니다.'
    source "$SCRIPT_DIR/lib/profiles.sh"
    profile_exists "$name" || die "지원되지 않는 프로필입니다: $name"
    command -v stow >/dev/null || die 'GNU Stow를 먼저 설치해 주세요.'

    layers=()
    while IFS= read -r layer; do
        [[ -n "$layer" ]] && layers+=("$layer")
    done < <(profile_layers "$name")

    # Validate requested package names and build (layer, package) plan.
    if [[ ${#packages[@]} -gt 0 ]]; then
        for package in "${packages[@]}"; do
            [[ "$package" =~ ^[a-zA-Z0-9][a-zA-Z0-9._-]*$ ]] || die "잘못된 패키지: $package"
        done
    fi

    plan_layers=()
    plan_pkgs=()
    for layer in "${layers[@]}"; do
        layer_dir="$PLATFORM_CONFIGS_DIR/$layer"
        [[ -d "$layer_dir" ]] || continue
        layer_pkgs=()
        if [[ ${#packages[@]} -eq 0 ]]; then
            for path in "$layer_dir"/*; do
                [[ -d "$path" ]] && layer_pkgs+=("$(basename "$path")")
            done
        else
            for package in "${packages[@]}"; do
                [[ -d "$layer_dir/$package" ]] && layer_pkgs+=("$package")
            done
        fi
        if [[ ${#layer_pkgs[@]} -gt 0 ]]; then
            plan_layers+=("$layer")
            plan_pkgs+=("${layer_pkgs[*]}")
        fi
    done

    [[ ${#plan_layers[@]} -gt 0 ]] || die "적용할 Stow 패키지가 없습니다: $name"

    # Run stow for a layer. Most packages use --no-folding so shared dirs
    # (e.g. ~/.config/shell, ~/.config/git) stay real directories across layers;
    # 'agents' allows folding because .agents/skills/ contains external absolute
    # symlinks (which GNU Stow rejects when traversing with --no-folding).
    run_profile_layer() {
        local layer=$1
        local mode_flag=$2
        shift 2
        local normal_pkgs=()
        local folding_pkgs=()
        local pkg
        for pkg in "$@"; do
            if [[ "$pkg" == "agents" ]]; then
                folding_pkgs+=("$pkg")
            else
                normal_pkgs+=("$pkg")
            fi
        done
        if [[ ${#normal_pkgs[@]} -gt 0 ]]; then
            if [[ "$mode_flag" == "simulate" ]]; then
                stow --dir "$PLATFORM_CONFIGS_DIR/$layer" --target "$target" \
                    --no-folding --simulate --verbose=1 --stow "${normal_pkgs[@]}"
            else
                stow --dir "$PLATFORM_CONFIGS_DIR/$layer" --target "$target" \
                    --no-folding --stow "${normal_pkgs[@]}"
            fi
        fi
        if [[ ${#folding_pkgs[@]} -gt 0 ]]; then
            if [[ "$mode_flag" == "simulate" ]]; then
                stow --dir "$PLATFORM_CONFIGS_DIR/$layer" --target "$target" \
                    --simulate --verbose=1 --stow "${folding_pkgs[@]}"
            else
                stow --dir "$PLATFORM_CONFIGS_DIR/$layer" --target "$target" \
                    --stow "${folding_pkgs[@]}"
            fi
        fi
    }

    # Pass 1: simulate every layer before mutating anything.
    for i in "${!plan_layers[@]}"; do
        layer="${plan_layers[$i]}"
        read -r -a layer_pkgs <<< "${plan_pkgs[$i]}"
        run_profile_layer "$layer" simulate "${layer_pkgs[@]}"
    done

    # Pass 2: apply when not dry-run.
    if [[ "$dry_run" -eq 0 ]]; then
        for i in "${!plan_layers[@]}"; do
            layer="${plan_layers[$i]}"
            read -r -a layer_pkgs <<< "${plan_pkgs[$i]}"
            # 에이전트가 쓰는 인증·기록이 저장소에 쌓이지 않도록, 홈 바로 아래
            # 폴더(.claude 등)는 통째로 연결하지 않고 실제 폴더로 만듭니다.
            if [[ " ${layer_pkgs[*]} " == *" agents "* ]]; then
                for path in "$PLATFORM_CONFIGS_DIR/$layer"/agents/.[!.]*/; do
                    [[ ! -d "$path" ]] || mkdir -p "$target/$(basename "$path")"
                done
            fi
            run_profile_layer "$layer" apply "${layer_pkgs[@]}"
        done
    fi
    printf '[OK] profile %s (%s)\n' "$name" "$target"
    exit 0
fi

if [[ "$mode" == platform ]]; then
    [[ ${#files[@]} -eq 0 ]] || die '--file은 app 적용에서만 사용합니다.'
    case "$name" in macos|ubuntu-arm-2404|spark|wsl) ;; *) die "Stow 적용이 준비되지 않은 플랫폼: $name" ;; esac
    source_dir="$PLATFORM_CONFIGS_DIR/$name"
    [[ -d "$source_dir" ]] || die "설정 폴더를 찾을 수 없습니다: $source_dir"
    if [[ ${#packages[@]} -eq 0 ]]; then
        for path in "$source_dir"/*; do
            [[ -d "$path" ]] && packages+=("$(basename "$path")")
        done
    fi
    [[ ${#packages[@]} -gt 0 ]] || die '적용할 Stow 패키지가 없습니다.'
    for package in "${packages[@]}"; do
        [[ "$package" =~ ^[a-zA-Z0-9][a-zA-Z0-9._-]*$ && -d "$source_dir/$package" ]] || die "잘못된 패키지: $package"
    done
    command -v stow >/dev/null || die 'GNU Stow를 먼저 설치해 주세요.'
    stow --dir "$source_dir" --target "$target" --simulate --verbose=1 --stow "${packages[@]}"
    if [[ "$dry_run" -eq 0 ]]; then
        stow --dir "$source_dir" --target "$target" --stow "${packages[@]}"
    fi
    printf '[OK] platform %s (%s)\n' "$name" "$target"
    exit 0
fi

[[ ${#packages[@]} -eq 0 ]] || die '--package는 profile/platform 적용에서만 사용합니다.'
[[ "$explicit_target" -eq 1 ]] || die 'app 적용에는 --target이 필요합니다.'
source_dir="$APP_CONFIGS_DIR/$name"
[[ -d "$source_dir" && ! -L "$source_dir" ]] || die "앱 설정 폴더를 찾을 수 없습니다: $name"
if [[ ${#files[@]} -eq 0 ]]; then
    while IFS= read -r -d '' path; do
        files+=("${path#"$source_dir/"}")
    done < <(find "$source_dir" \( -type f -o -type l \) -print0)
fi
[[ ${#files[@]} -gt 0 ]] || die '복사할 파일이 없습니다.'
[[ ! -L "$target/.dotfiles-backup" ]] || die '백업 디렉터리가 심볼릭 링크입니다.'
for file in "${files[@]}"; do
    case "/$file/" in *'/../'*|*'/./'*|*'//'*) die "잘못된 상대 경로: $file" ;; esac
    [[ "$file" != /* && -f "$source_dir/$file" && ! -L "$source_dir/$file" ]] || die "일반 파일만 복사할 수 있습니다: $file"
    parent="$source_dir"
    IFS=/ read -r -a parts <<< "$file"
    for part in "${parts[@]}"; do
        parent="$parent/$part"
        [[ ! -L "$parent" ]] || die "설정 원본에 심볼릭 링크가 있습니다: $parent"
    done
    parent=$(dirname "$target/$file")
    while [[ "$parent" != "$target" ]]; do
        [[ ! -L "$parent" ]] || die "대상 하위 폴더가 심볼릭 링크입니다: $parent"
        [[ ! -e "$parent" || -d "$parent" ]] || die "대상 상위 경로가 폴더가 아닙니다: $parent"
        parent=$(dirname "$parent")
    done
    [[ ! -d "$target/$file" || -L "$target/$file" ]] || die "파일 위치에 폴더가 있습니다: $file"
done
backup="$target/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)-$$"
changed=0
for file in "${files[@]}"; do
    dest="$target/$file"
    if [[ -f "$dest" && ! -L "$dest" ]] && cmp -s "$source_dir/$file" "$dest"; then
        continue
    fi
    printf '[COPY] %s -> %s\n' "$source_dir/$file" "$dest"
    changed=$((changed + 1))
    [[ "$dry_run" -eq 0 ]] || continue
    if [[ -e "$dest" || -L "$dest" ]]; then
        mkdir -p "$(dirname "$backup/$file")"
        mv "$dest" "$backup/$file"
        printf '[BACKUP] %s\n' "$backup/$file"
    fi
    mkdir -p "$(dirname "$dest")"
    cp -p "$source_dir/$file" "$dest"
done
printf '[OK] app %s: %s file(s), dry-run=%s\n' "$name" "$changed" "$dry_run"
