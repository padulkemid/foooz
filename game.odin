package main

// Runs one frame in gameplay order: input, update, collisions, render, UI.
game :: proc(state: ^Game_State) {
	register_input(state)
	update_world(state)
	resolve_collisions(state)
	draw_world(state)
	draw_ui(state)
}
