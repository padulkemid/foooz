package main

import rl "vendor:raylib"

// Which full-screen mode the app is in. Only one runs per frame from `main`.
Screen :: enum {
	Menu,
	Playing,
	Pause,
}

Menu_Option :: enum {
	Start,
	Quit,
}

Menu_Action :: enum {
	None,
	Start,
	Quit,
}

Pause_Option :: enum {
	Continue,
	Quit,
}

Pause_Action :: enum {
	None,
	Continue,
	Quit,
}

// App shell around gameplay. `Game_State` stays pure run data; screen / menu
// selection live here. Pause leaves `game` untouched — that is the "memory
// save" (no deep copy, no disk): Continue just flips `screen` back to Playing.
App_State :: struct {
	screen:          Screen,
	selection:       Menu_Option,
	pause_selection: Pause_Option,
	game:            Game_State,
}

// Steps any enum option by `delta`, wrapping around both ends (like a carousel
// focus index). Odin's `%` keeps the sign of the left operand, so the result is
// folded twice: once to land inside the range, once to force it positive for
// any `delta`.
next_option :: proc(current: $E, delta: int) -> E {
	count := len(E)
	return E(((int(current) + delta) % count + count) % count)
}

// True on the frame SPACE or ENTER was pressed (edge, not held).
confirm_pressed :: proc() -> bool {
	return rl.IsKeyPressed(.SPACE) || rl.IsKeyPressed(.ENTER)
}

// True on the frame the selection should move down.
move_selection_down :: proc() -> bool {
	return rl.IsKeyPressed(.S) || rl.IsKeyPressed(.DOWN)
}

// True on the frame the selection should move up.
move_selection_up :: proc() -> bool {
	return rl.IsKeyPressed(.W) || rl.IsKeyPressed(.UP)
}

// Reads menu navigation for one frame and returns Start / Quit / None.
// ESC on the menu is Quit — same outcome as choosing the Quit option.
menu_control :: proc(app: ^App_State) -> Menu_Action {
	if rl.IsKeyPressed(.ESCAPE) {
		return .Quit
	}

	if move_selection_down() {
		app.selection = next_option(app.selection, 1)
	}

	if move_selection_up() {
		app.selection = next_option(app.selection, -1)
	}

	if confirm_pressed() {
		switch app.selection {
		case .Start:
			return .Start
		case .Quit:
			return .Quit
		}
	}

	return .None
}

// Reads pause navigation for one frame. ESC resumes (same as Continue).
pause_control :: proc(app: ^App_State) -> Pause_Action {
	if rl.IsKeyPressed(.ESCAPE) {
		return .Continue
	}

	if move_selection_down() {
		app.pause_selection = next_option(app.pause_selection, 1)
	}

	if move_selection_up() {
		app.pause_selection = next_option(app.pause_selection, -1)
	}

	if confirm_pressed() {
		switch app.pause_selection {
		case .Continue:
			return .Continue
		case .Quit:
			return .Quit
		}
	}

	return .None
}

// Inputs for one menu/pause row draw (keeps `draw_menu_option` at one arg).
Menu_Option_Draw :: struct {
	label:    cstring,
	y:        i32,
	selected: bool,
}

// Draws one horizontally centred menu/pause row; selected row is highlighted.
draw_menu_option :: proc(opt: Menu_Option_Draw) {
	color := rl.RED if opt.selected else rl.DARKGRAY
	x := (SCREEN_WIDTH - rl.MeasureText(opt.label, UI_FONT_MENU)) / 2

	rl.DrawText(opt.label, x, opt.y, UI_FONT_MENU, color)
}

// Draws the big centred title used by both menu and pause screens.
draw_centered_title :: proc(label: cstring) {
	x := (SCREEN_WIDTH - rl.MeasureText(label, UI_FONT_TITLE)) / 2
	rl.DrawText(label, x, MENU_TITLE_Y, UI_FONT_TITLE, rl.BLACK)
}

// Draws the shared hint lines + version stamp at the bottom of menu/pause.
draw_screen_hints :: proc(hint, esc_hint: cstring) {
	hint_x := (SCREEN_WIDTH - rl.MeasureText(hint, UI_FONT_SMALL)) / 2
	esc_x := (SCREEN_WIDTH - rl.MeasureText(esc_hint, UI_FONT_SMALL)) / 2

	rl.DrawText(hint, hint_x, MENU_HINT_Y, UI_FONT_SMALL, rl.DARKGRAY)
	rl.DrawText(esc_hint, esc_x, MENU_HINT_Y + 18, UI_FONT_SMALL, rl.DARKGRAY)
	rl.DrawText(
		VERSION_LABEL,
		UI_PADDING,
		SCREEN_HEIGHT - UI_FONT_SMALL - UI_PADDING,
		UI_FONT_SMALL,
		rl.DARKGRAY,
	)
}

