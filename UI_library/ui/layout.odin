package ui

import rl "vendor:raylib"

@(private)
_intersection :: proc(a, b: rl.Rectangle) -> rl.Rectangle {
	x := max(a.x, b.x); y := max(a.y, b.y)
	return {x, y, max(0, min(a.x+a.width, b.x+b.width)-x), max(0, min(a.y+a.height, b.y+b.height)-y)}
}

@(private)
_contains :: proc(rect: rl.Rectangle, point: rl.Vector2) -> bool {
	return rect.width > 0 && rect.height > 0 && point.x >= rect.x && point.x < rect.x+rect.width && point.y >= rect.y && point.y < rect.y+rect.height
}

@(private)
_inset :: proc(rect: rl.Rectangle, amount: f32) -> rl.Rectangle {
	a := max(0, amount)
	return {rect.x+a, rect.y+a, max(0, rect.width-2*a), max(0, rect.height-2*a)}
}

@(private)
_resolve_size :: proc(size: Size, available, scale: f32) -> f32 {
	if size.weight > 0 { return max(0, available) }
	return max(0, size.pixels*scale)
}

@(private)
_align_offset :: proc(align: Align, extra: f32) -> f32 {
	switch align {
	case .Start: return 0
	case .Center: return extra/2
	case .End: return extra
	}
	return 0
}

@(private)
_anchored :: proc(parent: rl.Rectangle, options: Options, scale: f32) -> rl.Rectangle {
	m := max(0, options.margin)*scale
	area := _inset(parent, m)
	w := min(area.width, _resolve_size(options.width, area.width, scale))
	h := min(area.height, _resolve_size(options.height, area.height, scale))
	x, y: f32
	switch options.anchor {
	case .Top_Left, .Center_Left, .Bottom_Left: x = area.x
	case .Top_Center, .Center, .Bottom_Center: x = area.x+(area.width-w)/2
	case .Top_Right, .Center_Right, .Bottom_Right: x = area.x+area.width-w
	}
	switch options.anchor {
	case .Top_Left, .Top_Center, .Top_Right: y = area.y
	case .Center_Left, .Center, .Center_Right: y = area.y+(area.height-h)/2
	case .Bottom_Left, .Bottom_Center, .Bottom_Right: y = area.y+area.height-h
	}
	return {x+options.offset.x*scale, y+options.offset.y*scale, w, h}
}

@(private)
_layout :: proc(gui: ^Context) {
	clear(&gui._order)
	gui._modal = {}
	scale := max(0.01, gui.scale)
	// Root modals are always painted after ordinary roots, independent of creation order.
	for modal_pass in 0..<2 {
		for root := gui._first; root != (Handle{}); {
			w := get(gui, root)
			if w.visible && int(w.options.modal) == modal_pass {
				if w.options.modal { gui._modal = root }
				_layout_node(gui, root, _anchored(gui._viewport, w.options, scale), gui._viewport, true)
			}
			root = w._next
		}
	}
}

@(private)
_layout_node :: proc(gui: ^Context, handle: Handle, rect, parent_clip: rl.Rectangle, parent_enabled: bool) {
	w := get(gui, handle)
	if !w.visible { return }
	scale := max(0.01, gui.scale)
	w.rect = rect
	w.clip = _intersection(rect, parent_clip)
	w._effective_enabled = parent_enabled && w.enabled
	append(&gui._order, handle)
	if w.kind != .Panel { return }
	padding := gui.theme.padding
	switch p in w.options.padding { case f32: padding = p }
	gap := gui.theme.gap
	switch g in w.options.gap { case f32: gap = g }
	gap = max(0, gap)*scale
	w.content_rect = _inset(rect, padding*scale)
	area := w.content_rect
	clip := _intersection(w.clip, area)
	if w.options.layout == .Overlay {
		w.scroll_y = 0; w.max_scroll = 0
		for child := w._first; child != (Handle{}); {
			c := get(gui, child)
			if c.visible { _layout_node(gui, child, _anchored(area, c.options, scale), clip, w._effective_enabled) }
			child = c._next
		}
		return
	}
	vertical := w.options.layout == .Vertical
	main_length := area.width
	if vertical { main_length = area.height }
	count := 0
	fixed, weights: f32
	for child := w._first; child != (Handle{}); {
		c := get(gui, child)
		if c.visible {
			count += 1
			size := c.options.width
			if vertical { size = c.options.height }
			fixed += max(0, c.options.margin)*2*scale
			if size.weight > 0 { weights += size.weight } else { fixed += max(0, size.pixels)*scale }
		}
		child = c._next
	}
	if count > 0 { fixed += f32(count-1)*gap }
	remaining := max(0, main_length-fixed)
	content_length := fixed
	if weights > 0 { content_length += remaining }
	w.max_scroll = 0
	if vertical && w.options.scroll { w.max_scroll = max(0, content_length-main_length)/scale }
	w.scroll_y = clamp(w.scroll_y, 0, w.max_scroll)
	if w.max_scroll > 0 {
		// Reserve a narrow gutter so content cannot paint over the scroll indicator.
		area.width = max(0, area.width-8*scale)
		w.content_rect = area
		clip = _intersection(w.clip, area)
	}
	cursor := _align_offset(w.options.content_align, max(0, main_length-content_length))
	if vertical { cursor -= w.scroll_y*scale }
	for child := w._first; child != (Handle{}); {
		c := get(gui, child)
		if c.visible {
			m := max(0, c.options.margin)*scale
			main_size := c.options.width; cross_size := c.options.height
			cross_length := area.height
			if vertical { main_size = c.options.height; cross_size = c.options.width; cross_length = area.width }
			length := max(0, main_size.pixels)*scale
			if main_size.weight > 0 { length = remaining*main_size.weight/weights }
			breadth := min(max(0, cross_length-2*m), _resolve_size(cross_size, cross_length-2*m, scale))
			cross := m+_align_offset(w.options.align, max(0, cross_length-2*m-breadth))
			child_rect := rl.Rectangle{area.x+cursor+m, area.y+cross, length, breadth}
			if vertical { child_rect = {area.x+cross, area.y+cursor+m, breadth, length} }
			child_rect.x += c.options.offset.x*scale; child_rect.y += c.options.offset.y*scale
			_layout_node(gui, child, child_rect, clip, w._effective_enabled)
			cursor += length+2*m+gap
		}
		child = c._next
	}
}

@(private)
_reveal_focus :: proc(gui: ^Context) {
	w := get(gui, gui.focused)
	if w == nil { return }
	parent := w._parent
	for parent != (Handle{}) {
		p := get(gui, parent)
		if p.options.scroll && p.max_scroll > 0 {
			area := _intersection(p.content_rect, p.clip)
			delta: f32
			if w.rect.y < area.y { delta = w.rect.y-area.y }
			else if w.rect.y+w.rect.height > area.y+area.height { delta = w.rect.y+w.rect.height-area.y-area.height }
			p.scroll_y = clamp(p.scroll_y+delta/max(0.01, gui.scale), 0, p.max_scroll)
			_layout(gui)
		}
		parent = p._parent
	}
}
