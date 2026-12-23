package main

test_handle_lookup :: proc() {
	test_ui := UI_State {
		widgets        = make([dynamic]Widget),
		next_widget_id = 1,
	}
	defer delete(test_ui.widgets)

	checkbox_handle := create_widget(
		&test_ui,
		Checkbox_Data{label = "Sound", checked = true},
		Widget_Handle{},
	)

	create_widget(&test_ui, Slider_Data{value = 0.5}, Widget_Handle{})

	original_pointer := find_widget(&test_ui, checkbox_handle)
	assert(original_pointer != nil)

	temp := test_ui.widgets[0]
	test_ui.widgets[0] = test_ui.widgets[1]
	test_ui.widgets[1] = temp

	moved_ponter := find_widget(&test_ui, checkbox_handle)

	assert(moved_ponter != nil)
	assert(moved_ponter.id == checkbox_handle.id)
	assert(moved_ponter != original_pointer)
	assert(original_pointer.id != checkbox_handle.id)
}
