package main

import rl "vendor:raylib"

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

// Wraps gameplay instead of extending it, so `Game_State` stays purely gameplay
// data and carries no screen or quit bookkeeping. Pause keeps `game` untouched;
// that is how the run resumes exactly where it left off.
App_State :: struct {
	screen:          Screen,
	selection:       Menu_Option,
	pause_selection: Pause_Option,
	game:            Game_State,
}

// Steps any enum option by `delta`, wrapping around both ends.
// Odin's `%` keeps the sign of the left operand, so the result is folded twice:
// once to land inside the range, once to force it positive for any `delta`.
next_option :: proc(current: $E, delta: int) -> E {
	count := len(E)
	return E(((int(current) + delta) % count + count) % count)
}

confirm_pressed :: proc() -> bool {
	return rl.IsKeyPressed(.SPACE) || rl.IsKeyPressed(.ENTER)
}

move_selection_down :: proc() -> bool {
	return rl.IsKeyPressed(.S) || rl.IsKeyPressed(.DOWN)
}

move_selection_up :: proc() -> bool {
	return rl.IsKeyPressed(.W) || rl.IsKeyPressed(.UP)
}

// Reads menu navigation for one frame and reports the confirmed action.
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

// Reads pause navigation. ESC resumes, matching Continue.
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

// Draws one horizontally centred menu entry, highlighted when selected.
draw_menu_option :: proc(label: cstring, y: i32, selected: bool) {
	color := rl.RED if selected else rl.DARKGRAY
	x := (SCREEN_WIDTH - rl.MeasureText(label, UI_FONT_MENU)) / 2

	rl.DrawText(label, x, y, UI_FONT_MENU, color)
}

draw_centered_title :: proc(label: cstring) {
	x := (SCREEN_WIDTH - rl.MeasureText(label, UI_FONT_TITLE)) / 2
	rl.DrawText(label, x, MENU_TITLE_Y, UI_FONT_TITLE, rl.BLACK)
}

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

	draw_menu_option(MENU_START, MENU_FIRST_OPTION_Y, app.selection == .Start)
	draw_menu_option(
		MENU_QUIT,
		MENU_FIRST_OPTION_Y + MENU_OPTION_GAP,
		app.selection == .Quit,
	)

	draw_screen_hints(MENU_HINT, MENU_ESC_HINT)
}

// Draws the pause overlay over a frozen render of the live run. Does not tick
// simulation — preserving `App_State.game` is what makes Continue resume.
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

	draw_menu_option(
		PAUSE_CONTINUE,
		MENU_FIRST_OPTION_Y,
		app.pause_selection == .Continue,
	)
	draw_menu_option(
		PAUSE_QUIT,
		MENU_FIRST_OPTION_Y + MENU_OPTION_GAP,
		app.pause_selection == .Quit,
	)

	draw_screen_hints(PAUSE_HINT, PAUSE_ESC_HINT)
}

// Runs one full menu frame: navigation, shared-sky tick, then drawing.
menu_screen :: proc(app: ^App_State) -> Menu_Action {
	action := menu_control(app)
	app.game.frame += 1
	update_clouds(&app.game)
	draw_menu(app)

	return action
}

// Runs one full pause frame. Returns Continue / Quit / None.
pause_screen :: proc(app: ^App_State) -> Pause_Action {
	action := pause_control(app)
	draw_pause(app)

	return action
}

// Switches into pause without touching gameplay state, so the run is intact.
enter_pause :: proc(app: ^App_State) {
	app.pause_selection = .Continue
	app.screen = .Pause
}

// Leaves pause and returns to the main menu with a fresh run ready.
quit_to_menu :: proc(app: ^App_State) {
	reset_game(&app.game)
	app.selection = .Start
	app.screen = .Menu
}

// Runs one menu frame. Returns true when the process should exit.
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

// Runs one playing frame. ESC enters pause without consuming the key a second
// time on this frame (that would immediately resume).
run_playing_frame :: proc(app: ^App_State) {
	if rl.IsKeyPressed(.ESCAPE) {
		enter_pause(app)
		draw_pause(app)
		return
	}

	game(&app.game)
}

// Runs one pause frame: Continue resumes, Quit returns to the main menu.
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
// Reuses the existing allocations by clearing rather than reallocating. Leaves
// the shared sky alone so Menu ↔ Playing keep one continuous cloud field.
reset_game :: proc(state: ^Game_State) {
	clear(&state.projectiles)
	clear(&state.enemies)
	clear(&state.hits)

	state.player = Position {
		x = (SCREEN_WIDTH / 2) - RECT_WIDTH,
		y = (SCREEN_HEIGHT / 2) - RECT_HEIGHT,
	}
	state.score = 0
	state.frame = 0
	state.shot_cd = 0
}
