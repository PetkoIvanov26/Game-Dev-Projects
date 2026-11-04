package main

import rl "vendor:raylib"


main :: proc() {
	rl.InitWindow(800, 800, "Chess")
	rl.SetTargetFPS(60)
	defer rl.CloseWindow()
	init_textures()
	defer clear_textures()
	rl.SetTextureFilter(chess_texture, .POINT)

	init_board()
	for !rl.WindowShouldClose() {
		handle_input()
		draw()
	}
}

calculate_texture_destination :: proc(piece: Chess_Piece, rect: rl.Rectangle) -> rl.Rectangle {
	src := piece.texture_source

	scale := min(rect.width / src.width, rect.height / src.height)
	draw_width := src.width * scale
	draw_height := src.height * scale

	dest := rl.Rectangle {
		rect.x * rect.width + (rect.width - draw_width) / 2,
		rect.y * rect.height + (rect.height - draw_height) / 2,
		draw_width,
		draw_height,
	}

	return dest
}

draw :: proc() {

	rl.BeginDrawing()
	rl.ClearBackground(rl.BLACK)
	for tile in board {
		rect := tile.bounds
		rl.DrawRectangle(
			i32(rect.x * rect.width),
			i32(rect.y * rect.height),
			i32(rect.width),
			i32(rect.height),
			tile.color,
		)
		piece := tile.piece


		if piece != nil {
			rl.DrawTexturePro(
				chess_texture,
				piece.texture_source,
				calculate_texture_destination(piece^, rect),
				rl.Vector2{0, 0},
				0,
				rl.WHITE,
			)
		}
		if tile.is_selected {
			rl.DrawRectangleLines(
				i32(rect.x * rect.width),
				i32(rect.y * rect.height),
				i32(rect.width),
				i32(rect.height),
				rl.RED,
			)
		}

		for possible_move in legal_moves {
			if possible_move != (rl.Vector2{rect.x, rect.y}) {
				continue
			}
			rl.DrawRectangle(
				i32(rect.x * rect.width),
				i32(rect.y * rect.height),
				i32(rect.width),
				i32(rect.height),
				rl.GREEN,
			)
		}
	}

	rl.EndDrawing()
}


handle_input :: proc() {

	if rl.IsMouseButtonPressed(.RIGHT) {
		if selected_tile != nil {
			selected_tile.is_selected = false
		}

		if (selected_piece != nil) {
			selected_piece.is_selected = false
			clear_possible_moves()
		}

		selected_tile = nil
		selected_piece = nil
	}

	if !rl.IsMouseButtonPressed(.LEFT) {
		return
	}


	mouse_coordinates: rl.Vector2 = rl.GetMousePosition()
	x := mouse_coordinates.x / tile_size
	y := mouse_coordinates.y / tile_size
	position := rl.Vector2{x, y}

	tile, found := get_tile_by_coodrinates(board[:], position)

	position = rl.Vector2{tile.bounds.x, tile.bounds.y}

	if !found {
		return
	}

	if (selected_tile != nil) {
		selected_tile.is_selected = false
	}

	if selected_piece != nil && is_position_in_legal_moves(position) {
		make_move(position, tile)

		selected_piece.is_selected = false
		selected_tile.is_selected = false
		selected_piece = nil
		selected_tile = nil
		clear_possible_moves()

		player_turn = player_turn == .WHITE ? .BLACK : .WHITE
		return
	}

	if selected_piece != nil {
		selected_tile.piece.is_selected = false
	}
	selected_tile = tile
	selected_tile.is_selected = true
	if tile.piece == nil {
		selected_piece = nil
		clear_possible_moves()
		return
	}

	if player_turn != tile.piece.color {
		return
	}
	selected_piece = tile.piece
	selected_piece.is_selected = true
	populate_possible_moves()

}
