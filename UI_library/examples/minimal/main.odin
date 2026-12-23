// Run: odin run UI_library/examples/minimal
package main

import "core:fmt"
import ui "../../ui"
import rl "vendor:raylib"

Game :: struct {
	playing, music: bool,
	volume: f32,
	menu: ui.Handle,
}

start_game :: proc(gui: ^ui.Context, handle: ui.Handle, user_data: rawptr) {
	game := (^Game)(user_data)
	game.playing = true
	ui.set_visible(gui, game.menu, false)
}

volume_changed :: proc(gui: ^ui.Context, handle: ui.Handle, user_data: rawptr) {
	game := (^Game)(user_data)
	fmt.println("New volume:", game.volume) // Binding is already updated here.
}

main :: proc() {
	rl.InitWindow(800, 600, "My game")
	defer rl.CloseWindow()
	rl.SetTargetFPS(60)
	gui := ui.create(ui.dark_theme({240, 168, 60, 255}))
	defer ui.destroy(&gui)
	game := Game{music = true, volume = 0.8}
	menu := ui.panel(&gui, options = {
		width = ui.px(320), height = ui.px(270), anchor = .Center,
		padding = 24, gap = 16,
	})
	game.menu = menu
	ui.label(&gui, menu, "MY GAME")
	ui.button(&gui, menu, "Play", on_click = start_game, user_data = &game)
	ui.checkbox(&gui, menu, "Music", bind = &game.music)
	ui.slider(&gui, menu, bind = &game.volume, on_change = volume_changed, user_data = &game)
	for !rl.WindowShouldClose() {
		ui.update(&gui)
		rl.BeginDrawing()
		rl.ClearBackground({12, 18, 30, 255})
		if game.playing { rl.DrawText("Game running! Press Escape to exit.", 180, 280, 20, rl.WHITE) }
		ui.draw(&gui)
		rl.EndDrawing()
	}
}
