package main
import "base:sanitizer"
import rl "vendor:raylib"

chess_texture: rl.Texture
chess_png :: #load("assets/textures/chess.png")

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
	img := rl.LoadImageFromMemory(".png", raw_data(chess_png), i32(len(chess_png)))
	defer rl.UnloadImage(img)
	chess_texture = rl.LoadTextureFromImage(img)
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

calculate_texture_destination :: proc(src, rect: rl.Rectangle) -> rl.Rectangle {
	scale := min(rect.width / src.width, rect.height / src.height)
	draw_width := src.width * scale
	draw_height := src.height * scale

	dest := rl.Rectangle {
		rect.x + (rect.width - draw_width) / 2,
		rect.y + (rect.height - draw_height) / 2,
		draw_width,
		draw_height,
	}

	return dest
}

piece_sprite :: proc(color: Color, kind: Piece_Type, frame := -1) -> (rl.Texture2D, rl.Rectangle) {
	if len(menu.pieces.items) > 0 {
		item := menu.pieces.items[menu.pieces.index]

		switch item.name {
		case "Chess Pieces":
			row := [Piece_Type]int {
				.PAWN   = 0,
				.ROOK   = 1,
				.KNIGHT = 2,
				.BISHOP = 3,
				.KING   = 4,
				.QUEEN  = 5,
			}

			col := frame + 1

			if frame < 0 {
				col = kind == .PAWN ? 0 : kind == .KNIGHT ? 1 : 2
			}

			x := (color == .WHITE ? 0 : 80) + col * 16
			y := 96 + row[kind] * 16

			return item.texture, {f32(x), f32(y), 16, 16}

		case "Chess Pieces Static":
			y := color == .WHITE ? 0 : 16

			return item.texture, {f32(int(kind) * 16), f32(y), 16, 16}
		}
	}

	return chess_texture, get_piece_texture(color, kind)
}

board_layout :: proc() -> (tex: rl.Texture2D, area: rl.Rectangle, origin: rl.Vector2, cell: f32) {
	if len(menu.boards.items) > 0 {
		tex = menu.boards.items[menu.boards.index].texture
	}

	// 250 represends the width of my ui sidebar area
	width := f32(rl.GetScreenWidth()) - 250
	height := f32(rl.GetScreenHeight())

	side := max(0, min(width, height))

	area = {(width - side) / 2, (height - side) / 2, side, side}

	border := tex.width == 160 ? 1 : 0

	cell = side / f32(8 + 2 * border)
	pad := f32(border) * cell

	origin = {area.x + pad, area.y + pad}

	return
}
