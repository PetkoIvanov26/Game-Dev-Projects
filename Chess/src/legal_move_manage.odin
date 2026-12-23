package main

import "core:fmt"
import rl "vendor:raylib"

legal_moves: [dynamic]rl.Vector2
player_turn: Color = .WHITE
side_to_move_in_check: bool
game_outcome: Game_Outcome
Game_Outcome :: enum {
	WIN,
	DRAW,
}

populate_possible_moves :: proc() {
	legal_moves = get_possible_moves(selected_piece^, board[:])
	legal_moves = filter_only_legal_moves(board[:], &legal_moves, selected_piece^)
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
	piece_old_position := rl.Vector2{old_tile.bounds.x, old_tile.bounds.y}

	delta_x := position.x - piece_old_position.x
	delta_y := position.y - piece_old_position.y
	forward: f32 = player_turn == .BLACK ? 1 : -1

	is_castle :=
		piece.type == .KING &&
		position.y == piece_old_position.y &&
		(delta_x == 2 || delta_x == -2)
	is_en_passant :=
		piece.type == .PAWN &&
		tile.piece == nil &&
		position.y - piece_old_position.y == forward &&
		(delta_x == 1 || delta_x == -1)

	if is_castle {
		handle_castle(delta_x, position.y)
	}

	captured_piece := tile.piece
	if is_en_passant {
		capture_square := rl.Vector2{position.x, piece_old_position.y}
		captured_tile, found := get_tile_by_coodrinates(board[:], capture_square)

		if !found || captured_tile.piece == nil {
			return
		}

		captured_piece = captured_tile.piece
		captured_tile.piece = nil
	}

	old_tile.piece = nil
	tile_old_piece := captured_piece
	tile.piece = nil
	tile.piece = piece

	// Only the pawn that just double-stepped is eligible next turn.
	for board_tile in board {
		if board_tile.piece != nil && board_tile.piece.type == .PAWN {
			board_tile.piece.en_passant = false
		}
	}
	if piece.type == .PAWN && delta_x == 0 && delta_y == 2 * forward {
		piece.en_passant = true
	}

	// Log each completed move, independently of its sound or capture status.
	files := "abcdefgh"
	file_index := int(position.x)
	buffer: [32]u8
	notation := fmt.bprintf(
		buffer[:],
		"%s %s%d",
		piece_log_name(piece.type),
		files[file_index:file_index + 1],
		8 - int(position.y),
	)
	chess_ui_add_move(&gui, &hud, player_turn, notation)
	if captured_piece != nil {
		chess_ui_add_capture(&gui, &hud, player_turn, captured_piece.type)
	}

	// pawn promotion
	if piece.type == .PAWN && (position.y == 0 || position.y == 7) {
		hud.promotion.chess_peice = piece
		open_promotion_menu(&gui, &hud.promotion, piece.color)
		return
	}

	if (is_castle) {
		rl.PlaySound(castles_sound)
	} else if (is_king_attacked(board[:], get_opposing_color())) {
		rl.PlaySound(move_check_sound)

	} else if tile_old_piece != nil {
		rl.PlaySound(move_capture_sound)
	} else {
		rl.PlaySound(move_self_sound)
	}

	if (piece.type == .KING) {
		get_king(player_turn).position = position
	}
}

