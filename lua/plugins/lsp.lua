return {
  'nvim-lspconfig', -- forced config call
  pkgs = {
    'neovim/nvim-lspconfig',
    'Massolari/lsp-auto-setup.nvim',

    -- Snippets
    'L3MON4D3/LuaSnip',
    'rafamadriz/friendly-snippets',

    -- Juice
    'onsails/lspkind-nvim',
    'Bekaboo/dropbar.nvim',
    'code-biscuits/nvim-biscuits',
  },
  lazy = false,
  keys = {
    -- Navigation & Hierarchy
    { 'gd', vim.lsp.buf.definition, desc = 'Goto Definition' },
    { 'gD', vim.lsp.buf.declaration, desc = 'Goto Declaration' },
    { 'gr', vim.lsp.buf.references, desc = 'Goto References' },
    { 'gi', vim.lsp.buf.implementation, desc = 'Goto Implementation' },
    { 'gy', vim.lsp.buf.type_definition, desc = 'Goto Type Definition' },
    { 'gs', vim.lsp.buf.workspace_symbol, desc = 'Workspace Symbols' },
    { 'gO', vim.lsp.buf.document_symbol, desc = 'Document Symbols' },
    { '<leader>ci', vim.lsp.buf.incoming_calls, desc = 'Incoming Calls' },
    { '<leader>co', vim.lsp.buf.outgoing_calls, desc = 'Outgoing Calls' },

    -- Inspection & Documentation
    {
      'K',
      function()
        vim.lsp.buf.hover { border = 'rounded' }
      end,
      desc = 'Hover Docs',
    },

    -- Refactoring & Actions
    { '<leader>cr', vim.lsp.buf.rename, desc = 'Rename Symbol' },
    { '<leader>ca', vim.lsp.buf.code_action, mode = { 'n', 'v' }, desc = 'Code Action' },
    { '<leader>cl', vim.lsp.codelens.run, desc = 'Run CodeLens' },
    {
      '<leader>cf',
      function()
        vim.lsp.buf.format { async = true }
      end,
      desc = 'Format Buffer',
    },

    -- Semantic Selection Expansion (AST-aware)
    {
      '<A-Up>',
      function()
        vim.lsp.buf.selection_range(1)
      end,
      mode = { 'n', 'x' },
      desc = 'Expand Semantic Selection',
    },
    {
      '<A-Down>',
      function()
        vim.lsp.buf.selection_range(-1)
      end,
      mode = 'x',
      desc = 'Shrink Semantic Selection',
    },

    -- Diagnostics & Feature Toggles
    { '<leader>cd', vim.diagnostic.open_float, desc = 'Line Diagnostics' },
    {
      '[d',
      function()
        vim.diagnostic.jump { count = -1, float = true }
      end,
      desc = 'Prev Diagnostic',
    },
    {
      ']d',
      function()
        vim.diagnostic.jump { count = 1, float = true }
      end,
      desc = 'Next Diagnostic',
    },
    {
      '<leader>ch',
      function()
        vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled())
      end,
      desc = 'Toggle Inlay Hints',
    },

    -- Manual Completion
    { '<C-space>', vim.lsp.completion.get, mode = 'i', desc = 'Trigger Completion' },
  },
  after = function()
    -- Fast CursorHold for instant symbol reference highlighting
    vim.opt.updatetime = 250

    -- ========= DIAGNOSTICS =========
    vim.diagnostic.config {
      signs = {
        text = {
          [vim.diagnostic.severity.ERROR] = '✘',
          [vim.diagnostic.severity.WARN] = '',
          [vim.diagnostic.severity.HINT] = '',
          [vim.diagnostic.severity.INFO] = '',
        },
      },
      float = { border = 'rounded', source = true },
      severity_sort = true,
      virtual_text = false,
    }

    -- Inlays
    local orig_inlay_handler = vim.lsp.handlers['textDocument/inlayHint']
    vim.lsp.handlers['textDocument/inlayHint'] = function(err, result, ctx, config)
      if result and ctx.bufnr == vim.api.nvim_get_current_buf() then
        local cur_line = vim.api.nvim_win_get_cursor(0)[1] - 1
        result = vim.tbl_filter(function(hint)
          return hint.position and hint.position.line == cur_line
        end, result)
      end
      return orig_inlay_handler(err, result, ctx, config)
    end

    local last_hint_line = -1
    vim.api.nvim_create_autocmd({ 'CursorMoved', 'CursorMovedI' }, {
      callback = function(args)
        if not vim.lsp.inlay_hint.is_enabled { bufnr = args.buf } then
          return
        end
        local cur_line = vim.api.nvim_win_get_cursor(0)[1]
        if cur_line ~= last_hint_line then
          last_hint_line = cur_line
          vim.lsp.inlay_hint.enable(true, { bufnr = args.buf })
        end
      end,
    })
    -- Show virtual_lines only on current line after 750ms idle
    local diag_timer = vim.uv.new_timer()
    vim.api.nvim_create_autocmd({ 'CursorMoved', 'InsertEnter' }, {
      callback = function(args)
        diag_timer:stop()
        vim.diagnostic.config { virtual_lines = false }
        if args.event == 'CursorMoved' then
          diag_timer:start(750, 0, function()
            diag_timer:stop()
            vim.schedule(function()
              vim.diagnostic.config { virtual_lines = { current_line = true } }
            end)
          end)
        end
      end,
    })

    -- ========= SIGNATURE HELP =========
    -- Keep signature window open across CursorMovedI & Tab jumps,
    -- place it below the cursor, and strip empty documentation boxes.
    local sig_opts = {
      border = 'rounded',
      focusable = false,
      silent = true,
      anchor_bias = 'below',
      close_events = { 'InsertLeave', 'BufHidden' },
    }

    local orig_sig_handler = vim.lsp.handlers['textDocument/signatureHelp']
    vim.lsp.handlers['textDocument/signatureHelp'] = function(err, result, ctx, config)
      if result and result.signatures then
        for _, sig in ipairs(result.signatures) do
          if type(sig.documentation) == 'string' and sig.documentation:match '^%s*$' then
            sig.documentation = nil
          elseif type(sig.documentation) == 'table' and (sig.documentation.value or ''):match '^%s*$' then
            sig.documentation = nil
          end
        end
      end
      return orig_sig_handler(err, result, ctx, vim.tbl_deep_extend('force', config or {}, sig_opts))
    end

    local sig_timer = vim.uv.new_timer()
    local function show_sig_help(immediate)
      sig_timer:stop()
      if immediate then
        vim.lsp.buf.signature_help(sig_opts)
        return
      end
      sig_timer:start(40, 0, function()
        sig_timer:stop()
        vim.schedule(function()
          if vim.fn.mode():sub(1, 1) == 'i' then
            vim.lsp.buf.signature_help(sig_opts)
          end
        end)
      end)
    end

    local function close_sig_help()
      sig_timer:stop()
      for _, win in ipairs(vim.api.nvim_list_wins()) do
        if vim.api.nvim_win_is_valid(win) and vim.w[win].lsp_signature_help then
          vim.api.nvim_win_close(win, true)
        end
      end
    end

    vim.lsp.commands['editor.action.triggerParameterHints'] = function()
      show_sig_help(true)
    end
    vim.keymap.set({ 'n', 'i' }, '<C-k>', function()
      show_sig_help(true)
    end, { desc = 'Signature Help' })

    -- ========= CAPABILITIES & SERVERS =========
    local capabilities = vim.lsp.protocol.make_client_capabilities()
    capabilities.textDocument.completion.completionItem.snippetSupport = true
    capabilities.textDocument.completion.completionItem.resolveSupport = {
      properties = { 'documentation', 'detail', 'additionalTextEdits' },
    }
    capabilities.textDocument.foldingRange = {
      dynamicRegistration = false,
      lineFoldingOnly = true,
    }

    vim.lsp.config('*', {
      capabilities = capabilities,
    })

    vim.lsp.config('lua_ls', {
      settings = {
        Lua = {
          completion = { callSnippet = 'Replace' },
          hint = { enable = true },
        },
      },
    })

    require('lsp-auto-setup').setup()

    -- ========= SNIPPETS =========
    require('luasnip.loaders.from_vscode').lazy_load()

    -- Synthesize argument snippet tabstops when a server only sends `func($0)`
    -- (e.g. ols sends detail = "proc(renderer: ^Renderer, scale: f32 = 1.0) -> Handle")
    local function build_param_snippet(item)
      local detail = item.detail
      if not detail then
        return nil
      end

      -- Extract top-level parameter list inside (...)
      local params_str = detail:match '%b()'
      if not params_str then
        return nil
      end
      local inner = params_str:sub(2, -2):match '^%s*(.-)%s*$'
      if inner == '' then
        return nil
      end

      -- Split parameters on top-level commas (ignoring nested parens/brackets)
      local params = {}
      local depth, start_idx = 0, 1
      for i = 1, #inner do
        local c = inner:sub(i, i)
        if c == '(' or c == '[' or c == '{' then
          depth = depth + 1
        elseif c == ')' or c == ']' or c == '}' then
          depth = depth - 1
        elseif c == ',' and depth == 0 then
          table.insert(params, inner:sub(start_idx, i - 1):match '^%s*(.-)%s*$')
          start_idx = i + 1
        end
      end
      table.insert(params, inner:sub(start_idx):match '^%s*(.-)%s*$')

      -- Build `${1:param1}, ${2:param2}`
      local placeholders = {}
      for idx, p in ipairs(params) do
        local clean = p:gsub('%s*=.*$', ''):gsub('[}$]', '\\%0')
        table.insert(placeholders, string.format('${%d:%s}', idx, clean))
      end

      local base = item.label:gsub('%b()', '')
      return string.format('%s(%s)$0', base, table.concat(placeholders, ', '))
    end

    -- ========= COMPLETION =========
    vim.opt.completeopt = { 'menu', 'menuone', 'noselect', 'popup', 'fuzzy' }
    vim.opt.completeitemalign = 'kind,abbr,menu'
    vim.opt.complete = '.,f,snp'
    vim.opt.pumheight = 10 -- shorter vertical height (was 20)
    vim.opt.pumwidth = 35 -- compact horizontal width
    vim.opt.pumblend = 0

    local function enable_completion(client, bufnr)
      if not client:supports_method 'textDocument/completion' then
        return
      end

      vim.lsp.completion.enable(true, client.id, bufnr, {
        autotrigger = true,
        convert = function(item)
          local kind = item.kind
          local kind_name = vim.lsp.protocol.CompletionItemKind[kind] or 'Unknown'
          local icon = require('lspkind').symbolic(kind_name, { mode = 'symbol' }) or ''

          -- If Function/Method/Constructor only has empty parens `foo($0)`, synthesize param tabstops
          local is_callable = kind == vim.lsp.protocol.CompletionItemKind.Function
            or kind == vim.lsp.protocol.CompletionItemKind.Method
            or kind == vim.lsp.protocol.CompletionItemKind.Constructor

          if is_callable and item.insertText and item.insertText:match '%(%$0%)$' then
            local synth = build_param_snippet(item)
            if synth then
              item.insertText = synth
              item.insertTextFormat = vim.lsp.protocol.InsertTextFormat.Snippet
            end
          end

          return {
            abbr = ' ' .. item.label,
            kind = ' ' .. icon .. ' ',
            kind_hlgroup = 'LspKind' .. kind_name,
            menu = item.detail and (' ' .. item.detail) or nil,
          }
        end,
      })
    end

    -- ========= KEYMAPS =========
    local k_tab = vim.keycode '<Tab>'
    local k_stab = vim.keycode '<S-Tab>'
    local k_cr = vim.keycode '<CR>'
    local k_cn = vim.keycode '<C-n>'
    local k_cp = vim.keycode '<C-p>'
    local k_cy = vim.keycode '<C-y>'
    local k_path = vim.keycode '<C-x><C-f>'
    local k_ls_next = vim.keycode '<Plug>luasnip-jump-next'
    local k_ls_prev = vim.keycode '<Plug>luasnip-jump-prev'
    -- Unified Tab / Shift-Tab: menu navigation -> vim.snippet -> LuaSnip -> fallback
    vim.keymap.set({ 'i', 's' }, k_tab, function()
      if vim.fn.pumvisible() == 1 then
        return k_cn
      elseif vim.snippet.active { direction = 1 } then
        vim.schedule(function()
          vim.snippet.jump(1)
        end)
        return ''
      elseif require('luasnip').jumpable(1) then
        return k_ls_next
      end
      return k_tab
    end, { expr = true })
    vim.keymap.set({ 'i', 's' }, k_stab, function()
      if vim.fn.pumvisible() == 1 then
        return k_cp
      elseif vim.snippet.active { direction = -1 } then
        vim.schedule(function()
          vim.snippet.jump(-1)
        end)
        return ''
      elseif require('luasnip').jumpable(-1) then
        return k_ls_prev
      end
      return k_stab
    end, { expr = true })
    -- Confirm selected completion item (or re-trigger path completion on directories)
    vim.keymap.set('i', k_cr, function()
      local info = vim.fn.complete_info { 'selected', 'items' }
      if vim.fn.pumvisible() == 1 and info.selected ~= -1 then
        local item = info.items[info.selected + 1]
        if item and item.word:sub(-1) == '/' then
          return k_cy .. k_path
        end
        return k_cy
      end
      return k_cr
    end, { expr = true })
    -- Path completion on '/'
    vim.keymap.set('i', '/', function()
      local cursor = vim.api.nvim_win_get_cursor(0)
      local col = cursor[2]
      local before = vim.api.nvim_get_current_line():sub(1, col)
      if before:match '[%./~%w]$' then
        return '/' .. k_path
      end
      return '/'
    end, { expr = true })
    -- ========= AUTOCMDS =========
    -- Keep signature help open & synced while inside (...), and auto-trigger completion
    vim.api.nvim_create_autocmd({ 'TextChangedI', 'CursorMovedI' }, {
      callback = function(args)
        local cursor = vim.api.nvim_win_get_cursor(0)
        local col = cursor[2]
        local before = vim.api.nvim_get_current_line():sub(1, col)
        local open_parens = select(2, before:gsub('%(', ''))
        local close_parens = select(2, before:gsub('%)', ''))
        if open_parens > close_parens then
          show_sig_help(false)
        else
          close_sig_help()
        end
        if args.event == 'TextChangedI' and vim.fn.pumvisible() == 0 and before:match '%w%w%w+$' and not before:match '[%.:/"\']%w+$' then
          vim.lsp.completion.get()
        end
      end,
    })
    -- Format on save
    vim.api.nvim_create_autocmd('BufWritePre', {
      callback = function(args)
        vim.lsp.buf.format {
          bufnr = args.buf,
          filter = function(client)
            return client.supports_method 'textDocument/formatting'
          end,
        }
      end,
    })
    -- Per-buffer LSP features on attach
    local function on_attach(client, bufnr)
      enable_completion(client, bufnr)
      if client:supports_method 'textDocument/inlayHint' then
        vim.lsp.inlay_hint.enable(true, { bufnr = bufnr })
      end
      -- Refresh CodeLens automatically
      if client:supports_method 'textDocument/codeLens' then
        local cl_group = vim.api.nvim_create_augroup('LspCodeLens_' .. bufnr, { clear = true })
        vim.api.nvim_create_autocmd({ 'BufEnter', 'CursorHold', 'InsertLeave' }, {
          group = cl_group,
          buffer = bufnr,
          callback = function()
            vim.lsp.codelens.refresh { bufnr = bufnr }
          end,
        })
      end
      -- Highlight all occurrences of symbol under cursor on CursorHold
      if client:supports_method 'textDocument/documentHighlight' then
        local hl_group = vim.api.nvim_create_augroup('LspDocHighlight_' .. bufnr, { clear = true })
        vim.api.nvim_create_autocmd({ 'CursorHold', 'CursorHoldI' }, {
          group = hl_group,
          buffer = bufnr,
          callback = vim.lsp.buf.document_highlight,
        })
        vim.api.nvim_create_autocmd({ 'CursorMoved', 'CursorMovedI' }, {
          group = hl_group,
          buffer = bufnr,
          callback = vim.lsp.buf.clear_references,
        })
      end
    end
    vim.api.nvim_create_autocmd('LspAttach', {
      callback = function(args)
        local client = vim.lsp.get_client_by_id(args.data.client_id)
        if client then
          on_attach(client, args.buf)
        end
      end,
    })
    for _, client in ipairs(vim.lsp.get_clients()) do
      for bufnr in pairs(client.attached_buffers) do
        on_attach(client, bufnr)
      end
    end
    -- ========= JUICE =========
    require('dropbar').setup()
    require('nvim-biscuits').setup {
      cursor_line_only = true,
      default_config = {
        min_distance = 5,
      },
    }
  end,
}
