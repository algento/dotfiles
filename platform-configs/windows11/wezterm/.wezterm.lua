-- WezTerm (Windows). 모양과 단축키는 windows-terminal/settings.json에 맞춥니다.
-- 개발은 WSL에서 하므로 새 창·탭은 Ubuntu 홈에서 엽니다.
local wezterm = require 'wezterm'
local act = wezterm.action
local config = wezterm.config_builder()

config.default_domain = 'WSL:Ubuntu-24.04'

local shells = {
  { label = 'PowerShell', args = { 'powershell.exe', '-NoLogo' }, domain = { DomainName = 'local' } },
  { label = 'CMD', args = { 'cmd.exe' }, domain = { DomainName = 'local' } },
  { label = 'Ubuntu-24.04', domain = { DomainName = 'WSL:Ubuntu-24.04' } },
}
config.launch_menu = shells

-- 글꼴·색·창 크기
config.font = wezterm.font_with_fallback { 'JetBrainsMono Nerd Font', 'Malgun Gothic' }
-- Nerd Font에 Bold 파일이 없는 장비에서 굵은 글자가 맑은 고딕(가변폭)으로 바뀌지 않게 SemiBold를 씁니다.
config.font_rules = {}
for _, italic in ipairs { false, true } do
  table.insert(config.font_rules, {
    intensity = 'Bold',
    italic = italic,
    font = wezterm.font_with_fallback {
      { family = 'JetBrainsMono Nerd Font', weight = 'DemiBold', italic = italic },
      'Malgun Gothic',
    },
  })
end
config.font_size = 12
config.color_scheme = 'Catppuccin Mocha'
-- Intel 내장 그래픽의 OpenGL 렌더러는 투명 창에서 화면이 깨져 WebGPU를 씁니다.
config.front_end = 'WebGpu'
config.window_background_opacity = 0.9
config.window_padding = { left = 8, right = 8, top = 8, bottom = 8 }
config.initial_cols = 80
config.initial_rows = 20
config.window_close_confirmation = 'NeverPrompt'

-- 제목 표시줄에 탭을 두는 모양
config.window_decorations = 'INTEGRATED_BUTTONS|RESIZE'
config.use_fancy_tab_bar = true
config.hide_tab_bar_if_only_one_tab = false
config.window_frame = {
  active_titlebar_bg = '#181825',
  inactive_titlebar_bg = '#11111B',
}
config.colors = {
  tab_bar = {
    active_tab = { bg_color = '#1E1E2E', fg_color = '#CDD6F4' },
    inactive_tab = { bg_color = '#181825', fg_color = '#A6ADC8' },
    new_tab = { bg_color = '#181825', fg_color = '#A6ADC8' },
  },
}

-- Ctrl+C: 선택이 있으면 복사, 없으면 셸에 전달
local copy_or_interrupt = wezterm.action_callback(function(window, pane)
  if window:get_selection_text_for_pane(pane) ~= '' then
    window:perform_action(act.CopyTo 'Clipboard', pane)
    window:perform_action(act.ClearSelection, pane)
  else
    window:perform_action(act.SendKey { key = 'c', mods = 'CTRL' }, pane)
  end
end)

-- Alt+Shift+D: 넓으면 좌우, 높으면 상하로 같은 셸을 나눕니다.
local split_auto = wezterm.action_callback(function(window, pane)
  local size = pane:get_dimensions()
  local split = size.pixel_width > size.pixel_height and act.SplitHorizontal or act.SplitVertical
  window:perform_action(split { domain = 'CurrentPaneDomain' }, pane)
end)

-- Ctrl+S는 tmux prefix이므로 터미널에서 가로채지 않습니다.
config.keys = {
  { key = 'c', mods = 'CTRL', action = copy_or_interrupt },
  { key = 'v', mods = 'CTRL', action = act.PasteFrom 'Clipboard' },
  { key = 'f', mods = 'CTRL|SHIFT', action = act.Search { CaseInSensitiveString = '' } },
  { key = 'd', mods = 'ALT|SHIFT', action = split_auto },
  { key = '+', mods = 'ALT|SHIFT', action = act.SplitHorizontal { domain = 'CurrentPaneDomain' } },
  { key = '_', mods = 'ALT|SHIFT', action = act.SplitVertical { domain = 'CurrentPaneDomain' } },
  { key = 'w', mods = 'CTRL|SHIFT', action = act.CloseCurrentPane { confirm = false } },
  { key = 'p', mods = 'CTRL|SHIFT', action = act.ActivateCommandPalette },
  { key = 'Space', mods = 'CTRL|SHIFT', action = act.ShowLauncher },
}

-- 창 이동(Alt+방향키)과 크기 조절(Alt+Shift+방향키)
for _, direction in ipairs { 'Left', 'Down', 'Up', 'Right' } do
  table.insert(config.keys, { key = direction .. 'Arrow', mods = 'ALT', action = act.ActivatePaneDirection(direction) })
  table.insert(config.keys, { key = direction .. 'Arrow', mods = 'ALT|SHIFT', action = act.AdjustPaneSize { direction, 3 } })
end

-- Ctrl+Shift+숫자: 해당 셸의 새 탭, Ctrl+Alt+숫자: 해당 탭으로 이동
for index, shell in ipairs(shells) do
  table.insert(config.keys, { key = 'phys:' .. index, mods = 'CTRL|SHIFT', action = act.SpawnCommandInNewTab(shell) })
end
for index = 1, 9 do
  table.insert(config.keys, { key = tostring(index), mods = 'CTRL|ALT', action = act.ActivateTab(index - 1) })
end

-- 오른쪽 클릭: 선택이 있으면 복사, 없으면 붙여넣기
config.mouse_bindings = {
  {
    event = { Down = { streak = 1, button = 'Right' } },
    mods = 'NONE',
    action = wezterm.action_callback(function(window, pane)
      if window:get_selection_text_for_pane(pane) ~= '' then
        window:perform_action(act.CopyTo 'Clipboard', pane)
        window:perform_action(act.ClearSelection, pane)
      else
        window:perform_action(act.PasteFrom 'Clipboard', pane)
      end
    end),
  },
}

return config
