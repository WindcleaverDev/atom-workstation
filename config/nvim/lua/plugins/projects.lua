return {
  {
    "folke/snacks.nvim",
    opts = {
      picker = {
        sources = {
          projects = {
            recent = false,
            dev = { vim.fn.expand("~/projects") },
            projects = vim.tbl_map(vim.fs.dirname, vim.fn.glob(vim.fn.expand("~/projects") .. "/*/.git", false, true)),
          },
        },
      },
    },
  },
}
