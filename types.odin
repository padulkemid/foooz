package main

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
