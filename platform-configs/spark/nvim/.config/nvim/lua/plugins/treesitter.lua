-- macOS와 같은 대입문 텍스트 오브젝트 (a= i= l= r=). 함수·클래스 등은 LazyVim 기본 mini.ai가 담당한다
local function sel(query)
  return function() require("nvim-treesitter-textobjects.select").select_textobject(query, "textobjects") end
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
    },
  },
}
