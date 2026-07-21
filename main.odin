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

	start := Position {
		x = (SCREEN_WIDTH / 2) - RECT_WIDTH,
		y = (SCREEN_HEIGHT / 2) - RECT_HEIGHT,
	}

	projectiles := make([dynamic]Projectile)
	defer delete(projectiles)
	enemies := make([dynamic]Enemy)
	defer delete(enemies)
	clouds := make([dynamic]Cloud)
	defer delete(clouds)
	hits := make([dynamic]Hit_Effect)
	defer delete(hits)

	state := Game_State {
		player      = start,
		projectiles = projectiles,
		enemies     = enemies,
		clouds      = clouds,
		hits        = hits,
		score       = 0,
		frame       = 0,
		shot_cd     = 0,
	}

	for !rl.WindowShouldClose() {
		game(&state)
	}
}
