 local M = {}

function M.setup()
  require('base16-colorscheme').setup({
    base00 = '#111413',
    base01 = '#1d201f',
    base02 = '#282b2a',
    base03 = '#8a9390',
    base04 = '#bfc8c5',
    base05 = '#e1e3e1',
    base06 = '#e1e3e1',
    base07 = '#e1e3e1',
    base08 = '#ffb4ab',
    base09 = '#c8c1ee',
    base0A = '#b6cbc5',
    base0B = '#9cd1c5',
    base0C = '#c8c1ee',
    base0D = '#9cd1c5',
    base0E = '#b6cbc5',
    base0F = '#93000a',
  })

  local hi = function(group, opts)
    vim.api.nvim_set_hl(0, group, opts)
  end

  hi('TelescopeNormal',         { fg = '#e1e3e1',          bg = '#111413' })
  hi('TelescopeBorder',         { fg = '#8a9390',             bg = '#111413' })
  hi('TelescopePromptNormal',   { fg = '#e1e3e1',          bg = '#111413' })
  hi('TelescopePromptBorder',   { fg = '#8a9390',             bg = '#111413' })
  hi('TelescopePromptPrefix',   { fg = '#9cd1c5',             bg = '#111413' })
  hi('TelescopePromptCounter',  { fg = '#bfc8c5',  bg = '#111413' })
  hi('TelescopePromptTitle',    { fg = '#111413',             bg = '#9cd1c5' })
  hi('TelescopePreviewTitle',   { fg = '#111413',             bg = '#b6cbc5' })
  hi('TelescopeResultsTitle',   { fg = '#111413',             bg = '#c8c1ee' })
  hi('TelescopeSelection',      { fg = '#e1e3e1',          bg = '#282b2a' })
  hi('TelescopeSelectionCaret', { fg = '#9cd1c5',             bg = '#282b2a' })
  hi('TelescopeMatching',       { fg = '#9cd1c5',             bold = true })
end

 -- Register a signal handler for SIGUSR1 (matugen updates)
 local signal = vim.uv.new_signal()
 signal:start(
   'sigusr1',
   vim.schedule_wrap(function()
     package.loaded['matugen'] = nil
     require('matugen').setup()
   end)
 )

 return M
