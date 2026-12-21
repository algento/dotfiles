-- macOS와 같은 mini.surround (ys/ds/cs). LazyVim 기본 gsa/gsd/gsr 대신 macOS 키를 쓴다
return {
  {
    "nvim-mini/mini.surround",
    keys = { "ys", "ds", "cs" },
    opts = {
      mappings = {
        add = "ys",
        delete = "ds",
        replace = "cs",
        find = "",
        find_left = "",
        highlight = "",
        update_n_lines = "",
        suffix_last = "",
        suffix_next = "",
      },
    },
  },
}
