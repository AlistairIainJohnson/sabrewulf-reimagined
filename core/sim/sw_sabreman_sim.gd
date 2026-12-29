class_name SwSabremanSim
extends RefCounted

enum LifeState {
	WALKING = 0,
	ATTACKING = 1,
	YELLOW_SITTING = 2,
	HIT_FLYING = 3,
	DEAD = 4,
}

enum FacingDir {
	E = 0,
	NE = 1,
	N = 2,
	NW = 3,
	W = 4,
	SW = 5,
	S = 6,
	SE = 7,
}

var actor: SwActor = SwActor.new()
var life_state: int = LifeState.WALKING
var facing_dir: int = FacingDir.E
var orchid_state: int = SwConstants.OrchidEffectState.NONE
var orchid_timer: int = 0
var attack_timer: int = 0
var hit_timer: int = 0
var hit_from_right: bool = false
var transition_grace_timer: int = 0
var nasty_spawn_cooldown: int = 0
var amulet_mask: int = 0
var anim_frame: int = 0
var walk_step_counter: int = 0
var has_moved_this_tick: bool = false
var invulnerable_cheat: bool = false
var modern_sword_forgiveness: bool = false

func reset_for_start(start_room: int = SwConstants.START_ROOM, px: int = 0x78, py: int = 0x70) -> void:
	actor.kind = SwActor.Kind.SABREMAN
	actor.active = true
	actor.room = start_room
	actor.width_px = SwConstants.SABREMAN_WIDTH
	actor.height_px = SwConstants.SABREMAN_HEIGHT
	actor.set_pos(px, py)
	actor.vx_16th = 0
	actor.vy_16th = 0
	actor.facing_right = true
	facing_dir = FacingDir.E
	life_state = LifeState.WALKING
	orchid_state = SwConstants.OrchidEffectState.NONE
	orchid_timer = 0
	attack_timer = 0
	hit_timer = 0
	transition_grace_timer = 0
	nasty_spawn_cooldown = 0
	anim_frame = 0

func is_invulnerable() -> bool:
	return invulnerable_cheat or orchid_state != SwConstants.OrchidEffectState.NONE or transition_grace_timer > 0 or life_state == LifeState.HIT_FLYING or life_state == LifeState.DEAD

func is_respawn_blink_off() -> bool:
	return transition_grace_timer > SwConstants.TRANSITION_GRACE_TICKS and (transition_grace_timer & 4) == 0

func is_attacking() -> bool:
	return life_state == LifeState.ATTACKING and attack_timer > 0

func is_orchid_warning_white_phase() -> bool:
	return orchid_state != SwConstants.OrchidEffectState.NONE and orchid_timer > 0 and orchid_timer <= SwConstants.ORCHID_WARNING_TICKS and (orchid_timer & 8) == 0

func get_sword_rect() -> Rect2i:
	var sx := actor.get_x()
	var reach_h := SwConstants.MODERN_SWORD_REACH_H if modern_sword_forgiveness else SwConstants.SWORD_REACH_H
	var sy := actor.get_y() + (2 if modern_sword_forgiveness else 4)
	if actor.facing_right:
		return Rect2i(sx + actor.width_px, sy, SwConstants.SWORD_REACH_W, reach_h)
	return Rect2i(sx - SwConstants.SWORD_REACH_W, sy, SwConstants.SWORD_REACH_W, reach_h)

func get_hurtbox_rect() -> Rect2i:
	return Rect2i(actor.get_x() + 1, actor.get_y() + 2, actor.width_px - 2, actor.height_px - 4)

func apply_orchid(effect: int) -> void:
	if effect == SwConstants.OrchidEffectState.NONE:
		orchid_state = SwConstants.OrchidEffectState.NONE
		orchid_timer = 0
		if life_state == LifeState.YELLOW_SITTING:
			life_state = LifeState.WALKING
		return
	orchid_state = effect
	if effect == SwConstants.OrchidEffectState.YELLOW_STUN_INVULN:
		orchid_timer = SwConstants.YELLOW_SIT_TICKS
		life_state = LifeState.YELLOW_SITTING
		actor.vx_16th = 0
		actor.vy_16th = 0
	else:
		orchid_timer = SwConstants.ORCHID_DURATION_TICKS

func trigger_hit(from_right: bool) -> void:
	if is_invulnerable():
		return
	life_state = LifeState.HIT_FLYING
	hit_timer = 55
	hit_from_right = from_right
	attack_timer = 0
	actor.vx_16th = -20 if from_right else 20
	actor.vy_16th = -26

