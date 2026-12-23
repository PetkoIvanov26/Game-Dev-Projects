package main

import rl "vendor:raylib"

Chess_Piece :: struct {
	type:           Piece_Type,
	texture_source: rl.Rectangle,
	position:       rl.Vector2,
	color:          Color,
	movement_type:  Movement_Type,
	has_moved:      bool,
	en_passant:     bool,
}

Check :: struct {
	is_checked: bool,
	color:      Color,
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

Color :: enum {
	BLACK,
	WHITE,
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
rook_castle_movements: [2]rl.Vector2 = {{3, 0}, {-2, 0}}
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
king_castle_movements: [2]rl.Vector2 = {{-2, 0}, {2, 0}}
pawn_black_attack_movements: [2]rl.Vector2 = {{1, 1}, {-1, 1}}
pawn_white_attack_movement: [2]rl.Vector2 = {{1, -1}, {-1, -1}}

back_rank := [8]Piece_Type{.ROOK, .KNIGHT, .BISHOP, .QUEEN, .KING, .BISHOP, .KNIGHT, .ROOK}

selected_piece: ^Chess_Piece
black_king: Chess_Piece
white_king: Chess_Piece
check_tracking: [2]Check = {{false, .WHITE}, {false, .BLACK}}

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
		if (piece.position.y == 1 || piece.position.y == 6) && !piece.has_moved {
			possible_moves :=
				piece.color == .BLACK ? [2]rl.Vector2{{0, 2}, {0, 1}} : [2]rl.Vector2{{0, -2}, {0, -1}}
			append(&movements, ..possible_moves[:])
		} else {
			append(&movements, piece.color == .BLACK ? {0, 1} : {0, -1})
		}
	}
	return movements
}

get_attack :: proc(piece: Chess_Piece) -> [2]rl.Vector2 {
	attack_movements: [2]rl.Vector2
	if piece.type != .PAWN {
		return rl.Vector2{0.0, 0.0}
	}
	attack_movements =
		piece.color == .BLACK ? pawn_black_attack_movements : pawn_white_attack_movement

	return attack_movements
}

is_firendly_piece :: proc(color_1: Color, color_2: Color) -> bool {
	return color_1 == color_2
}

create_back_rank_piece :: proc(index: int, color: Color, position: rl.Vector2) -> Chess_Piece {
	type := back_rank[index]
	texture := get_piece_texture(color, type)
	movement_type := resolve_movement_type(type)
	chess_piece := Chess_Piece{type, texture, position, color, movement_type, false, false}

	if type == .KING {
		if color == .WHITE {
			white_king = chess_piece
		} else {
			black_king = chess_piece
		}
	}

	return chess_piece
}

create_pawn_piece :: proc(color: Color, position: rl.Vector2) -> Chess_Piece {
	texture := get_piece_texture(color, .PAWN)
	movement_type := resolve_movement_type(.PAWN)

	return Chess_Piece{.PAWN, texture, position, color, movement_type, false, false}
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

get_king :: proc(color: Color) -> ^Chess_Piece {
	return .WHITE == color ? &white_king : &black_king
}

piece_log_name :: proc(type: Piece_Type) -> cstring {
	log_name: cstring

	switch (type) {
	case .ROOK:
		log_name = "rook"
	case .KNIGHT:
		log_name = "knight"
	case .QUEEN:
		log_name = "queen"
	case .BISHOP:
		log_name = "bishop"
	case .KING:
		log_name = "king"
	case .PAWN:
		log_name = "pawn"
	}

	return log_name
}
