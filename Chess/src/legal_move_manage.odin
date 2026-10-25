package main

import rl "vendor:raylib"

legal_moves: [dynamic]rl.Vector2

populate_possible_moves :: proc() {
	legal_moves = get_possible_moves(selected_piece^, board[:])
}
