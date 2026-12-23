#+test
package ui

import "core:math"
import "core:testing"
import rl "vendor:raylib"

@(private)
_test_tick :: proc(gui: ^Context, input: Input = {}) {
	update_with_input(gui, input, {0, 0, 800, 600})
}

@(private)
_test_panel :: proc(gui: ^Context, width: f32 = 300, height: f32 = 200) -> Handle {
	return panel(gui, options = {width = px(width), height = px(height), padding = 0, gap = 0})
}

@(private)
_test_click :: proc(gui: ^Context, point: rl.Vector2) {
	_test_tick(gui, {mouse = point, pressed = true, down = true})
	_test_tick(gui, {mouse = point, released = true})
}

@(private)
_near :: proc(t: ^testing.T, actual, expected: f32) { testing.expect(t, math.abs(actual-expected) < 0.01) }

@(test)
handles_survive_growth_and_reject_reused_slots :: proc(t: ^testing.T) {
	g := create(); defer destroy(&g)
	p := _test_panel(&g)
	first := checkbox(&g, p, "Keep me", true)
	for _ in 0..<256 { button(&g, p, "More") }
	testing.expect(t, valid(&g, first) && is_checked(&g, first))
	remove(&g, first)
	replacement := button(&g, p, "Reused slot")
	testing.expect_value(t, first.id, replacement.id)
	testing.expect(t, !valid(&g, first) && valid(&g, replacement))
	set_text(&g, first, "Must not affect replacement")
	testing.expect_value(t, text(&g, replacement), "Reused slot")
}

@(test)
removing_subtrees_preserves_siblings :: proc(t: ^testing.T) {
	g := create(); defer destroy(&g)
	p := _test_panel(&g)
	nested := panel(&g, p)
	child := button(&g, nested, "Child")
	sibling := button(&g, p, "Sibling")
	remove(&g, nested)
	_test_tick(&g)
	testing.expect(t, !valid(&g, child) && !valid(&g, nested) && valid(&g, sibling))
	testing.expect_value(t, get(&g, p)._first, sibling)
	remove(&g, p)
	testing.expect(t, !valid(&g, sibling))
	_test_tick(&g)
	testing.expect_value(t, len(g._order), 0)
}

@(test)
strings_are_owned_and_self_assignment_is_safe :: proc(t: ^testing.T) {
	g := create(); defer destroy(&g)
	source := [?]u8{'P', 'l', 'a', 'y'}
	h := button(&g, {}, string(source[:]))
	source[0] = 'X'
	testing.expect_value(t, text(&g, h), "Play")
	set_text(&g, h, text(&g, h)[1:])
	testing.expect_value(t, text(&g, h), "lay")
}

@(test)
layout_respects_padding_gaps_weights_and_hidden_children :: proc(t: ^testing.T) {
	g := create(); defer destroy(&g)
	p := panel(&g, options = {width = px(320), height = px(100), layout = .Horizontal, padding = 10, gap = 10})
	a := button(&g, p, "A", {width = px(100), height = fill()})
	b := button(&g, p, "B", {width = fill(), height = fill()})
	c := button(&g, p, "C", {width = fill(2), height = fill()})
	_test_tick(&g)
	_near(t, get(&g, a).rect.x, 10)
	_near(t, get(&g, a).rect.height, 80)
	_near(t, get(&g, b).rect.width, 60)
	_near(t, get(&g, c).rect.width, 120)
	set_visible(&g, a, false)
	_test_tick(&g)
	_near(t, get(&g, b).rect.x, 10)
	_near(t, get(&g, b).rect.width, 290.0/3)
}

@(test)
press_release_capture_and_per_frame_results :: proc(t: ^testing.T) {
	g := create(); defer destroy(&g)
	p := _test_panel(&g)
	b := button(&g, p, "Click")
	_test_tick(&g, {mouse = {10, 10}, pressed = true, down = true})
	testing.expect(t, result(&g, b).active && !clicked(&g, b))
	_test_tick(&g, {mouse = {500, 500}, released = true})
	testing.expect(t, !clicked(&g, b) && g.active == (Handle{}))
	_test_tick(&g, {mouse = {500, 500}, pressed = true, down = true})
	_test_tick(&g, {mouse = {10, 10}, released = true})
	testing.expect(t, !clicked(&g, b))
	_test_click(&g, {10, 10})
	testing.expect(t, clicked(&g, b))
	_test_tick(&g)
	testing.expect(t, !clicked(&g, b))
}

