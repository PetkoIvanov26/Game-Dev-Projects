package ui

import rl "vendor:raylib"

// Every color is application-owned; these are just usable starting points.
dark_theme :: proc(accent: rl.Color = {65, 211, 170, 255}) -> Theme {
	base := Style{
		background = {37, 46, 63, 255}, hovered = {49, 62, 82, 255}, pressed = {26, 34, 48, 255},
		foreground = {234, 241, 250, 255}, muted = {146, 160, 181, 255},
		border = {65, 80, 103, 255}, accent = accent,
		font_size = 20, border_width = 1, radius = 6, padding = 12, text_align = .Center,
	}
	t := Theme{
		panel = base, label = base, button = base, checkbox = base,
		slider = base, selector = base, text_input = base, progress = base, image = base,
		focus = accent, modal_overlay = {5, 10, 20, 180},
		font_spacing = 1, padding = 16, gap = 10, scroll_speed = 36,
	}
	t.panel.background = {23, 31, 45, 250}
	t.panel.padding = 16
	t.label.background = rl.BLANK
	t.label.border_width = 0
	t.label.text_align = .Start
	t.checkbox.text_align = .Start
	t.text_input.text_align = .Start
	t.text_input.background = {15, 23, 36, 255}
	t.progress.border_width = 0
	t.image.background = rl.BLANK
	t.image.foreground = rl.WHITE
	t.image.border_width = 0
	return t
}

light_theme :: proc(accent: rl.Color = {20, 128, 104, 255}) -> Theme {
	t := dark_theme(accent)
	styles := [?]^Style{&t.panel, &t.label, &t.button, &t.checkbox, &t.slider, &t.selector, &t.text_input, &t.progress, &t.image}
	for s in styles {
		s.background = {237, 241, 246, 255}
		s.hovered = {222, 231, 240, 255}
		s.pressed = {204, 217, 231, 255}
		s.foreground = {30, 43, 62, 255}
		s.muted = {94, 110, 131, 255}
		s.border = {185, 199, 215, 255}
	}
	t.panel.background = {250, 252, 255, 255}
	t.label.background = rl.BLANK
	t.image.background = rl.BLANK
	t.image.foreground = rl.WHITE
	t.text_input.background = rl.WHITE
	t.modal_overlay = {28, 41, 60, 130}
	return t
}

style_for :: proc(gui: ^Context, handle: Handle) -> Style {
	w := get(gui, handle)
	if w == nil { return {} }
	if w.custom_style { return w.style }
	switch w.kind {
	case .Panel: return gui.theme.panel
	case .Label, .Spacer: return gui.theme.label
	case .Button: return gui.theme.button
	case .Checkbox: return gui.theme.checkbox
	case .Slider: return gui.theme.slider
	case .Selector: return gui.theme.selector
	case .Text_Input: return gui.theme.text_input
	case .Progress: return gui.theme.progress
	case .Image: return gui.theme.image
	}
	return {}
}

set_style :: proc(gui: ^Context, handle: Handle, style: Style) {
	if w := get(gui, handle); w != nil { w.style = style; w.custom_style = true }
}

reset_style :: proc(gui: ^Context, handle: Handle) {
	if w := get(gui, handle); w != nil { w.custom_style = false }
}
