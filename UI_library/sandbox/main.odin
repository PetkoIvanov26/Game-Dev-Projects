package main

import rl "vendor:raylib"

main :: proc() {
	test_handle_lookup()

	rl.InitWindow(800, 600, "UI Sandbox")
	defer rl.CloseWindow()
	rl.SetTargetFPS(60)

	// Application-owned appearance.
	background_theme := UI_Theme {
		normal  = rl.LIGHTGRAY,
		hovered = rl.SKYBLUE,
		active  = rl.ORANGE,
	}

	modal_theme := UI_Theme {
		normal  = rl.BEIGE,
		hovered = rl.YELLOW,
		active  = rl.GOLD,
	}

	// Persistent UI storage.
	ui := UI_State {
		widgets        = make([dynamic]Widget),
		next_widget_id = 1,
	}
	defer delete(ui.widgets)

	// Root panel geometry and scrolling.
	panel := rl.Rectangle{100, 80, 280, 240}
	modal_panel := rl.Rectangle{180, 120, 360, 180}

	scroll_y: f32 = 0
	modal_scroll: f32 = 0

	// Build the interface once.
	no_parent := Widget_Handle{}

	background_handle := create_widget(&ui, Panel_Data{}, no_parent)

	modal_handle := create_widget(&ui, Panel_Data{}, no_parent)

	create_widget(
		&ui,
		Checkbox_Data{label = "Enable sound", checked = false},
		background_handle,
		width_spec = Width_Spec{pixels = 200, mode = .Fixed},
	)

	create_widget(
		&ui,
		Slider_Data{value = 0.5},
		background_handle,
		width_spec = Width_Spec{pixels = 100, mode = .Fill},
	)

	button_handle := create_widget(
		&ui,
		Button_Data{label = "Open dialog"},
		background_handle,
		60,
		Width_Spec{mode = .Fixed, pixels = 120},
	)

	confirm_handle := create_widget(
		&ui,
		Button_Data{label = "Confirm"},
		modal_handle,
		width_spec = Width_Spec{pixels = 100, mode = .Fill},
	)

	set_widget_visible(&ui, modal_handle, false)

	for !rl.WindowShouldClose() {
		// 1. Begin the frame and apply keyboard changes.
		input := UI_Input {
			mouse    = rl.GetMousePosition(),
			pressed  = rl.IsMouseButtonPressed(.LEFT),
			released = rl.IsMouseButtonReleased(.LEFT),
			wheel    = rl.GetMouseWheelMove(),
		}

		ui_begin_frame(&ui, input)

		if rl.IsKeyPressed(.SPACE) {
			panel.x += 40
		}

		if rl.IsKeyPressed(.RIGHT) {
			panel.width += 20
		}

		if rl.IsKeyPressed(.M) {
			was_open := is_widget_visible(&ui, modal_handle)
			set_widget_visible(&ui, modal_handle, !was_open)
			ui.active_id = 0
		}

		// Snapshot the modal state used for this input pass.
		modal_open_for_input := is_widget_visible(&ui, modal_handle)

		if modal_open_for_input {
			if point_in_rect(ui.input.mouse, modal_panel) {
				modal_scroll -= ui.input.wheel * 24
			}
		} else {
			if point_in_rect(ui.input.mouse, panel) {
				scroll_y -= ui.input.wheel * 24
			}
		}

		// 2. Calculate current geometry BEFORE interaction.
		layout_panel(
			&ui,
			background_handle,
			Vertical_Layout{panel, 20, 40, 20, .Center},
			&scroll_y,
		)

		layout_panel(
			&ui,
			modal_handle,
			Vertical_Layout{modal_panel, 20, 60, 20, .Left},
			&modal_scroll,
		)

		// 3. Process input: foreground first, background second.
		if modal_open_for_input {
			ui.input_enabled = true
			sandbox_update_children(&ui, modal_handle, modal_panel)
		}

		ui.input_enabled = !modal_open_for_input
		sandbox_update_children(&ui, background_handle, panel)

		// Application actions happen AFTER the input pass.
		if was_clicked(&ui, button_handle) {
			set_widget_visible(&ui, modal_handle, true)
			ui.active_id = 0
		}

		if was_clicked(&ui, confirm_handle) {
			set_widget_visible(&ui, modal_handle, false)
			ui.active_id = 0
		}

		// 4. Draw using current geometry and updated visibility.
		rl.BeginDrawing()
		rl.ClearBackground(rl.RAYWHITE)

		rl.DrawRectangleRec(panel, rl.LIGHTGRAY)

		rl.BeginScissorMode(i32(panel.x), i32(panel.y), i32(panel.width), i32(panel.height))

		sandbox_draw_children(&ui, background_handle, background_theme)

		rl.EndScissorMode()

		if is_widget_visible(&ui, modal_handle) {
			rl.DrawRectangleRec(modal_panel, rl.DARKGRAY)

			rl.BeginScissorMode(
				i32(modal_panel.x),
				i32(modal_panel.y),
				i32(modal_panel.width),
				i32(modal_panel.height),
			)

			rl.DrawText(
				"Modal menu",
				i32(modal_panel.x + 20),
				i32(modal_panel.y + 20),
				20,
				rl.WHITE,
			)

			sandbox_draw_children(&ui, modal_handle, modal_theme)

			rl.EndScissorMode()
		}

		ui_end_frame(&ui)
		rl.EndDrawing()
	}
}


// Temporary integration helper.
// Process immediate children in reverse drawing order.
sandbox_update_children :: proc(ui: ^UI_State, parent: Widget_Handle, clip_rect: rl.Rectangle) {
	for i := len(ui.widgets) - 1; i >= 0; i -= 1 {
		widget := &ui.widgets[i]

		if widget.parent.id != parent.id {
			continue
		}

		update_widget(ui, widget, widget.screen_rect, clip_rect)
	}
}


// Temporary integration helper.
// Draw immediate children in forward order.
sandbox_draw_children :: proc(ui: ^UI_State, parent: Widget_Handle, theme: UI_Theme) {
	for i in 0 ..< len(ui.widgets) {
		widget := &ui.widgets[i]

		if widget.parent.id != parent.id {
			continue
		}

		draw_widget(ui, widget, widget.screen_rect, widget.frame_result, theme)
	}
}
