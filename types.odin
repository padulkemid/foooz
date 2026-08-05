package main

// 2D point in screen space. Origin is top-left (raylib / most 2D APIs):
// +x right, +y down. `f32` so entities can drift by fractions of a pixel per
// frame (integer pixels would look steppy).
Position :: struct {
	x: f32,
	y: f32,
}

// Player shot. Only needs a position — size/speed come from config constants
// when moving and drawing.
Projectile :: struct {
	pos: Position,
}

Enemy :: struct {
	pos:   Position,
	// Per-enemy drift assigned once at spawn, in pixels per frame on both axes.
	// Never clamped, so an enemy that reaches an edge keeps going and leaves the
	// screen. Sub-pixel values are the reason `Position` is `f32`.
	vel_x: f32,
	vel_y: f32,
}

// Decorative background blob. No collision, no score — visual-only shared sky.
Cloud :: struct {
	pos:    Position,
	width:  i32,
	height: i32,
}

// Short-lived ring drawn where an enemy died. `ttl` counts down in frames
// (≈ milliseconds / (1000/FPS)), then the effect is removed.
Hit_Effect :: struct {
	pos: Position,
	ttl: i32,
}

// All mutable gameplay data for one run. Lives inside `App_State.game` so Menu
// / Pause can keep the same allocations. Think "session model", not a Flutter
// widget state object — systems mutate it each frame by pointer (`^Game_State`).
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
