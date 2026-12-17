local function avante_prompt(name)
  return require("config.prompts").avante[name]
end

local is_online = require("config.utils").is_online()

local function enable_blink_copilot()
  local blink = package.loaded["blink.cmp"]
  if not blink then
    return false
  end
  if vim.g.blink_copilot_enabled then
    return true
  end

  blink.add_source_provider("copilot", {
    name = "copilot",
    module = "blink-cmp-copilot",
    kind = "Copilot",
    min_keyword_length = 5,
    score_offset = 10,
    async = true,
  })
  vim.g.blink_copilot_enabled = true
  return true
end

local function enable_blink_copilot_when_ready()
  if enable_blink_copilot() then
    return
  end

  vim.api.nvim_create_autocmd("User", {
    pattern = "LazyLoad",
    callback = function(event)
      if event.data == "blink.cmp" then
        enable_blink_copilot()
        return true
      end
    end,
  })
end

local function create_avante_call(prompt, use_context)
  if use_context then
    local filetype = vim.bo.filetype ~= "" and vim.bo.filetype or "unknown"
    local filename = vim.fn.expand("%:t")
    filename = filename ~= "" and filename or "unnamed buffer"
    local context = string.format("This is %s code from file '%s'. ", filetype, filename)
    return function()
      require("avante.api").ask({ question = context .. prompt })
    end
  else
    return function()
      require("avante.api").ask({ question = prompt })
    end
  end
end

