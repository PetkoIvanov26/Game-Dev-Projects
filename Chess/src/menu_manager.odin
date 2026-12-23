package main

import ui "../../UI_library/ui"
import "core:fmt"
import "core:strings"
import rl "vendor:raylib"

gui: ui.Context
hud: Chess_UI
menu: Chess_Menu

Menu_Texture :: struct {
	name:    string,
	texture: rl.Texture2D,
}

Texture_Browser :: struct {
	items:    [dynamic]Menu_Texture,
	index:    int,
	image:    ui.Handle,
	label:    ui.Handle,
	previous: ui.Handle,
	next:     ui.Handle,
}

Chess_Menu :: struct {
	main_panel:       ui.Handle,
	settings_panel:   ui.Handle,
	appearance_panel: ui.Handle,
	game_over_menu:   Game_Over_Menu,
	boards:           Texture_Browser,
	pieces:           Texture_Browser,
	music_enabled:    bool,
	volume:           f32,
	quit_requested:   bool,
}

Game_Over_Menu :: struct {
	panel: ui.Handle,
	title: ui.Handle,
}

create_chess_menu :: proc(gui: ^ui.Context, menu: ^Chess_Menu) {
	load_texture_folder(&menu.boards, "assets/textures/boards")
	load_texture_folder(&menu.pieces, "assets/textures/pieces")

	menu.main_panel = ui.panel(
		gui,
		options = {
			width = ui.fill(),
			height = ui.fill(),
			layout = .Overlay,
			padding = 0,
			plain = true,
		},
	)


	title := ui.label(
		gui,
		menu.main_panel,
		"CHESS",
		{width = ui.fill(), height = ui.px(200), anchor = .Top_Center, offset = {0, 100}},
	)

	title_style := ui.style_for(gui, title)
	title_style.font_size = 48
	title_style.text_align = .Center
	ui.set_style(gui, title, title_style)

	buttons := ui.panel(
		gui,
		menu.main_panel,
		{
			width = ui.px(320),
			height = ui.px(300),
			anchor = .Center,
			plain = true,
			padding = 24,
			gap = 12,
		},
	)
	ui.button(gui, buttons, "Play", on_click = menu_play, user_data = menu)
	ui.button(gui, buttons, "Settings", on_click = menu_open_settings, user_data = menu)
	ui.button(gui, buttons, "Appearence", on_click = menu_open_appearance, user_data = menu)
	ui.button(gui, buttons, "Quit", on_click = menu_quit, user_data = menu)

	// Settings dialog
	menu.settings_panel = ui.panel(
		gui,
		options = {
			width = ui.px(360),
			height = ui.px(310),
			anchor = .Center,
			padding = 24,
			gap = 12,
			modal = true,
		},
	)

	ui.label(gui, menu.settings_panel, "SETTINGS", {height = ui.px(32)})
	ui.checkbox(gui, menu.settings_panel, "Music", bind = &menu.music_enabled)
	ui.label(gui, menu.settings_panel, "Master volume")
	ui.slider(
		gui,
		menu.settings_panel,
		minimum = 0,
		maximum = 1,
		step = 0.01,
		bind = &menu.volume,
		on_change = menu_volume_changed,
		user_data = menu,
	)
	ui.button(gui, menu.settings_panel, "Back", on_click = menu_close_settings, user_data = menu)
	ui.set_visible(gui, menu.settings_panel, false)
	rl.SetMasterVolume(menu.volume)

	// Appearance dialog
	menu.appearance_panel = ui.panel(
		gui,
		options = {
			width = ui.px(720),
			height = ui.px(600),
			anchor = .Center,
			margin = 20,
			padding = 24,
			gap = 12,
			modal = true,
			scroll = true,
		},
	)

	ui.label(gui, menu.appearance_panel, "APPEARANCE", {height = ui.px(36)})

	browsers := ui.panel(
		gui,
		menu.appearance_panel,
		{layout = .Horizontal, height = ui.px(360), plain = true, padding = 0, gap = 20},
	)

	create_texture_browser(gui, browsers, "BOARD", &menu.boards)
	create_texture_browser(gui, browsers, "PIECES", &menu.pieces)

	ui.label(
		gui,
		menu.appearance_panel,
		"Preview only. These choices do not change the game.",
		{height = ui.px(44)},
	)

	ui.button(
		gui,
		menu.appearance_panel,
		"Back",
		on_click = menu_close_appearance,
		user_data = menu,
	)
	ui.set_visible(gui, menu.appearance_panel, false)

	// game over menu
	menu.game_over_menu.panel = ui.panel(
		gui,
		options = {
			width = ui.px(300),
			height = ui.px(300),
			anchor = .Center,
			layout = .Overlay,
			padding = 16,
			modal = true,
		},
	)

	menu.game_over_menu.title = ui.label(
		gui,
		menu.game_over_menu.panel,
		"",
		options = {width = ui.fill(), height = ui.px(36), anchor = .Top_Center, offset = {0, 20}},
	)

	title_style_game_over := ui.style_for(gui, menu.game_over_menu.title)
	title_style_game_over.text_align = .Center
	ui.set_style(gui, menu.game_over_menu.title, title_style_game_over)

	game_over_buttons := ui.panel(
		gui,
		menu.game_over_menu.panel,
		options = {
			width = ui.px(210),
			height = ui.px(96),
			anchor = .Center,
			layout = .Vertical,
			plain = true,
			padding = 0,
			gap = 12,
		},
	)
	ui.button(gui, game_over_buttons, "Play Again", on_click = menu_play, user_data = menu)
	ui.button(gui, game_over_buttons, "Back To Menu", on_click = open_menu, user_data = menu)

	ui.set_visible(gui, menu.game_over_menu.panel, false)
}