@(test)
topmost_controls_own_mouse_and_can_be_reordered :: proc(t: ^testing.T) {
	g := create(); defer destroy(&g)
	p := panel(&g, options = {width = px(200), height = px(100), layout = .Overlay, padding = 0})
	a := button(&g, p, "Back")
	b := button(&g, p, "Front")
	_test_click(&g, {20, 20})
	testing.expect(t, clicked(&g, b) && !clicked(&g, a))
	bring_to_front(&g, a)
	_test_click(&g, {20, 20})
	testing.expect(t, clicked(&g, a) && !clicked(&g, b))
}

@(test)
hidden_or_disabled_ancestors_cancel_capture_and_focus :: proc(t: ^testing.T) {
	g := create(); defer destroy(&g)
	p := _test_panel(&g)
	b := button(&g, p, "Child")
	_test_tick(&g, {mouse = {10, 10}, pressed = true, down = true})
	set_enabled(&g, p, false)
	_test_tick(&g, {mouse = {10, 10}, released = true, accept = true})
	testing.expect(t, !clicked(&g, b) && g.active == (Handle{}) && g.focused == (Handle{}))
	set_enabled(&g, p, true)
	_test_tick(&g, {mouse = {10, 10}, pressed = true, down = true})
	set_visible(&g, p, false)
	_test_tick(&g, {mouse = {10, 10}, released = true})
	testing.expect(t, !clicked(&g, b) && !is_visible(&g, b))
}

@(test)
clipped_controls_do_not_receive_input_outside_parent :: proc(t: ^testing.T) {
	g := create(); defer destroy(&g)
	p := _test_panel(&g, 200, 30)
	b := button(&g, p, "Tall", {height = px(80)})
	_test_click(&g, {10, 50})
	testing.expect(t, !clicked(&g, b))
	_test_click(&g, {10, 10})
	testing.expect(t, clicked(&g, b))
}

@(test)
modal_blocks_background_and_restores_focus_on_cancel :: proc(t: ^testing.T) {
	g := create(); defer destroy(&g)
	// Created first: modal priority is independent of root creation order.
	m := panel(&g, options = {width = px(180), height = px(100), anchor = .Center, modal = true, padding = 0})
	mb := button(&g, m, "Modal")
	set_visible(&g, m, false)
	p := _test_panel(&g)
	b := button(&g, p, "Background")
	focus(&g, b)
	_test_tick(&g)
	set_visible(&g, m, true)
	_test_tick(&g)
	testing.expect_value(t, g.focused, mb)
	_test_click(&g, {10, 10})
	testing.expect(t, !clicked(&g, b) && g.wants_mouse)
	_test_tick(&g, {cancel = true, accept = true})
	testing.expect(t, result(&g, m).closed && !clicked(&g, b) && !clicked(&g, mb))
	_test_tick(&g)
	testing.expect_value(t, g.focused, b)
}

@(test)
stacked_modals_restore_the_underlying_dialog :: proc(t: ^testing.T) {
	g := create(); defer destroy(&g)
	m1 := panel(&g, options = {modal = true})
	b1 := button(&g, m1, "First")
	m2 := panel(&g, options = {modal = true})
	b2 := button(&g, m2, "Second")
	set_visible(&g, m2, false)
	_test_tick(&g)
	testing.expect_value(t, g.focused, b1)
	set_visible(&g, m2, true)
	_test_tick(&g)
	testing.expect_value(t, g.focused, b2)
	_test_tick(&g, {cancel = true})
	_test_tick(&g)
	testing.expect_value(t, g.focused, b1)
}

@(test)
sliders_clamp_snap_drag_and_handle_equal_ranges :: proc(t: ^testing.T) {
	g := create(); defer destroy(&g)
	p := _test_panel(&g, 200)
	s := slider(&g, p, 12, 10, 20, 2)
	_test_tick(&g, {mouse = {100, 10}, pressed = true, down = true})
	_near(t, value(&g, s), 16)
	_test_tick(&g, {mouse = {900, 10}, down = true})
	_near(t, value(&g, s), 20)
	_test_tick(&g, {mouse = {-100, 10}, released = true})
	_near(t, value(&g, s), 10)
	focus(&g, s)
	_test_tick(&g, {right = true})
	_near(t, value(&g, s), 12)
	equal := slider(&g, p, 8, 5, 5)
	set_value(&g, equal, 900)
	_near(t, value(&g, equal), 5)
}

