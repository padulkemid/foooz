package main

import rl "vendor:raylib"

Screen :: enum {
	Menu,
	Playing,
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

// Wraps gameplay instead of extending it, so `Game_State` stays purely gameplay
// data and carries no screen or quit bookkeeping.
App_State :: struct {
	screen:    Screen,
	selection: Menu_Option,
	game:      Game_State,
}

// Steps the highlighted option by `delta`, wrapping around both ends.
// Written against `len(Menu_Option)` so a third entry needs no new logic here.
// Odin's `%` keeps the sign of the left operand, so the result is folded twice:
// once to land inside the range, once to force it positive for any `delta`.
next_option :: proc(current: Menu_Option, delta: int) -> Menu_Option {
	count := len(Menu_Option)
	return Menu_Option(((int(current) + delta) % count + count) % count)
}

// Reads menu navigation for one frame and reports the confirmed action.
// Returns `.None` while the player is still choosing.
menu_control :: proc(app: ^App_State) -> Menu_Action {
	if rl.IsKeyPressed(.S) || rl.IsKeyPressed(.DOWN) {
		app.selection = next_option(app.selection, 1)
	}

	if rl.IsKeyPressed(.W) || rl.IsKeyPressed(.UP) {
		app.selection = next_option(app.selection, -1)
	}

	if rl.IsKeyPressed(.SPACE) || rl.IsKeyPressed(.ENTER) {
		switch app.selection {
		case .Start:
			return .Start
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

// Draws the whole menu screen and owns its complete drawing pass.
draw_menu :: proc(app: ^App_State) {
	rl.BeginDrawing()
	defer rl.EndDrawing()

	rl.ClearBackground(rl.SKYBLUE)

	title_x := (SCREEN_WIDTH - rl.MeasureText(MENU_TITLE, UI_FONT_TITLE)) / 2
	hint_x := (SCREEN_WIDTH - rl.MeasureText(MENU_HINT, UI_FONT_SMALL)) / 2

	rl.DrawText(MENU_TITLE, title_x, MENU_TITLE_Y, UI_FONT_TITLE, rl.BLACK)

	draw_menu_option(MENU_START, MENU_FIRST_OPTION_Y, app.selection == .Start)
	draw_menu_option(
		MENU_QUIT,
		MENU_FIRST_OPTION_Y + MENU_OPTION_GAP,
		app.selection == .Quit,
	)

	rl.DrawText(MENU_HINT, hint_x, MENU_HINT_Y, UI_FONT_SMALL, rl.DARKGRAY)
	rl.DrawText(VERSION_LABEL, UI_PADDING, SCREEN_HEIGHT - UI_FONT_SMALL - UI_PADDING, UI_FONT_SMALL, rl.DARKGRAY)
}

// Runs one full menu frame: navigation first, then drawing.
menu_screen :: proc(app: ^App_State) -> Menu_Action {
	action := menu_control(app)
	draw_menu(app)

	return action
}

// Returns gameplay to a fresh run so every Start Game begins identically.
// Reuses the existing allocations by clearing rather than reallocating.
reset_game :: proc(state: ^Game_State) {
	clear(&state.projectiles)
	clear(&state.enemies)
	clear(&state.clouds)
	clear(&state.hits)

	state.player = Position {
		x = (SCREEN_WIDTH / 2) - RECT_WIDTH,
		y = (SCREEN_HEIGHT / 2) - RECT_HEIGHT,
	}
	state.score = 0
	state.frame = 0
	state.shot_cd = 0
}