// -------- Game Callbacks ---------

menu_play :: proc(gui: ^ui.Context, handle: ui.Handle, user_data: rawptr) {
	menu := (^Chess_Menu)(user_data)
	player_turn = .WHITE
	board = {}
	init_board()
	ui.remove(gui, hud.promotion.panel)
	ui.remove(gui, hud.panel)
	hud = {}
	create_chess_ui(gui, &hud)
	ui.set_visible(gui, menu.main_panel, false)
	ui.set_visible(gui, menu.settings_panel, false)
	ui.set_visible(gui, menu.game_over_menu.panel, false)
	game_state = .PLAYING
}

menu_open_settings :: proc(gui: ^ui.Context, handle: ui.Handle, user_data: rawptr) {
	menu := (^Chess_Menu)(user_data)
	ui.set_visible(gui, menu.settings_panel, true)
}

menu_close_settings :: proc(gui: ^ui.Context, handle: ui.Handle, user_data: rawptr) {
	menu := (^Chess_Menu)(user_data)
	ui.set_visible(gui, menu.settings_panel, false)
}

menu_open_appearance :: proc(gui: ^ui.Context, handle: ui.Handle, user_data: rawptr) {
	menu := (^Chess_Menu)(user_data)
	ui.set_visible(gui, menu.appearance_panel, true)
}


menu_close_appearance :: proc(gui: ^ui.Context, handle: ui.Handle, user_data: rawptr) {
	menu := (^Chess_Menu)(user_data)
	ui.set_visible(gui, menu.appearance_panel, false)
}

menu_volume_changed :: proc(gui: ^ui.Context, handle: ui.Handle, user_data: rawptr) {
	menu := (^Chess_Menu)(user_data)
	rl.SetMasterVolume(menu.volume)
}

menu_quit :: proc(gui: ^ui.Context, handle: ui.Handle, user_data: rawptr) {
	menu := (^Chess_Menu)(user_data)
	menu.quit_requested = true
}

open_menu :: proc(gui: ^ui.Context, handle: ui.Handle, user_data: rawptr) {
	menu := (^Chess_Menu)(user_data)
	ui.set_visible(gui, menu.game_over_menu.panel, false)
	ui.set_visible(gui, menu.main_panel, true)
	init_board()
	game_state = .MENU
}

// ---------- Folder Loading and cleanup ---------