@(test)
text_input_edits_utf8_by_codepoint_and_limits_bytes :: proc(t: ^testing.T) {
	g := create(); defer destroy(&g)
	p := _test_panel(&g)
	h := text_input(&g, p, "aж🙂", max_length = 8)
	focus(&g, h)
	_test_tick(&g, {left = true, backspace = true})
	testing.expect_value(t, text(&g, h), "a🙂")
	_test_tick(&g, {text = {0 = 'é'}, text_count = 1})
	testing.expect_value(t, text(&g, h), "aé🙂")
	_test_tick(&g, {text = {0 = 'ж'}, text_count = 1})
	testing.expect_value(t, text(&g, h), "aé🙂")
	_test_tick(&g, {delete = true, submit = true})
	testing.expect_value(t, text(&g, h), "aé")
	testing.expect(t, result(&g, h).submitted && changed(&g, h))
	set_text(&g, h, "1234567ж")
	testing.expect_value(t, text(&g, h), "1234567")
}

@(test)
selectors_wrap_and_empty_lists_are_safe :: proc(t: ^testing.T) {
	g := create(); defer destroy(&g)
	p := _test_panel(&g)
	choices := [?]string{"Easy", "Hard", "Impossible"}
	h := selector(&g, p, choices[:])
	focus(&g, h)
	_test_tick(&g, {left = true})
	testing.expect_value(t, selected(&g, h), 2)
	_test_tick(&g, {accept = true})
	testing.expect_value(t, selected(&g, h), 0)
	empty := selector(&g, p, nil)
	focus(&g, empty)
	_test_tick(&g, {accept = true, left = true})
	testing.expect_value(t, selected(&g, empty), 0)
	testing.expect(t, !changed(&g, empty))
}

@(test)
scrolling_clamps_and_hidden_items_free_space :: proc(t: ^testing.T) {
	g := create(); defer destroy(&g)
	p := panel(&g, options = {width = px(200), height = px(80), padding = 0, gap = 0, scroll = true})
	items: [5]Handle
	for &h in items { h = button(&g, p, "Item", {height = px(40)}) }
	_test_tick(&g, {mouse = {10, 10}, wheel = -100})
	_near(t, get(&g, p).scroll_y, 120)
	_near(t, get(&g, items[4]).rect.y, 40)
	for i in 1..<5 { set_visible(&g, items[i], false) }
	_test_tick(&g)
	_near(t, get(&g, p).scroll_y, 0)
	_near(t, get(&g, p).max_scroll, 0)
}

@(test)
keyboard_navigation_skips_hidden_disabled_and_reveals_offscreen :: proc(t: ^testing.T) {
	g := create(); defer destroy(&g)
	p := panel(&g, options = {width = px(200), height = px(80), padding = 0, gap = 0, scroll = true})
	a := button(&g, p, "First")
	hidden := button(&g, p, "Hidden")
	disabled := button(&g, p, "Disabled")
	z := button(&g, p, "Last")
	set_visible(&g, hidden, false); set_enabled(&g, disabled, false)
	_test_tick(&g, {next = true})
	testing.expect_value(t, g.focused, a)
	_test_tick(&g, {next = true})
	testing.expect_value(t, g.focused, z)
	testing.expect(t, get(&g, z).rect.y+get(&g, z).rect.height <= 80.01)
	_test_tick(&g, {next = true})
	testing.expect_value(t, g.focused, a)
	_test_tick(&g, {previous = true})
	testing.expect_value(t, g.focused, z)
}

@(test)
scaled_centered_layout_uses_screen_space_for_hit_testing :: proc(t: ^testing.T) {
	g := create(); defer destroy(&g)
	g.scale = 2
	p := panel(&g, options = {width = px(200), height = px(100), anchor = .Center, padding = 10, gap = 0})
	b := button(&g, p, "Scaled")
	_test_tick(&g)
	_near(t, get(&g, p).rect.x, 200)
	_near(t, get(&g, p).rect.y, 200)
	_near(t, get(&g, b).rect.x, 220)
	_near(t, get(&g, b).rect.height, 84)
	_test_click(&g, {230, 230})
	testing.expect(t, clicked(&g, b))
	update_with_input(&g, {}, {0, 0, 160, 120})
	testing.expect(t, get(&g, p).rect.width <= 160 && get(&g, p).rect.height <= 120)
}

@(test)
passthrough_hud_does_not_capture_gameplay_mouse :: proc(t: ^testing.T) {
	g := create(); defer destroy(&g)
	p := panel(&g, options = {width = px(200), height = px(100), mouse_passthrough = true})
	label(&g, p, "Health")
	bar := progress(&g, p, 0.5)
	set_value(&g, bar, 5)
	_test_tick(&g, {mouse = {20, 20}})
	testing.expect(t, !g.wants_mouse && !g.wants_keyboard)
	_near(t, value(&g, bar), 1)
}

