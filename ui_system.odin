package main

import rl "vendor:raylib"

// Draws one power-duration bar: empty track plus a shrinking fill from the left.
Power_Bar_Draw :: struct {
	x:       i32,
	y:       i32,
	ttl:     i32,
	max_ttl: i32,
	color:   rl.Color,
}

// Paints a single power bar. Fill width is proportional to remaining TTL.
draw_power_bar :: proc(bar: Power_Bar_Draw) {
	rl.DrawRectangle(bar.x, bar.y, POWER_BAR_WIDTH, POWER_BAR_HEIGHT, rl.DARKGRAY)

	if bar.max_ttl <= 0 || bar.ttl <= 0 {
		return
	}

	fill := i32((f32(bar.ttl) / f32(bar.max_ttl)) * f32(POWER_BAR_WIDTH))
	if fill < 1 {
		fill = 1
	}

	rl.DrawRectangle(bar.x, bar.y, fill, POWER_BAR_HEIGHT, bar.color)
}

// Stacks active power bars under the score (Double Shot above Orbit Pulse).
draw_power_bars :: proc(state: ^Game_State, score_x: i32) {
	bar_x := score_x
	if bar_x + POWER_BAR_WIDTH > SCREEN_WIDTH - UI_PADDING {
		bar_x = SCREEN_WIDTH - UI_PADDING - POWER_BAR_WIDTH
	}

	bar_y: i32 = UI_PADDING + UI_FONT_SMALL + POWER_BAR_TOP_PAD

	if .Double_Shot in state.power_ups {
		draw_power_bar(Power_Bar_Draw{
			x       = bar_x,
			y       = bar_y,
			ttl     = state.double_shot_ttl,
			max_ttl = POWER_DOUBLE_SHOT_DURATION_FRAMES,
			color   = rl.VIOLET,
		})
		bar_y += POWER_BAR_HEIGHT + POWER_BAR_GAP
	}

	if .Orbit_Pulse in state.power_ups {
		draw_power_bar(Power_Bar_Draw{
			x       = bar_x,
			y       = bar_y,
			ttl     = state.orbit_pulse_ttl,
			max_ttl = POWER_ORBIT_PULSE_DURATION_FRAMES,
			color   = rl.BEIGE,
		})
	}
}

// Draws the in-game HUD (controls, score, power bars, maker, version) into the
// open draw pass. Does not call `EndDrawing` — pause reuses this over a frozen world.
draw_hud :: proc(state: ^Game_State) {
	score_label := rl.TextFormat(SCORE, state.score)
	score_x := SCREEN_WIDTH - rl.MeasureText(score_label, UI_FONT_SMALL) - UI_PADDING
	maker_y: i32 = SCREEN_HEIGHT - (UI_FONT_SMALL * 2) - UI_PADDING
	version_y: i32 = SCREEN_HEIGHT - UI_FONT_SMALL - UI_PADDING

	rl.DrawText(MOVT_INFO, UI_PADDING, UI_PADDING, UI_FONT_SMALL, rl.BLACK)
	rl.DrawText(PROJ_INFO, UI_PADDING, UI_PADDING + 16, UI_FONT_SMALL, rl.BLACK)
	rl.DrawText(score_label, score_x, UI_PADDING, UI_FONT_SMALL, rl.BLACK)
	draw_power_bars(state, score_x)
	rl.DrawText(MAKER, UI_PADDING, maker_y, UI_FONT_SMALL, rl.BLACK)
	rl.DrawText(VERSION_LABEL, UI_PADDING, version_y, UI_FONT_SMALL, rl.DARKGRAY)
}

// Draws the Playing HUD and closes the frame's drawing pass (`EndDrawing`).
// Pair with `draw_world`, which opened `BeginDrawing`.
draw_ui :: proc(state: ^Game_State) {
	draw_hud(state)
	rl.EndDrawing()
}
