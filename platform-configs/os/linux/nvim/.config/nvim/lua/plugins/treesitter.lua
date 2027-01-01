-- macOS와 같은 대입문 텍스트 오브젝트 (a= i= l= r=)와 인자·함수 스왑. 함수·클래스 등은 LazyVim 기본 mini.ai가 담당한다
local function sel(query)
  return function() require("nvim-treesitter-textobjects.select").select_textobject(query, "textobjects") end
end
local function swap(fn, query)
  return function() require("nvim-treesitter-textobjects.swap")[fn](query) end
end

return {
  {
    "nvim-treesitter/nvim-treesitter-textobjects",
    opts = {
      select = { lookahead = true, include_surrounding_whitespace = true },
    },
    keys = {
      { "a=", sel("@assignment.outer"), mode = { "x", "o" }, desc = "Select outer assignment" },
      { "i=", sel("@assignment.inner"), mode = { "x", "o" }, desc = "Select inner assignment" },
      { "l=", sel("@assignment.lhs"), mode = { "x", "o" }, desc = "Select assignment LHS" },
      { "r=", sel("@assignment.rhs"), mode = { "x", "o" }, desc = "Select assignment RHS" },
      -- 스왑: <leader>n(알림 기록)과 접두사가 같아 <leader>n 단독 입력은 timeout 후 실행된다
      { "<leader>na", swap("swap_next", "@parameter.inner"), desc = "Swap next parameter" },
      { "<leader>nm", swap("swap_next", "@function.outer"), desc = "Swap next function" },
      { "<leader>pa", swap("swap_previous", "@parameter.inner"), desc = "Swap previous parameter" },
      { "<leader>pm", swap("swap_previous", "@function.outer"), desc = "Swap previous function" },
    },
  },
}
