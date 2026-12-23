// Run from the repository root: odin run UI_library
package main

import "core:fmt"
import "core:math"
import ui "ui"
import rl "vendor:raylib"

main :: proc() {
	rl.SetConfigFlags({.WINDOW_RESIZABLE, .VSYNC_HINT})
	rl.InitWindow(1100, 780, "Orbit - reusable Odin game UI")
	defer rl.CloseWindow()
	rl.SetWindowMinSize(720, 560)
	rl.SetTargetFPS(60)
	rl.SetExitKey(rl.KeyboardKey(0)) // Escape belongs to the pause/dialog UI.
	gui := ui.create()
	defer ui.destroy(&gui)

	// Build once. Handles remain valid as widgets are added or storage grows.
	menu := ui.panel(&gui, options = {
		width = ui.px(980), height = ui.px(660), anchor = .Center, margin = 20,
		layout = .Horizontal, padding = 22, gap = 24,
	})
	sidebar := ui.panel(&gui, menu, {width = ui.px(258), height = ui.fill(), plain = true, padding = 0, gap = 12, scroll = true})
	title := ui.label(&gui, sidebar, "ORBIT", {height = ui.px(56)})
	subtitle := ui.label(&gui, sidebar, "YOUR NEXT MISSION", {height = ui.px(34)})
	ui.spacer(&gui, sidebar, ui.px(20))
	play := ui.button(&gui, sidebar, "Play game", {height = ui.px(50)})
	settings_toggle := ui.button(&gui, sidebar, "Show / hide settings")
	locked := ui.button(&gui, sidebar, "Continue - no save yet")
	ui.set_enabled(&gui, locked, false)
	theme_button := ui.button(&gui, sidebar, "Switch theme")
	quit := ui.button(&gui, sidebar, "Quit")
	ui.spacer(&gui, sidebar)
	ui.label(&gui, sidebar, "MOUSE / KEYS / PAD", {height = ui.px(26)})
	help := ui.label(&gui, sidebar, "Tab / arrows: choose\nEnter / Space: activate\nEscape: close / pause\nMouse wheel: scroll settings", {height = ui.px(96)})

	settings := ui.panel(&gui, menu, {height = ui.fill(), scroll = true, padding = 8, gap = 12, plain = true})
	heading := ui.label(&gui, settings, "Make it yours", {height = ui.px(46)})
	ui.label(&gui, settings, "PLAYER NAME")
	name := ui.text_input(&gui, settings, "Pilot", "Enter your name", 48)
	volume_row := ui.panel(&gui, settings, {height = ui.px(28), layout = .Horizontal, padding = 0, gap = 0, plain = true})
	ui.label(&gui, volume_row, "MASTER VOLUME")
	volume_label := ui.label(&gui, volume_row, "65%", {width = ui.px(64)})
	volume := ui.slider(&gui, settings, 0.65, 0, 1, 0.01)
	music := ui.checkbox(&gui, settings, "Music enabled", true)
	ui.checkbox(&gui, settings, "Screen shake", true)
	ui.label(&gui, settings, "DIFFICULTY")
	difficulties := [?]string{"Explorer", "Standard", "Veteran", "One life"}
	ui.selector(&gui, settings, difficulties[:], 1)
	ui.label(&gui, settings, "UI SIZE (75% - 125%)")
	scale_slider := ui.slider(&gui, settings, 1, 0.75, 1.25, 0.05)
	ui.label(&gui, settings, "THEME")
	themes := [?]string{"Midnight / mint", "Daylight / teal", "Midnight / amber"}
	theme_picker := ui.selector(&gui, settings, themes[:])
	ui.label(&gui, settings, "HEALTH BAR / LOADING BAR")
	ui.progress(&gui, settings, 0.72, "72 / 100")
	ui.label(&gui, settings, "Everything here is a widget.\nChange colors, fonts, sizes or the renderer.", {height = ui.px(64)})
	reset := ui.button(&gui, settings, "Reset settings")

	hud := ui.panel(&gui, options = {
		width = ui.px(270), height = ui.px(112), offset = {20, 20},
		mouse_passthrough = true, gap = 8,
	})
	hud_title := ui.label(&gui, hud, "PILOT / MISSION 01")
	ui.progress(&gui, hud, 0.82, "HULL 82%")
	pause_root := ui.panel(&gui, options = {
		width = ui.px(160), height = ui.px(82), anchor = .Top_Right,
		offset = {-20, 20}, plain = true,
	})
	pause_button := ui.button(&gui, pause_root, "Pause")
	ui.set_visible(&gui, hud, false); ui.set_visible(&gui, pause_root, false)

	pause := ui.panel(&gui, options = {
		width = ui.px(390), height = ui.px(300), anchor = .Center, margin = 20,
		modal = true, padding = 24, gap = 14,
	})
	ui.label(&gui, pause, "PAUSED", {height = ui.px(44)})
	resume := ui.button(&gui, pause, "Resume")
	back := ui.button(&gui, pause, "Back to main menu")
	ui.label(&gui, pause, "Escape also resumes the game.", {height = ui.px(44)})
	ui.set_visible(&gui, pause, false)

	confirm := ui.panel(&gui, options = {
		width = ui.px(420), height = ui.px(238), anchor = .Center, margin = 20,
		modal = true, padding = 24, gap = 18,
	})
	ui.label(&gui, confirm, "Leave the flight deck?", {height = ui.px(48)})
	ui.label(&gui, confirm, "Your game decides what buttons do.")
	actions := ui.panel(&gui, confirm, {height = ui.px(44), layout = .Horizontal, plain = true, padding = 0, gap = 12})
	no := ui.button(&gui, actions, "Stay")
	yes := ui.button(&gui, actions, "Quit game")
	ui.set_visible(&gui, confirm, false)

	apply_demo_styles(&gui, title, subtitle, help, heading, play)

	running := false
	quit_requested := false
	theme_index := 0
	elapsed: f32
	capture_frames := 0
	when #config(UI_DEMO_CAPTURE, false) {
		switch #config(UI_DEMO_CAPTURE_SCENE, 0) {
		case 1: gui.theme = ui.light_theme()
		case 2: ui.set_visible(&gui, confirm, true)
		case 3: gui.scale = 1.25; rl.SetWindowSize(800, 600)
		case 4: get_settings := ui.get(&gui, settings); get_settings.scroll_y = 10000
		}
		apply_demo_styles(&gui, title, subtitle, help, heading, play)
	}
	for !rl.WindowShouldClose() && !quit_requested {
		was_paused := ui.is_visible(&gui, pause)
		ui.update(&gui) // Input, layout and interaction. No drawing.
		if ui.clicked(&gui, play) {
			running = true
			ui.set_visible(&gui, menu, false)
			ui.set_visible(&gui, hud, true); ui.set_visible(&gui, pause_root, true)
			buffer: [128]u8
			ui.set_text(&gui, hud_title, fmt.bprintf(buffer[:], "MISSION 01 / %s", ui.text(&gui, name)))
		}
		if ui.clicked(&gui, settings_toggle) { ui.set_visible(&gui, settings, !ui.is_visible(&gui, settings)) }
		if ui.clicked(&gui, pause_button) || running && !was_paused && rl.IsKeyPressed(.ESCAPE) { ui.set_visible(&gui, pause, true) }
		if ui.clicked(&gui, resume) { ui.set_visible(&gui, pause, false) }
		if ui.clicked(&gui, back) {
			running = false
			ui.set_visible(&gui, pause, false)
			ui.set_visible(&gui, hud, false); ui.set_visible(&gui, pause_root, false)
			ui.set_visible(&gui, menu, true)
		}
		if ui.clicked(&gui, quit) { ui.set_visible(&gui, confirm, true) }
		if ui.clicked(&gui, no) { ui.set_visible(&gui, confirm, false) }
		if ui.clicked(&gui, yes) { quit_requested = true }
		if ui.changed(&gui, volume) {
			buffer: [32]u8
			ui.set_text(&gui, volume_label, fmt.bprintf(buffer[:], "%.0f%%", ui.value(&gui, volume)*100))
		}
		if ui.changed(&gui, scale_slider) { gui.scale = ui.value(&gui, scale_slider) }
		if ui.clicked(&gui, theme_button) { theme_index = (theme_index+1)%3; ui.set_selected(&gui, theme_picker, theme_index) }
		if ui.changed(&gui, theme_picker) { theme_index = ui.selected(&gui, theme_picker) }
		if ui.clicked(&gui, theme_button) || ui.changed(&gui, theme_picker) {
			switch theme_index {
			case 0: gui.theme = ui.dark_theme()
			case 1: gui.theme = ui.light_theme()
			case 2: gui.theme = ui.dark_theme({244, 179, 68, 255})
			}
			apply_demo_styles(&gui, title, subtitle, help, heading, play)
		}
		if ui.clicked(&gui, reset) {
			gui.scale = 1; ui.set_value(&gui, scale_slider, 1)
			ui.set_value(&gui, volume, 0.65); ui.set_text(&gui, volume_label, "65%")
			ui.set_checked(&gui, music, true); ui.set_text(&gui, name, "Pilot")
		}
		if running && !ui.is_visible(&gui, pause) { elapsed += rl.GetFrameTime() }
		rl.BeginDrawing()
		rl.ClearBackground({9, 15, 27, 255})
		draw_space(elapsed, running)
		ui.draw(&gui)
		rl.EndDrawing()
		capture_frames += 1
		when #config(UI_DEMO_CAPTURE, false) {
			if capture_frames == 3 { rl.TakeScreenshot(#config(UI_DEMO_CAPTURE_PATH, "UI_library/preview.png")); return }
		}
	}
}

