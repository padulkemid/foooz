package main

import rl "vendor:raylib"

// 2D point in screen space. Origin is top-left (raylib / most 2D APIs):
// +x right, +y down. `f32` so entities can drift by fractions of a pixel per
// frame (integer pixels would look steppy).
Position :: struct {
	x: f32,
	y: f32,
}

// Axis-aligned box in world space. Prefer this over loose x/y/w/h args so
// overlap helpers stay at ≤2 parameters.
Rect :: struct {
	pos:    Position,
	width:  f32,
	height: f32,
}

// Circle in world space (pickups). Paired with `Rect` for circle↔AABB tests.
Circle :: struct {
	pos:    Position,
	radius: f32,
}

// Player shot. Only needs a position — size/speed come from config constants
// when moving and drawing.
Projectile :: struct {
	pos: Position,
}

// Uncontrolled Orbit Pulse circle. Velocity is set once at spawn (cardinal or
// corner) and carries until the orb hits a Block or leaves the screen.
Orbit_Orb :: struct {
	pos:   Position,
	vel_x: f32,
	vel_y: f32,
}

// Which hostile Block this is — drives size, color, score, and (later) drops.
Block_Kind :: enum {
	Green,
	Violet,
	Beige,
}

// Drifting hostile rectangle. Kind chooses look + score; vel is assigned once
// at spawn and never clamped (leaving the screen is intended).
Block :: struct {
	kind:  Block_Kind,
	pos:   Position,
	vel_x: f32,
	vel_y: f32,
}

// Decorative background blob. No collision, no score — visual-only shared sky.
Cloud :: struct {
	pos:    Position,
	width:  i32,
	height: i32,
}

// Short-lived ring drawn where a Block died. `ttl` counts down in frames
// (≈ milliseconds / (1000/FPS)), then the effect is removed.
Hit_Effect :: struct {
	pos: Position,
	ttl: i32,
}

// Named run abilities. Stored as a bit_set so powers can stack.
Power_Up :: enum {
	Double_Shot,
	Orbit_Pulse,
}

Power_Ups :: bit_set[Power_Up]

// Collectible dropped by a Violet or Beige Block. `kind` chooses which power
// collecting it grants (and the circle tint). Scrolls with the run.
Pickup :: struct {
	kind: Power_Up,
	pos:  Position,
}

// All mutable gameplay data for one run. Lives inside `App_State.game` so Menu
// / Pause can keep the same allocations. Think "session model", not a Flutter
// widget state object — systems mutate it each frame by pointer (`^Game_State`).
Game_State :: struct {
	player:             Position,
	projectiles:        [dynamic]Projectile,
	orbit_orbs:         [dynamic]Orbit_Orb,
	blocks:             [dynamic]Block,
	clouds:             [dynamic]Cloud,
	hits:               [dynamic]Hit_Effect,
	pickups:            [dynamic]Pickup,
	power_ups:          Power_Ups,
	score:              i32,
	frame:              i32,
	shot_cd:            i32,
	green_kills:        i32,
	// Absolute green-kill targets for the next Violet / Beige. Never reset the
	// shared counter — each kind advances only its own target after it spawns.
	violet_threshold:   i32,
	beige_threshold:    i32,
	// Frames left on each timed power; 0 when that power is inactive.
	double_shot_ttl:    i32,
	orbit_pulse_ttl:    i32,
	// Frames until the next Orbit Pulse; 0 fires immediately while power is on.
	orbit_fire_cd:      i32,
	// Next pulse uses corner diagonals when true; cardinals when false.
	orbit_next_corner:  bool,
	drift_min:          f32,
	drift_max:          f32,
}

// Tint for a Pickup circle — matches the power it grants.
pickup_color :: proc(kind: Power_Up) -> rl.Color {
	switch kind {
	case .Double_Shot:
		return rl.VIOLET
	case .Orbit_Pulse:
		return rl.BEIGE
	}
	return rl.VIOLET
}

// Returns the Block's width in pixels for its kind.
block_width :: proc(kind: Block_Kind) -> f32 {
	switch kind {
	case .Green:
		return BLOCK_GREEN_WIDTH
	case .Violet:
		return BLOCK_VIOLET_WIDTH
	case .Beige:
		return BLOCK_BEIGE_WIDTH
	}
	return BLOCK_GREEN_WIDTH
}

// Returns the Block's height in pixels for its kind.
block_height :: proc(kind: Block_Kind) -> f32 {
	switch kind {
	case .Green:
		return BLOCK_GREEN_HEIGHT
	case .Violet:
		return BLOCK_VIOLET_HEIGHT
	case .Beige:
		return BLOCK_BEIGE_HEIGHT
	}
	return BLOCK_GREEN_HEIGHT
}

// Returns score awarded when this Block kind is destroyed.
block_score :: proc(kind: Block_Kind) -> i32 {
	switch kind {
	case .Green:
		return BLOCK_GREEN_SCORE
	case .Violet:
		return BLOCK_VIOLET_SCORE
	case .Beige:
		return BLOCK_BEIGE_SCORE
	}
	return BLOCK_GREEN_SCORE
}

// Returns the draw color for this Block kind.
block_color :: proc(kind: Block_Kind) -> rl.Color {
	switch kind {
	case .Green:
		return rl.GREEN
	case .Violet:
		return rl.VIOLET
	case .Beige:
		return rl.BEIGE
	}
	return rl.GREEN
}
