package main

import rl "vendor:raylib"

Chess_Piece :: struct {
	type:           Piece_Type,
	texture_source: rl.Rectangle,
	position:       rl.Vector2,
	color:          rl.Color,
	movement_type:  Movement_Type,
	is_selected:    bool,
}

Movement_Type :: enum {
	SLIDING,
	LEAPING,
}

Piece_Type :: enum {
	ROOK,
	KNIGHT,
	BISHOP,
	QUEEN,
	KING,
	PAWN,
}

knight_movements: [8]rl.Vector2 = {
	{2, 1},
	{2, -1},
	{-2, 1},
	{-2, -1},
	{-1, -2},
	{-1, 2},
	{1, -2},
	{1, 2},
}

rook_movements: [4]rl.Vector2 = {{1, 0}, {-1, 0}, {0, 1}, {0, -1}}
bishop_movements: [4]rl.Vector2 = {{-1, -1}, {-1, 1}, {1, 1}, {1, -1}}
king_movements: [8]rl.Vector2 = {
	{-1, 0},
	{-1, 1},
	{-1, -1},
	{0, -1},
	{0, 1},
	{1, 0},
	{1, -1},
	{1, 1},
}

back_rank := [8]Piece_Type{.ROOK, .KNIGHT, .BISHOP, .QUEEN, .KING, .BISHOP, .KNIGHT, .ROOK}

selected_piece: ^Chess_Piece

get_movement :: proc(piece: Chess_Piece) -> [dynamic; 8]rl.Vector2 {
	movements: [dynamic; 8]rl.Vector2

	switch (piece.type) {
	case .ROOK:
		append(&movements, ..rook_movements[:])
	case .KNIGHT:
		append(&movements, ..knight_movements[:])
	case .BISHOP:
		append(&movements, ..bishop_movements[:])
	case .QUEEN:
		append(&movements, ..bishop_movements[:])
		append(&movements, ..rook_movements[:])
	case .KING:
		append(&movements, ..king_movements[:])
	case .PAWN:
		append(&movements, piece.color == rl.BLACK ? {0, 1} : {0, -1})

	}
	return movements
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
			target_tile, found := get_tile_by_coodrinates(position)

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
				target_tile, found := get_tile_by_coodrinates(position)
				tile_piece, piece_found := chess_piece_present(target_tile^)
				if found && !piece_found {
					append(&possible_moves, position)
				}

				position += move
				index = int(position.x + position.y)
			}

		}
	}

	return possible_moves
}

is_firendly_piece :: proc(color_1: rl.Color, color_2: rl.Color) -> bool {
	return color_1 == color_2
}

create_back_rank_piece :: proc(index: int, color: rl.Color, position: rl.Vector2) -> Chess_Piece {
	type := back_rank[index]
	texture := get_piece_texture(color, type)
	movement_type := resolve_movement_type(type)
	return Chess_Piece{type, texture, position, color, movement_type, false}
}

create_pawn_piece :: proc(color: rl.Color, position: rl.Vector2) -> Chess_Piece {
	texture := get_piece_texture(color, .PAWN)
	movement_type := resolve_movement_type(.PAWN)

	return Chess_Piece{.PAWN, texture, position, color, movement_type, false}
}

resolve_movement_type :: proc(type: Piece_Type) -> Movement_Type {
	movement_type: Movement_Type
	switch (type) {
	case .ROOK:
		movement_type = Movement_Type.SLIDING
	case .KNIGHT:
		movement_type = Movement_Type.LEAPING
	case .BISHOP:
		movement_type = Movement_Type.SLIDING
	case .QUEEN:
		movement_type = Movement_Type.SLIDING
	case .KING:
		movement_type = Movement_Type.LEAPING
	case .PAWN:
		movement_type = Movement_Type.LEAPING
	}

	return movement_type
}
