class_name SwConstants
extends RefCounted

const LOGICAL_WIDTH: int = 256
const LOGICAL_HEIGHT: int = 192
const HUD_TOP_Y: int = 39
const SUBPIXEL_SCALE: int = 16

const GRID_WIDTH: int = 16
const GRID_HEIGHT: int = 16
const TOTAL_ROOMS: int = 256
const TOTAL_TEMPLATES: int = 48

const START_ROOM: int = 0xA8
const GUARDIAN_ROOM: int = 0x88
const WULF_START_ROOM: int = 0xF6
const HIPPO_START_ROOM: int = 0x83

const SABREMAN_WIDTH: int = 14
const SABREMAN_HEIGHT: int = 22
const SWORD_REACH_W: int = 16
const SWORD_REACH_H: int = 12
const MODERN_SWORD_REACH_H: int = 18
const PICKUP_REACH: int = 12
const ORCHID_REACH: int = 15
const GUARDIAN_REACH_W: int = 15
const GUARDIAN_REACH_H: int = 23

const ACCEL_16TH: int = 7
const FRICTION_16TH: int = 1
const MAX_VEL_NORMAL: int = 24
const MAX_VEL_CYAN: int = 40
const MAX_VEL_RED: int = 12
const GUARDIAN_STEP_VX: int = 32

const ORCHID_DURATION_TICKS: int = 384 # 0xC0 * 2 frames
const ORCHID_WARNING_TICKS: int = 150  # ~3.0s warning before expiry
const YELLOW_SIT_TICKS: int = 192      # 0x60 * 2 frames
const ATTACK_DURATION_TICKS: int = 16
const TRANSITION_GRACE_TICKS: int = 15 # 300 ms at 50 Hz
const RESPAWN_GRACE_TICKS: int = 75    # 1.5 s at 50 Hz
const GLIDE_FREEZE_TICKS: int = 8      # 160 ms during camera glide
const FLAME_SPAWN_TICKS: int = 750     # ~15s idle before flame
const FLAME_VEL_INTERVAL: int = 64
const FLAME_SURVIVE_TICKS: int = 1500  # ~30s survival bonus
const MAX_NASTIES_IN_ROOM: int = 3     # Original $96BE = 3 nasties max per room
const NASTY_SPAWN_COOLDOWN_TICKS: int = 100
const NASTY_ROOM_ENTRY_DELAY_TICKS: int = 60
const NASTY_RESPAWN_DELAY_TICKS: int = 90

const SCORE_AMULET_PIECE: int = 7500
const SCORE_NASTY_MIN: int = 165
const SCORE_NASTY_MAX: int = 195
const SCORE_FLAME_SURVIVE: int = 195
const SCORE_TREASURE: int = 500

enum GameMode {
	CLASSIC_1984 = 0,
	REIMAGINED = 1,
}

enum OrchidEffectState {
	NONE = 0,
	CYAN_TURBO_INVULN = 1,
	RED_SLOW_INVULN = 2,
	PURPLE_INVERT_INVULN = 3,
	YELLOW_STUN_INVULN = 4,
}

enum EdgeFlag {
	NONE = 0,
	LEFT = 1,
	RIGHT = 2,
	TOP = 4,
	BOTTOM = 8,
}
