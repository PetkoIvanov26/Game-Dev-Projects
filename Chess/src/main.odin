package main

import rl "vendor:raylib"


main :: proc() {
	rl.InitWindow(1080, 720, "Chess")
	rl.SetTargetFPS(60)
	defer rl.CloseWindow()
	init_textures()
	defer clear_textures()
	init_sounds()
	defer clear_sounds()
	rl.SetTextureFilter(chess_texture, .POINT)

	run()
}
