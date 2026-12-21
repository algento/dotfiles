# Neovim (macOS 커스텀 설정)

- **원본 경로:** `platform-configs/macos/nvim/.config/nvim/`
- **적용 위치:** `~/.config/nvim/` (GNU Stow)
- **버전 기준:** Neovim `v0.12.0` (`bob` 관리), `lazy.nvim` 직접 구성
- **플랫폼 차이:** DGX Spark는 [LazyVim starter](../platforms/spark.md) 기반이며, macOS는 기존 키맵과 Obsidian·Oil 워크플로우를 유지하는 커스텀 구성입니다. 키맵은 두 플랫폼이 같도록 맞춰 두었고 차이는 3-1절에 정리했습니다.

이 문서의 키맵은 **macOS 설정 원본 기준**입니다. Neovim 기본 키맵과 플러그인·사용자 키맵을 포함하며,
Ubuntu·Windows·WSL에 동일하게 적용된다고 가정하지 않습니다. DGX Spark(LazyVim)와의 대응은
[3-1절](#3-1-spark-lazyvim과의-키맵-대응)에 따로 정리했습니다.

---

## 1. 디렉터리 구조

| 경로 | 역할 |
| :--- | :--- |
| `init.lua` | 진입점 (`options` → `keymaps` → `autocmds` → `lazy` → `lsp`) |
| `lua/config/options.lua` | Leader(`<Space>`), 들여쓰기(2칸), 상대 줄번호, undofile 등 기본 옵션 |
| `lua/config/keymaps.lua` | 전역 단축키 (`<leader>h`, `<leader>y`, `<D-s>`, `<leader>df`, `<leader>ft`, 진단·알림 확인 `<leader>n` `un` `cl` `l` `xm` `xg`) |
| `lua/config/autocmds.lua` | 복사 강조, 저장 시 끝 공백 제거, Obsidian `modified:` 자동 갱신, 이미지 경로 해석 |
| `lua/config/lsp.lua` | Neovim 0.12 네이티브 `vim.lsp.enable()`, `LspAttach` 키맵, 진단 UI |
| `after/lsp/*.lua` | 서버별 커스텀 오버라이드 (`clangd`, `basedpyright`, `ruff`, `jsonls`, `yamlls`) |
| `lua/plugins/*.lua` | 기능별 플러그인 스펙 (20개 파일) |

---

## 2. 언어별 개발 스택

중복 진단을 없애기 위해 **타입·정의는 LSP**, **포맷·전용 린트는 고속 단일 도구**로 역할을 나눕니다.

| 언어 | LSP · 확장 | 포맷 (`conform.nvim`) | 린트 (`nvim-lint`) | 디버깅 (`nvim-dap`) |
| :--- | :--- | :--- | :--- | :--- |
| **C / C++ / CUDA** | `clangd`(LLVM, `--clang-tidy`), `clangd_extensions.nvim` | `clang-format` | `clangd` 실시간 처리 | `codelldb` + `dap-ui` + `dap-virtual-text` |
| **CMake** | `neocmake`, `cmake-tools.nvim` | `cmake_format` | `cmakelint` | `cmake-tools` (`CMakeDebug`) |
| **Rust** | `rustaceanvim`(`rust-analyzer` + `clippy`), `crates.nvim` | `rustfmt` | `clippy` 실시간 처리 | `rustaceanvim` + `codelldb` |
| **Python** | `basedpyright`(타입·`.venv` 자동 인식), `ruff`, `venv-selector.nvim` | `ruff_fix` → `ruff_organize_imports` → `ruff_format` | `ruff` LSP 실시간 처리 | `nvim-dap-python` (`debugpy`) |
| **Docker / JSON / YAML** | `dockerls`, `jsonls`, `yamlls` + `SchemaStore.nvim` | `prettierd` | `hadolint` (Dockerfile) | — |
| **Lua / Bash / Markdown** | `lua_ls`(`lazydev`), `bashls`, `marksman`, `obsidian-ls` | `stylua`, `shfmt`, `prettierd` | `markdownlint-cli2`, `vale` | — |

> **참고:** `rust-analyzer`는 `rustup component add rust-analyzer`로 설치되며 `scripts/modules/rust.sh`에 포함되어 있습니다.

### Rust: rust-analyzer 연결과 사용

VS Code의 rust-analyzer 확장과 같은 언어 서버를 Neovim에서는 `rustaceanvim`으로 연결합니다.
코드 분석은 서버가 제공하고, 완성 메뉴·실행 대상 선택·디버그 UI는 아래 플러그인이 담당합니다.
LSP 키맵은 서버가 버퍼에 연결된 뒤 등록되며, 기능 제공 여부는 서버와 프로젝트 상태에 따라 달라집니다.

| 기능 | 현재 구성 · 사용법 |
| :--- | :--- |
| 서버 시작 | `languages.lua`의 `rustaceanvim`이 Rust 파일에서 관리. `config/lsp.lua`의 서버 목록에 `rust_analyzer`를 중복 활성화하지 않음 |
| 자동 완성 | `blink.cmp`의 `lsp` 소스. Insert 모드에서 `<C-Space>`로 완성 메뉴 열기 |
| 정의 · 참조 · 구현 · 타입 | `gd` / `gr` / `gI` / `<Space>D` |
| 문서 · 이름 변경 · 코드 액션 | `K` / `<Space>rn` / `<Space>ca` (코드 액션은 Visual 모드도 지원) |
| 오류 · 경고 | `<Space>cd`로 현재 줄 진단, `[d` / `]d`로 이동. 저장 시 `clippy` 검사하도록 설정 |
| 타입 힌트 | 서버가 지원하면 `<Space>th`로 인레이 힌트 토글 |
| Cargo 분석 설정 | `cargo.allFeatures = true`, `cargo.loadOutDirsFromCheck = true`, `procMacro.enable = true` |
| 포맷 | `conform.nvim`의 `rustfmt`, 저장 시 자동 포맷 또는 `<Space>cf` |
| 빌드 · 테스트 | `<Space>rb` / `<Space>rt`: 플로트 터미널에서 `cargo build` / `cargo test` |
| 실행 · 디버그 대상 선택 | `<Space>rr` / `<Space>dr`: `RustLsp runnables` / `RustLsp debuggables`. 디버깅에는 `codelldb` 필요 |
| 매크로 · Cargo 파일 | `<Space>re`로 매크로 전개, `<Space>rc`로 `Cargo.toml` 열기 |
| 의존성 편집 | `Cargo.toml`에서 `crates.nvim`의 LSP 완성·Hover·코드 액션 사용하도록 설정 |

**2026-12-21 macOS arm64 확인:** Neovim `v0.12.0`, 홈의 설정 링크, `rust-analyzer --version`
(`1.90.0 (1159e78c 2025-09-14)`), rustup의 `rust-analyzer`·`rust-src`·`clippy`·`rustfmt` 설치를 확인했습니다.
설정과 키맵은 `55f7662`에 이미 커밋되어 있습니다. 이전 점검 때의 서버 미구성·바이너리 실행 실패 상태는
현재 확인 결과와 다릅니다. 이번에는 실제 Rust 버퍼의 서버 연결과 완성·진단·실행·디버깅은 검증하지 않았습니다.

프로젝트에서 확인할 때는 `Cargo.toml`이 있는 디렉터리에서 `nvim src/main.rs` 또는 `nvim src/lib.rs`를 엽니다.
`:checkhealth vim.lsp`와 `:lua vim.print(vim.lsp.get_clients({ bufnr = 0 }))`로 현재 버퍼의
rust-analyzer 클라이언트를 확인한 뒤 `K`, `gd`, `<Space>ca`를 시험합니다.
저장 시 진단, `<Space>rt`의 테스트 결과, `<Space>dr`의 디버거 시작은 각각 별도로 확인합니다.

---

## 3. 주요 키맵

기본 Leader는 **`<Space>`**, LocalLeader는 **`\`**입니다.

### 일반 · 창 이동 · 터미널

| 키 | 모드 | 동작 | 정의 위치 |
| :--- | :--- | :--- | :--- |
| `<C-h>` / `<C-j>` / `<C-k>` / `<C-l>` | Normal | Neovim 창 ↔ tmux 패널 이동 | `nvim-tmux-navigator.lua` |
| `<C-\>` | Normal | 직전 창/패널 이동 | `nvim-tmux-navigator.lua` |
| `<leader>h` | Normal | 검색 하이라이트 해제 (`:nohlsearch`) | `keymaps.lua` |
| `<leader>y` | Visual | 시스템 클립보드(`"*`)로 복사 | `keymaps.lua` |
| `<D-s>` | Normal | 파일 저장 (`Cmd+s`) | `keymaps.lua` |
| `<leader>ft` | Normal | 플로트 터미널 토글 (`Snacks.terminal`). git 루트(없으면 현재 디렉터리) 기준이며 LazyVim(Spark)과 같은 기준. 이전에는 현재 디렉터리 기준 | `keymaps.lua` |
| `<leader>.` / `<leader>S` | Normal | 스크래치 버퍼 토글 / 목록 선택 (토글은 이전 `<leader>sf`, LazyVim과 같은 키로 변경) | `snacks.lua` |
| `<leader>?` | Normal | 현재 버퍼 키맵 보기 (`which-key`) | `ui-config.lua` |

### 파일 탐색 · 검색 (`fzf-lua`, `oil.nvim`, `harpoon`, `grug-far`)

키 접두사는 LazyVim 규칙을 따릅니다. **`<leader>f` = 이름·위치로 여는 것, `<leader>s` = 내용·정보를 찾는 것**입니다.
대문자는 cwd 기준 변형입니다(`ff`/`fF`, `sg`/`sG`). 예외는 `<leader>/`(현재 버퍼 검색)뿐이고, LazyVim에 없는 WORD 검색은 빈 키 `<leader>sx`에 둡니다.

| 키 | 모드 | 동작 | 정의 위치 |
| :--- | :--- | :--- | :--- |
| `-` | Normal | Oil 플로트 파일 탐색기 열기 (`<Esc>`로 닫기) | `filetree.lua` |
| `<C-n>` | Normal | Snacks Explorer 열기 | `snacks.lua` |
| `<leader>ff` / `<leader><leader>` | Normal | 프로젝트 파일 찾기 (이전 `<leader><leader>`는 버퍼 전환) | `fzf-lua.lua` |
| `<leader>fb` / `<leader>,` | Normal | 열린 버퍼 전환 (이전 `<leader><leader>`, fzf 내장 목록은 `<leader>fz`로 이동) | `fzf-lua.lua` |
| `<leader>fr` | Normal | 최근 파일 (이전 `<leader>fo`) | `fzf-lua.lua` |
| `<leader>fp` / `<leader>fc` | Normal | 최근 프로젝트(`project.nvim`) / Neovim 설정 파일 | `project.lua`, `fzf-lua.lua` |
| `<leader>sg` | Normal | 프로젝트 전체 문자열 검색 (이전 `<leader>fg`) | `fzf-lua.lua` |
| `<leader>/` | Normal | 현재 버퍼 내 실시간 검색 (LazyVim은 프로젝트 grep이지만 macOS 방식을 유지) | `fzf-lua.lua` |
| `<leader>sw` / `<leader>sx` | Normal | 커서 아래 단어(word) 검색 (이전 `<leader>fw`) / 공백으로 구분되는 WORD 검색 (이전 `<leader>fW`, LazyVim에 대응 키 없어 빈 키로 이동) | `fzf-lua.lua` |
| `<leader>sh` / `<leader>sk` | Normal | 도움말 / 키맵 검색 (이전 `<leader>fh`, `<leader>fk`) | `fzf-lua.lua` |
| `<leader>sR` | Normal | 직전 fzf 재개 (이전 `<leader>fr`) | `fzf-lua.lua` |
| `<leader>sD` / `<leader>sd` | Normal | 문서 진단 검색 (이전 `<leader>fd`) / 워크스페이스 진단 검색 | `lsp.lua` |
| `<leader>sr` | Normal, Visual | 전역 검색·치환 (`grug-far`) | `editting.lua` |
| `<leader>ha` / `<leader>hm` | Normal | Harpoon 파일 추가 / 빠른 메뉴 | `editting.lua` |
| `<leader>h1` ~ `<leader>h4` | Normal | Harpoon 1~4번 파일 바로 이동 | `editting.lua` |

### LSP · 진단 · 포맷 · 린트 (`LspAttach`, `trouble`, `conform`, `nvim-lint`)

| 키 | 모드 | 동작 | 정의 위치 |
| :--- | :--- | :--- | :--- |
| `gd` / `gD` | Normal | 정의로 이동 / 선언으로 이동 | `lsp.lua` |
| `gr` / `gI` / `<leader>D` | Normal | 참조 / 구현 / 타입 정의 (`fzf-lua`) | `lsp.lua` |
| `K` | Normal | 커서 아래 문서(Hover) 보기 | `lsp.lua` |
| `<leader>rn` / `<leader>ca` | Normal(, Visual) | 심볼 이름 변경 / 코드 액션 | `lsp.lua` |
| `<leader>ss` / `<leader>sS` | Normal | 문서 심볼 / 워크스페이스 심볼 검색 (이전 `<leader>ds`, `<leader>ws`) | `lsp.lua` |
| `<leader>cd` / `<leader>df` | Normal | 현재 줄 진단 플로트 열기 (`<leader>cd`는 LazyVim 키, 이전 `<leader>sd`) | `lsp.lua`, `keymaps.lua` |
| `[d` / `]d` | Normal | 이전 / 다음 진단으로 이동 | `lsp.lua` |
| `<leader>th` | Normal | 인레이 힌트(Inlay Hints) 토글 | `lsp.lua` |
| `<leader>cf` | Normal, Visual | 현재 파일 포맷 (`conform.nvim`) | `formatting.lua` |
| `<leader>cL` | Normal | 수동 린트 실행 (`nvim-lint`, 이전 `<leader>l`. LazyVim과 같은 `<leader>l` = Lazy 충돌 회피) | `linting.lua` |
| `<leader>xx` / `<leader>xX` | Normal | 프로젝트 / 버퍼 진단 패널 (`trouble.nvim`) | `editting.lua` |
| `<leader>cs` / `<leader>cS` | Normal | Trouble 심볼 / LSP 참조 패널 (이전 `<leader>cl`, LazyVim 키로 변경. `cl`은 LSP Info) | `editting.lua` |
| `<leader>o` | Normal | 아웃라인 트리 토글 (`outline.nvim`) | `markdown.lua` |

### 언어 전용 (C/C++ · CMake · Rust · Python)

| 키 | 대상 파일 | 동작 | 정의 위치 |
| :--- | :--- | :--- | :--- |
| `<leader>ch` | C / C++ | 소스 ↔ 헤더 전환 (`clangd`) | `lsp.lua` |
| `<leader>caS` | C / C++ / CUDA | Clangd AST 보기 (메모리 사용량은 `:ClangdMemoryUsage`로 사용, 이전 `<leader>cM` 키는 제거) | `languages.lua` |
| `<leader>cmg` / `<leader>cmb` | CMake / C / C++ | CMake Generate / Build | `languages.lua` |
| `<leader>cmr` / `<leader>cmd` / `<leader>cmt` | CMake / C / C++ | CMake Run / Debug / 타깃 선택 | `languages.lua` |
| `<leader>rb` / `<leader>rt` | Rust | 플로트 터미널에서 `cargo build` / `cargo test` | `languages.lua` |
| `<leader>rr` / `<leader>dr` | Rust | `RustLsp runnables` / `debuggables` | `languages.lua` |
| `<leader>re` / `<leader>rc` | Rust | 매크로 전개 / `Cargo.toml` 열기 | `languages.lua` |
| `<leader>cv` | Python | 가상환경 선택 (`venv-selector.nvim`) | `languages.lua` |

### 디버깅 (`nvim-dap`)

| 키 | 모드 | 동작 | 정의 위치 |
| :--- | :--- | :--- | :--- |
| `<leader>db` | Normal | 중단점(Breakpoint) 토글 | `debugging.lua` |
| `<leader>dc` | Normal | 디버그 시작 / 계속 | `debugging.lua` |
| `<leader>di` / `<leader>do` / `<leader>dt` | Normal | Step Into / Step Over / Step Out | `debugging.lua` |
| `<leader>du` | Normal | DAP UI 토글 | `debugging.lua` |
| `<leader>dO` / `<leader>dT` | Normal | Step Over(`do`와 같음) / 디버그 종료 | `debugging.lua` |
| `<leader>dB` / `<leader>dC` / `<leader>dl` / `<leader>dP` | Normal | 조건부 중단점 / 커서까지 실행 / 마지막 실행 반복 / 일시 중지 | `debugging.lua` |
| `<leader>da` / `<leader>dg` | Normal | 인자를 넣어 실행 / 줄로 이동(실행 안 함) | `debugging.lua` |
| `<leader>dj` / `<leader>dk` / `<leader>ds` | Normal | 스택 프레임 아래 / 위 / 세션 선택 | `debugging.lua` |
| `<leader>dr` / `<leader>de` / `<leader>dw` | Normal(`de`는 Visual도) | REPL 토글(Rust 파일은 Debuggables) / 값 평가 / 위젯 hover | `debugging.lua` |
| `<leader>dPt` / `<leader>dPc` | Normal (Python) | 현재 테스트 메서드 / 클래스 디버그 (이전 `<leader>dpr`, LazyVim 키로 변경하고 클래스용 추가) | `debugging.lua` |

### Git (`gitsigns.nvim`, `snacks.lazygit`)

| 키 | 모드 | 동작 | 정의 위치 |
| :--- | :--- | :--- | :--- |
| `<leader>lg` | Normal | Lazygit 열기 | `snacks.lua` |
| `]h` / `[h` | Normal | 다음 / 이전 변경 블록(Hunk) 이동 | `git.lua` |
| `<leader>ghp` | Normal | 변경 블록 인라인 미리보기 (이전 `<leader>gp`, LazyVim `<leader>gh*` 체계로 변경) | `git.lua` |
| `<leader>ghs` / `<leader>ghr` | Normal | 변경 블록 스테이징 / 되돌리기 (이전 `<leader>gs` / `<leader>gr`) | `git.lua` |
| `<leader>gb` / `<leader>ghd` | Normal | 현재 줄 Git Blame / 파일 Diff (이전 `<leader>gd`) | `git.lua` |

### 편집 · Treesitter · 폴딩 · 자동완성

| 키 | 모드 | 동작 | 정의 위치 |
| :--- | :--- | :--- | :--- |
| `<Tab>` / `<S-Tab>` | Insert | 자동완성 수락·이동 (`blink.cmp` `super-tab`) | `completions.lua` |
| `gcc` / `gc` | Normal / Visual | 줄 / 선택 영역 주석 (Neovim 내장 + `ts-comments`) | `comments.lua` |
| `ys` / `ds` / `cs` | Normal | 둘러싸기 추가 / 삭제 / 변경 (`mini.surround`) | `editting.lua` |
| `zR` / `zM` | Normal | 모든 코드 폴딩 열기 / 닫기 (`nvim-ufo`) | `editting.lua` |
| `af`/`if`, `ac`/`ic`, `ao`/`io`, `au`/`iu`, `aa`/`ia` | Visual, Operator | 함수 정의 / 클래스 / 블록·조건문·반복문 / 함수 호출 / 인자 선택 (`mini.ai`, LazyVim과 같은 키. 이전 `am`·`im`은 `af`·`if`로, 이전 `af`·`if`(호출)는 `au`·`iu`로, `ai`·`al`은 `ao`로 변경) | `editting.lua` |
| `a=`/`i=`/`l=`/`r=` | Visual, Operator | 대입문 전체 / 안쪽 / 좌변 / 우변 선택 | `treesitter.lua` |
| `]f`/`[f`, `]c`/`[c`, `]a`/`[a` | Normal, Visual | 다음 / 이전 함수·클래스·인자 이동 (이전 `]m`·`[m`은 `]f`·`[f`로 변경, 호출 이동 제거) | `treesitter.lua` |
| `<leader>na`/`pa`, `<leader>nm`/`pm` | Normal | 인자 / 함수 위치 스왑 | `treesitter.lua` |
| `s` / `S` / `r` / `R` | Normal, Visual, Operator | Flash 점프 / Treesitter 선택 / 원격 Flash / Treesitter 검색 (`flash.nvim`, LazyVim과 같은 키) | `editting.lua` |
| `<C-Space>` | Normal, Visual | Treesitter 증분 선택(Flash). `<BS>`로 이전 단계 | `editting.lua` |
| `]]` / `[[`, `<A-n>` / `<A-p>` | Normal | 다음 / 이전 참조(Reference)로 이동. LSP가 붙은 버퍼에서만 (`Snacks.words`, LazyVim과 같은 키) | `lsp.lua` |

### Obsidian · 마크다운 · AI (`obsidian.nvim`, `img-clip`, `sidekick.nvim`)

| 키 | 모드 | 동작 | 정의 위치 |
| :--- | :--- | :--- | :--- |
| `<leader>on` / `<leader>oo` / `<leader>os` | Normal | 새 노트 / 노트 검색 / 빠른 전환 | `markdown.lua` |
| `<leader>ob` / `<leader>ot` | Normal | 백링크 목록 / 템플릿 삽입 | `markdown.lua` |
| `<leader>ip` | Normal | 클립보드 이미지 → `resources/figs/` 저장 후 링크 삽입 | `markdown.lua` |
| `<leader>aa` | Normal | Sidekick AI CLI 토글 (tmux 연동) | `ai.lua` |
| `<C-.>` | Normal, Insert, Visual, Terminal | Sidekick CLI 창으로 포커스 이동 (이전 토글, LazyVim과 같은 동작으로 변경) | `ai.lua` |
| `<leader>ac` / `<leader>as` / `<leader>ad` | Normal | Claude 바로 열기 / CLI 선택 / 세션 분리 | `ai.lua` |
| `<leader>at` / `<leader>af` / `<leader>av` / `<leader>ap` | Normal, Visual | 현재 위치 / 파일 / 선택 영역 / 프롬프트 전송 | `ai.lua` |

---

### 3-1. Spark(LazyVim)와의 키맵 대응

원칙은 세 가지입니다. ① LazyVim 기본 키는 바꾸지 않고, ② 같은 기능이면 macOS가 LazyVim 키에 맞추며,
③ LazyVim에 없는 macOS 기능은 Spark에 macOS와 같은 키로 추가합니다(덮어써서 사라지는 LazyVim 기능은 없음).
Spark 쪽 파일은 `lua/config/keymaps.lua`와 `lua/plugins/`의 `harpoon` `outline` `rust` `surround` `ufo`
`blink` `treesitter` `sidekick` `markdown.lua`입니다.

| 구분 | 키 | 내용 |
| :--- | :--- | :--- |
| 같음(macOS가 LazyVim에 맞춤) | `<leader>ff` `fb` `fr` `fc` `sg` `sw` `sh` `sk` `sR` `ss` `sS` `sD` `sd`, `<leader>cd`, `<leader>.`, `<leader>ft`(루트 기준) | 검색 도구만 다름: macOS는 `fzf-lua`, Spark는 `snacks.picker` |
| 같음 | 텍스트 오브젝트 `af` `ac` `ao` `au` `aa`, 이동 `]f` `]c` `]a`, `gcc` | `mini.ai`·`nvim-treesitter-textobjects` |
| 같음 | Git `<leader>ghs` `ghr` `ghp` `ghd` `gb` | macOS가 `gh*` 체계로 변경(이전 `gs` `gr` `gp` `gd`). Spark의 `gs`(Git Status) `gd`(Git Diff) `gp`(GitHub PR)는 LazyVim 기본 |
| 같음 | 디버거 `db` `dc` `di` `do` `dt` `du` `dO` `dT` `dB` `dC` `dl` `dP` `dg` `dj` `dk` `ds` `dr` `da` `de` `dw` | `do` = Step Over, `dt` = Step Out은 macOS 방식(Spark를 맞춤), LazyVim의 Terminate는 `dT`로 이동 |
| 같음 | Python 테스트 디버그 `dPt` `dPc` | macOS가 이전 `dpr`을 LazyVim 키로 변경 |
| 같음 | Flash `s` `S` `r` `R` `<C-Space>`, 참조 이동 `]]` `[[` `<A-n>` `<A-p>` | macOS에 추가 |
| 같음 | Trouble LSP 패널 `<leader>cS` | macOS가 이전 `cl`을 변경. `cl`은 양쪽 LSP Info |
| 같음 | Sidekick `<leader>aa` `as` `ad` `at` `af` `av` `ap` `ac`, `<C-.>` | Spark에 `ai.sidekick` extra 추가(NES 끔, tmux). `<C-.>`는 포커스 이동(macOS 변경) |
| 같음 | 진단·알림 `<leader>n` `un` `cl` `l` `xm` `xg` | 4절 참고. macOS에 추가 |
| 예외(macOS 방식 유지) | `<leader>/` | 현재 버퍼 줄 검색. Spark는 `Snacks.picker.lines()`로 덮어쓰며 프로젝트 grep은 `<leader>sg` |
| Spark에 추가 | `<leader>sx` | 커서 아래 WORD 검색(LazyVim에 대응 키 없음) |
| Spark에 추가 | `<leader>h` `<leader>y` `<leader>df` `<leader>lg` `<C-n>` `<leader>rn` `<leader>D` `<leader>th` | macOS와 같은 키 |
| Spark에 추가 | `<leader>ha` `hm` `h1`~`h4`, `<leader>o` | Harpoon, 아웃라인(`outline.nvim`) |
| Spark에 추가 | `<leader>rb` `rt` `rr` `re` `rc` | Rust 버퍼 전용. cargo build/test·runnables·매크로 전개·Cargo.toml |
| Spark에 추가 | `<leader>cL` | 수동 린트. macOS도 이전 `<leader>l`에서 `cL`로 변경(`l`은 Lazy) |
| Spark에 추가 | `ys` `ds` `cs` | `mini.surround`. LazyVim extra의 `gsa`/`gsd`/`gsr` 대신 macOS 키 사용 |
| Spark에 추가 | `a=` `i=` `l=` `r=` | 대입문 텍스트 오브젝트(`lookahead`·주변 공백 포함은 macOS와 같음) |
| Spark에 추가 | `nvim-ufo`, `zR` `zM` | macOS와 같은 설정(LSP 우선·들여쓰기, `foldcolumn=1`, `foldlevel=99`) |
| Spark를 macOS에 맞춤 | 자동완성 `<Tab>` `<S-Tab>` | blink `super-tab`. LazyVim의 `<CR>` 수락은 쓰지 않고 `<C-y>` 수락은 유지 |
| macOS 전용 | `-`(Oil), `<D-s>`, `<leader>fl`, `<leader>na` `pa` `nm` `pm`(스왑) | `<D-s>`는 `<C-s>`가 tmux 접두사라 제외 |
| 보류 | Obsidian `<leader>on` `oo` `os` `ob` `ot`, `<leader>ip` | Spark에 vault(`~/Github/sejong-wiki`)가 없어 미적용 |
| 미정 | CMake `<leader>cmg` `cmb` `cmr` `cmd` `cmt`, Clangd `<leader>caS` | LazyVim의 `<leader>cm`(Mason)과 접두사 충돌. Spark는 clangd도 미설치 |

> macOS 쪽 변경은 구문만 확인했고 실행은 확인하지 못했습니다. Spark는 `maparg`로 키 등록을 확인했습니다.
> Spark에는 `rust-analyzer` 컴포넌트가 없어 Rust LSP 키(`dr` 등)는 서버 연결 후 확인하지 못했습니다.

--- | :--- | :--- |
| 같은 키·같은 기능 | `<leader>ff` `fb` `fr` `fc` `sg` `sw` `sh` `sk` `ss` `sS` `sD` `sd` `sR`, `<leader>cd`, `<leader>.`, `<leader>ft`(루트 기준), 텍스트 오브젝트 `af` `ac` `ao` `au` `aa` | LazyVim 기본. macOS가 여기에 맞춤(검색 도구는 다름: macOS는 `fzf-lua`, Spark는 `snacks.picker`) |
| 예외(macOS 방식 유지) | `<leader>/` | 현재 버퍼 줄 검색. Spark는 `Snacks.picker.lines()`로 덮어쓰며 프로젝트 grep은 `<leader>sg` |
| Spark에 추가 | `<leader>sx` | 커서 아래 WORD 검색(LazyVim에 대응 키 없음) |
| Spark에 추가 | `<leader>h` `<leader>y` `<leader>df` `<leader>lg` `<C-n>` `<leader>rn` `<leader>D` `<leader>th` | macOS와 같은 키(`<leader>th`는 Snacks 인레이 힌트 토글) |
| Spark에 추가 | `<leader>ha` `hm` `h1`~`h4`, `<leader>o` | Harpoon, 아웃라인(`outline.nvim`) |
| Spark에 추가 | `<leader>rb` `rt` `rr` `re` `rc` | Rust 버퍼 전용(`lua/plugins/rust.lua`). cargo build/test(플로트 터미널)·runnables·매크로 전개·Cargo.toml. `<leader>dr`(Debuggables)은 LazyVim 기본과 같음 |
| Spark에 추가 | `<leader>cL` | 수동 린트(`nvim-lint`). macOS도 `<leader>l`에서 `cL`로 변경 |
| Spark에서 macOS에 맞춤 | `<leader>do` `dt` `dT` | `do` = Step Over, `dt` = Step Out(macOS와 같음). LazyVim의 Terminate는 `dT`로 이동, Step Over는 `dO`도 유지 |
| macOS 전용 | `-`(Oil), `<D-s>`, `<leader>fl`, Obsidian·`img-clip`·Sidekick(`<leader>o*` `ip` `a*`) | Spark 미적용(`<D-s>`는 `<C-s>`가 tmux 접두사라 제외, Obsidian은 vault 경로 의존) |
| macOS를 LazyVim에 맞춤 | Git `<leader>ghs` `ghr` `ghp` `ghd`(이전 `gs` `gr` `gp` `gd`), `<leader>gb` | Spark는 LazyVim 기본(`gh*`, Git Status `gs`, Git Diff `gd`, GitHub PR `gp`)을 그대로 씀 |
| macOS를 LazyVim에 맞춤 | 디버거 `dO` `dT` `dB` `dC` `dl` `dP` `dg` `dj` `dk` `ds` `dr` `da` `de` `dw` | LazyVim dap.core와 같은 키를 macOS에 추가. `do`/`dt`는 macOS 방식(Step Over/Out)을 Spark가 따르므로 양쪽 같음 |
| macOS를 LazyVim에 맞춤 | Flash `s` `S` `r` `R` `<C-Space>`, 참조 이동 `]]` `[[` `<A-n>` `<A-p>` | Spark는 LazyVim 기본 |
| Spark에 추가 | `ys` `ds` `cs` | `mini.surround`(`lua/plugins/surround.lua`). LazyVim extra의 `gsa`/`gsd`/`gsr` 대신 macOS 키 사용 |
| Spark를 macOS에 맞춤 | 자동완성 `<Tab>`/`<S-Tab>` | blink `super-tab`(`lua/plugins/blink.lua`). LazyVim의 `<CR>` 수락은 쓰지 않으며 `<C-y>` 수락은 유지 |
| Spark에 추가 | `a=` `i=` `l=` `r=` | 대입문 텍스트 오브젝트(`lua/plugins/treesitter.lua`, `lookahead`·주변 공백 포함은 macOS와 같음) |
| Spark에 추가 | `nvim-ufo`, `zR` `zM` | `lua/plugins/ufo.lua`. macOS와 같은 설정(LSP 우선·들여쓰기, `foldcolumn=1`, `foldlevel=99`) |
| macOS를 LazyVim에 맞춤 | Sidekick `<C-.>` | 토글에서 포커스 이동으로 변경(열고 닫기는 `<leader>aa`) |
| Spark에 추가 | Sidekick `<leader>aa` `as` `ad` `at` `af` `av` `ap` `ac`, `<C-.>` | `ai.sidekick` extra(`lazyvim.json`) + `lua/plugins/sidekick.lua`(NES 끔, tmux, `ac` 추가). macOS와 같은 설정 |
| 보류 | Obsidian `<leader>on` `oo` `os` `ob` `ot`, `<leader>ip` | Spark에 vault(`~/Github/sejong-wiki`)가 없어 미적용 |
| 차이 유지 | `<leader>na` `pa` `nm` `pm` | macOS 전용(스왑) |
| macOS를 LazyVim에 맞춤 | Python 테스트 디버그 `<leader>dPt` `dPc` | 이전 `<leader>dpr`. Spark는 LazyVim lang.python 기본 |
| macOS를 LazyVim에 맞춤 | `<leader>cS` | Trouble LSP 패널(이전 `<leader>cl`). Spark는 LazyVim 기본 `cS`, `cl`은 LSP Info |

> macOS 쪽 변경은 구문만 확인했고 실행은 확인하지 못했습니다. Spark는 `maparg`로 키 등록을 확인했습니다.

---

## 4. 자주 쓰는 진단 · 알림 명령

키는 macOS·Spark(LazyVim) 공통입니다. `<leader>n` `un` `cl` `l`은 LazyVim 기본 키이고 macOS를 여기에 맞췄으며, `xm` `xg`는 양쪽에 같이 추가했습니다.

| 키 | 명령 | 용도 |
| :--- | :--- | :--- |
| `<leader>n` | `:lua Snacks.notifier.show_history()` | 3초 후 사라진 경고·알림 팝업 기록 다시 보기 (`:%y+`로 전체 복사) |
| `<leader>un` | `:lua Snacks.notifier.hide()` | 떠 있는 알림 모두 닫기 |
| `<leader>xm` | `:messages` | Neovim 기본 오류·메시지 출력 기록 확인 |
| `<leader>cl` | `:checkhealth vim.lsp` (Spark는 LazyVim의 LSP Info) | Neovim 0.12 LSP 연결·서버 상태 점검 |
| `<leader>xg` | `:lua vim.cmd.edit(vim.lsp.log.get_filename())` | LSP 로그 파일(`~/.local/state/nvim/lsp.log`) 열기 |
| `<leader>l` | `:Lazy` | 플러그인 관리 (macOS는 `<leader>l`이 수동 린트에서 이 키로 바뀜. 린트는 `<leader>cL`) |
| `<leader>cm` (Spark) | `:Mason` | LSP·포매터·린터 바이너리 관리. macOS는 `cm*` CMake 키와 충돌해 키 없이 `:Mason`으로 사용 |

[앱 목록](README.md) · [macOS 플랫폼 안내](../platforms/macos.md)