@(test)
invalid_parents_and_handles_are_safe :: proc(t: ^testing.T) {
	g := create(); defer destroy(&g)
	b := button(&g, {}, "Root")
	testing.expect_value(t, button(&g, b, "Invalid child"), Handle{})
	testing.expect_value(t, panel(&g, b), Handle{})
	remove(&g, Handle{id = 999})
	set_enabled(&g, {}, false)
	set_visible(&g, {}, false)
	testing.expect(t, !clicked(&g, {}) && text(&g, {}) == "")
}

@(test)
scrolling_bubbles_through_nested_panels_but_not_other_windows :: proc(t: ^testing.T) {
	g := create(); defer destroy(&g)
	p := panel(&g, options = {width = px(240), height = px(100), padding = 0, gap = 0, scroll = true})
	nested := panel(&g, p, {height = px(80), padding = 0, gap = 0, plain = true})
	button(&g, nested, "Nested")
	button(&g, p, "Below", {height = px(100)})
	_test_tick(&g, {mouse = {10, 10}, wheel = -1})
	testing.expect(t, get(&g, p).scroll_y > 0)
	get(&g, p).scroll_y = 0
	front := panel(&g, options = {width = px(240), height = px(100), padding = 0})
	button(&g, front, "Foreground")
	_test_tick(&g, {mouse = {10, 10}, wheel = -1})
	_near(t, get(&g, p).scroll_y, 0)
}

@(test)
nested_scroll_views_bubble_at_the_inner_limit :: proc(t: ^testing.T) {
	g := create(); defer destroy(&g)
	p := panel(&g, options = {width = px(240), height = px(100), padding = 0, gap = 0, scroll = true})
	inner := panel(&g, p, {height = px(80), padding = 0, gap = 0, scroll = true})
	button(&g, inner, "Long content", {height = px(240)})
	button(&g, p, "More outer content", {height = px(100)})
	_test_tick(&g, {mouse = {10, 10}, wheel = -100})
	_near(t, get(&g, inner).scroll_y, 160)
	_near(t, get(&g, p).scroll_y, 0)
	_test_tick(&g, {mouse = {10, 10}, wheel = -1})
	testing.expect(t, get(&g, p).scroll_y > 0)
}

@(test)
simultaneous_release_and_accept_toggle_once :: proc(t: ^testing.T) {
	g := create(); defer destroy(&g)
	p := _test_panel(&g)
	c := checkbox(&g, p, "Toggle")
	_test_tick(&g, {mouse = {10, 10}, pressed = true, down = true})
	_test_tick(&g, {mouse = {10, 10}, released = true, accept = true})
	testing.expect(t, is_checked(&g, c) && clicked(&g, c))
}

@(test)
mouse_focus_loss_cancels_capture_without_a_release :: proc(t: ^testing.T) {
	g := create(); defer destroy(&g)
	p := _test_panel(&g)
	b := button(&g, p, "Button")
	_test_tick(&g, {mouse = {10, 10}, pressed = true, down = true})
	_test_tick(&g, {mouse = {10, 10}})
	_test_tick(&g, {mouse = {10, 10}, released = true})
	testing.expect(t, !clicked(&g, b) && g.active == (Handle{}))
}

@(test)
theme_updates_preserve_explicit_widget_overrides :: proc(t: ^testing.T) {
	g := create(); defer destroy(&g)
	p := _test_panel(&g)
	a := button(&g, p, "Default")
	b := button(&g, p, "Custom")
	s := style_for(&g, b); s.font_size = 30
	set_style(&g, b, s)
	g.theme = light_theme()
	testing.expect_value(t, style_for(&g, a), g.theme.button)
	testing.expect_value(t, style_for(&g, b), s)
	reset_style(&g, b)
	testing.expect_value(t, style_for(&g, b), g.theme.button)
}

@(test)
removing_a_modal_restores_focus_without_overwriting_the_next_dialog :: proc(t: ^testing.T) {
	g := create(); defer destroy(&g)
	p := _test_panel(&g)
	base := button(&g, p, "Background")
	m1 := panel(&g, options = {modal = true})
	b1 := button(&g, m1, "First")
	m2 := panel(&g, options = {modal = true})
	button(&g, m2, "Second")
	set_visible(&g, m1, false); set_visible(&g, m2, false)
	focus(&g, base)
	_test_tick(&g)
	set_visible(&g, m1, true)
	_test_tick(&g)
	set_visible(&g, m2, true)
	_test_tick(&g)
	remove(&g, m2)
	_test_tick(&g)
	testing.expect_value(t, g.focused, b1)
	set_visible(&g, m1, false)
	_test_tick(&g)
	testing.expect_value(t, g.focused, base)
}
