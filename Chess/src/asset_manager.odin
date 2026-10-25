package main
import rl "vendor:raylib"

chess_texture: rl.Texture

texture_width :: 28
texture_height :: 32
rook_texture_white := rl.Rectangle{154, 24, texture_width, texture_height}
rook_texture_black := rl.Rectangle{154, 88, texture_width, texture_height}
knight_texture_white := rl.Rectangle{186, 24, texture_width, texture_height}
knight_texture_black := rl.Rectangle{186, 88, texture_width, texture_height}
bishop_texture_white := rl.Rectangle{218, 24, texture_width, texture_height}
bishop_texture_black := rl.Rectangle{218, 88, texture_width, texture_height}
queen_texture_white := rl.Rectangle{282, 24, texture_width, texture_height}
queen_texture_black := rl.Rectangle{282, 88, texture_width, texture_height}
king_texture_white := rl.Rectangle{250, 24, texture_width, texture_height}
king_texture_black := rl.Rectangle{250, 88, texture_width, texture_height}
pawn_texture_white := rl.Rectangle{154, 56, texture_width, texture_height}
pawn_texture_black := rl.Rectangle{154, 120, texture_width, texture_height}

init_textures :: proc() {
	chess_texture = rl.LoadTexture("assets/chess.png")
}

clear_textures :: proc() {
	rl.UnloadTexture(chess_texture)
}

get_piece_texture :: proc(color: rl.Color, type: Piece_Type) -> rl.Rectangle {
	texture_rect: rl.Rectangle
	switch (type) {
	case .ROOK:
		texture_rect = rl.WHITE == color ? rook_texture_white : rook_texture_black
	case .KNIGHT:
		texture_rect = rl.WHITE == color ? knight_texture_white : knight_texture_black
	case .BISHOP:
		texture_rect = rl.WHITE == color ? bishop_texture_white : bishop_texture_black
	case .QUEEN:
		texture_rect = rl.WHITE == color ? queen_texture_white : queen_texture_black
	case .KING:
		texture_rect = rl.WHITE == color ? king_texture_white : king_texture_black
	case .PAWN:
		texture_rect = rl.WHITE == color ? pawn_texture_white : pawn_texture_black
	}

	return texture_rect
}
