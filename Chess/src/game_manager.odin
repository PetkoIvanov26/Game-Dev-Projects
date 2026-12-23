package main

import ui "../../UI_library/ui"
import rl "vendor:raylib"

GameState :: enum {
	MENU,
	PLAYING,
	GAME_OVER,
}

GameOutcome :: enum {
	DRAW,
	WIN,
	LOSS,
}

game_state := GameState.PLAYING

run :: proc() {
	game_state = .MENU

	// Escape belongs to the menus/game instead of closing the window
	rl.SetExitKey(rl.KeyboardKey(0))

	gui = ui.create()

	// This stays alive throughout the loop, keeping callback and
	// binding pointers valid.

	menu = Chess_Menu {
		music_enabled = true,
		volume        = 0.0,
	}
	create_chess_menu(&gui, &menu)
	create_chess_ui(&gui, &hud)

	defer {
		ui.destroy(&gui)
		destroy_chess_menu(&menu)
	}

	for !rl.WindowShouldClose() && !menu.quit_requested {
		dt := rl.GetFrameTime()

		ui.update(&gui)

		chess_ui_show(&gui, &hud, game_state != .MENU)

		switch (game_state) {
		case .MENU:
			rl.BeginDrawing()
			rl.ClearBackground({15, 20, 30, 255})
			ui.draw(&gui)
			rl.EndDrawing()
		case .PLAYING, .GAME_OVER:
			if !ui.is_visible(&gui, hud.promotion.panel) && rl.IsKeyPressed(.ESCAPE) {
				game_state = .MENU
				ui.set_visible(&gui, menu.main_panel, true)
			} else if game_state == .PLAYING && !gui.wants_mouse && !gui.wants_keyboard {
				handle_input()
			}
			if game_state == .PLAYING {
				update_animation(&animation, selected_piece, dt)
			}

			draw()
		}

	}
}

draw :: proc() {

	rl.BeginDrawing()
	rl.ClearBackground(rl.BLACK)

	tex, area, origin, cell := board_layout()

	if tex.id != 0 {
		src := rl.Rectangle{0, 0, -f32(tex.width), f32(tex.height)}

		rl.DrawTexturePro(tex, src, area, {}, 0, rl.WHITE)
	}

	for tile in board {
		position := rl.Vector2{tile.bounds.x, tile.bounds.y}

		p := origin + position * cell
		square := rl.Rectangle{p.x, p.y, cell, cell}

		if tex.id == 0 {
			rl.DrawRectangleRec(square, tile.color)
		}

		for move in legal_moves {
			if move == position {
				rl.DrawRectangleRec(square, {0, 220, 80, 110})
			}
		}

		piece := tile.piece

		if piece != nil {
			if side_to_move_in_check && piece.type == .KING && piece.color == player_turn {
				rl.DrawRectangleRec(square, {220, 35, 45, 170})
			}
			frame := piece == animation.piece ? animation.frame : -1

			sheet, src := piece_sprite(piece.color, piece.type, frame)

			destination := calculate_texture_destination(src, square)

			rl.DrawTexturePro(sheet, src, destination, {}, 0, rl.WHITE)
		}

	}
	ui.draw(&gui)
	rl.EndDrawing()
}


handle_input :: proc() {

	if rl.IsMouseButtonPressed(.RIGHT) {
		if selected_tile != nil {
			selected_tile.is_selected = false
		}

		if (selected_piece != nil) {
			clear_possible_moves()
		}

		selected_tile = nil
		selected_piece = nil
	}

	if !rl.IsMouseButtonPressed(.LEFT) {
		return
	}
	_, _, origin, cell := board_layout()

	if cell <= 0 {
		return
	}
	position := (rl.GetMousePosition() - origin) / cell


	tile, found := get_tile_by_coodrinates(board[:], position)

	if !found {
		return
	}

	position = rl.Vector2{tile.bounds.x, tile.bounds.y}

	if (selected_tile != nil) {
		selected_tile.is_selected = false
	}

	if selected_piece != nil && is_position_in_legal_moves(position) {
		make_move(position, tile)
		selected_piece.has_moved = true
		selected_piece = nil
		selected_tile = nil
		clear_possible_moves()

		if hud.promotion.chess_peice == nil {
			finish_turn()
		}
		return
	}

	if tile.piece == nil || player_turn != tile.piece.color {
		selected_tile = nil
		selected_piece = nil
		clear_possible_moves()
		return
	}

	selected_tile = tile
	selected_tile.is_selected = true
	selected_piece = tile.piece

	populate_possible_moves()
}

finish_turn :: proc() {
	mover := player_turn
	player_turn = get_opposing_color()
	side_to_move_in_check = is_king_attacked(board[:], player_turn)

	if has_legal_move(player_turn) {
		return
	}

	title := "Draw by stalemate"
	game_outcome = .DRAW

	if side_to_move_in_check {
		game_outcome = .WIN
		title = mover == .WHITE ? "White wins by checkmate" : "Black wins by checkmate"
	}

	game_state = .GAME_OVER
	ui.set_text(&gui, menu.game_over_menu.title, title)
	ui.bring_to_front(&gui, menu.game_over_menu.panel)
	ui.set_visible(&gui, menu.game_over_menu.panel, true)
}
