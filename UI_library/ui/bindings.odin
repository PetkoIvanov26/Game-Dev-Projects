package ui

@(private)
Pending_Event :: struct {
	handle: Handle,
	result: Result,
	options: Options,
}

@(private)
_pull_bindings :: proc(gui: ^Context) {
	for &w in gui._widgets {
		if !w._alive { continue }
		if w._bind_bool != nil { w.checked = w._bind_bool^ }
		if w._bind_f32 != nil {
			w.value = _snap_value(&w, w._bind_f32^)
			w._bind_f32^ = w.value
		}
		if w._bind_int != nil {
			w.selected = clamp(w._bind_int^, 0, max(0, len(w._choices)-1))
			w._bind_int^ = w.selected
		}
	}
}

@(private)
_finish_update :: proc(gui: ^Context) {
	// Commit all input edits before invoking any game callbacks. Unchanged widgets
	// must not overwrite edits when multiple controls share the same binding.
	clear(&gui._events)
	for &w in gui._widgets {
		if !w._alive { continue }
		r := w._result
		if r.changed {
			if w._bind_bool != nil { w._bind_bool^ = w.checked }
			if w._bind_f32 != nil { w._bind_f32^ = w.value }
			if w._bind_int != nil { w._bind_int^ = w.selected }
		}
		if r.clicked || r.changed || r.submitted || r.closed {
			append(&gui._events, Pending_Event{w._handle, r, w.options})
		}
	}
	_pull_bindings(gui)
	// This list is a snapshot: callbacks can safely grow widget storage or remove
	// widgets. Newly created widgets do not receive this frame's old input.
	for event in gui._events {
		r := event.result
		o := event.options
		if r.changed { _invoke(gui, event.handle, o.on_change, o.user_data) }
		if r.clicked { _invoke(gui, event.handle, o.on_click, o.user_data) }
		if r.submitted { _invoke(gui, event.handle, o.on_submit, o.user_data) }
		if r.closed { _invoke(gui, event.handle, o.on_close, o.user_data, closing = true) }
	}
}

@(private)
_invoke :: proc(gui: ^Context, handle: Handle, callback: Event_Proc, user_data: rawptr, closing: bool = false) {
	if callback == nil || !valid(gui, handle) { return }
	// Earlier callbacks may have hidden/disabled this control or opened a modal.
	if !closing && !_allowed(gui, handle) { return }
	callback(gui, handle, user_data)
	_pull_bindings(gui)
	_layout(gui)
}
