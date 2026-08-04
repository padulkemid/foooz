package main

Position :: struct {
	x: f32,
	y: f32,
}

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
