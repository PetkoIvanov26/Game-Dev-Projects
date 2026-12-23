package ui

import "core:mem"
import rl "vendor:raylib"

create :: proc(theme: Theme = {}, allocator: mem.Allocator = context.allocator) -> Context {
	appearance := theme
	if appearance == (Theme{}) { appearance = dark_theme() }
	return Context{
		theme = appearance, scale = 1, allocator = allocator,
		_widgets = make([dynamic]Widget, 0, 64, allocator),
		_free = make([dynamic]int, allocator),
		_order = make([dynamic]Handle, 0, 64, allocator),
		_focusable = make([dynamic]Handle, 0, 64, allocator),
		_events = make([dynamic]Pending_Event, 0, 16, allocator),
	}
}

destroy :: proc(gui: ^Context) {
	assert(!gui._updating, "Destroy the UI after update returns, not inside a callback")
	for &w in gui._widgets { if w._alive { _free_widget_data(&w, gui.allocator) } }
	delete(gui._widgets); delete(gui._free); delete(gui._order); delete(gui._focusable)
	delete(gui._events)
	gui^ = {}
}

get :: proc(gui: ^Context, handle: Handle) -> ^Widget {
	if handle.id <= 0 || handle.id > len(gui._widgets) { return nil }
	w := &gui._widgets[handle.id - 1]
	if !w._alive || w._handle != handle { return nil }
	return w
}

valid :: proc(gui: ^Context, handle: Handle) -> bool { return get(gui, handle) != nil }

@(private)
_new_text :: proc(value: string, allocator: mem.Allocator) -> Text_Buffer {
	b := Text_Buffer{data = make([dynamic]u8, 0, len(value) + 1, allocator)}
	append(&b.data, ..transmute([]u8)value)
	append(&b.data, 0)
	return b
}

@(private)
_string :: proc(b: Text_Buffer) -> string {
	if len(b.data) == 0 { return "" }
	return string(b.data[:len(b.data)-1])
}

@(private)
_cstring :: proc(b: Text_Buffer) -> cstring {
	if len(b.data) == 0 { return "" }
	return cstring(raw_data(b.data))
}

@(private)
_free_widget_data :: proc(w: ^Widget, allocator: mem.Allocator) {
	delete(w._text.data); delete(w._placeholder.data)
	for choice in w._choices { delete(choice.data) }
	delete(w._choices)
}

@(private)
_add :: proc(gui: ^Context, kind: Kind, parent: Handle, caption: string, options: Options) -> Handle {
	if options.modal && kind != .Panel { return {} }
	opts := options
	if opts.width == (Size{}) { opts.width = fill() }
	if opts.height == (Size{}) {
		switch kind {
		case .Panel: opts.height = fill()
		case .Label: opts.height = px(26)
		case .Progress: opts.height = px(24)
		case .Button, .Checkbox, .Slider, .Selector, .Text_Input, .Image, .Spacer: opts.height = px(42)
		}
	}
	if parent != (Handle{}) {
		p := get(gui, parent)
		if p == nil || p.kind != .Panel || options.modal { return {} }
	}
	index: int
	if len(gui._free) > 0 {
		index = pop(&gui._free)
	} else {
		index = len(gui._widgets)
		append(&gui._widgets, Widget{})
	}
	gui._generation += 1
	h := Handle{index + 1, gui._generation}
	gui._widgets[index] = Widget{
		kind = kind, options = opts, visible = true, enabled = true,
		_handle = h, _parent = parent, _alive = true,
		_text = _new_text(caption, gui.allocator),
	}
	_attach(gui, h, parent)
	return h
}

@(private)
_attach :: proc(gui: ^Context, handle, parent: Handle) {
	w := get(gui, handle)
	w._parent = parent
	last := gui._last
	if p := get(gui, parent); p != nil { last = p._last }
	w._previous = last
	w._next = {}
	if previous := get(gui, last); previous != nil { previous._next = handle }
	if p := get(gui, parent); p != nil {
		if p._first == (Handle{}) { p._first = handle }
		p._last = handle
	} else {
		if gui._first == (Handle{}) { gui._first = handle }
		gui._last = handle
	}
}

@(private)
_detach :: proc(gui: ^Context, handle: Handle) {
	w := get(gui, handle)
	if before := get(gui, w._previous); before != nil { before._next = w._next }
	if after := get(gui, w._next); after != nil { after._previous = w._previous }
	if p := get(gui, w._parent); p != nil {
		if p._first == handle { p._first = w._next }
		if p._last == handle { p._last = w._previous }
	} else {
		if gui._first == handle { gui._first = w._next }
		if gui._last == handle { gui._last = w._previous }
	}
	w._next = {}; w._previous = {}
}

