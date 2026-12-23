package ui

import "core:math"
import "core:unicode/utf8"
import rl "vendor:raylib"

// Poll once per frame. This consumes raylib's character queue, not its key queue.
// Feed update_with_input yourself if the game also needs to route text input.
read_input :: proc() -> Input {
	shift := rl.IsKeyDown(.LEFT_SHIFT) || rl.IsKeyDown(.RIGHT_SHIFT)
	tab := rl.IsKeyPressed(.TAB)
	input := Input{
		mouse = rl.GetMousePosition(), pressed = rl.IsMouseButtonPressed(.LEFT),
		released = rl.IsMouseButtonReleased(.LEFT), down = rl.IsMouseButtonDown(.LEFT),
		wheel = rl.GetMouseWheelMove(), dt = rl.GetFrameTime(),
		next = tab && !shift || _key(.DOWN), previous = tab && shift || _key(.UP),
		accept = rl.IsKeyPressed(.ENTER) || rl.IsKeyPressed(.KP_ENTER) || rl.IsKeyPressed(.SPACE),
		submit = rl.IsKeyPressed(.ENTER) || rl.IsKeyPressed(.KP_ENTER), cancel = rl.IsKeyPressed(.ESCAPE),
		left = _key(.LEFT), right = _key(.RIGHT), home = _key(.HOME), end = _key(.END),
		backspace = _key(.BACKSPACE), delete = _key(.DELETE),
	}
	for ch := rl.GetCharPressed(); ch != 0; ch = rl.GetCharPressed() {
		if input.text_count < len(input.text) { input.text[input.text_count] = ch; input.text_count += 1 }
	}
	if rl.IsGamepadAvailable(0) {
		input.next = input.next || rl.IsGamepadButtonPressed(0, .LEFT_FACE_DOWN)
		input.previous = input.previous || rl.IsGamepadButtonPressed(0, .LEFT_FACE_UP)
		input.left = input.left || rl.IsGamepadButtonPressed(0, .LEFT_FACE_LEFT)
		input.right = input.right || rl.IsGamepadButtonPressed(0, .LEFT_FACE_RIGHT)
		input.accept = input.accept || rl.IsGamepadButtonPressed(0, .RIGHT_FACE_DOWN)
		input.cancel = input.cancel || rl.IsGamepadButtonPressed(0, .RIGHT_FACE_RIGHT)
	}
	return input
}

@(private)
_key :: proc(key: rl.KeyboardKey) -> bool { return rl.IsKeyPressed(key) || rl.IsKeyPressedRepeat(key) }

update :: proc(gui: ^Context) {
	update_with_input(gui, read_input(), {0, 0, f32(rl.GetScreenWidth()), f32(rl.GetScreenHeight())})
}

@(private)
_interactive :: proc(kind: Kind) -> bool {
	return kind == .Button || kind == .Checkbox || kind == .Slider || kind == .Selector || kind == .Text_Input
}

@(private)
_allowed :: proc(gui: ^Context, handle: Handle) -> bool {
	w := get(gui, handle)
	return w != nil && w._effective_enabled && is_visible(gui, handle) && (gui._modal == (Handle{}) || _is_in(gui, handle, gui._modal))
}

@(private)
_in_focus_list :: proc(gui: ^Context, handle: Handle) -> bool {
	for h in gui._focusable { if h == handle { return true } }
	return false
}

focus :: proc(gui: ^Context, handle: Handle) {
	if handle == (Handle{}) { gui.focused = {}; return }
	if w := get(gui, handle); w != nil && _interactive(w.kind) && w.enabled && is_visible(gui, handle) {
		gui.focused = handle
	}
}