// Draws the whole menu screen and owns its complete drawing pass. Shared sky
// sits behind the menu chrome so Start carries the same clouds into Playing.
draw_menu :: proc(app: ^App_State) {
	rl.BeginDrawing()
	defer rl.EndDrawing()

	rl.ClearBackground(rl.SKYBLUE)
	draw_clouds(&app.game)
	draw_centered_title(MENU_TITLE)

	draw_menu_option(Menu_Option_Draw{
		label    = MENU_START,
		y        = MENU_FIRST_OPTION_Y,
		selected = app.selection == .Start,
	})
	draw_menu_option(Menu_Option_Draw{
		label    = MENU_QUIT,
		y        = MENU_FIRST_OPTION_Y + MENU_OPTION_GAP,
		selected = app.selection == .Quit,
	})

	draw_screen_hints(MENU_HINT, MENU_ESC_HINT)

	maker_x := SCREEN_WIDTH - rl.MeasureText(MENU_MAKER, UI_FONT_SMALL) - UI_PADDING
	maker_y: i32 = SCREEN_HEIGHT - UI_FONT_SMALL - UI_PADDING
	rl.DrawText(MENU_MAKER, maker_x, maker_y, UI_FONT_SMALL, rl.DARKGRAY)
}

// Draws the pause overlay over a frozen render of the live run. Does not tick
// simulation — preserving `App_State.game` is what makes Continue resume.
// Layer order: world → HUD → dark tint → pause chrome (highest z).
draw_pause :: proc(app: ^App_State) {
	rl.BeginDrawing()
	defer rl.EndDrawing()

	rl.ClearBackground(rl.SKYBLUE)
	draw_world_layers(&app.game)
	draw_hud(&app.game)
	rl.DrawRectangle(
		0,
		0,
		SCREEN_WIDTH,
		SCREEN_HEIGHT,
		rl.Fade(rl.BLACK, PAUSE_OVERLAY_ALPHA),
	)
	draw_centered_title(PAUSE_TITLE)

	draw_menu_option(Menu_Option_Draw{
		label    = PAUSE_CONTINUE,
		y        = MENU_FIRST_OPTION_Y,
		selected = app.pause_selection == .Continue,
	})
	draw_menu_option(Menu_Option_Draw{
		label    = PAUSE_QUIT,
		y        = MENU_FIRST_OPTION_Y + MENU_OPTION_GAP,
		selected = app.pause_selection == .Quit,
	})

	draw_screen_hints(PAUSE_HINT, PAUSE_ESC_HINT)
}

// One full menu frame: read input, tick shared sky, draw. Returns the action
// (if any) for `run_menu_frame` to apply.
menu_screen :: proc(app: ^App_State) -> Menu_Action {
	action := menu_control(app)
	app.game.frame += 1
	update_clouds(&app.game)
	draw_menu(app)

	return action
}

// One full pause frame: read input and redraw the frozen overlay. No simulation.
pause_screen :: proc(app: ^App_State) -> Pause_Action {
	action := pause_control(app)
	draw_pause(app)

	return action
}

// Enters pause without mutating gameplay state so the run is intact for Continue.
enter_pause :: proc(app: ^App_State) {
	app.pause_selection = .Continue
	app.screen = .Pause
}

// Leaves pause for the main menu and resets the run (Quit to Menu path).
quit_to_menu :: proc(app: ^App_State) {
	reset_game(&app.game)
	app.selection = .Start
	app.screen = .Menu
}

// Dispatches one menu frame. Returns true when the process should exit (Quit).
run_menu_frame :: proc(app: ^App_State) -> bool {
	switch menu_screen(app) {
	case .Start:
		reset_game(&app.game)
		app.screen = .Playing
	case .Quit:
		return true
	case .None:
	}

	return false
}

// One Playing frame. ESC enters pause and draws the overlay immediately so the
// key is not also seen as "Continue" on this same frame.
run_playing_frame :: proc(app: ^App_State) {
	if rl.IsKeyPressed(.ESCAPE) {
		enter_pause(app)
		draw_pause(app)
		return
	}

	game(&app.game)
}

// One pause frame: Continue → Playing, Quit → menu + reset run.
run_pause_frame :: proc(app: ^App_State) {
	switch pause_screen(app) {
	case .Continue:
		app.screen = .Playing
	case .Quit:
		quit_to_menu(app)
	case .None:
	}
}

// Returns gameplay to a fresh run so every Start Game begins identically.
// Reuses existing allocations via `clear` (no realloc). Clears powers, green-kill
// cadence, and drift-band ramp. Leaves the shared sky alone so Menu ↔ Playing
// keep one continuous cloud field.
reset_game :: proc(state: ^Game_State) {
	clear(&state.projectiles)
	clear(&state.orbit_orbs)
	clear(&state.blocks)
	clear(&state.hits)
	clear(&state.pickups)

	state.player = Position {
		x = (SCREEN_WIDTH / 2) - RECT_WIDTH,
		y = (SCREEN_HEIGHT / 2) - RECT_HEIGHT,
	}
	state.score = 0
	state.frame = 0
	state.shot_cd = 0
	state.power_ups = {}
	state.green_kills = 0
	schedule_violet(state)
	schedule_beige(state)
	state.double_shot_ttl = 0
	state.orbit_pulse_ttl = 0
	state.orbit_fire_cd = 0
	state.orbit_next_corner = false
	state.drift_min = BLOCK_DRIFT_SPEED_MIN
	state.drift_max = BLOCK_DRIFT_SPEED_MAX
}
