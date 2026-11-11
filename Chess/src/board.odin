package main

import rl "vendor:raylib"

Tile :: struct {
	piece:       ^Chess_Piece,
	color:       rl.Color,
	bounds:      rl.Rectangle,
	file:        cstring,
	rank:        int,
	is_selected: bool,
}

file := [8]cstring{"A", "B", "C", "D", "E", "F", "G", "H"}

tile_size: f32 : 100
margin :: 6
start_x: f32 = 0
start_y: f32 = 0
board: [dynamic]Tile
should_highlight: [dynamic]int
selected_tile: ^Tile

init_board :: proc() {
	for i := 0; i < 8; i += 1 {
		for j := 0; j < 8; j += 1 {
			is_light := (i + j) % 2 == 0
			color := rl.BROWN

			if (is_light) {
				color = rl.WHITE
			}
			piece: ^Chess_Piece
			piece_color := i == 7 || i == 6 ? Color.WHITE : i == 1 || i == 0 ? Color.BLACK : nil
			if (i == 0 || i == 7) {
				piece = new(Chess_Piece)
				piece^ = create_back_rank_piece(j, piece_color, rl.Vector2{f32(j), f32(i)})
			} else if (i == 1 || i == 6) {
				piece = new(Chess_Piece)
				piece^ = create_pawn_piece(piece_color, rl.Vector2{f32(j), f32(i)})
			}

			tile := Tile {
				piece,
				color,
				rl.Rectangle{f32(j), f32(i), tile_size, tile_size},
				file[i],
				j,
				false,
			}
			append(&board, tile)
		}
	}
}

get_tile_by_coodrinates :: proc(board: []Tile, coordinates: rl.Vector2) -> (^Tile, bool) {
	index: int = int(coordinates.y) * 8 + int(coordinates.x)
	if !position_within_bounds(coordinates) {
		return nil, false
	}

	return &board[index], true
}

chess_piece_present :: proc(tile: Tile) -> (Chess_Piece, bool) {
	if tile.piece == nil {
		return {}, false
	}

	return tile.piece^, true
}

position_within_bounds :: proc(position: rl.Vector2) -> bool {
	if position.x < 0 || position.x >= 8 {
		return false
	}

	if position.y < 0 || position.y >= 8 {
		return false
	}

	return true
}

find_king :: proc(board: []Tile, color: Color) -> ^Chess_Piece {
	for tile in board {
		if tile.piece == nil {
			continue
		}

		piece := tile.piece
		if piece.type == .KING && piece.color == color {
			return piece
		}
	}

	return nil
}

get_tiles_in_row :: proc(row: f32) -> [8]Tile {
	row_of_elements: [8]Tile
	index := 0
	for tile in board {
		if index >= 8 {
			break
		}
		if row == tile.bounds.y {
			row_of_elements[index] = tile
			index += 1
		}
	}

	return row_of_elements
}