update_with_input :: proc(gui: ^Context, input: Input, viewport: rl.Rectangle) {
	assert(!gui._updating, "Do not call update recursively from a UI callback")
	gui._updating = true
	defer { _finish_update(gui); gui._updating = false }
	_pull_bindings(gui)
	gui._input = input
	gui._viewport = {viewport.x, viewport.y, max(0, viewport.width), max(0, viewport.height)}
	gui._time += max(0, input.dt)
	for &w in gui._widgets { w._result = {} }
	_layout(gui)
	clear(&gui._focusable)
	for handle in gui._order {
		w := get(gui, handle)
		if _interactive(w.kind) && w.rect.width > 0 && w.rect.height > 0 && _allowed(gui, handle) { append(&gui._focusable, handle) }
	}
	if gui._modal != gui._previous_modal {
		old := get(gui, gui._previous_modal)
		current := get(gui, gui._modal)
		if gui._previous_modal != (Handle{}) && (old == nil || !is_visible(gui, gui._previous_modal)) {
			gui.focused = gui._modal_restore
		} else if current != nil {
			current._saved_focus = gui.focused
			gui.focused = {}
		}
		gui.active = {}
		gui._previous_modal = gui._modal
		gui._modal_restore = {}
		if current != nil { gui._modal_restore = current._saved_focus }
		if !_in_focus_list(gui, gui.focused) && current != nil && len(gui._focusable) > 0 { gui.focused = gui._focusable[0] }
	}
	if !_in_focus_list(gui, gui.focused) { gui.focused = {} }
	if gui.active != (Handle{}) && (!_allowed(gui, gui.active) || !input.down && !input.pressed && !input.released) { gui.active = {} }
	gui.hovered = {}
	gui.wants_mouse = gui._modal != (Handle{}) || gui.active != (Handle{})
	gui.wants_keyboard = gui._modal != (Handle{}) || gui.focused != (Handle{})

	// Dismissing consumes this frame: the same input cannot activate the background.
	if modal := get(gui, gui._modal); modal != nil && input.cancel && !modal.options.keep_open_on_cancel {
		modal._result.closed = true
		set_visible(gui, gui._modal, false)
		return
	}

	// Wheel input goes to the deepest eligible scroll panel, bubbling at its limits.
	if input.wheel != 0 {
		target: Handle
		for i := len(gui._order)-1; i >= 0; i -= 1 {
			h := gui._order[i]; w := get(gui, h)
			if !_contains(w.clip, input.mouse) { continue }
			if gui._modal != (Handle{}) && !_is_in(gui, h, gui._modal) { continue }
			if _interactive(w.kind) || w.kind == .Panel && (!w.options.mouse_passthrough || w.options.scroll) {
				target = h
				break
			}
		}
		// Follow ancestry instead of searching unrelated panels behind the target.
		for target != (Handle{}) {
			w := get(gui, target)
			if _allowed(gui, target) && w.options.scroll && w.max_scroll > 0 {
				before := w.scroll_y
				w.scroll_y = clamp(w.scroll_y-input.wheel*gui.theme.scroll_speed, 0, w.max_scroll)
				if before != w.scroll_y { gui.wants_mouse = true; _layout(gui); break }
			}
			target = w._parent
		}
	}

	for i := len(gui._order)-1; i >= 0; i -= 1 {
		h := gui._order[i]; w := get(gui, h)
		if !_contains(w.clip, input.mouse) { continue }
		if gui._modal != (Handle{}) && !_is_in(gui, h, gui._modal) { continue }
		if _interactive(w.kind) {
			gui.wants_mouse = true
			if _allowed(gui, h) { gui.hovered = h; w._result.hovered = true }
			break
		}
		if w.kind == .Panel && !w.options.mouse_passthrough { gui.wants_mouse = true; break }
	}
	if input.pressed {
		gui.active = gui.hovered
		gui.focused = gui.hovered
		if w := get(gui, gui.focused); w != nil && w.kind == .Text_Input { w._cursor = len(w._text.data)-1 }
	}
	if input.next || input.previous {
		count := len(gui._focusable)
		if count > 0 {
			index := -1
			for h, i in gui._focusable { if h == gui.focused { index = i; break } }
			if input.previous {
				if index < 0 { index = 0 }
				index = (index-1+count)%count
			} else { index = (index+1)%count }
			gui.focused = gui._focusable[index]
			_reveal_focus(gui)
		}
	}
	if w := get(gui, gui.active); w != nil {
		w._result.active = !input.released
		if w.kind == .Slider { _drag_slider(gui, w, input.mouse.x) }
		if input.released {
			if gui.hovered == gui.active { _activate(gui, w) }
			gui.active = {}
		}
	}
	if w := get(gui, gui.focused); w != nil {
		w._result.focused = true
		if w.kind == .Text_Input { _edit_text(w, input) }
		else {
			if input.accept { _activate(gui, w) }
			if w.kind == .Slider && (input.left || input.right) {
				step := w.step
				if step <= 0 { step = (w.maximum-w.minimum)/20 }
				direction: f32 = 1
				if input.left { direction = -1 }
				_assign_value(w, w.value+step*direction)
			}
			if w.kind == .Selector && (input.left || input.right) {
				direction := 1
				if input.left { direction = -1 }
				_select_step(w, direction)
			}
		}
	}
	gui.wants_keyboard = gui._modal != (Handle{}) || gui.focused != (Handle{})
	gui.wants_mouse = gui.wants_mouse || gui.active != (Handle{})
}

