package main

// Runs one Playing-frame of the core loop in fixed order:
// input → simulate → collisions → draw world → draw HUD.
//
// This is the "service pipeline" for a single tick — not a reactive UI rebuild.
// Order matters: move things before you collide them, collide before you draw
// the results. Called only while `App_State.screen == .Playing`.
game :: proc(state: ^Game_State) {
	register_input(state)
	update_world(state)
	resolve_collisions(state)
	draw_world(state)
	draw_ui(state)
}
