package main

import "core:fmt"
import rl "vendor:raylib"

// Prints the current operating system for quick runtime context.
desktop_info :: proc() {
	fmt.printf("runs in %v\n", ODIN_OS)
}

// Boots the window, initializes state containers, and runs the frame loop.
main :: proc() {
	rl.InitWindow(SCREEN_WIDTH, SCREEN_HEIGHT, WINDOW_TITLE)
	defer rl.CloseWindow()

	// ESC is owned by the screen layer (quit on menu, pause while playing).
	// Without this, raylib treats ESC as WindowShouldClose and the process exits.
	rl.SetExitKey(.KEY_NULL)

	desktop_info()
	rl.SetTargetFPS(FPS)

	app := App_State {
		screen = .Menu,
		selection = .Start,
		pause_selection = .Continue,
		game = Game_State {
			projectiles = make([dynamic]Projectile),
			enemies = make([dynamic]Enemy),
			clouds = make([dynamic]Cloud),
			hits = make([dynamic]Hit_Effect),
		},
	}

	// Deferred arguments are evaluated at scope exit, so these free the arrays as
	// they are after growth, not the headers captured at construction time.
	defer delete(app.game.projectiles)
	defer delete(app.game.enemies)
	defer delete(app.game.clouds)
	defer delete(app.game.hits)

	reset_game(&app.game)

	for !rl.WindowShouldClose() {
		switch app.screen {
		case .Menu:
			if run_menu_frame(&app) {
				return
			}
		case .Playing:
			run_playing_frame(&app)
		case .Pause:
			run_pause_frame(&app)
		}
	}
}
