# Odin game UI

[Quick cheat sheet](CHEATSHEET.md) · [Minimal runnable example](examples/minimal/main.odin)

A reusable, retained UI package for the Odin games in this repository. Create your interface once, keep handles to the controls you need, then update and draw it each frame. It uses `vendor:raylib`; there are no additional dependencies, assets, build scripts, or installation steps.

```powershell
# From the repository root:
odin run UI_library
odin run UI_library/examples/minimal
odin test UI_library/ui -vet
```

The main example includes a main menu, settings, a gameplay HUD, pause menu, confirmation dialog, and live theme/scale changes. Your earlier prototype is preserved in `sandbox/`.

![Demo](preview.png)

## Use it in a game

Copy the `ui/` folder next to your game's source files and use `import ui "ui"`. Alternatively, reference this package directly. For a file in `Brick Pong/src/` or `Chess/src/`, the import is:

```odin
import ui "../../UI_library/ui"
```

This is the entire setup for a menu:

```odin
import ui "ui"
import rl "vendor:raylib"

// After InitWindow, before your game loop:
gui := ui.create()
defer ui.destroy(&gui)

menu := ui.panel(&gui, options = {
    width = ui.px(320), height = ui.px(250), anchor = .Center,
    padding = 24, gap = 16,
})
ui.label(&gui, menu, "MY GAME")
play := ui.button(&gui, menu, "Play")
sound := ui.checkbox(&gui, menu, "Sound", true)
volume := ui.slider(&gui, menu, 0.8)

// Inside the game loop, before gameplay input and drawing:
ui.update(&gui)
if ui.clicked(&gui, play) {
    ui.set_visible(&gui, menu, false)
    // Set your game state to Playing.
}
if ui.changed(&gui, sound) {
    // sound_enabled = ui.is_checked(&gui, sound)
}
if ui.changed(&gui, volume) {
    rl.SetMasterVolume(ui.value(&gui, volume))
}

rl.BeginDrawing()
// Draw your game here.
ui.draw(&gui)
rl.EndDrawing()
```

See [`examples/minimal/main.odin`](examples/minimal/main.odin) for a complete runnable version. Game logic, saving settings, and audio remain in your game: controls report events and values.

## Automatic bindings and callbacks

Connect controls to persistent game state when creating them. `update` handles input, writes changed bound values, and calls the handlers; you do not need an action enum or individual button checks.

```odin
// In main, before the game loop:
music_enabled := true
master_volume: f32 = 0.8
difficulty_index := 1
choices := [?]string{"Easy", "Normal", "Hard"}

ui.checkbox(&gui, menu, "Music", bind = &music_enabled)
ui.slider(&gui, menu, minimum = 0, maximum = 1, bind = &master_volume)
ui.selector(&gui, menu, choices[:], bind = &difficulty_index)
ui.button(&gui, menu, "Play", on_click = start_game, user_data = &game)

// Every frame: update handles the connections automatically.
ui.update(&gui)
```

Define the callback at package scope; `game` here is your own persistent `Game` struct:

```odin
start_game :: proc(gui: ^ui.Context, handle: ui.Handle, user_data: rawptr) {
    game := (^Game)(user_data)
    game.playing = true
    ui.set_visible(gui, game.menu, false)
}
```

The [minimal example](examples/minimal/main.odin) is a complete implementation of this approach.

| Widget | Optional connection |
| --- | --- |
| Button | `on_click = callback` |
| Checkbox | `bind = &boolean`, `on_change = callback` |
| Slider | `bind = &float32`, `on_change = callback` |
| Selector | `bind = &integer_index`, `on_change = callback` |
| Progress bar | `bind = &float32` (0–1) |
| Text input | `on_change = callback`, `on_submit = callback`; read `ui.text(gui, handle)` |
| Dialog | `options = {on_close = callback, user_data = &game, modal = true, ...}` |

All event callbacks have the same signature: `proc(gui: ^ui.Context, handle: ui.Handle, user_data: rawptr)`. The hooks `on_click`, `on_change`, `on_submit`, and `on_close` can also be supplied inside any widget's `options`. `user_data` is shared with the widget's custom draw callback, if present. Named callback arguments override the corresponding hook in `options` when non-nil; a non-nil named `user_data` overrides `options.user_data`.

Bindings are two-way: constructors read the game value, input writes it before callbacks, and external game changes are read at the next update (even for hidden controls). Slider/progress values and selector indexes are normalized to their supported ranges; the normalized value is written back. Existing setters write through bindings immediately. Programmatic changes do not fire input callbacks. Multiple controls can share a binding; unedited controls do not overwrite input edits.

Keep bound variables and `user_data` alive at stable addresses until their widgets are removed or the UI is destroyed. Do not bind a temporary local in a setup function or an element of an array that may reallocate. The UI borrows these pointers and never frees the game state. Text inputs deliberately use callbacks and copied widget text rather than binding a `^string`, so ownership remains explicit.

