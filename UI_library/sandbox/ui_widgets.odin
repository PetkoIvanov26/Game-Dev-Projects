package main

import rl "vendor:raylib"

Button_Data :: struct {
	label: cstring,
}

Checkbox_Data :: struct {
	label:   cstring,
	checked: bool,
}

Slider_Data :: struct {
	value: f32,
}

Panel_Data :: struct {}

Widget_Data :: union {
	Button_Data,
	Checkbox_Data,
	Slider_Data,
	Panel_Data,
}

Widget :: struct {
	id:             int,
	parent:         Widget_Handle,
	data:           Widget_Data,
	visible:        bool,
	frame_result:   Button_Result,
	desired_height: f32, // Layout input
	local_rect:     rl.Rectangle, // Calculated content-local rectangle
	screen_rect:    rl.Rectangle, // Calculated screen rectangle
	width_spec:     Width_Spec,
}

Widget_Handle :: struct {
	id: int,
}


update_widget :: proc(
	ui: ^UI_State,
	widget: ^Widget,
	rect: rl.Rectangle,
	clip_rect: rl.Rectangle,
) -> Button_Result {
	if !is_widget_visible(ui, Widget_Handle{id = widget.id}) {
		return Button_Result{}
	}
	result := Button_Result{}
	switch &data in widget.data {
	case Button_Data:
		result = button(ui, widget.id, rect, clip_rect)
	case Checkbox_Data:
		result = checkbox(ui, widget.id, rect, clip_rect, &data.checked)
	case Slider_Data:
		result = slider(ui, widget.id, rect, clip_rect, &data.value)
	case Panel_Data:
		result = Button_Result{}
	}

	widget.frame_result = result
	return result
}

create_widget :: proc(
	ui: ^UI_State,
	data: Widget_Data,
	parent: Widget_Handle,
	height: f32 = 40,
	width_spec: Width_Spec = Width_Spec{},
) -> Widget_Handle {
	id := ui.next_widget_id
	ui.next_widget_id += 1
	append(
		&ui.widgets,
		Widget {
			id = id,
			data = data,
			parent = parent,
			visible = true,
			desired_height = height,
			width_spec = width_spec,
		},
	)

	return Widget_Handle{id = id}
}

find_widget :: proc(ui: ^UI_State, handle: Widget_Handle) -> ^Widget {
	if handle.id == 0 {
		return nil
	}

	for i in 0 ..< len(ui.widgets) {
		if ui.widgets[i].id == handle.id {
			return &ui.widgets[i]
		}
	}

	return nil
}

count_children :: proc(ui: ^UI_State, parent: Widget_Handle) -> int {
	count := 0

	for i in 0 ..< len(ui.widgets) {
		if ui.widgets[i].parent.id == parent.id {
			count += 1
		}
	}

	return count
}

is_widget_visible :: proc(ui: ^UI_State, handle: Widget_Handle) -> bool {
	if handle.id == 0 {
		return false
	}

	current := handle

	for current.id != 0 {
		widget := find_widget(ui, current)

		if widget == nil || !widget.visible {
			return false
		}

		current = widget.parent
	}

	return true
}

set_widget_visible :: proc(ui: ^UI_State, handle: Widget_Handle, visible: bool) -> bool {
	widget := find_widget(ui, handle)

	if widget == nil {
		return false
	}

	widget.visible = visible
	return true
}

was_clicked :: proc(ui: ^UI_State, handle: Widget_Handle) -> bool {
	widget := find_widget(ui, handle)

	if widget == nil {
		return false
	}

	return widget.frame_result.clicked
}
