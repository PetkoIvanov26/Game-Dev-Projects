package main

import rl "vendor:raylib"

legal_moves: [dynamic]rl.Vector2
player_turn: Color

populate_possible_moves :: proc() {
	legal_moves = get_possible_moves(selected_piece^, board[:])
	legal_moves = filter_only_legal_moves(board[:], &legal_moves)
}

clear_possible_moves :: proc() {
	clear(&legal_moves)
}

make_move :: proc(position: rl.Vector2, tile: ^Tile) {
	old_tile, is_found := get_tile_by_coodrinates(board[:], selected_piece.position)
	if !is_found {
		return
	}
	piece := old_tile.piece
	if piece == nil {
		return
	}
	piece.position = position
	old_tile.piece = nil
	tile.piece = piece

	// later we will audit the move here
}

get_possible_moves :: proc(piece: Chess_Piece, board: []Tile) -> [dynamic]rl.Vector2 {
	if (selected_piece == nil) {
		return nil
	}
	piece_movement := get_movement(piece)
	possible_moves: [dynamic]rl.Vector2

	for move in piece_movement {

		position := piece.position + move
		if Movement_Type.LEAPING == piece.movement_type {
			target_tile, found := get_tile_by_coodrinates(board, position)

			if !found {
				continue
			}

			tile_piece, piece_found := chess_piece_present(target_tile^)
			if found && !piece_found {
				append(&possible_moves, position)
			} else if found && piece_found && !is_firendly_piece(piece.color, tile_piece.color) {
				append(&possible_moves, position)
			}
		} else if (Movement_Type.SLIDING == piece.movement_type) {
			index := int(position.x + position.y)
			for position_within_bounds(position) {
				target_tile, found := get_tile_by_coodrinates(board, position)
				tile_piece, piece_found := chess_piece_present(target_tile^)
				if found && !piece_found {
					append(&possible_moves, position)
				}

				if piece_found && is_firendly_piece(piece.color, tile_piece.color) {
					break
				}

				if piece_found && !is_firendly_piece(piece.color, tile_piece.color) {
					append(&possible_moves, position)
					break
				}

				position += move
				index = int(position.x + position.y)
			}

		}
	}

	return possible_moves
}

is_king_attacked :: proc(board: []Tile, king_color: Color) -> bool {
	possible_moves: [dynamic]rl.Vector2
	for file in board {
		chess_piece := file.piece

		if chess_piece == nil || player_turn == chess_piece.color {
			continue
		}

		append(&possible_moves, ..get_possible_moves(chess_piece^, board)[:])
	}

	king := get_king(king_color)

	for possible_move in possible_moves {
		if possible_move.x == king.position.x && possible_move.y == king.position.y {
			return true
		}
	}

	return false
}

filter_only_legal_moves :: proc(
	board: []Tile,
	possible_moves: ^[dynamic]rl.Vector2,
) -> [dynamic]rl.Vector2 {
	indexes: [dynamic]int
	for posible_move, index in possible_moves {
		tiles_copy: [64]Tile
		pieces_copy: [64]Chess_Piece
		copy(tiles_copy[:], board)
		for &tile, index in tiles_copy {
			if tile.piece != nil {
				pieces_copy[index] = tile.piece^
				tile.piece = &pieces_copy[index]
			}
		}

		new_board := tiles_copy[:]

		position_tile, is_found := get_tile_by_coodrinates(new_board, posible_move)

		if !is_found {
			return possible_moves^
		}

		old_tile, found := get_tile_by_coodrinates(new_board, selected_piece.position)

		if !found {
			return possible_moves^
		}
		position_tile.piece = selected_piece
		old_tile.piece = nil

		if (is_king_attacked(new_board, player_turn)) {
			append(&indexes, index)
		}
	}

	for index in indexes {
		remove_move(possible_moves, index)
	}

	return possible_moves^
}


remove_move :: proc(moves: ^[dynamic]rl.Vector2, i: int) {
	ordered_remove(moves, i)
}

is_position_in_legal_moves :: proc(position: rl.Vector2) -> bool {
	for legal_move in legal_moves {
		if legal_move.x == position.x && legal_move.y == position.y {
			return true
		}
	}

	return false
}
