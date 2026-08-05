package main

import "core:fmt"
import rl "vendor:raylib"

// Prints which OS the binary is running on. Handy sanity check at boot —
// not part of gameplay.
desktop_info :: proc() {
	fmt.printf("runs in %v\n", ODIN_OS)
}

// Program entry: open the raylib window, build the app state, then run the
// forever frame loop until the window should close.
//
// Think of this less like a Flutter `runApp` + widget tree and more like a
// classic game `while (running) { update; draw; }` — each iteration is one
// frame at `FPS`. The `switch app.screen` is a tiny screen-state machine
// (Menu / Playing / Pause); only one branch runs per frame.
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
			orbit_orbs = make([dynamic]Orbit_Orb),
			blocks = make([dynamic]Block),
			clouds = make([dynamic]Cloud),
			hits = make([dynamic]Hit_Effect),
			pickups = make([dynamic]Pickup),
			violet_threshold = BLOCK_VIOLET_GREEN_KILLS_MAX,
			beige_threshold = BLOCK_BEIGE_GREEN_KILLS_MAX,
			drift_min = BLOCK_DRIFT_SPEED_MIN,
			drift_max = BLOCK_DRIFT_SPEED_MAX,
		},
	}

	// Deferred arguments are evaluated at scope exit, so these free the arrays as
	// they are after growth, not the headers captured at construction time.
	// (`defer` ≈ try/finally cleanup; `[dynamic]T` ≈ growable ArrayList.)
	defer delete(app.game.projectiles)
	defer delete(app.game.orbit_orbs)
	defer delete(app.game.blocks)
	defer delete(app.game.clouds)
	defer delete(app.game.hits)
	defer delete(app.game.pickups)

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
