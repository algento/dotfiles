# Yazi

- **원본 경로:** `platform-configs/macos/yazi/.config/yazi/`
- **적용 위치:** `~/.config/yazi/` (GNU Stow `yazi` 패키지)
- **셸 래퍼:** 터미널에서 `y`로 실행하면 종료 시 마지막 디렉터리로 셸이 이동합니다.

---

## 1. 주요 설정 요약 (`yazi.toml`, `package.toml`)

- **목록 표시:** 숨김 파일·심볼릭 링크·항목 수 표시, `linemode = "size_and_mtime"`, 3단 비율 `[2, 5, 3]`, 디렉터리 우선 알파벳 정렬
- **미리보기:** Catppuccin Mocha 구문 강조, 자동 줄바꿈(`wrap = "yes"`), 이미지 `lanczos3` 필터(최대 `1200x2400`)
- **테마·플러그인:** `catppuccin-mocha` flavor, `full-border`, `smart-enter`, `bookmarks`, `compress`
- **파일 열기 규칙 (`[opener]`):**
  - 텍스트·JSON → `$EDITOR` (`nvim`)
  - 이미지·일반 파일 → macOS `open`
  - 동영상 → `mpv`
  - 압축 파일(`.zip`, `.gz`, `.tar`, `.7z`) → `7z x`

---

## 2. 커스텀 키맵 (`keymap.toml`)

| 키 | 동작 | 플러그인 / 명령 |
| :--- | :--- | :--- |
| `l` | 디렉터리면 진입, 파일이면 바로 열기 | `plugin smart-enter` |
| `m` | 현재 위치를 북마크로 저장 | `plugin bookmarks save` |
| `'` | 저장한 북마크로 이동 | `plugin bookmarks jump` |
| `b` `d` | 북마크 삭제 | `plugin bookmarks delete` |
| `b` `D` | 모든 북마크 삭제 | `plugin bookmarks delete_all` |
| `f` | 파일 이름으로 현재 목록 필터링 | `filter` |
| `T` | 현재 디렉터리에서 서브셸(`$SHELL`) 열기 | `shell --block '$SHELL'` |
| `.` | 숨김 파일 표시 토글 | `hidden toggle` |
| `c` `a` `a` | 선택한 파일 압축 | `plugin compress` |

### 자주 쓰는 기본 키맵

| 키 | 동작 |
| :--- | :--- |
| `h` / `j` / `k` | 상위 디렉터리 / 아래 / 위 이동 |
| `<Space>` | 파일 선택 토글 |
| `y` / `x` / `p` / `d` | 복사 / 잘라내기 / 붙여넣기 / 삭제 |
| `a` / `r` | 새 파일·폴더 만들기(`/` 끝이면 폴더) / 이름 변경 |
| `/` / `z` / `Z` | 이름 검색 / `zoxide` 이동 / `fzf` 이동 |
| `~` | Yazi 내장 전체 도움말 열기 |

[앱 목록](README.md) · [macOS 플랫폼 안내](../platforms/macos.md)
