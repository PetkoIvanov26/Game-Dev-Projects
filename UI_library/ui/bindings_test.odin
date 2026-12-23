#+test
package ui

import "core:testing"

@(private)
Binding_Test_State :: struct {
	calls: int,
	volume, observed: f32,
	parent, replacement: Handle,
}

@(private)
_record_binding_event :: proc(gui: ^Context, handle: Handle, user_data: rawptr) {
	s := (^Binding_Test_State)(user_data)
	s.calls += 1
	s.observed = s.volume
}

@(private)
_grow_and_remove_binding_widget :: proc(gui: ^Context, handle: Handle, user_data: rawptr) {
	s := (^Binding_Test_State)(user_data)
	s.calls += 1
	for _ in 0..<160 { button(gui, s.parent, "Grow storage") }
	remove(gui, handle)
	s.replacement = button(gui, s.parent, "Replacement", on_click = _record_binding_event, user_data = s)
}

@(private)
_hide_from_binding_callback :: proc(gui: ^Context, handle: Handle, user_data: rawptr) {
	s := (^Binding_Test_State)(user_data)
	s.calls += 1
	set_visible(gui, s.parent, false)
}

@(test)
bindings_read_initial_and_external_game_values_without_events :: proc(t: ^testing.T) {
	g := create(); defer destroy(&g)
	p := _test_panel(&g)
	music := true
	volume: f32 = 0.7
	index := 1
	choices := [?]string{"Easy", "Hard"}
	c := checkbox(&g, p, "Music", bind = &music)
	s := slider(&g, p, bind = &volume)
	i := selector(&g, p, choices[:], bind = &index)
	h := progress(&g, p, bind = &volume)
	testing.expect(t, is_checked(&g, c))
	_near(t, value(&g, s), 0.7)
	testing.expect_value(t, selected(&g, i), 1)
	music = false; volume = 0.2; index = 0
	set_visible(&g, p, false)
	_test_tick(&g)
	testing.expect(t, !is_checked(&g, c) && !changed(&g, c) && !changed(&g, s))
	_near(t, value(&g, s), 0.2)
	_near(t, value(&g, h), 0.2)
	testing.expect_value(t, selected(&g, i), 0)
}

@(test)
bindings_write_input_and_setters_back_to_game :: proc(t: ^testing.T) {
	g := create(); defer destroy(&g)
	p := _test_panel(&g)
	music := false
	volume: f32 = 0.2
	index := 0
	choices := [?]string{"Easy", "Hard"}
	c := checkbox(&g, p, "Music", bind = &music)
	s := slider(&g, p, step = 0.1, bind = &volume)
	i := selector(&g, p, choices[:], bind = &index)
	_test_click(&g, {10, 10})
	testing.expect(t, music)
	focus(&g, s); _test_tick(&g, {right = true})
	_near(t, volume, 0.3)
	focus(&g, i); _test_tick(&g, {right = true})
	testing.expect_value(t, index, 1)
	set_value(&g, s, 9); set_checked(&g, c, false); set_selected(&g, i, 9)
	_near(t, volume, 1)
	testing.expect(t, !music)
	testing.expect_value(t, index, 1)
}

@(test)
shared_bindings_do_not_overwrite_input_with_unchanged_controls :: proc(t: ^testing.T) {
	g := create(); defer destroy(&g)
	p := _test_panel(&g)
	music := false
	checkbox(&g, p, "First", bind = &music)
	second := checkbox(&g, p, "Second", bind = &music)
	_test_click(&g, {10, 10})
	testing.expect(t, music && is_checked(&g, second))
}

@(test)
callbacks_observe_committed_bindings_and_external_changes_are_silent :: proc(t: ^testing.T) {
	g := create(); defer destroy(&g)
	p := _test_panel(&g)
	s := Binding_Test_State{volume = 0.2}
	h := slider(&g, p, step = 0.1, bind = &s.volume, on_change = _record_binding_event, user_data = &s)
	focus(&g, h); _test_tick(&g, {right = true})
	testing.expect_value(t, s.calls, 1)
	_near(t, s.observed, 0.3)
	set_value(&g, h, 0.8)
	_test_tick(&g)
	testing.expect_value(t, s.calls, 1)
	s.volume = 0.4
	_test_tick(&g)
	_near(t, value(&g, h), 0.4)
	testing.expect_value(t, s.calls, 1)
}

@(test)
button_callbacks_support_mouse_keyboard_and_no_duplicate_activation :: proc(t: ^testing.T) {
	g := create(); defer destroy(&g)
	p := _test_panel(&g)
	s: Binding_Test_State
	h := button(&g, p, "Play", on_click = _record_binding_event, user_data = &s)
	_test_click(&g, {10, 10})
	testing.expect_value(t, s.calls, 1)
	focus(&g, h); _test_tick(&g, {accept = true})
	testing.expect_value(t, s.calls, 2)
	_test_tick(&g, {mouse = {10, 10}, pressed = true, down = true})
	_test_tick(&g, {mouse = {10, 10}, released = true, accept = true})
	testing.expect_value(t, s.calls, 3)
	_test_tick(&g)
	testing.expect_value(t, s.calls, 3)
}

@(test)
callbacks_can_grow_remove_and_reuse_widgets_safely :: proc(t: ^testing.T) {
	g := create(); defer destroy(&g)
	p := _test_panel(&g)
	s := Binding_Test_State{parent = p}
	old := checkbox(&g, p, "Remove me", options = {
		on_change = _grow_and_remove_binding_widget, on_click = _record_binding_event, user_data = &s,
	})
	_test_click(&g, {10, 10})
	testing.expect_value(t, s.calls, 1)
	testing.expect(t, !valid(&g, old) && valid(&g, s.replacement))
	testing.expect_value(t, old.id, s.replacement.id)
}

@(test)
hiding_in_callback_suppresses_later_callbacks_for_that_control :: proc(t: ^testing.T) {
	g := create(); defer destroy(&g)
	p := _test_panel(&g)
	s := Binding_Test_State{parent = p}
	checkbox(&g, p, "Hide", options = {
		on_change = _hide_from_binding_callback, on_click = _record_binding_event, user_data = &s,
	})
	_test_click(&g, {10, 10})
	testing.expect_value(t, s.calls, 1)
	testing.expect(t, !is_visible(&g, p))
}

@(test)
text_and_dialog_callbacks_cover_submission_and_early_cancel :: proc(t: ^testing.T) {
	g := create(); defer destroy(&g)
	p := _test_panel(&g)
	s: Binding_Test_State
	h := text_input(&g, p, on_change = _record_binding_event, on_submit = _record_binding_event, user_data = &s)
	focus(&g, h)
	_test_tick(&g, {text = {0 = 'A'}, text_count = 1, submit = true})
	testing.expect_value(t, s.calls, 2)
	testing.expect_value(t, text(&g, h), "A")
	m := panel(&g, options = {modal = true, on_close = _record_binding_event, user_data = &s})
	_test_tick(&g, {cancel = true})
	testing.expect_value(t, s.calls, 3)
	testing.expect(t, !is_visible(&g, m) && result(&g, m).closed)
	_test_tick(&g)
	testing.expect_value(t, s.calls, 3)
}
