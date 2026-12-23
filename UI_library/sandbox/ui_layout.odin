package main

import rl "vendor:raylib"

Vertical_Layout :: struct {
	panel:     rl.Rectangle,
	insert_x:  f32,
	next_y:    f32, // this will act as a vertical cursor
	gap:       f32,
	alignment: Horizontal_Align,
}

Width_Mode :: enum {
	Fill,
	Fixed,
}

Width_Spec :: struct {
	mode:   Width_Mode,
	pixels: f32,
}

Horizontal_Align :: enum {
	Left,
	Center,
	Right,
}

next_rec :: proc(layout: ^Vertical_Layout, height: f32, width_spec: Width_Spec) -> rl.Rectangle {
	panel := layout.panel
	child_width := apply_width_spec(width_spec, panel, layout)
	child_x := apply_alignment(layout, panel, child_width)
	rectangle := rl.Rectangle{child_x, layout.next_y, child_width, height}

	layout.next_y += height + layout.gap


	return rectangle
}

content_to_screen :: proc(rect: rl.Rectangle, panel: rl.Rectangle, scroll_y: f32) -> rl.Rectangle {
	return rl.Rectangle {
		x = panel.x + rect.x,
		y = panel.y + rect.y - scroll_y,
		width = rect.width,
		height = rect.height,
	}
}

layout_panel :: proc(
	ui: ^UI_State,
	parent: Widget_Handle,
	layout: Vertical_Layout,
	scroll_y: ^f32,
) -> f32 {
	cursor := layout
	indexes: [dynamic]int
	defer delete(indexes)

	for i in 0 ..< len(ui.widgets) {
		if ui.widgets[i].parent.id == parent.id {
			append(&indexes, i)
		}
	}

	for index in indexes {
		local_rect := next_rec(
			&cursor,
			ui.widgets[index].desired_height,
			ui.widgets[index].width_spec,
		)
		ui.widgets[index].local_rect = local_rect
	}

	content_height: f32 = 0
	if len(indexes) > 0 {
		content_height = cursor.next_y - cursor.gap
	}
	max_scroll := content_height - layout.panel.height
	if max_scroll < 0 {
		max_scroll = 0
	}
	scroll_y^ = clamp(scroll_y^, 0, max_scroll)

	for index in indexes {
		ui.widgets[index].screen_rect = content_to_screen(
			ui.widgets[index].local_rect,
			layout.panel,
			scroll_y^,
		)
	}

	return content_height
}

apply_width_spec :: proc(
	width_spec: Width_Spec,
	parent: rl.Rectangle,
	layout: ^Vertical_Layout,
) -> f32 {
	width: f32 = 0
	switch (width_spec.mode) {
	case .Fill:
		width = parent.width - (2 * layout.insert_x)
	case .Fixed:
		width = width_spec.pixels
	}

	return width
}

apply_alignment :: proc(layout: ^Vertical_Layout, parent: rl.Rectangle, child_width: f32) -> f32 {
	x: f32
	inner_width := parent.width - (2 * layout.insert_x)
	switch (layout.alignment) {
	case .Left:
		x = 0
	case .Center:
		x = (inner_width - child_width) / 2
	case .Right:
		x = inner_width - child_width
	}

	return layout.insert_x + x
}