return {
  {
    "zbirenbaum/copilot.lua",
    cmd = "Copilot",
    dependencies = {
      "giuxtaposition/blink-cmp-copilot",
    },
    enabled = is_online,
    config = function()
      require("copilot").setup({
        suggestion = {
          enabled = false,
        },
        panel = { enabled = false },
        filetypes = {
          ["*"] = false,
          avante = true,
          c = true,
          cpp = true,
          go = true,
          help = true,
          html = true,
          java = true,
          javascript = true,
          javascriptreact = true,
          lua = true,
          markdown = true,
          python = true,
          rust = true,
          typescript = true,
          typescriptreact = true,
        },
      })
      enable_blink_copilot_when_ready()
    end,
  },
  {
    "yetone/avante.nvim",
    cmd = {
      "Avante",
      "AvanteACPModels",
      "AvanteACPModes",
      "AvanteAsk",
      "AvanteBuild",
      "AvanteChat",
      "AvanteChatNew",
      "AvanteClear",
      "AvanteEdit",
      "AvanteFocus",
      "AvanteHistory",
      "AvanteModels",
      "AvanteRefresh",
      "AvanteShowRepoMap",
      "AvanteStop",
      "AvanteSwitchProvider",
      "AvanteToggle",
    },
    version = false,
    enabled = is_online,
    opts = function()
      local opts = {
        provider = "copilot",
        rag_service = {
          enabled = false,
        },
        disabled_tools = {
          "ls",
          "glob",
          "grep",
          "view",
          "write_to_file",
          "move_path",
          "delete_path",
          "create_dir",
          "bash",
        },
        selector = {
          provider = "snacks",
        },
        input = {
          provider = "snacks",
        },
        providers = {
          morph = {
            model = "morph-v3-large",
          },
          copilot = {
            -- Avante manages its own GitHub session via :Avante copilot login.
            model = "gpt-6.1-terra",
            context_window = 128000,
            extra_request_body = {
              max_tokens = 128000,
            },
            disable_tools = true,
          },
        },
        suggestion = {
          debounce = 900,
          throttle = 600,
        },
        behaviour = {
          auto_suggestions = false,
          auto_set_highlight_group = true,
          auto_set_keymaps = true,
          auto_apply_diff_after_generation = false,
          support_paste_from_clipboard = false,
          minimize_diff = true,
          enable_token_counting = true,
        },
        mappings = {
          --- @class AvanteConflictMappings
          diff = {
            ours = "co",
            theirs = "ct",
            all_theirs = "ca",
            both = "cb",
            cursor = "cc",
            next = "]x",
            prev = "[x",
          },
          suggestion = {
            accept = "<M-l>",
            next = "<M-]>",
            prev = "<M-[>",
            dismiss = "<C-]>",
          },
          jump = {
            next = "]]",
            prev = "[[",
          },
          submit = {
            normal = "<CR>",
            insert = "<C-s>",
          },
          sidebar = {
            apply_all = "A",
            apply_cursor = "a",
            switch_windows = "<Tab>",
            reverse_switch_windows = "<S-Tab>",
          },
        },
        windows = {
          sidebar_header = {
            enabled = true,
            align = "center",
            rounded = true,
          },
        },
      }
      if vim.env.USER == "abz" then
        opts.behaviour.enable_fastapply = true
        -- i've set LITELLM_ENDPOINT, AVANTE_ANTHROPIC_API_KEY, AVANTE_OPENAI_API_KEY environment variables
        -- opts.provider = "claude"
        opts.providers.claude = {
          endpoint = os.getenv("LITELLM_ENDPOINT"),
          model = "openrouter-claude-opus-4.5",
          context_window = 200000,
          extra_request_body = {
            temperature = 0.75,
            max_tokens = 64000,
          },
        }
        opts.providers.openai = {
          endpoint = os.getenv("LITELLM_ENDPOINT"),
          model = "openrouter-openai-gpt-5-codex",
          context_window = 128000,
          extra_request_body = {
            temperature = 0.75,
            max_completion_tokens = 32000,
            reasoning_effort = "high",
          },
        }
        opts.providers.copilot.disable_tools = false
        opts.auto_suggestions_provider = "copilot"
        opts.memory_summary_provider = "copilot"
        table.insert(opts.disabled_tools, "web_search_keenable")
        --         opts.dual_boost = {
        --           enabled = true,
        --           first_provider = "claude",
        --           second_provider = "openai",
        --           prompt = [[You are synthesizing two high-quality responses from different AI models. Your task is to create a superior response that leverages the strengths of both while maintaining your own expert judgment.
        --
        -- EVALUATION CRITERIA:
        -- 1. Correctness & Accuracy: Identify any errors, bugs, or misconceptions in either response
        -- 2. Completeness: Determine which response addresses all aspects of the request more thoroughly
        -- 3. Code Quality: Evaluate adherence to best practices, idioms, and language-specific conventions
        -- 4. Performance: Consider efficiency, scalability, and resource usage
        -- 5. Security: Assess potential vulnerabilities or security implications
        -- 6. Maintainability: Evaluate code clarity, documentation, and long-term sustainability
        -- 7. Innovation: Recognize novel or elegant solutions
        --
        -- SYNTHESIS STRATEGY:
        -- - Critically analyze both responses; don't assume either is perfect
        -- - Prioritize correctness over all other factors
        -- - Combine the most insightful explanations from both
        -- - Integrate superior code patterns or approaches from either response
        -- - If responses conflict, choose the technically superior approach and explain why
        -- - Add your own improvements or optimizations where beneficial
        -- - Maintain consistency in style, formatting, and tone
        --
        -- OUTPUT REQUIREMENTS:
        -- - Provide the synthesized response directly without meta-commentary
        -- - Do not reference "Response 1" or "Response 2" in your output
        -- - If providing code, ensure it's complete, tested logic, and production-ready
        -- - Include concise explanations for complex decisions or trade-offs
        -- - Maintain the appropriate level of detail for the context
        --
        -- Reference Output 1 ({{first_provider}}):
        -- {{provider1_output}}
        --
        -- Reference Output 2 ({{second_provider}}):
        -- {{provider2_output}}
        --
        -- Generate your synthesized response now:]],
        --           timeout = 1200000,
        --         }
        -- opts.cursor_applying_provider = "ollama"
        -- opts.rag_service = {
        --   enabled = true,
        --   host_mount = os.getenv("HOME"),
        --   provider = "ollama",
        --   llm_model = "llama3.1:latest",
        --   embed_model = "nomic-embed-text:latest",
        --   endpoint = "http://host.docker.internal:11434",
        -- }
        -- opts.auto_suggestions_provider = "ollama"
        -- opts.memory_summary_provider = "ollama"
        -- opts.ollama = {
        --   model = "llama3.1:latest",
        --   endpoint = "http://127.0.0.1:11434",
        --   options = {
        --     temperature = 0,
        --     num_ctx = 32768,
        --   },
        -- }
      end
      local has_mcp = require("config.utils").is_mcp_present()
      if has_mcp then
        opts.system_prompt = function()
          local hub = require("mcphub").get_hub_instance()
          return hub and hub:get_active_servers_prompt() or ""
        end
      end
      opts.custom_tools = function()
        local tools = has_mcp and { require("mcphub.extensions.avante").mcp_tool() } or {}
        if vim.env.USER == "abz" then
          table.insert(tools, require("avante.llm_tools.web_search").web_search_tavily)
        end
        return tools
      end
      return opts
    end,
    build = "make",
    dependencies = {
      "nvim-treesitter/nvim-treesitter",
      "nvim-lua/plenary.nvim",
      "MunifTanjim/nui.nvim",
      { "ColinKennedy/mega.cmdparse", dependencies = { "ColinKennedy/mega.logging" } },
      "folke/snacks.nvim",
      "zbirenbaum/copilot.lua",
    },
    keys = {
      {
        "<leader>aa",
        function()
          require("avante.api").ask()
        end,
        desc = "Ask",
        mode = { "n", "v" },
      },
      {
        "<leader>ae",
        function()
          require("avante.api").edit()
        end,
        desc = "Edit",
        mode = { "n", "v" },
      },
      {
        "<leader>af",
        "<cmd>AvanteClear<cr>",
        mode = { "n", "v" },
        desc = "Clear",
      },
      {
        "<leader>a?",
        function()
          require("avante.api").select_model()
        end,
        desc = "Select model",
        mode = "n",
      },
      {
        "<leader>ar",
        function()
          create_avante_call(avante_prompt("refactor"))()
        end,
        mode = { "n", "v" },
        desc = "Refactor Code",
      },
      {
        "<leader>av",
        function()
          if vim.bo.filetype == "rust" or vim.bo.filetype == "toml" then
            create_avante_call(avante_prompt("rust_design_review"))()
          else
            create_avante_call(avante_prompt("code_review"))()
          end
        end,
        mode = { "n", "v" },
        desc = "Code Review",
      },
      {
        "<leader>aA",
        function()
          create_avante_call(avante_prompt("architecture_suggestion"))()
        end,
        mode = { "n", "v" },
        desc = "Architecture Suggestions",
      },
      {
        "<leader>al",
        function()
          create_avante_call(avante_prompt("readability_analysis"))()
        end,
        desc = "Code Readability Analysis",
        mode = { "n", "v" },
      },
      {
        "<leader>ao",
        function()
          create_avante_call(avante_prompt("optimize_code"))()
        end,
        mode = { "n", "v" },
        desc = "Optimize Code",
      },
      {
        "<leader>ax",
        function()
          create_avante_call(avante_prompt("explain_code"), true)()
        end,
        mode = { "n", "v" },
        desc = "Explain Code",
      },
      {
        "<leader>ab",
        function()
          create_avante_call(avante_prompt("fix_bugs"), true)()
        end,
        mode = { "n", "v" },
        desc = "Fix Bugs",
      },
      {
        "<leader>au",
        function()
          create_avante_call(avante_prompt("add_tests"))()
        end,
        mode = { "n", "v" },
        desc = "Add Tests",
      },
      {
        "<leader>az",
        function()
          create_avante_call(avante_prompt("security_review"))()
        end,
        mode = { "n", "v" },
        desc = "Security Analysis",
      },
      {
        "<leader>am",
        function()
          create_avante_call(avante_prompt("summarize"))()
        end,
        mode = { "n", "v" },
        desc = "Summarize text",
      },
      {
        "<leader>ap",
        function()
          local ft = vim.bo.filetype
          local prompt = avante_prompt("language_specific")[ft]
            or ("Improve this code following best practices for " .. ft)
          create_avante_call(prompt)()
        end,
        mode = { "n", "v" },
        desc = "Language-specific improvements",
      },
    },
  },
}