remove :: proc(gui: ^Context, handle: Handle) {
	w := get(gui, handle)
	if w == nil { return }
	for w._first != (Handle{}) { remove(gui, w._first) }
	_detach(gui, handle)
	_free_widget_data(w, gui.allocator)
	w._alive = false
	append(&gui._free, handle.id - 1)
	if gui.active == handle { gui.active = {} }
	if gui.focused == handle { gui.focused = {} }
	if gui.hovered == handle { gui.hovered = {} }
}

bring_to_front :: proc(gui: ^Context, handle: Handle) {
	w := get(gui, handle)
	if w == nil { return }
	parent := w._parent
	_detach(gui, handle)
	_attach(gui, handle, parent)
}

panel :: proc(gui: ^Context, parent: Handle = {}, options: Options = {width = {weight = 1}, height = {weight = 1}}) -> Handle {
	return _add(gui, .Panel, parent, "", options)
}

label :: proc(gui: ^Context, parent: Handle, caption: string, options: Options = {height = {pixels = 26}}) -> Handle {
	return _add(gui, .Label, parent, caption, options)
}

button :: proc(gui: ^Context, parent: Handle, caption: string, options: Options = {}, on_click: Event_Proc = nil, user_data: rawptr = nil) -> Handle {
	h := _add(gui, .Button, parent, caption, options)
	if w := get(gui, h); w != nil {
		if on_click != nil { w.options.on_click = on_click }
		if user_data != nil { w.options.user_data = user_data }
	}
	return h
}

checkbox :: proc(gui: ^Context, parent: Handle, caption: string, checked: bool = false, options: Options = {}, bind: ^bool = nil, on_change: Event_Proc = nil, user_data: rawptr = nil) -> Handle {
	h := _add(gui, .Checkbox, parent, caption, options)
	if w := get(gui, h); w != nil {
		w.checked = checked; w._bind_bool = bind
		if bind != nil { w.checked = bind^ }
		if on_change != nil { w.options.on_change = on_change }
		if user_data != nil { w.options.user_data = user_data }
	}
	return h
}

slider :: proc(gui: ^Context, parent: Handle, value: f32 = 0.5, minimum: f32 = 0, maximum: f32 = 1, step: f32 = 0, options: Options = {}, bind: ^f32 = nil, on_change: Event_Proc = nil, user_data: rawptr = nil) -> Handle {
	h := _add(gui, .Slider, parent, "", options)
	if w := get(gui, h); w != nil {
		w.minimum = min(minimum, maximum); w.maximum = max(minimum, maximum)
		w.step = max(0, step)
		w.value = _snap_value(w, value)
		w._bind_f32 = bind
		if bind != nil { w.value = _snap_value(w, bind^); bind^ = w.value }
		if on_change != nil { w.options.on_change = on_change }
		if user_data != nil { w.options.user_data = user_data }
	}
	return h
}

selector :: proc(gui: ^Context, parent: Handle, choices: []string, selected: int = 0, options: Options = {}, bind: ^int = nil, on_change: Event_Proc = nil, user_data: rawptr = nil) -> Handle {
	h := _add(gui, .Selector, parent, "", options)
	if w := get(gui, h); w != nil {
		w._choices = make([dynamic]Text_Buffer, 0, len(choices), gui.allocator)
		for choice in choices { append(&w._choices, _new_text(choice, gui.allocator)) }
		w.selected = clamp(selected, 0, max(0, len(choices)-1))
		w._bind_int = bind
		if bind != nil { w.selected = clamp(bind^, 0, max(0, len(choices)-1)); bind^ = w.selected }
		if on_change != nil { w.options.on_change = on_change }
		if user_data != nil { w.options.user_data = user_data }
	}
	return h
}

text_input :: proc(gui: ^Context, parent: Handle, initial: string = "", placeholder: string = "", max_length: int = 128, options: Options = {}, on_change: Event_Proc = nil, on_submit: Event_Proc = nil, user_data: rawptr = nil) -> Handle {
	h := _add(gui, .Text_Input, parent, "", options)
	if w := get(gui, h); w != nil {
		w.max_length = max(0, max_length)
		w._placeholder = _new_text(placeholder, gui.allocator)
		set_text(gui, h, initial)
		if on_change != nil { w.options.on_change = on_change }
		if on_submit != nil { w.options.on_submit = on_submit }
		if user_data != nil { w.options.user_data = user_data }
	}
	return h
}

