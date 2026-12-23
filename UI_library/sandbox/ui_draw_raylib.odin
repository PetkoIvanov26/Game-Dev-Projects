package main

import rl "vendor:raylib"
import "vendor:windows/GameInput"

UI_Theme :: struct {
	normal:  rl.Color,
	hovered: rl.Color,
	active:  rl.Color,
}

draw_button :: proc(rect: rl.Rectangle, result: Button_Result, label: cstring, theme: UI_Theme) {
	rl.DrawRectangleRec(rect, color_background(result, theme))
	font_size: i32 = 20
	text_width := f32(rl.MeasureText(label, font_size))

	text_x := rect.x + (rect.width - text_width) / 2
	text_y := rect.y + (rect.height - f32(font_size)) / 2

	rl.DrawText(label, i32(text_x), i32(text_y), font_size, rl.BLACK)
}

draw_checkbox :: proc(
	rect: rl.Rectangle,
	result: Button_Result,
	checked: bool,
	label: cstring,
	theme: UI_Theme,
) {
	rl.DrawRectangleRec(rect, color_background(result, theme))

	box := rl.Rectangle {
		x      = rect.x + 8,
		y      = rect.y + (rect.height - 20) / 2,
		width  = 20,
		height = 20,
	}

	rl.DrawRectangleRec(box, rl.WHITE)

	if checked {
		mark := rl.Rectangle {
			x      = box.x + 4,
			y      = box.y + 4,
			width  = box.width - 8,
			height = box.height - 8,
		}

		rl.DrawRectangleRec(mark, rl.BLACK)
	}

	rl.DrawText(
		label,
		i32(box.x + box.width + 8),
		i32(rect.y + (rect.height - 20) / 2),
		20,
		rl.BLACK,
	)
}

draw_slider :: proc(rect: rl.Rectangle, result: Button_Result, value: f32, theme: UI_Theme) {
	rl.DrawRectangleRec(rect, color_background(result, theme))

	track := slider_track(rect)
	rl.DrawRectangleRec(track, rl.DARKGRAY)

	knob_center_x := track.x + value * track.width

	knob := rl.Rectangle {
		x      = knob_center_x - 6,
		y      = rect.y + (rect.height - 20) / 2,
		width  = 12,
		height = 20,
	}
	rl.DrawRectangleRec(knob, rl.BLACK)
}

draw_widget :: proc(
	ui: ^UI_State,
	widget: ^Widget,
	rect: rl.Rectangle,
	result: Button_Result,
	theme: UI_Theme,
) {
	if !is_widget_visible(ui, Widget_Handle{id = widget.id}) {
		return
	}
	switch data in widget.data {
	case Button_Data:
		draw_button(rect, result, data.label, theme)
	case Checkbox_Data:
		draw_checkbox(rect, result, data.checked, data.label, theme)
	case Slider_Data:
		draw_slider(rect, result, data.value, theme)
	case Panel_Data:
	}
}

color_background :: proc(result: Button_Result, theme: UI_Theme) -> rl.Color {
	if result.active {
		return theme.active
	}

	if result.hovered {
		return theme.hovered
	}

	return theme.normal
}
