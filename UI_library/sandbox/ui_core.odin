
package main

import rl "vendor:raylib"

UI_Input :: struct {
	mouse:    rl.Vector2,
	pressed:  bool,
	released: bool,
	wheel:    f32,
}

UI_State :: struct {
	active_id:      int,
	input:          UI_Input,
	input_enabled:  bool,
	widgets:        [dynamic]Widget,
	next_widget_id: int,
}


Button_Result :: struct {
	clicked: bool,
	hovered: bool,
	active:  bool,
}

button :: proc(
	state: ^UI_State,
	id: int,
	rect: rl.Rectangle,
	clip_rect: rl.Rectangle,
) -> Button_Result {
	pressed := state.input.pressed
	released := state.input.released
	clicked := false
	hovered :=
		(state.input_enabled &&
			point_in_rect(state.input.mouse, rect) &&
			point_in_rect(state.input.mouse, clip_rect))

	if pressed && hovered && state.active_id == 0 {
		state.active_id = id
	}

	active := state.active_id == id

	if released && active {
		clicked = hovered
	}

	return {clicked, hovered, active && !released}
}

checkbox :: proc(
	ui: ^UI_State,
	id: int,
	rect: rl.Rectangle,
	clip_rect: rl.Rectangle,
	checked: ^bool,
) -> Button_Result {
	result := button(ui, id, rect, clip_rect)

	if result.clicked {
		checked^ = !checked^
	}

	return result
}

slider :: proc(
	ui: ^UI_State,
	id: int,
	rect: rl.Rectangle,
	clip_rect: rl.Rectangle,
	value: ^f32,
) -> Button_Result {
	result := button(ui, id, rect, clip_rect)

	track := slider_track(rect)

	if ui.input_enabled && ui.active_id == id {
		value^ = slider_fraction(ui.input.mouse.x, track.x, track.width)
	}

	return result
}

slider_fraction :: proc(mouse_x: f32, track_x: f32, track_width: f32) -> f32 {
	distance := mouse_x - track_x
	fraction := distance / track_width

	return clamp(fraction, 0, 1)
}

slider_track :: proc(rect: rl.Rectangle) -> rl.Rectangle {
	return rl.Rectangle {
		x = rect.x + 12,
		y = rect.y + rect.height / 2 - 2,
		width = rect.width - 24,
		height = 4,
	}
}

ui_end_frame :: proc(ui: ^UI_State) {
	if ui.input.released {
		ui.active_id = 0
	}
}

point_in_rect :: proc(point: rl.Vector2, rectangle: rl.Rectangle) -> bool {
	return(
		(point.x < rectangle.x + rectangle.width && point.x >= rectangle.x) &&
		(point.y < rectangle.y + rectangle.height && point.y >= rectangle.y) \
	)
}

ui_begin_frame :: proc(ui: ^UI_State, input: UI_Input) {
	ui.input = input

	for i in 0 ..< len(ui.widgets) {
		ui.widgets[i].frame_result = Button_Result{}
	}
}
