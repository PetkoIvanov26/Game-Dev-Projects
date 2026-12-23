package ui

import "core:math"
import rl "vendor:raylib"

// Call between BeginDrawing/EndDrawing, in screen space, after update.
// The UI owns scissor mode during this call. Fonts and textures are borrowed.
draw :: proc(gui: ^Context) {
	// Game actions may show/hide menus or change layout after the input pass.
	_layout(gui)
	font := gui.theme.font
	if font.texture.id == 0 { font = rl.GetFontDefault() }
	for handle in gui._order {
		w := get(gui, handle)
		if w.options.modal && w._parent == (Handle{}) {
			rl.EndScissorMode()
			rl.DrawRectangleRec(gui._viewport, gui.theme.modal_overlay)
		}
		if w.clip.width <= 0 || w.clip.height <= 0 { continue }
		_scissor(w.clip)
		s := style_for(gui, handle)
		if !w._effective_enabled { s = _dim_style(s) }
		if w.options.draw != nil {
			w.options.draw(gui, handle, w.rect, s, w.options.user_data)
			continue
		}
		focused := gui.focused == handle && _allowed(gui, handle)
		if w.kind != .Spacer && w.kind != .Image && !(w.kind == .Panel && w.options.plain) {
			_box(gui, w.rect, s, w._result, focused)
		}
		if w.kind == .Panel && w.max_scroll > 0 { _draw_scrollbar(gui, w, s) }
		switch w.kind {
		case .Panel, .Spacer:
		case .Label, .Button:
			_draw_text(gui, font, _cstring(w._text), _inset(w.rect, s.padding*gui.scale), s, s.foreground)
		case .Checkbox:
			side := min(22*gui.scale, max(0, w.rect.height-12*gui.scale))
			box := rl.Rectangle{w.rect.x+s.padding*gui.scale, w.rect.y+(w.rect.height-side)/2, side, side}
			_fill(box, s.radius*0.5*gui.scale, s.border)
			_fill(_inset(box, 2*gui.scale), max(0, s.radius*0.5-2)*gui.scale, s.background)
			if w.checked { _fill(_inset(box, 5*gui.scale), 2*gui.scale, s.accent) }
			text_rect := _inset(w.rect, s.padding*gui.scale)
			text_rect.x = box.x+box.width+10*gui.scale
			text_rect.width = max(0, w.rect.x+w.rect.width-s.padding*gui.scale-text_rect.x)
			_draw_text(gui, font, _cstring(w._text), text_rect, s, s.foreground)
		case .Slider:
			track := _slider_track(gui, w)
			track.y -= 3*gui.scale; track.height = 6*gui.scale
			_fill(track, 3*gui.scale, s.border)
			fraction: f32
			if w.maximum > w.minimum { fraction = clamp((w.value-w.minimum)/(w.maximum-w.minimum), 0, 1) }
			filled := track; filled.width *= fraction
			_fill(filled, 3*gui.scale, s.accent)
			rl.DrawCircleV({track.x+track.width*fraction, track.y+track.height/2}, 8*gui.scale, s.accent)
		case .Selector:
			text_rect := _inset(w.rect, 28*gui.scale)
			// Horizontal padding must not shrink the available text height.
			text_rect.y = w.rect.y; text_rect.height = w.rect.height
			if len(w._choices) > 0 {
				index := clamp(w.selected, 0, len(w._choices)-1)
				_draw_text(gui, font, _cstring(w._choices[index]), text_rect, s, s.foreground)
			}
			arrow := w.rect; arrow.width = 32*gui.scale
			_draw_text(gui, font, "<", arrow, s, s.muted)
			arrow.x = w.rect.x+w.rect.width-arrow.width
			_draw_text(gui, font, ">", arrow, s, s.muted)
		case .Text_Input:
			_draw_input(gui, w, font, s, focused)
		case .Progress:
			bar := _inset(w.rect, max(0, s.border_width)*gui.scale)
			bar.width *= clamp(w.value, 0, 1)
			_fill(bar, s.radius*gui.scale, s.accent)
			_draw_text(gui, font, _cstring(w._text), w.rect, s, s.foreground)
		case .Image:
			_draw_image(w, s)
		}
	}
	rl.EndScissorMode()
}

@(private)
_scissor :: proc(rect: rl.Rectangle) {
	// Round outward to avoid losing the last pixel at fractional UI scales.
	x := i32(math.floor(rect.x)); y := i32(math.floor(rect.y))
	rl.BeginScissorMode(x, y, max(0, i32(math.ceil(rect.x+rect.width))-x), max(0, i32(math.ceil(rect.y+rect.height))-y))
}

@(private)
_draw_scrollbar :: proc(gui: ^Context, w: ^Widget, style: Style) {
	scale := max(0.01, gui.scale)
	area := w.content_rect
	track := rl.Rectangle{area.x+area.width+3*scale, area.y, 3*scale, area.height}
	_fill(track, 2*scale, style.border)
	thumb := track
	thumb.height = min(track.height, max(18*scale, track.height*track.height/(track.height+w.max_scroll*scale)))
	thumb.y += (track.height-thumb.height)*clamp(w.scroll_y/w.max_scroll, 0, 1)
	_fill(thumb, 2*scale, style.accent)
}

