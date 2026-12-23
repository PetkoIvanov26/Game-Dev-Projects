package main

import ui "../../UI_library/ui"
import "core:fmt"
import rl "vendor:raylib"

Captured_Icon :: struct {
	kind:  Piece_Type,
	color: Color,
}

Capture_Tray :: struct {
	rows:  [2]ui.Handle,
	icons: [16]Captured_Icon,
	count: int,
}

Chess_UI :: struct {
	panel:          ui.Handle,
	move_list:      ui.Handle,
	black_cell:     ui.Handle,
	move_number:    int,
	white_captures: Capture_Tray,
	black_captures: Capture_Tray,
	promotion:      Promotion_Menu,
	game_over_menu: Game_Over_Menu,
}


create_chess_ui :: proc(gui: ^ui.Context, hud: ^Chess_UI) {
	hud.panel = ui.panel(
		gui,
		options = {
			width = ui.px(250),
			height = ui.fill(),
			anchor = .Top_Right,
			padding = 16,
			gap = 10,
		},
	)

	ui.label(gui, hud.panel, "WHITE CAPTURED")
	create_capture_tray(gui, hud.panel, &hud.white_captures)


	ui.label(gui, hud.panel, "BLACK CAPTURED")
	create_capture_tray(gui, hud.panel, &hud.black_captures)

	ui.label(gui, hud.panel, "MOVES")

	headings := ui.panel(
		gui,
		hud.panel,
		{layout = .Horizontal, height = ui.px(26), plain = true, padding = 0, gap = 4},
	)

	chess_log_cell(gui, headings, "#", ui.px(32))
	chess_log_cell(gui, headings, "White")
	chess_log_cell(gui, headings, "Black")

	hud.move_list = ui.panel(
		gui,
		hud.panel,
		{height = ui.fill(), scroll = true, plain = true, padding = 0, gap = 4},
	)

	create_promotion_menu(gui, &hud.promotion)


	chess_ui_show(gui, hud, false)
}

chess_ui_show :: proc(gui: ^ui.Context, hud: ^Chess_UI, visible: bool) {
	ui.set_visible(gui, hud.panel, visible)

	if !visible {
		ui.set_visible(gui, hud.promotion.panel, false)
	}
}

create_capture_tray :: proc(gui: ^ui.Context, parent: ui.Handle, tray: ^Capture_Tray) {
	container := ui.panel(gui, parent, {height = ui.px(76), plain = true, padding = 0, gap = 4})

	for i in 0 ..< 2 {
		tray.rows[i] = ui.panel(
			gui,
			container,
			{layout = .Horizontal, height = ui.px(36), plain = true, padding = 0, gap = 4},
		)
	}
}

chess_log_cell :: proc(
	gui: ^ui.Context,
	parent: ui.Handle,
	text: string,
	width: ui.Size = {},
) -> ui.Handle {
	cell := ui.label(gui, parent, text, {width = width, height = ui.fill()})

	style := ui.style_for(gui, cell)
	style.font_size = 18
	style.padding = 2
	ui.set_style(gui, cell, style)

	return cell
}

chess_ui_add_move :: proc(gui: ^ui.Context, hud: ^Chess_UI, player: Color, notation: string) {
	if player == .WHITE || !ui.valid(gui, hud.black_cell) {
		hud.move_number += 1

		row := ui.panel(
			gui,
			hud.move_list,
			{layout = .Horizontal, height = ui.px(26), plain = true, padding = 0, gap = 4},
		)

		buffer: [24]u8
		number := fmt.bprintf(buffer[:], "%d", hud.move_number)

		chess_log_cell(gui, row, number, ui.px(32))

		white_text := player == .WHITE ? notation : "..."
		chess_log_cell(gui, row, white_text)
		hud.black_cell = chess_log_cell(gui, row, "")
	}

	if player == .BLACK {
		ui.set_text(gui, hud.black_cell, notation)
		hud.black_cell = {}
	}

	if list := ui.get(gui, hud.move_list); list != nil {
		list.scroll_y = 1e9
	}
}

chess_ui_add_capture :: proc(gui: ^ui.Context, hud: ^Chess_UI, player: Color, kind: Piece_Type) {
	tray := &hud.white_captures
	captured_color: Color = .BLACK


	if player == .BLACK {
		tray = &hud.black_captures
		captured_color = .WHITE
	}

	if tray.count >= len(tray.icons) {
		return
	}

	icon := &tray.icons[tray.count]
	icon.kind = kind
	icon.color = captured_color

	ui.image(
		gui,
		tray.rows[tray.count / 8],
		chess_texture,
		options = {
			width = ui.px(28),
			height = ui.fill(),
			draw = draw_captured_icon,
			user_data = icon,
		},
	)

	tray.count += 1
}

draw_captured_icon :: proc(
	gui: ^ui.Context,
	handle: ui.Handle,
	rect: rl.Rectangle,
	style: ui.Style,
	user_data: rawptr,
) {
	icon := (^Captured_Icon)(user_data)
	sheet, source := piece_sprite(icon.color, icon.kind)

	if rect.width <= 0 || rect.height <= 0 {
		return
	}

	scale := min(rect.width / source.width, rect.height / source.height)

	width := source.width * scale
	height := source.height * scale

	destination := rl.Rectangle {
		rect.x + (rect.width - width) / 2,
		rect.y + (rect.height - height) / 2,
		width,
		height,
	}

	rl.DrawTexturePro(sheet, source, destination, {}, 0, rl.WHITE)
}
