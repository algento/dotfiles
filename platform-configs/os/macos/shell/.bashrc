# macOS 기본 셸은 zsh입니다. bash를 직접 실행할 때만 읽습니다.
[ -r "$HOME/.cargo/env" ] && . "$HOME/.cargo/env"
[ -r "$HOME/.bash_profile" ] && . "$HOME/.bash_profile"