progress :: proc(gui: ^Context, parent: Handle, value: f32 = 0, caption: string = "", options: Options = {height = {pixels = 24}}, bind: ^f32 = nil) -> Handle {
	h := _add(gui, .Progress, parent, caption, options)
	if w := get(gui, h); w != nil {
		w.value = clamp(value, 0, 1); w.maximum = 1; w._bind_f32 = bind
		if bind != nil { w.value = clamp(bind^, 0, 1); bind^ = w.value }
	}
	return h
}

image :: proc(gui: ^Context, parent: Handle, texture: rl.Texture2D, fit: Image_Fit = .Contain, options: Options = {}) -> Handle {
	h := _add(gui, .Image, parent, "", options)
	if w := get(gui, h); w != nil { w.texture = texture; w.image_fit = fit }
	return h
}

spacer :: proc(gui: ^Context, parent: Handle, height: Size = {weight = 1}) -> Handle {
	return _add(gui, .Spacer, parent, "", Options{height = height})
}

set_visible :: proc(gui: ^Context, handle: Handle, visible: bool) {
	if w := get(gui, handle); w != nil {
		w.visible = visible
		if !visible { _clear_interaction_in(gui, handle) }
	}
}

set_enabled :: proc(gui: ^Context, handle: Handle, enabled: bool) {
	if w := get(gui, handle); w != nil {
		w.enabled = enabled
		if !enabled { _clear_interaction_in(gui, handle) }
	}
}

is_visible :: proc(gui: ^Context, handle: Handle) -> bool {
	for h := handle; h != (Handle{}); {
		w := get(gui, h)
		if w == nil || !w.visible { return false }
		h = w._parent
	}
	return valid(gui, handle)
}

set_text :: proc(gui: ^Context, handle: Handle, value: string) {
	w := get(gui, handle)
	if w == nil { return }
	n := len(value)
	if w.kind == .Text_Input {
		n = min(n, w.max_length)
		// Never truncate in the middle of a UTF-8 codepoint.
		for n < len(value) && n > 0 && value[n] & 0xc0 == 0x80 { n -= 1 }
	}
	// Copy before freeing: value may be a slice of this widget's current text.
	fresh := _new_text(value[:n], gui.allocator)
	delete(w._text.data)
	w._text = fresh
	w._cursor = n
	w._text_scroll = 0
}

text :: proc(gui: ^Context, handle: Handle) -> string {
	if w := get(gui, handle); w != nil { return _string(w._text) }
	return ""
}

set_value :: proc(gui: ^Context, handle: Handle, value: f32) {
	if w := get(gui, handle); w != nil {
		w.value = _snap_value(w, value)
		if w._bind_f32 != nil { w._bind_f32^ = w.value }
	}
}

value :: proc(gui: ^Context, handle: Handle) -> f32 {
	if w := get(gui, handle); w != nil { return w.value }
	return 0
}

set_checked :: proc(gui: ^Context, handle: Handle, checked: bool) {
	if w := get(gui, handle); w != nil {
		w.checked = checked
		if w._bind_bool != nil { w._bind_bool^ = checked }
	}
}

is_checked :: proc(gui: ^Context, handle: Handle) -> bool {
	if w := get(gui, handle); w != nil { return w.checked }
	return false
}

selected :: proc(gui: ^Context, handle: Handle) -> int {
	if w := get(gui, handle); w != nil { return w.selected }
	return 0
}

set_selected :: proc(gui: ^Context, handle: Handle, index: int) {
	if w := get(gui, handle); w != nil {
		w.selected = clamp(index, 0, max(0, len(w._choices)-1))
		if w._bind_int != nil { w._bind_int^ = w.selected }
	}
}

result :: proc(gui: ^Context, handle: Handle) -> Result {
	if w := get(gui, handle); w != nil { return w._result }
	return {}
}

clicked :: proc(gui: ^Context, handle: Handle) -> bool { return result(gui, handle).clicked }
changed :: proc(gui: ^Context, handle: Handle) -> bool { return result(gui, handle).changed }

@(private)
_is_in :: proc(gui: ^Context, child, ancestor: Handle) -> bool {
	for h := child; h != (Handle{}); {
		if h == ancestor { return true }
		w := get(gui, h)
		if w == nil { return false }
		h = w._parent
	}
	return false
}

@(private)
_clear_interaction_in :: proc(gui: ^Context, ancestor: Handle) {
	if _is_in(gui, gui.active, ancestor) { gui.active = {} }
	if _is_in(gui, gui.focused, ancestor) { gui.focused = {} }
	if _is_in(gui, gui.hovered, ancestor) { gui.hovered = {} }
}