get_possible_moves :: proc(piece: Chess_Piece, board: []Tile) -> [dynamic]rl.Vector2 {
	piece_movement := get_movement(piece)
	possible_moves: [dynamic]rl.Vector2
	attack_moves := get_attack(piece)
	append(&piece_movement, ..attack_moves[:])

	if (piece.type == .KING) {
		check_castle(piece, &possible_moves)
	}

	for move in piece_movement {

		position := piece.position + move
		if Movement_Type.LEAPING == piece.movement_type {
			target_tile, found := get_tile_by_coodrinates(board, position)

			if !found {
				continue
			}

			if piece.type == .PAWN && move.x == 0 && (move.y == 2 || move.y == -2) {
				middle_position := piece.position + rl.Vector2{0, move.y / 2}
				middle_tile, middle_found := get_tile_by_coodrinates(board, middle_position)

				if !middle_found || middle_tile.piece != nil {
					continue
				}
			}

			tile_piece, piece_found := chess_piece_present(target_tile^)
			if found && !piece_found {
				should_continue: bool = false
				if piece.type == .PAWN {
					is_move_in_attack_moves := handle_pawn_attack_moves(
						move,
						attack_moves[:],
						false,
					)
					is_en_passant := en_passant_check(piece, position, move, attack_moves[:])
					should_continue = is_move_in_attack_moves && !is_en_passant
				}

				if should_continue {
					continue
				}

				append(&possible_moves, position)
			} else if found && piece_found && !is_firendly_piece(piece.color, tile_piece.color) {
				should_continue := false
				if piece.type == .PAWN {
					should_continue = true
					for attack_move in attack_moves {
						if compare_positions(attack_move, move) {
							should_continue = false
							break
						}
					}
				}

				if should_continue {
					continue
				}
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

		if chess_piece == nil || king_color == chess_piece.color {
			continue
		}

		if chess_piece.type == .PAWN {
			pawn_attack_moves := get_attack(chess_piece^)
			for i := 0; i < len(pawn_attack_moves); i += 1 {
				pawn_attack_moves[i] += chess_piece.position
			}
			append(&possible_moves, ..pawn_attack_moves[:])
			continue
		}

		append(&possible_moves, ..get_possible_moves(chess_piece^, board)[:])
	}

	king := find_king(board, king_color)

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
	piece: Chess_Piece,
) -> [dynamic]rl.Vector2 {
	indexes: [dynamic]int
	for possible_move, index in possible_moves {
		tiles_copy: [64]Tile
		pieces_copy: [64]Chess_Piece
		copy(tiles_copy[:], board)
		for &tile, tile_index in tiles_copy {
			if tile.piece != nil {
				pieces_copy[tile_index] = tile.piece^
				tile.piece = &pieces_copy[tile_index]
			}
		}

		new_board := tiles_copy[:]

		position_tile, is_found := get_tile_by_coodrinates(new_board, possible_move)

		if !is_found {
			return possible_moves^
		}

		old_tile, found := get_tile_by_coodrinates(new_board, piece.position)

		if !found {
			return possible_moves^
		}

		moving_piece := old_tile.piece
		position_tile.piece = moving_piece
		old_tile.piece = nil
		position_tile.piece.position = possible_move
		if (is_king_attacked(new_board, piece.color)) {
			append(&indexes, index)
		}
	}

	for i := len(indexes); i > 0; i -= 1 {
		remove_move(possible_moves, indexes[i - 1])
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

check_castle :: proc(piece: Chess_Piece, possible_moves: ^[dynamic]rl.Vector2) {
	if piece.type != .KING {
		return
	}

	if piece.has_moved {
		return
	}

	row := get_tiles_in_row(piece.position.y)
	if castles_path_clear(row[:], int(piece.position.x), 0) {
		append(possible_moves, piece.position + king_castle_movements[0])
	}

	if castles_path_clear(row[:], int(piece.position.x), 7) {
		append(possible_moves, piece.position + king_castle_movements[1])
	}
}

compare_positions :: proc(position1: rl.Vector2, position2: rl.Vector2) -> bool {
	return position1.x == position2.x && position1.y == position2.y
}

get_opposing_color :: proc() -> Color {
	return player_turn == .WHITE ? .BLACK : .WHITE
}

castles_path_clear :: proc(row: []Tile, king_x: int, rook_x: int) -> bool {
	start_x: int = min(king_x, rook_x) + 1
	end_x: int = max(king_x, rook_x)
	for i := start_x; i < end_x; i += 1 {
		if i == rook_x && row[i].piece.type == .ROOK && row[i].piece.has_moved {
			return false
		}

		if i != 0 && row[i].piece != nil {
			return false
		}
	}

	return true
}

handle_castle :: proc(delta: f32, row: f32) {
	kingside := delta > 0
	rook_x: f32 = kingside ? 7 : 0
	rook_tile, found := get_tile_by_coodrinates(board[:], rl.Vector2{rook_x, row})

	if !found {
		return
	}

	rook_position := rook_tile.piece.position
	rook_position += kingside ? rook_castle_movements[1] : rook_castle_movements[0]

	new_rook_tile, present := get_tile_by_coodrinates(board[:], rook_position)

	if !present {
		return
	}

	new_rook_tile.piece = rook_tile.piece
	new_rook_tile.piece.position = rook_position
	rook_tile.piece = nil
}

handle_pawn_attack_moves :: proc(
	move: rl.Vector2,
	attack_moves: []rl.Vector2,
	start_flag: bool,
) -> bool {
	flag, _ := array_contains_positons(move, attack_moves[:])
	if flag {
		return start_flag ? false : true
	}
	return start_flag ? true : false
}

en_passant_check :: proc(
	piece: Chess_Piece,
	position: rl.Vector2,
	move: rl.Vector2,
	attack_moves: []rl.Vector2,
) -> bool {
	contains, _ := array_contains_positons(move, attack_moves[:])
	if !contains {
		return false
	}

	capture_square := rl.Vector2{position.x, piece.position.y}
	adjacent_tile, found := get_tile_by_coodrinates(board[:], capture_square)
	if !found || adjacent_tile.piece == nil {
		return false
	}
	adjacent_piece := adjacent_tile.piece
	return(
		adjacent_piece.type == .PAWN &&
		adjacent_piece.en_passant &&
		piece.color != adjacent_piece.color \
	)

}

array_contains_positons :: proc(
	position: rl.Vector2,
	array_of_positions: []rl.Vector2,
) -> (
	bool,
	int,
) {
	for element, index in array_of_positions {
		if position.x == element.x && position.y == element.y {
			return true, index
		}
	}

	return false, -1
}

has_legal_move :: proc(side: Color) -> bool {
	for tile in board {
		piece := tile.piece
		if piece == nil || piece.color != side {
			continue
		}

		moves := get_possible_moves(piece^, board[:])
		filter_only_legal_moves(board[:], &moves, piece^)

		can_move := len(moves) > 0
		delete(moves)

		if can_move {
			return true
		}
	}

	return false
}