Callbacks run after the input pass. For one widget, the order is change, click, submit, close when those events occur. They may create/remove widgets, show/hide menus, or change values. Removed/reused handles are skipped; hiding/disabling a widget suppresses its remaining input callbacks. New widgets start accepting input on the next update. `on_close` fires for automatic Escape/gamepad dismissal, including the frame when the dialog becomes hidden; calling `set_visible(..., false)` is a programmatic change and does not fire it. Do not recursively update or destroy the UI from a callback; destroy it after update returns.

## Widget reference

All constructors return a `ui.Handle`. The `parent` argument is a panel handle; `{}` creates a root widget. All controls accept a named `options = {...}` argument for layout, appearance, and event hooks.

| Constructor | What it provides | Read / change |
| --- | --- | --- |
| `panel(&gui, parent, options)` | A layout container, menu, HUD, or modal | `set_visible`, `set_enabled`, `get` |
| `label(&gui, parent, "Text")` | Text, including explicit newlines | `set_text` |
| `button(&gui, parent, "Play")` | Mouse / keyboard / gamepad button | `clicked` |
| `checkbox(&gui, parent, "Music", true)` | A labeled toggle | `changed`, `is_checked`, `set_checked` |
| `slider(&gui, parent, 70, 0, 100, 5)` | Numeric range; optional snapping | `changed`, `value`, `set_value` |
| `selector(&gui, parent, choices[:], 0)` | Cycles through a `[]string` list | `changed`, `selected`, `set_selected` |
| `text_input(&gui, parent, "", "Name", 128)` | A single-line UTF-8 editor | `text`, `set_text`, `result(...).submitted` |
| `progress(&gui, parent, 0.75, "75%")` | Health / loading bar, range 0–1 | `set_value`, `set_text` |
| `image(&gui, parent, texture, .Contain)` | Borrowed texture; Contain / Cover / Stretch | `get(...).texture` |
| `spacer(&gui, parent, ui.fill())` | Flexible or fixed empty space | `get(...).options.height` |

`ui.result(&gui, handle)` reports `clicked`, `changed`, `submitted`, `closed`, `hovered`, `active`, and `focused`. Events reset at the next `update`. Read them after updating. Programmatic setters change values without firing input events.

An empty selector is safe and shows no selection. Sliders clamp to their range; reversed bounds are normalized and equal bounds are safe. The text editor supports insertion, Left/Right, Home/End, Backspace/Delete, and Enter to submit. Its length limit is **UTF-8 bytes**, and truncation/deletion preserves codepoint boundaries. It does not provide selection, clipboard shortcuts, IME composition, or multiline editing. Text rendering depends on the glyphs included in your font.

## Layout

Panels stack children vertically by default. For a settings row:

```odin
row := ui.panel(&gui, settings, {
    height = ui.px(44), layout = .Horizontal,
    plain = true, padding = 0, gap = 12,
})
ui.label(&gui, row, "Difficulty")
choices := [?]string{"Easy", "Normal", "Hard"}
ui.selector(&gui, row, choices[:], options = {width = ui.px(180)})
```

- `ui.px(n)` sets a fixed logical size. `ui.fill(weight)` shares the remaining stacking space among flexible children. On the cross axis it fills the available space. Omitted width fills; omitted height is 42 for controls, 26 for labels, 24 for progress, and fill for panels.
- Panel `padding` and `gap` inherit the theme when omitted. Explicit `0` removes them. `plain = true` removes the panel background and border.
- `align = .Start / .Center / .End` aligns fixed-size children across the panel. `content_align` aligns the whole group along the stacking axis when space remains.
- Root widgets and children of `layout = .Overlay` panels use `anchor`, `offset`, and `margin`. Anchors cover the nine usual positions, e.g. `.Top_Right`, `.Center`, `.Bottom_Left`. Offsets use logical pixels. Fixed root dimensions are limited to the viewport.
- `scroll = true` enables vertical scrolling, clamps the scroll position, clips drawing and hit tests, and shows a scroll indicator. Nested scroll views receive the wheel first, then bubble to their parent at the limit. Keyboard navigation reveals offscreen controls. `get(&gui, panel).scroll_y` is available for programmatic scrolling.
- `set_visible` hides an entire subtree and removes it from layout. `set_enabled` disables an entire subtree while preserving its space. Hidden/disabled controls cannot retain mouse capture or keyboard focus.
- Set `gui.scale = 1.25` for larger UI. Sizes, spacing, fonts, and mouse hit testing scale together. The library uses the current window size each update.

Labels support `\n`; they do not automatically wrap or size themselves to their text. Give multiline labels an appropriate height. Nested panels likewise use explicit or flexible heights, rather than automatically measuring their contents.

## Pause menus and dialogs

```odin
// Once at startup:
rl.SetExitKey(rl.KeyboardKey(0)) // Let the UI/game handle Escape.
dialog := ui.panel(&gui, options = {
    width = ui.px(360), height = ui.px(180), anchor = .Center,
    modal = true, padding = 24,
})
ui.label(&gui, dialog, "Paused")
resume := ui.button(&gui, dialog, "Resume")
ui.set_visible(&gui, dialog, false)

// Open/close from your game logic:
ui.set_visible(&gui, dialog, true)
// After an update:
if ui.clicked(&gui, resume) { ui.set_visible(&gui, dialog, false) }
```

