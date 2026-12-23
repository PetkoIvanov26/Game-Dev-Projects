# UI library cheat sheet

**Create widgets once. Every frame: update → draw. Read events yourself only when using polling instead of callbacks.**

`Options` controls layout. `Style` controls appearance. A `Handle` identifies a widget.

## Start here

Copy `ui/` beside your game's source files:

```odin
import ui "ui"
import rl "vendor:raylib"

// Inside main(), after InitWindow; before the game loop:
gui := ui.create()
defer ui.destroy(&gui)

menu := ui.panel(&gui, options = {
    width = ui.px(360), height = ui.px(320),
    anchor = .Center, padding = 24, gap = 12,
    scroll = true,
})
play := ui.button(&gui, menu, "Play")
```

From either game's existing `src/` folder, import `"../../UI_library/ui"` instead.

```odin
// Inside your game loop:
ui.update(&gui)

if ui.clicked(&gui, play) {
    ui.set_visible(&gui, menu, false)
    // Start your game here.
}

rl.BeginDrawing()
// Clear the screen and draw your game here.
ui.draw(&gui)
rl.EndDrawing()
```

## Connect directly to your game

Create once, with values in persistent game state:

```odin
ui.checkbox(&gui, menu, "Music", bind = &game.music)
ui.slider(&gui, menu, bind = &game.volume)
ui.button(&gui, menu, "Play", on_click = start_game, user_data = &game)

// Every frame: no button-by-button checks needed.
ui.update(&gui)
```

The callback is a package-level procedure:

```odin
start_game :: proc(gui: ^ui.Context, handle: ui.Handle, user_data: rawptr) {
    game := (^Game)(user_data)
    game.playing = true
    ui.set_visible(gui, game.menu, false)
}
```

`Game` is your own state type; see the [complete example](examples/minimal/main.odin). Binding types: checkbox `^bool`, slider/progress `^f32`, selector `^int`. Changes sync both ways. Keep the pointed-to game state alive and at a stable address.

Optional hooks: `on_click` for buttons, `on_change` for checkbox/slider/selector/text, `on_submit` for text. For dialogs, put `on_close` in their `options`. Every handler uses the signature above. Bindings are written before handlers run. Setters do not fire handlers. Text inputs use callbacks plus `ui.text(gui, handle)` rather than string bindings.

The polling helpers below still work when you prefer to check events yourself.

## Control reference

Create these before the game loop. `menu` is their parent panel.

```odin
title := ui.label(&gui, menu, "Settings")
sound := ui.checkbox(&gui, menu, "Sound", true)
volume := ui.slider(&gui, menu, 0.8, 0, 1, 0.05) // Value, min, max, step.
name := ui.text_input(&gui, menu, "", "Player name", 64)
health := ui.progress(&gui, menu, 0.75, "75 / 100")

choices := [?]string{"Easy", "Normal", "Hard"}
difficulty := ui.selector(&gui, menu, choices[:], 1) // Index 1 = Normal.

ui.spacer(&gui, menu, ui.px(12)) // Fixed empty space.
// ui.spacer(&gui, menu)        // Takes remaining vertical space.
// ui.image(&gui, menu, texture, .Contain) // Use your loaded texture.
```

| Need | Call after `ui.update` |
| --- | --- |
| Button clicked? | `ui.clicked(&gui, play)` |
| Value changed by input? | `ui.changed(&gui, volume)` |
| Checkbox state | `ui.is_checked(&gui, sound)` |
| Slider / progress value | `ui.value(&gui, volume)` |
| Text input contents | `ui.text(&gui, name)` |
| Selected index, starting at 0 | `ui.selected(&gui, difficulty)` |
| Text submitted with Enter? | `ui.result(&gui, name).submitted` |
| Hover / press / focus state | `ui.result(&gui, play).hovered` / `.active` / `.focused` |

## Arrange controls

Panels are containers. Nest them to combine rows and columns.

```odin
row := ui.panel(&gui, menu, {
    layout = .Horizontal, height = ui.px(48),
    plain = true, padding = 0, gap = 12,
})

ui.button(&gui, row, "Back", {
    width = ui.fill(), height = ui.fill(),
})
ui.button(&gui, row, "Continue", {
    width = ui.fill(2), height = ui.fill(),
}) // Twice the width of Back.
```

