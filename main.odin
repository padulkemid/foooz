package main

import "core:fmt"
import rl "vendor:raylib"

WINDOW_TITLE :: "foooz"
VERSION_LABEL :: "v0.0.1-alpha"

FPS :: 60
SCREEN_WIDTH :: 960
SCREEN_HEIGHT :: 540

UI_PADDING :: 10
UI_FONT_SMALL :: 12
UI_FONT_MEDIUM :: 16

RECT_WIDTH :: 50
RECT_HEIGHT :: 50
RECT_MOVE_SPEED :: 10

PROJECTILE_WIDTH :: 5
PROJECTILE_HEIGHT :: 20
PROJECTILE_SPEED :: 22
PROJECTILE_SHOT_COOLDOWN_FRAMES :: 7

ENEMY_WIDTH :: 40
ENEMY_HEIGHT :: 40
ENEMY_SCORE :: 10

CLOUD_WIDTH_MIN :: 50
CLOUD_WIDTH_MAX :: 90
CLOUD_HEIGHT_MIN :: 18
CLOUD_HEIGHT_MAX :: 38
CLOUD_SPAWN_EVERY_FRAMES :: 60

WORLD_SCROLL_SPEED :: 2

ENEMY_SPAWN_START_FRAMES :: 90
ENEMY_SPAWN_MIN_FRAMES :: 18
ENEMY_SPAWN_STEP_FRAMES :: 6
ENEMY_SPAWN_STEP_EVERY_FRAMES :: 360

Position :: struct {
	x: i32,
	y: i32,
}

Projectile :: struct {
	pos: Position,
}

Enemy :: struct {
	pos: Position,
}

Cloud :: struct {
	pos:    Position,
	width:  i32,
	height: i32,
}

Hit_Effect :: struct {
	pos: Position,
	ttl: i32,
}

Game_State :: struct {
	player:      Position,
	projectiles: [dynamic]Projectile,
	enemies:     [dynamic]Enemy,
	clouds:      [dynamic]Cloud,
	hits:        [dynamic]Hit_Effect,
	score:       i32,
	frame:       i32,
	shot_cd:     i32,
}

desktop_info :: proc() {
	fmt.printf("runs in %v\n", ODIN_OS)
}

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