@(private)
_dim_style :: proc(style: Style) -> Style {
	s := style
	colors := [?]^rl.Color{&s.background, &s.hovered, &s.pressed, &s.foreground, &s.muted, &s.border, &s.accent}
	for c in colors { c.a = u8(f32(c.a)*0.4) }
	return s
}

@(private)
_fill :: proc(rect: rl.Rectangle, radius: f32, color: rl.Color) {
	if rect.width <= 0 || rect.height <= 0 || color.a == 0 { return }
	if radius <= 0 { rl.DrawRectangleRec(rect, color); return }
	roundness := clamp(2*radius/min(rect.width, rect.height), 0, 1)
	rl.DrawRectangleRounded(rect, roundness, 8, color)
}

@(private)
_box :: proc(gui: ^Context, rect: rl.Rectangle, style: Style, state: Result, focused: bool) {
	background := style.background
	if state.hovered { background = style.hovered }
	if state.active { background = style.pressed }
	border := style.border
	border_width := max(0, style.border_width)*gui.scale
	if focused { border = gui.theme.focus; border_width = max(border_width, 2*gui.scale) }
	_fill(rect, style.radius*gui.scale, background)
	if border_width > 0 && border.a > 0 {
		inside := _inset(rect, border_width)
		radius := max(0, style.radius*gui.scale-border_width)
		if radius > 0 && inside.width > 0 && inside.height > 0 {
			rl.DrawRectangleRoundedLinesEx(inside, clamp(2*radius/min(inside.width, inside.height), 0, 1), 8, border_width, border)
		} else { rl.DrawRectangleLinesEx(rect, border_width, border) }
	}
}

@(private)
_draw_text :: proc(gui: ^Context, font: rl.Font, text: cstring, rect: rl.Rectangle, style: Style, color: rl.Color) {
	if rect.width <= 0 || rect.height <= 0 { return }
	size := max(1, style.font_size*gui.scale)
	spacing := gui.theme.font_spacing*gui.scale
	measure := rl.MeasureTextEx(font, text, size, spacing)
	x := rect.x+_align_offset(style.text_align, max(0, rect.width-measure.x))
	y := rect.y+(rect.height-measure.y)/2
	rl.DrawTextEx(font, text, {x, y}, size, spacing, color)
}

@(private)
_draw_input :: proc(gui: ^Context, w: ^Widget, font: rl.Font, style: Style, focused: bool) {
	// Keep enough vertical space for the font even on controls with generous padding.
	pad := max(0, style.padding)*gui.scale
	area := rl.Rectangle{w.rect.x+pad, w.rect.y, max(0, w.rect.width-2*pad), w.rect.height}
	clip := _intersection(area, w.clip)
	if clip.width <= 0 { return }
	_scissor(clip)
	size := max(1, style.font_size*gui.scale)
	spacing := gui.theme.font_spacing*gui.scale
	if len(w._text.data) <= 1 && !focused {
		rl.DrawTextEx(font, _cstring(w._placeholder), {area.x, area.y+(area.height-size)/2}, size, spacing, style.muted)
		return
	}
	cursor := clamp(w._cursor, 0, len(w._text.data)-1)
	saved := w._text.data[cursor]
	w._text.data[cursor] = 0
	caret_x := rl.MeasureTextEx(font, _cstring(w._text), size, spacing).x
	w._text.data[cursor] = saved
	if focused {
		w._text_scroll = max(0, max(w._text_scroll, caret_x-area.width+3*gui.scale))
		if caret_x < w._text_scroll { w._text_scroll = caret_x }
	}
	pos := rl.Vector2{area.x-w._text_scroll, area.y+(area.height-size)/2}
	rl.DrawTextEx(font, _cstring(w._text), pos, size, spacing, style.foreground)
	if focused && int(gui._time*2)%2 == 0 {
		rl.DrawRectangleRec({pos.x+caret_x, pos.y, max(1, gui.scale), size}, style.accent)
	}
}

@(private)
_draw_image :: proc(w: ^Widget, style: Style) {
	if w.texture.id == 0 || w.texture.width <= 0 || w.texture.height <= 0 { return }
	source := rl.Rectangle{0, 0, f32(w.texture.width), f32(w.texture.height)}
	dest := w.rect
	if dest.width <= 0 || dest.height <= 0 { return }
	switch w.image_fit {
	case .Contain:
		scale := min(dest.width/source.width, dest.height/source.height)
		width := source.width*scale; height := source.height*scale
		dest = {dest.x+(dest.width-width)/2, dest.y+(dest.height-height)/2, width, height}
	case .Cover:
		scale := max(dest.width/source.width, dest.height/source.height)
		width := dest.width/scale; height := dest.height/scale
		source = {(source.width-width)/2, (source.height-height)/2, width, height}
	case .Stretch:
	}
	rl.DrawTexturePro(w.texture, source, dest, {}, 0, style.foreground)
}
