package main

// Tunables and UI copy for the whole game. Changing a number here is like
// editing a theme/config object — systems read these constants; they do not
// invent their own magic numbers.
//
// Speeds are in **pixels per frame** at `FPS` (60). So `RECT_MOVE_SPEED :: 10`
// ≈ 600 px/sec. Spawn intervals are in **frames**, not milliseconds
// (`90` frames ≈ 1.5s at 60 FPS).

WINDOW_TITLE :: "foooz"
VERSION_LABEL :: "v0.0.2-alpha"
MOVT_INFO :: "WASD or Arrows to move"
PROJ_INFO :: "Hold SPACE to shoot"
MENU_MAKER :: "by padulkemid"
SCORE :: "Score: %d"

MENU_TITLE :: "foooz"
MENU_START :: "Start Game"
MENU_QUIT :: "Quit"
MENU_HINT :: "W/S or UP/DOWN to select, SPACE or ENTER to confirm"
MENU_ESC_HINT :: "ESC to quit"

PAUSE_TITLE :: "Paused"
PAUSE_CONTINUE :: "Continue"
PAUSE_QUIT :: "Quit to Menu"
PAUSE_HINT :: "W/S or UP/DOWN to select, SPACE or ENTER to confirm"
PAUSE_ESC_HINT :: "ESC to continue"
PAUSE_OVERLAY_ALPHA :: 0.45


FPS :: 60
SCREEN_WIDTH :: 960
SCREEN_HEIGHT :: 540

UI_PADDING :: 12
UI_FONT_SMALL :: 14
UI_FONT_TITLE :: 56
UI_FONT_MENU :: 26

MENU_TITLE_Y :: 140
MENU_FIRST_OPTION_Y :: 280
MENU_OPTION_GAP :: 44
MENU_HINT_Y :: 440

RECT_WIDTH :: 50
RECT_HEIGHT :: 50
RECT_MOVE_SPEED :: 10

PROJECTILE_WIDTH :: 5
PROJECTILE_HEIGHT :: 20
PROJECTILE_SPEED :: 22
PROJECTILE_SHOT_COOLDOWN_FRAMES :: 7
PROJECTILE_DOUBLE_PAD :: 8

BLOCK_GREEN_WIDTH :: 40
BLOCK_GREEN_HEIGHT :: 40
BLOCK_GREEN_SCORE :: 10

BLOCK_VIOLET_WIDTH :: 50
BLOCK_VIOLET_HEIGHT :: 50
BLOCK_VIOLET_SCORE :: 20
// Added to each drift-axis magnitude after the normal band roll (sign kept).
BLOCK_VIOLET_DRIFT_BONUS :: 0.25

BLOCK_BEIGE_WIDTH :: 60
BLOCK_BEIGE_HEIGHT :: 60
BLOCK_BEIGE_SCORE :: 30
BLOCK_BEIGE_DRIFT_BONUS :: 0.35

BLOCK_DRIFT_SPEED_MIN :: 1.0
BLOCK_DRIFT_SPEED_MAX :: 2.5

// Blocks enter through a centred corridor instead of the whole width, and they
// bounce off its edges, so they stay in the play area while never stopping.
BLOCK_GATE_WIDTH :: 840
BLOCK_GATE_LEFT :: (SCREEN_WIDTH - BLOCK_GATE_WIDTH) / 2
BLOCK_GATE_RIGHT :: BLOCK_GATE_LEFT + BLOCK_GATE_WIDTH

// Extra headroom above the top edge so a spawn glides into view instead of
// popping in. `block_cleanup` must allow for this before reaping off the top.
BLOCK_SPAWN_MARGIN :: 80

BLOCK_DRIFT_SIDES :: [2]f32{-1, 1}
// `rl.GetRandomValue` only deals in integers, so drift speeds are drawn in
// hundredths and scaled back down.
BLOCK_DRIFT_SCALE :: 100

BLOCK_DRIFT_RAMP_EVERY_FRAMES :: 360
BLOCK_DRIFT_RAMP_STEP :: 0.1
BLOCK_DRIFT_RAMP_MIN_CAP :: 2.0
BLOCK_DRIFT_RAMP_MAX_CAP :: 4.0

// Violet cadence is rolled per cycle inside this inclusive band of green kills.
BLOCK_VIOLET_GREEN_KILLS_MIN :: 11
BLOCK_VIOLET_GREEN_KILLS_MAX :: 26

// Beige cadence is Violet's band shifted +2 — rarer. Both kinds read the same
// rising `green_kills` total; each stores an absolute target so one spawn cannot
// wipe the other's progress.
BLOCK_BEIGE_GREEN_KILLS_MIN :: 13
BLOCK_BEIGE_GREEN_KILLS_MAX :: 28

PICKUP_RADIUS :: 12

// Timed power durations at 60 FPS: Double Shot 8s, Orbit Pulse 6s.
POWER_DOUBLE_SHOT_DURATION_FRAMES :: 480
POWER_ORBIT_PULSE_DURATION_FRAMES :: 360

POWER_BAR_WIDTH :: 80
POWER_BAR_HEIGHT :: 6
POWER_BAR_GAP :: 4
POWER_BAR_TOP_PAD :: 4

// Black outlines so fills stay readable on the skyblue backdrop.
BLOCK_STROKE :: 2.0
PROJECTILE_STROKE :: 1.5

ORBIT_ORB_RADIUS :: 8
ORBIT_ORB_SPEED :: 30
ORBIT_PULSE_EVERY_FRAMES :: 12
// Diagonal component so corner pulses keep the same speed magnitude as cardinal.
ORBIT_ORB_DIAG_SPEED :: ORBIT_ORB_SPEED * 0.70710678

HIT_EFFECT_TTL :: 12
HIT_RING_INNER_RADIUS :: 4
HIT_RING_OUTER_RADIUS :: 6

CLOUD_WIDTH_MIN :: 50
CLOUD_WIDTH_MAX :: 90
CLOUD_HEIGHT_MIN :: 18
CLOUD_HEIGHT_MAX :: 38
CLOUD_SPAWN_EVERY_FRAMES :: 60

WORLD_SCROLL_SPEED :: 2

BLOCK_SPAWN_START_FRAMES :: 45
BLOCK_SPAWN_MIN_FRAMES :: 18
BLOCK_SPAWN_STEP_FRAMES :: 6
BLOCK_SPAWN_STEP_EVERY_FRAMES :: 360