@(private)
_activate :: proc(gui: ^Context, w: ^Widget) {
	// A mouse release and keyboard accept may arrive together.
	if w._result.clicked { return }
	w._result.clicked = true
	switch w.kind {
	case .Checkbox: w.checked = !w.checked; w._result.changed = true
	case .Selector:
		direction := 1
		if gui._input.released && gui._input.mouse.x < w.rect.x+w.rect.width/2 { direction = -1 }
		_select_step(w, direction)
	case .Panel, .Label, .Button, .Slider, .Text_Input, .Progress, .Image, .Spacer:
	}
}

@(private)
_select_step :: proc(w: ^Widget, direction: int) {
	if len(w._choices) <= 1 { return }
	w.selected = (w.selected+direction+len(w._choices))%len(w._choices)
	w._result.changed = true
}

@(private)
_snap_value :: proc(w: ^Widget, value: f32) -> f32 {
	v := clamp(value, w.minimum, w.maximum)
	if w.step > 0 { v = w.minimum+math.round((v-w.minimum)/w.step)*w.step }
	return clamp(v, w.minimum, w.maximum)
}

@(private)
_assign_value :: proc(w: ^Widget, value: f32) {
	v := _snap_value(w, value)
	if w.value != v { w.value = v; w._result.changed = true }
}

@(private)
_slider_track :: proc(gui: ^Context, w: ^Widget) -> rl.Rectangle {
	p := min(16*max(0.01, gui.scale), w.rect.width/2)
	return {w.rect.x+p, w.rect.y+w.rect.height/2, max(0, w.rect.width-2*p), 0}
}

@(private)
_drag_slider :: proc(gui: ^Context, w: ^Widget, mouse_x: f32) {
	track := _slider_track(gui, w)
	if track.width <= 0 { return }
	fraction := clamp((mouse_x-track.x)/track.width, 0, 1)
	_assign_value(w, w.minimum+fraction*(w.maximum-w.minimum))
}

@(private)
_previous_rune :: proc(data: []u8, cursor: int) -> int {
	i := max(0, cursor-1)
	for i > 0 && data[i] & 0xc0 == 0x80 { i -= 1 }
	return i
}

@(private)
_next_rune :: proc(data: []u8, cursor: int) -> int {
	i := min(len(data)-1, cursor+1)
	for i < len(data)-1 && data[i] & 0xc0 == 0x80 { i += 1 }
	return i
}

@(private)
_erase_text :: proc(w: ^Widget, first, last: int) {
	if first >= last { return }
	for i in last..<len(w._text.data) { w._text.data[i-(last-first)] = w._text.data[i] }
	resize(&w._text.data, len(w._text.data)-(last-first))
	w._cursor = first
	w._result.changed = true
}

@(private)
_edit_text :: proc(w: ^Widget, input: Input) {
	if input.left { w._cursor = _previous_rune(w._text.data[:], w._cursor) }
	if input.right { w._cursor = _next_rune(w._text.data[:], w._cursor) }
	if input.home { w._cursor = 0 }
	if input.end { w._cursor = len(w._text.data)-1 }
	if input.backspace && w._cursor > 0 { _erase_text(w, _previous_rune(w._text.data[:], w._cursor), w._cursor) }
	if input.delete && w._cursor < len(w._text.data)-1 { _erase_text(w, w._cursor, _next_rune(w._text.data[:], w._cursor)) }
	for i in 0..<clamp(input.text_count, 0, len(input.text)) {
		ch := input.text[i]
		if ch < 32 || ch == 127 || ch > utf8.MAX_RUNE || ch >= 0xd800 && ch <= 0xdfff { continue }
		bytes, count := utf8.encode_rune(ch)
		if len(w._text.data)-1+count > w.max_length { continue }
		old_length := len(w._text.data)
		resize(&w._text.data, old_length+count)
		for byte_index := old_length-1; byte_index >= w._cursor; byte_index -= 1 { w._text.data[byte_index+count] = w._text.data[byte_index] }
		copy(w._text.data[w._cursor:w._cursor+count], bytes[:count])
		w._cursor += count
		w._result.changed = true
	}
	if input.submit { w._result.submitted = true }
}
