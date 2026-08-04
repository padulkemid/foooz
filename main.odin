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

	desktop_info()
	rl.SetTargetFPS(FPS)

	app := App_State {
		screen = .Menu,
		selection = .Start,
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
			switch menu_screen(&app) {
			case .Start:
				reset_game(&app.game)
				app.screen = .Playing
			case .Quit:
				return
			case .None:
			}

		case .Playing:
			game(&app.game)
		}
	}
}
