return {
  "ravitemer/mcphub.nvim",
  build = "bundled_build.lua",
  dependencies = {
    "nvim-lua/plenary.nvim",
  },
  enabled = function()
    return require("config.utils").is_mcp_present()
  end,
  cmd = "MCPHub",
  keys = {
    { "<leader>aM", "<cmd>MCPHub<cr>", desc = "MCP Hub" },
  },
  config = function()
    require("mcphub").setup({
      use_bundled_binary = true,
      port = 4000,
      config = vim.fn.expand("~/.mcpservers.json"),
      shutdown_delay = 0,
      log = {
        level = vim.log.levels.ERROR,
        to_file = false,
        file_path = nil,
        prefix = "MCPHub",
      },
      extensions = {
        avante = {
          make_slash_commands = true,
        },
      },
    })
  end,
}