create_texture_browser :: proc(
	gui: ^ui.Context,
	parent: ui.Handle,
	title: string,
	browser: ^Texture_Browser,
) {
	column := ui.panel(gui, parent, {height = ui.fill(), plain = true, padding = 0, gap = 10})

	ui.label(gui, column, title)

	browser.image = ui.image(gui, column, rl.Texture2D{}, .Contain, {height = ui.fill()})

	navigation := ui.panel(
		gui,
		column,
		{layout = .Horizontal, height = ui.px(42), plain = true, padding = 0, gap = 8},
	)

	ui.button(
		gui,
		navigation,
		"<",
		options = {width = ui.px(42), height = ui.fill()},
		on_click = previous_texture,
		user_data = browser,
	)
	browser.label = ui.label(gui, navigation, "", {height = ui.fill()})

	ui.button(
		gui,
		navigation,
		">",
		options = {width = ui.px(42), height = ui.fill()},
		on_click = next_texture,
		user_data = browser,
	)

	style := ui.style_for(gui, browser.label)
	style.text_align = .Center
	style.font_size = 16
	ui.set_style(gui, browser.label, style)

	refresh_texture_browser(gui, browser)
}

// Updates only this browser's preview and name
refresh_texture_browser :: proc(gui: ^ui.Context, browser: ^Texture_Browser) {
	if len(browser.items) == 0 {
		return
	}

	browser.index = clamp(browser.index, 0, len(browser.items) - 1)
	item := browser.items[browser.index]

	if image := ui.get(gui, browser.image); image != nil {
		image.texture = item.texture
	}

	ui.set_text(gui, browser.label, item.name)
}

previous_texture :: proc(gui: ^ui.Context, handle: ui.Handle, user_data: rawptr) {
	browser := (^Texture_Browser)(user_data)

	if len(browser.items) == 0 {
		return
	}

	browser.index = (browser.index - 1 + len(browser.items)) % len(browser.items)

	refresh_texture_browser(gui, browser)
}

next_texture :: proc(gui: ^ui.Context, handle: ui.Handle, user_data: rawptr) {
	browser := (^Texture_Browser)(user_data)

	if len(browser.items) == 0 {
		return
	}

	browser.index = (browser.index + 1) % len(browser.items)
	refresh_texture_browser(gui, browser)
}

load_texture_folder :: proc(browser: ^Texture_Browser, folder: cstring) {
	browser.items = make([dynamic]Menu_Texture)

	if (!rl.DirectoryExists(folder)) {
		fmt.eprintln("Preview folder not found: ", string(folder))
		return
	}

	files := rl.LoadDirectoryFiles(folder)
	defer rl.UnloadDirectoryFiles(files)

	for i: u32 = 0; i < files.count; i += 1 {
		path := files.paths[i]
		if rl.DirectoryExists(path) {
			continue
		}

		extension := strings.to_lower(string(rl.GetFileExtension(path)))

		supported :=
			extension == ".png" ||
			extension == ".jpg" ||
			extension == ".jpeg" ||
			extension == ".bmp" ||
			extension == ".tga"
		delete(extension)
		if !supported {
			continue
		}

		texture := rl.LoadTexture(path)
		if texture.id == 0 {
			continue
		}

		rl.SetTextureFilter(texture, .POINT)

		// Copy the name before Raylib reuses its temporary filename buffer.
		name := strings.clone(string(rl.GetFileNameWithoutExt(path)))

		append(&browser.items, Menu_Texture{name = name, texture = texture})
	}

	// Sort by filename rather than filesystem directory order
	for i in 1 ..< len(browser.items) {
		j := i

		for j > 0 && browser.items[j].name < browser.items[j - 1].name {
			browser.items[j], browser.items[j - 1] = browser.items[j - 1], browser.items[j]

			j -= 1
		}
	}
}

destroy_browser_textures :: proc(browser: ^Texture_Browser) {
	for item in browser.items {
		rl.UnloadTexture(item.texture)
		delete(item.name)
	}

	delete(browser.items)
	browser^ = {}
}

destroy_chess_menu :: proc(menu: ^Chess_Menu) {
	destroy_browser_textures(&menu.boards)
	destroy_browser_textures(&menu.pieces)
}
