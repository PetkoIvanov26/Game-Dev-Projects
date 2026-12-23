// A retained UI for Odin games using vendor:raylib. See ../README.md.
package ui

import "core:mem"
import rl "vendor:raylib"

// Store handles, rather than pointers returned by get: adding widgets can move storage.
// A removed widget's handle stays invalid even when its storage slot is reused.
Handle :: struct {
	id: int,
	generation: u64,
}

Kind :: enum {Panel, Label, Button, Checkbox, Slider, Selector, Text_Input, Progress, Image, Spacer}
Layout :: enum {Vertical, Horizontal, Overlay}
Align :: enum {Start, Center, End}
Anchor :: enum {Top_Left, Top_Center, Top_Right, Center_Left, Center, Center_Right, Bottom_Left, Bottom_Center, Bottom_Right}
Image_Fit :: enum {Contain, Cover, Stretch}

Size :: struct {
	pixels: f32,
	weight: f32,
}

px :: proc(value: f32) -> Size { return {pixels = max(0, value)} }
fill :: proc(weight: f32 = 1) -> Size { return {weight = max(0.001, weight)} }

Style :: struct {
	background, hovered, pressed: rl.Color,
	foreground, muted, border, accent: rl.Color,
	font_size, border_width, radius, padding: f32,
	text_align: Align,
}

Theme :: struct {
	panel, label, button, checkbox, slider, selector, text_input, progress, image: Style,
	focus: rl.Color,
	modal_overlay: rl.Color,
	font: rl.Font, // Borrowed. A zero font selects raylib's default font at draw time.
	font_spacing, padding, gap, scroll_speed: f32,
}

// Optional replacement renderer; called with the widget's scissor already applied.
// Query result()/get() to skin a button, draw an inventory slot, etc.
Draw_Proc :: #type proc(gui: ^Context, handle: Handle, rect: rl.Rectangle, style: Style, user_data: rawptr)

// Called after input processing and binding writes. user_data is borrowed game data.
Event_Proc :: #type proc(gui: ^Context, handle: Handle, user_data: rawptr)

Number_Override :: union {f32}

Options :: struct {
	width: Size, // Zero uses fill().
	height: Size, // Zero uses the control's default height, or fill() for panels.
	anchor: Anchor, // Used by roots and children of Overlay panels.
	offset: rl.Vector2, // Logical pixels, relative to the anchor.
	margin: f32,
	layout: Layout, // Panels only. Defaults to Vertical.
	align: Align, // Cross-axis alignment of a panel's children.
	content_align: Align, // Alignment along the stacking axis.
	padding: Number_Override, // Omitted uses the theme; padding = 0 removes padding.
	gap: Number_Override,
	scroll: bool, // Vertical panels only; scrolling and clipping are automatic.
	plain: bool, // Draw no panel background/border (useful for layout rows).
	mouse_passthrough: bool,
	modal: bool, // Root panels only. Last visible modal owns input.
	keep_open_on_cancel: bool,
	draw: Draw_Proc,
	user_data: rawptr,
	on_click, on_change, on_submit, on_close: Event_Proc,
}

Result :: struct {
	clicked, changed, submitted, closed: bool,
	hovered, active, focused: bool,
}

// update_with_input makes the library usable with custom input and headless tests.
// Mouse coordinates and viewport are screen pixels; layout sizes use logical pixels.
Input :: struct {
	mouse: rl.Vector2,
	pressed, released, down: bool,
	wheel: f32,
	next, previous, accept, submit, cancel: bool,
	left, right, home, end, backspace, delete: bool,
	text: [64]rune,
	text_count: int,
	dt: f32,
}

@(private)
Text_Buffer :: struct { data: [dynamic]u8 }

Widget :: struct {
	kind: Kind,
	options: Options,
	visible: bool,
	enabled: bool,
	style: Style,
	custom_style: bool,
	rect, clip, content_rect: rl.Rectangle, // Read-only calculated screen geometry.
	scroll_y, max_scroll: f32, // Logical pixels; scroll_y can be changed by the game.
	checked: bool,
	value, minimum, maximum, step: f32,
	selected: int,
	max_length: int, // Text inputs: maximum UTF-8 bytes, excluding the terminator.
	texture: rl.Texture2D, // Borrowed: the game owns/unloads textures.
	image_fit: Image_Fit,
	_result: Result,
	_handle, _parent, _first, _last, _next, _previous: Handle,
	_alive, _effective_enabled: bool,
	_text, _placeholder: Text_Buffer,
	_choices: [dynamic]Text_Buffer,
	_cursor: int,
	_text_scroll: f32,
	_saved_focus: Handle,
	_bind_bool: ^bool,
	_bind_f32: ^f32,
	_bind_int: ^int,
}

Context :: struct {
	theme: Theme,
	scale: f32, // Set e.g. 1.5 for larger UI. Keep viewport/mouse in screen pixels.
	wants_mouse, wants_keyboard: bool, // Gate gameplay input with these after update.
	focused, hovered, active: Handle,
	allocator: mem.Allocator,
	_widgets: [dynamic]Widget,
	_free: [dynamic]int,
	_order, _focusable: [dynamic]Handle,
	_first, _last, _modal, _previous_modal: Handle,
	_modal_restore: Handle,
	_generation: u64,
	_viewport: rl.Rectangle,
	_input: Input,
	_time: f32,
	_events: [dynamic]Pending_Event,
	_updating: bool,
}
