-- 자동완성 수락을 macOS와 같은 super-tab으로: Tab 수락, S-Tab 이전. (LazyVim 기본은 enter)
return {
  {
    "saghen/blink.cmp",
    opts = {
      keymap = { preset = "super-tab" },
    },
  },
}
