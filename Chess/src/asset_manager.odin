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
	chess_texture = rl.LoadTexture("assets/textures/chess.png")
}

clear_textures :: proc() {
	rl.UnloadTexture(chess_texture)
}

get_piece_texture :: proc(color: Color, type: Piece_Type) -> rl.Rectangle {
	texture_rect: rl.Rectangle
	switch (type) {
	case .ROOK:
		texture_rect = .WHITE == color ? rook_texture_white : rook_texture_black
	case .KNIGHT:
		texture_rect = .WHITE == color ? knight_texture_white : knight_texture_black
	case .BISHOP:
		texture_rect = .WHITE == color ? bishop_texture_white : bishop_texture_black
	case .QUEEN:
		texture_rect = .WHITE == color ? queen_texture_white : queen_texture_black
	case .KING:
		texture_rect = .WHITE == color ? king_texture_white : king_texture_black
	case .PAWN:
		texture_rect = .WHITE == color ? pawn_texture_white : pawn_texture_black
	}

	return texture_rect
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