Modal panels must be roots. They paint above ordinary roots, dim the background, and own input even when the pointer is outside the dialog. Opening one cancels background mouse capture and focuses its first control. Escape / gamepad B hides it and reports `result(...).closed`; use `keep_open_on_cancel = true` to handle dismissal yourself. Closing it restores earlier focus when that control still exists. Multiple modals stack in sibling order; `bring_to_front` changes that order.

Visibility and style changes made after `update` are reflected by the same frame's `draw`. Newly opened menus begin handling input on the next update, so the click that opens a menu cannot also click through it.

## Customize appearance

```odin
gui.theme = ui.dark_theme({240, 168, 60, 255})
// Or: gui.theme = ui.light_theme()
gui.theme.gap = 14
gui.theme.button.radius = 0
gui.theme.button.font_size = 24
gui.theme.panel.background = {20, 20, 30, 240}

// A single button:
style := ui.style_for(&gui, play)
style.background = rl.RED
style.hovered = rl.MAROON
style.foreground = rl.WHITE
ui.set_style(&gui, play, style)
// ui.reset_style(&gui, play) returns it to the current theme.
```

Each style controls normal/hovered/pressed backgrounds, foreground and muted text, border, accent, font size, border width, corner radius, text padding, and text alignment. Widget overrides are complete styles, so they intentionally survive global theme changes. Start with `style_for` to avoid unintentionally zeroing fields.

Use a custom font by assigning a loaded `rl.Font` to `gui.theme.font`. Keep it alive until after drawing the UI, then unload it in your game. A zero font selects raylib's default font. Images likewise borrow textures; the UI never unloads your assets.

For a fully custom skin, supply `options.draw` and optionally `options.user_data`:

```odin
draw_my_button :: proc(gui: ^ui.Context, handle: ui.Handle, rect: rl.Rectangle, style: ui.Style, user_data: rawptr) {
    state := ui.result(gui, handle)
    color := state.hovered ? rl.ORANGE : rl.DARKBLUE
    rl.DrawRectangleRec(rect, color)
    // Draw your own text, texture, nine-slice border, icon, etc.
}

play := ui.button(&gui, menu, "Play", {draw = draw_my_button})
```

The callback replaces default drawing for that widget. Layout, clipping, focus and interaction still work. Do not add/remove widgets inside drawing callbacks; make structural changes between update and draw instead.

## Input and ownership

`ui.update(&gui)` polls the mouse, wheel, Tab / Shift+Tab, arrow keys, Enter / Space, Escape, editing keys, and gamepad 0's D-pad / A / B. `ui.draw` belongs between `BeginDrawing` and `EndDrawing`, in screen space, after world/camera drawing. It owns scissor mode for its call; finish your own scissor region before calling it.

Use these flags after updating to gate game controls:

```odin
if !gui.wants_mouse { /* handle game mouse input */ }
if !gui.wants_keyboard { /* handle game keyboard input */ }
```

For a decorative HUD, set its root panel's `mouse_passthrough = true`. Interactive children still capture input normally. Disabling a control blocks clicks from reaching controls behind it.

For custom input mapping, gamepad indices, render textures, or tests, use:

```odin
ui.update_with_input(&gui, input, rl.Rectangle{0, 0, render_width, render_height})
```

`input` is a `ui.Input` snapshot. Mouse and viewport coordinates must use the same screen/render coordinate system; do not divide the mouse by `gui.scale`. `ui.read_input()` is available separately. It consumes raylib's character queue, so centralize text input in your game if other systems need those characters. Each UI context should receive one update per frame. A context represents one viewport and is intended for use on the game thread.

Labels, text input values, placeholders, and selector choices are copied. The context owns and frees those copies. `ui.text` returns a borrowed string valid until that widget's text changes or it is removed. `create` accepts an optional allocator; use a persistent allocator and always call `destroy`. Do not copy a live `ui.Context` value after creating widgets.

Store handles between frames. `get` returns a temporary widget pointer that can become invalid when another widget is created. `remove` recursively destroys a subtree; removed handles stay invalid when slots are reused. Invalid handles return empty results rather than dereferencing freed storage. Use `get(...).options` for layout changes, and use the setters for visibility, enabled state, text, and numeric values.

## Verification

```powershell
odin check UI_library -vet
odin check UI_library/examples/minimal -vet
odin test UI_library/ui -vet
```

The tests inject input without opening a window. They cover handles and slot reuse, owned text, layout, clipping, visibility, overlapping controls, focus, stacked modals, sliders, selectors, UTF-8 editing, scrolling, scale, and input capture. Odin's test runner checks allocation cleanup.

To capture the demo automatically and exit after three frames:

```powershell
odin run UI_library -define:UI_DEMO_CAPTURE=true
```

The normal demo remains interactive. Tested with the installed Odin `dev-2026-10-nightly:84bc3fc` and its bundled raylib 6.0.