apply_demo_styles :: proc(gui: ^ui.Context, title, subtitle, help, heading, play: ui.Handle) {
	// Refresh explicit overrides when the application changes its theme.
	title_style := gui.theme.label
	title_style.font_size = 42; title_style.foreground = gui.theme.focus
	ui.set_style(gui, title, title_style)
	heading_style := gui.theme.label; heading_style.font_size = 28
	ui.set_style(gui, heading, heading_style)
	for h in ([?]ui.Handle{subtitle, help}) {
		s := gui.theme.label; s.font_size = 16; s.foreground = s.muted
		ui.set_style(gui, h, s)
	}
	s := gui.theme.button
	s.background = gui.theme.focus; s.foreground = {10, 30, 30, 255}
	s.hovered = {u8(min(255, int(s.background.r)+22)), u8(min(255, int(s.background.g)+22)), u8(min(255, int(s.background.b)+22)), 255}
	s.pressed = {u8(f32(s.background.r)*0.8), u8(f32(s.background.g)*0.8), u8(f32(s.background.b)*0.8), 255}
	ui.set_style(gui, play, s)
}

draw_space :: proc(time: f32, running: bool) {
	width := rl.GetScreenWidth(); height := rl.GetScreenHeight()
	for i in 0..<90 {
		x := f32((i*137+59)%int(max(1, width)))
		y := f32((i*83+11)%int(max(1, height)))
		rl.DrawCircleV({x, y}, i%5 == 0 ? 2 : 1, {55, 75, 103, 255})
	}
	if running {
		center := rl.Vector2{f32(width)/2+math.sin(time*0.7)*120, f32(height)/2+math.cos(time)*35}
		rl.DrawCircleV(center, 20, {65, 211, 170, 255})
		rl.DrawCircleV(center, 11, {9, 15, 27, 255})
		rl.DrawText("Your gameplay goes here. Press Escape to pause.", 24, height-48, 20, {146, 160, 181, 255})
	}
}