## Steps Sabreman for one 50 Hz tick. Returns edge_flags if crossing room border.
func step(input_dir: Vector2i, want_attack: bool, colliders: Array[Rect2i], corner_slide: bool) -> int:
	has_moved_this_tick = false
	if transition_grace_timer > 0:
		transition_grace_timer -= 1

	if orchid_timer > 0:
		orchid_timer -= 1
		if orchid_timer == 0:
			orchid_state = SwConstants.OrchidEffectState.NONE
			if life_state == LifeState.YELLOW_SITTING:
				life_state = LifeState.WALKING

	if life_state == LifeState.DEAD:
		return SwConstants.EdgeFlag.NONE

	if life_state == LifeState.HIT_FLYING:
		hit_timer -= 1
		if hit_timer > 30:
			actor.vy_16th = mini(actor.vy_16th + 2, 28)
			actor.step_velocity()
			var max_x := SwConstants.LOGICAL_WIDTH - actor.width_px
			var max_y := SwConstants.LOGICAL_HEIGHT - 1 - actor.height_px
			var cx := clampi(actor.get_x(), 0, max_x)
			var cy := clampi(actor.get_y(), SwConstants.HUD_TOP_Y + 1, max_y)
			if cx != actor.get_x() or cy != actor.get_y():
				actor.set_pos(cx, cy)
		elif hit_timer == 30:
			actor.vx_16th = 0
			actor.vy_16th = 0
		if hit_timer <= 0:
			life_state = LifeState.DEAD
		return SwConstants.EdgeFlag.NONE

	if life_state == LifeState.YELLOW_SITTING:
		return SwConstants.EdgeFlag.NONE

	# Purple orchid inverts directional inputs (XOR %00001111 at $AF19)
	var dir := input_dir
	if orchid_state == SwConstants.OrchidEffectState.PURPLE_INVERT_INVULN:
		dir = Vector2i(-dir.x, -dir.y)
	_update_facing_dir(dir)

	if life_state == LifeState.ATTACKING:
		attack_timer -= 1
		if attack_timer <= 0:
			life_state = LifeState.WALKING
	elif want_attack and orchid_state == SwConstants.OrchidEffectState.NONE:
		life_state = LifeState.ATTACKING
		attack_timer = SwConstants.ATTACK_DURATION_TICKS

	var max_vel := SwConstants.MAX_VEL_NORMAL
	if orchid_state == SwConstants.OrchidEffectState.CYAN_TURBO_INVULN:
		max_vel = SwConstants.MAX_VEL_CYAN
	elif orchid_state == SwConstants.OrchidEffectState.RED_SLOW_INVULN:
		max_vel = SwConstants.MAX_VEL_RED

	# In Reimagined Mode (corner_slide=true), respond crisply on frame 1 with zero mushy ice-skating lag
	if corner_slide:
		if dir.x != 0:
			actor.vx_16th = dir.x * max_vel
			actor.facing_right = dir.x > 0
		else:
			actor.vx_16th = 0
		if dir.y != 0:
			actor.vy_16th = dir.y * max_vel
		else:
			actor.vy_16th = 0
	else:
		# Classic 1984 acceleration with immediate >= 1px impulse on fresh press
		if dir.x != 0:
			if actor.vx_16th == 0 or signi(actor.vx_16th) != dir.x:
				actor.vx_16th = dir.x * mini(max_vel, 16)
			else:
				actor.vx_16th = clampi(actor.vx_16th + dir.x * SwConstants.ACCEL_16TH, -max_vel, max_vel)
			actor.facing_right = dir.x > 0
		else:
			actor.vx_16th = _apply_friction(actor.vx_16th)

		if dir.y != 0:
			if actor.vy_16th == 0 or signi(actor.vy_16th) != dir.y:
				actor.vy_16th = dir.y * mini(max_vel, 16)
			else:
				actor.vy_16th = clampi(actor.vy_16th + dir.y * SwConstants.ACCEL_16TH, -max_vel, max_vel)
		else:
			actor.vy_16th = _apply_friction(actor.vy_16th)

	var old_x := actor.get_x()
	var old_y := actor.get_y()
	var raw_edge := actor.step_velocity()
	var new_x := actor.get_x()
	var new_y := actor.get_y()

	var resolved := SwCollision.resolve_move(old_x, old_y, new_x, new_y, actor.width_px, actor.height_px, colliders, corner_slide)
	if resolved.x != new_x:
		actor.sub_x = resolved.x * SwConstants.SUBPIXEL_SCALE
		actor.vx_16th = 0
	if resolved.y != new_y:
		actor.sub_y = resolved.y * SwConstants.SUBPIXEL_SCALE
		actor.vy_16th = 0

	var edge_flags: int = SwConstants.EdgeFlag.NONE
	if (raw_edge & SwConstants.EdgeFlag.LEFT) != 0 and resolved.x <= 0:
		edge_flags |= SwConstants.EdgeFlag.LEFT
	if (raw_edge & SwConstants.EdgeFlag.RIGHT) != 0 and resolved.x >= SwConstants.LOGICAL_WIDTH - actor.width_px:
		edge_flags |= SwConstants.EdgeFlag.RIGHT
	if (raw_edge & SwConstants.EdgeFlag.TOP) != 0 and resolved.y <= SwConstants.HUD_TOP_Y:
		edge_flags |= SwConstants.EdgeFlag.TOP
	if (raw_edge & SwConstants.EdgeFlag.BOTTOM) != 0 and resolved.y >= SwConstants.LOGICAL_HEIGHT - actor.height_px:
		edge_flags |= SwConstants.EdgeFlag.BOTTOM

	if resolved.x != old_x or resolved.y != old_y:
		has_moved_this_tick = true
		walk_step_counter += 1
		if walk_step_counter % 4 == 0:
			anim_frame = (anim_frame + 1) & 3

	return edge_flags

func _update_facing_dir(dir: Vector2i) -> void:
	var sx := signi(dir.x)
	var sy := signi(dir.y)
	if sx == 0 and sy == 0:
		return
	if sx > 0 and sy == 0:
		facing_dir = FacingDir.E
	elif sx > 0 and sy < 0:
		facing_dir = FacingDir.NE
	elif sx == 0 and sy < 0:
		facing_dir = FacingDir.N
	elif sx < 0 and sy < 0:
		facing_dir = FacingDir.NW
	elif sx < 0 and sy == 0:
		facing_dir = FacingDir.W
	elif sx < 0 and sy > 0:
		facing_dir = FacingDir.SW
	elif sx == 0 and sy > 0:
		facing_dir = FacingDir.S
	else:
		facing_dir = FacingDir.SE

func _apply_friction(v: int) -> int:
	if v > 0:
		return maxi(0, v - SwConstants.FRICTION_16TH)
	if v < 0:
		return mini(0, v + SwConstants.FRICTION_16TH)
	return 0
