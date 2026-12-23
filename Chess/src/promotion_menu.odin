
package main

import ui "../../UI_library/ui"
import rl "vendor:raylib"

Promotion_Option :: struct {
	menu:   ^Promotion_Menu,
	kind:   Piece_Type,
	name:   cstring,
	button: ui.Handle,
}

Promotion_Menu :: struct {
	panel:       ui.Handle,
	title:       ui.Handle,
	options:     [4]Promotion_Option,
	color:       Color,
	selected:    Piece_Type,
	ready:       bool,
	chess_peice: ^Chess_Piece,
}

create_promotion_menu :: proc(gui: ^ui.Context, menu: ^Promotion_Menu) {
	menu.panel = ui.panel(
		gui,
		options = {
			width = ui.px(500),
			height = ui.px(220),
			anchor = .Center,
			margin = 16,
			padding = 20,
			gap = 12,
			modal = true,
			keep_open_on_cancel = true,
		},
	)

	menu.title = ui.label(gui, menu.panel, "Choose promotion", {height = ui.px(32)})

	title_style := ui.style_for(gui, menu.title)
	title_style.font_size = 24
	title_style.text_align = .Center
	ui.set_style(gui, menu.title, title_style)

	row := ui.panel(
		gui,
		menu.panel,
		{layout = .Horizontal, height = ui.fill(), plain = true, padding = 0, gap = 12},
	)

	kinds := [4]Piece_Type{.QUEEN, .ROOK, .KNIGHT, .BISHOP}

	names := [4]cstring{"Queen", "Rook", "Knight", "Bishop"}

	for i in 0 ..< 4 {
		option := &menu.options[i]
		option.menu = menu
		option.kind = kinds[i]
		option.name = names[i]
		option.button = ui.button(
			gui,
			row,
			"",
			options = {
				width = ui.fill(),
				height = ui.fill(),
				draw = draw_promotion_option,
				on_click = choose_promotion_option,
				user_data = option,
			},
		)
	}

	ui.set_visible(gui, menu.panel, false)
}

open_promotion_menu := proc(gui: ^ui.Context, menu: ^Promotion_Menu, color: Color) {
	menu.color = color
	menu.ready = false

	if color == .WHITE {
		ui.set_text(gui, menu.title, "White: choose promotion")
	} else {
		ui.set_text(gui, menu.title, "Black: choose promotion")
	}

	ui.bring_to_front(gui, menu.panel)
	ui.set_visible(gui, menu.panel, true)
}

choose_promotion_option :: proc(gui: ^ui.Context, handle: ui.Handle, user_data: rawptr) {
	option := (^Promotion_Option)(user_data)
	menu := option.menu
	pawn := menu.chess_peice

	if pawn == nil {
		return
	}

	pawn.type = option.kind
	pawn.texture_source = get_piece_texture(pawn.color, pawn.type)
	pawn.movement_type = pawn.type == .KNIGHT ? .LEAPING : .SLIDING
	pawn.en_passant = false
	rl.PlaySound(promote_sound)

	menu.chess_peice = nil
	ui.set_visible(gui, menu.panel, false)
	finish_turn()
}

draw_promotion_option :: proc(
	gui: ^ui.Context,
	handle: ui.Handle,
	rect: rl.Rectangle,
	style: ui.Style,
	user_data: rawptr,
) {
	option := (^Promotion_Option)(user_data)
	state := ui.result(gui, handle)
	ui_scale := max(0.01, gui.scale)

	background := style.background
	if state.hovered {
		background = style.hovered
	}
	if state.active {
		background = style.pressed
	}

	rl.DrawRectangleRec(rect, background)

	border := style.border
	if gui.focused == handle {
		border = gui.theme.focus
	}
	rl.DrawRectangleLinesEx(rect, 2 * ui_scale, border)

	// Reserve room at the bottom for the piece name
	padding := 10 * ui_scale
	area := rl.Rectangle {
		rect.x + padding,
		rect.y + padding,
		max(0, rect.width - 2 * padding),
		max(0, rect.height - 40 * ui_scale),
	}

	sheet, source := piece_sprite(option.menu.color, option.kind)

	if area.width > 0 && area.height > 0 {
		scale := min(area.width / source.width, area.height / source.height)

		width := source.width * scale
		height := source.height * scale

		destination := rl.Rectangle {
			area.x + (area.width - width) / 2,
			area.y + (area.height - height) / 2,
			width,
			height,
		}

		rl.DrawTexturePro(sheet, source, destination, {}, 0, rl.WHITE)
	}

	font_size := i32(max(1, 16 * ui_scale))
	text_width := f32(rl.MeasureText(option.name, font_size))

	rl.DrawText(
		option.name,
		i32(rect.x + (rect.width - text_width) / 2),
		i32(rect.y + rect.height - 24 * ui_scale),
		font_size,
		style.foreground,
	)
}