| Option | Meaning |
| --- | --- |
| `layout = .Vertical` | Stack children top to bottom; the default |
| `layout = .Horizontal` | Stack children left to right |
| `layout = .Overlay` | Position children using their anchors and offsets |
| `width = ui.px(200)` | Fixed width in logical pixels |
| `height = ui.fill()` | Fill remaining height |
| `ui.fill(2)` | Weight 2 when sharing remaining stacking space |
| `padding = 16` | Space inside a panel |
| `gap = 8` | Space between children |
| `align = .Center` | Center fixed-size children across the stacking direction |
| `content_align = .Center` | Center the group along the stacking direction |
| `plain = true` | Hide the panel's background and border |
| `scroll = true` | Enable vertical scrolling and clipping |

Width defaults to fill. Height defaults to **42** for controls, **26** for labels, **24** for progress bars, and **fill** for panels. Omitted padding/gap uses the theme; explicit `0` removes it.

For a corner HUD or free placement, use a root panel or an Overlay child:

```odin
hud := ui.panel(&gui, options = {
    width = ui.px(240), height = ui.px(100),
    anchor = .Top_Right, offset = {-20, 20},
    mouse_passthrough = true,
})
```

Anchors: `.Top_Left`, `.Top_Center`, `.Top_Right`, `.Center_Left`, `.Center`, `.Center_Right`, `.Bottom_Left`, `.Bottom_Center`, `.Bottom_Right`.

## Change appearance

```odin
// Global theme and defaults:
gui.theme = ui.dark_theme({240, 168, 60, 255}) // RGBA accent color.
// gui.theme = ui.light_theme()
gui.theme.button.font_size = 24
gui.theme.button.radius = 0
gui.theme.gap = 14
gui.scale = 1.25
// gui.theme.font = your_loaded_font

// Override one widget:
style := ui.style_for(&gui, play)
style.background = rl.RED
style.hovered = rl.MAROON
style.pressed = rl.DARKGRAY
style.foreground = rl.WHITE
style.border_width = 0
style.radius = 0
style.text_align = .Center
ui.set_style(&gui, play, style)

// ui.reset_style(&gui, play) // Use the current theme again.
```

Other style fields: `border`, `accent`, `muted`, `font_size`, and `padding` (text inset). Per-widget overrides survive theme changes. For your own texture-based skin, set `options.draw`; see [custom rendering](README.md#customize-appearance).

## Change things during the game

```odin
ui.set_text(&gui, title, "Paused")
ui.set_value(&gui, health, 0.5)
ui.set_checked(&gui, sound, false)
ui.set_selected(&gui, difficulty, 2)

ui.set_visible(&gui, menu, false) // Hide the whole subtree; remove its layout space.
ui.set_enabled(&gui, play, false) // Disable input; preserve layout space.

if widget := ui.get(&gui, play); widget != nil {
    widget.options.width = ui.px(220)
}

// ui.bring_to_front(&gui, menu)
// ui.remove(&gui, menu) // Destroy the panel and all its children.
```

## Dialog / pause menu

```odin
// Once at startup: let the UI handle Escape instead of closing the window.
rl.SetExitKey(rl.KeyboardKey(0))

dialog := ui.panel(&gui, options = {
    width = ui.px(360), height = ui.px(180), anchor = .Center,
    modal = true, padding = 24,
})
ui.label(&gui, dialog, "Paused")
resume := ui.button(&gui, dialog, "Resume")
ui.set_visible(&gui, dialog, false)

// When pausing:
ui.set_visible(&gui, dialog, true)

// After ui.update:
if ui.clicked(&gui, resume) { ui.set_visible(&gui, dialog, false) }
```

A modal must be a root. It blocks background input. Escape/gamepad B hides it automatically; `ui.result(&gui, dialog).closed` reports dismissal. Set `keep_open_on_cancel = true` to handle dismissal yourself.

## Remember

- Keep **handles** between frames. A pointer from `ui.get` can move when you create another widget.
- Read events after `update`; they reset at the next update. Setters do not fire input events.
- Use `!gui.wants_mouse` and `!gui.wants_keyboard` to decide whether gameplay should receive input.
- Default controls: mouse, Tab / Shift+Tab, arrows, Enter / Space, and gamepad D-pad / A / B.
- Labels need explicit `\n` and enough height for multiple lines. There is no automatic text wrapping or content sizing.
- Text inputs are single-line; their length limit is UTF-8 bytes. Keep fonts and textures alive while the UI uses them.

**Try it:** `odin run UI_library` · **Small complete example:** [minimal/main.odin](examples/minimal/main.odin) · **Details:** [README.md](README.md)
