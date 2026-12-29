class_name HdRenderer
extends Node2D

const CORE_SCALE: float = 1080.0 / float(SwConstants.LOGICAL_HEIGHT) # 5.625
const CORE_X_OFFSET: float = (1920.0 - float(SwConstants.LOGICAL_WIDTH) * CORE_SCALE) * 0.5 # 240.0

var _session: SwGameSession = null
var _flora_textures: Dictionary = {}
var _flora_shadow_textures: Dictionary = {}
var _decal_textures: Array[Texture2D] = []
var _floor_tex: Texture2D = null
var _sabreman_walk_tex: Array[Texture2D] = []
var _sabreman_walk_n_tex: Array[Texture2D] = []
var _sabreman_walk_s_tex: Array[Texture2D] = []
var _sabreman_walk_ne_tex: Array[Texture2D] = []
var _sabreman_walk_se_tex: Array[Texture2D] = []
var _sabreman_atk_tex: Array[Texture2D] = []
var _sabreman_sit_tex: Texture2D = null
var _sabreman_dead_tex: Texture2D = null
var _nasty_tex_0: Array[Texture2D] = []
var _nasty_tex_1: Array[Texture2D] = []
var _fire_tex: Array[Texture2D] = []
var _orchid_tex: Array[Texture2D] = []
var _rhino_tex: Texture2D = null
var _tribesman_tex: Texture2D = null
var _wulf_tex: Texture2D = null
var _hippo_tex: Texture2D = null
var _guardian_tex: Texture2D = null
var _treasure_tex: Texture2D = null
var _extra_life_tex: Texture2D = null
var _amulet_tex: Array[Texture2D] = []
var _foliage_mat: ShaderMaterial = null

var _bg_canopy: Node2D
var _room_layer: Node2D
var _entity_layer: Node2D
var _flora_shadow_pool: Array[Sprite2D] = []
var _flora_pool: Array[Sprite2D] = []
var _decal_pool: Array[Sprite2D] = []
var _fire_light: PointLight2D
var _orchid_light: PointLight2D
var _sabreman_sprite: Sprite2D
var _sabreman_shadow: Sprite2D
var _sabreman_aura: Sprite2D
var _orchid_sprite: Sprite2D
var _amulet_sprites: Array[Sprite2D] = []
var _object_sprites: Array[Sprite2D] = []
var _nasty_sprites: Array[Sprite2D] = []
var _nasty_shadows: Array[Sprite2D] = []
var _immortal_sprites: Dictionary = {}
var _immortal_shadows: Dictionary = {}
var _pop_particles: CPUParticles2D
var _fireflies: CPUParticles2D
var _shadow_tex: Texture2D
var _radial_light_tex: Texture2D

var _cached_room: int = -1
var _glide_offset: Vector2 = Vector2.ZERO
var _glide_tween: Tween = null
var _shake_amp: float = 0.0
var _anim_clock: float = 0.0

func initialize(session: SwGameSession) -> void:
	_session = session
	_shadow_tex = _make_shadow_tex()
	_radial_light_tex = _make_radial_light_tex()
	_load_textures()
	_build_scene_tree()
	_session.room_changed.connect(_on_room_changed)
	_session.nasty_exploded.connect(func(_pts: int): _trigger_pop_burst(Color(0.95, 0.92, 0.65, 1.0)))
	_session.orchid_touched.connect(func(_eff: int): _trigger_pop_burst(Color(0.65, 0.95, 1.0, 1.0)))
	_session.beast_knockback.connect(func(): _shake_amp = 7.0)
	_session.player_died.connect(func(_l: int): _shake_amp = 10.0)

func _load_canvas_tex(stem: String) -> CanvasTexture:
	var albedo := load("res://assets/sprites/%s.png" % stem) as Texture2D
	var normal := load("res://assets/sprites/%s_n.png" % stem) as Texture2D
	if albedo == null:
		return null
	var ct := CanvasTexture.new()
	ct.diffuse_texture = albedo
	if normal != null:
		ct.normal_texture = normal
	return ct

func _load_textures() -> void:
	if _session == null:
		return
	_floor_tex = load("res://assets/sprites/forest_floor.png") as Texture2D
	for addr in _session.world.flora_blocks.keys():
		var ct := _load_canvas_tex("flora_%s" % addr)
		if ct != null:
			_flora_textures[addr] = ct
			_flora_shadow_textures[addr] = ct.diffuse_texture
	_decal_textures.clear()
	for i in range(6):
		var dt := load("res://assets/sprites/decal_%d.png" % i) as Texture2D
		if dt != null:
			_decal_textures.append(dt)

	_sabreman_walk_tex = [_load_canvas_tex("sabreman_walk1"), _load_canvas_tex("sabreman_walk2")]
	_sabreman_walk_n_tex = [_load_canvas_tex("sabreman_n_walk1"), _load_canvas_tex("sabreman_n_walk2")]
	_sabreman_walk_s_tex = [_load_canvas_tex("sabreman_s_walk1"), _load_canvas_tex("sabreman_s_walk2")]
	_sabreman_walk_ne_tex = [_load_canvas_tex("sabreman_ne_walk1"), _load_canvas_tex("sabreman_ne_walk2")]
	_sabreman_walk_se_tex = [_load_canvas_tex("sabreman_se_walk1"), _load_canvas_tex("sabreman_se_walk2")]
	_sabreman_atk_tex = [
		_load_canvas_tex("sabreman_attack_0"),
		_load_canvas_tex("sabreman_attack_1"),
		_load_canvas_tex("sabreman_attack_2"),
		_load_canvas_tex("sabreman_attack_3"),
	]
	_sabreman_sit_tex = _load_canvas_tex("sabreman_sit")
	_sabreman_dead_tex = _load_canvas_tex("sabreman_dead")
	_rhino_tex = _load_canvas_tex("rhino")
	_tribesman_tex = _load_canvas_tex("tribesman")
	_wulf_tex = _load_canvas_tex("wulf")
	_hippo_tex = _load_canvas_tex("hippo")
	_guardian_tex = _load_canvas_tex("guardian")
	_fire_tex = [_load_canvas_tex("fire"), _load_canvas_tex("fire_1"), _load_canvas_tex("fire_2")]
	_orchid_tex = [
		_load_canvas_tex("orchid_white"),
		_load_canvas_tex("orchid_cyan"),
		_load_canvas_tex("orchid_red"),
		_load_canvas_tex("orchid_purple"),
		_load_canvas_tex("orchid_yellow"),
	]
	_treasure_tex = _load_canvas_tex("treasure")
	_extra_life_tex = _load_canvas_tex("extra_life")
	_amulet_tex.clear()
	for i in range(4):
		_amulet_tex.append(_load_canvas_tex("amulet_%d" % i))
	_nasty_tex_0.clear()
	_nasty_tex_1.clear()
	for i in range(14):
		_nasty_tex_0.append(_load_canvas_tex("nasty_%d" % i))
		_nasty_tex_1.append(_load_canvas_tex("nasty_%d_1" % i))

func _build_scene_tree() -> void:
	var shader := load("res://core/shaders/foliage_sway.gdshader") as Shader
	if shader != null:
		_foliage_mat = ShaderMaterial.new()
		_foliage_mat.shader = shader

	# Widescreen nocturnal jungle canopy framing
	_bg_canopy = Node2D.new()
	add_child(_bg_canopy)

	# Warm jungle ambient light so organic cartoon colours pop while PointLight2D glows
	var mod := CanvasModulate.new()
	mod.color = Color(0.86, 0.90, 0.88, 1.0)
	add_child(mod)

	var playfield_root := Node2D.new()
	playfield_root.position = Vector2(CORE_X_OFFSET, 0.0)
	add_child(playfield_root)

	_room_layer = Node2D.new()
	playfield_root.add_child(_room_layer)
	if _floor_tex != null:
		var floor_sp := Sprite2D.new()
		floor_sp.centered = false
		floor_sp.texture = _floor_tex
		_room_layer.add_child(floor_sp)
	else:
		var bg := ColorRect.new()
		bg.color = Color(0.09, 0.13, 0.08, 1.0)
		bg.size = Vector2(1440, 1080)
		_room_layer.add_child(bg)

	_entity_layer = Node2D.new()
	playfield_root.add_child(_entity_layer)

	_orchid_sprite = Sprite2D.new()
	_orchid_sprite.scale = Vector2(0.85, 0.85)
	_entity_layer.add_child(_orchid_sprite)

	for i in range(4):
		var sp := Sprite2D.new()
		sp.texture = _amulet_tex[i] if i < _amulet_tex.size() else null
		sp.scale = Vector2(0.75, 0.75)
		sp.visible = false
		_entity_layer.add_child(sp)
		_amulet_sprites.append(sp)

	for _i in range(2):
		var osp := Sprite2D.new()
		osp.scale = Vector2(0.75, 0.75)
		osp.visible = false
		_entity_layer.add_child(osp)
		_object_sprites.append(osp)

	for _i in range(6):
		var nsh := Sprite2D.new()
		nsh.texture = _shadow_tex
		nsh.scale = Vector2(0.8, 0.45)
		nsh.visible = false
		_entity_layer.add_child(nsh)
		_nasty_shadows.append(nsh)
		var nsp := Sprite2D.new()
		nsp.scale = Vector2(0.85, 0.85)
		nsp.visible = false
		_entity_layer.add_child(nsp)
		_nasty_sprites.append(nsp)

	for idx in range(1, 12):
		var ish := Sprite2D.new()
		ish.texture = _shadow_tex
		ish.scale = Vector2(1.15, 0.55)
		ish.visible = false
		_entity_layer.add_child(ish)
		_immortal_shadows[idx] = ish
		var isp := Sprite2D.new()
		isp.visible = false
		_entity_layer.add_child(isp)
		_immortal_sprites[idx] = isp

	_sabreman_shadow = Sprite2D.new()
	_sabreman_shadow.texture = _shadow_tex
	_sabreman_shadow.scale = Vector2(0.95, 0.5)
	_entity_layer.add_child(_sabreman_shadow)

	_sabreman_aura = Sprite2D.new()
	_sabreman_aura.texture = _radial_light_tex
	_sabreman_aura.scale = Vector2(0.95, 0.95)
	_sabreman_aura.visible = false
	_entity_layer.add_child(_sabreman_aura)

	_sabreman_sprite = Sprite2D.new()
	_sabreman_sprite.scale = Vector2(0.95, 0.95)
	_entity_layer.add_child(_sabreman_sprite)

	_fireflies = CPUParticles2D.new()
	_fireflies.position = Vector2(720, 540)
	_fireflies.amount = 14
	_fireflies.lifetime = 4.5
	_fireflies.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_fireflies.emission_rect_extents = Vector2(640, 380)
	_fireflies.gravity = Vector2(0, -6)
	_fireflies.initial_velocity_min = 6.0
	_fireflies.initial_velocity_max = 18.0
	_fireflies.scale_amount_min = 3.0
	_fireflies.scale_amount_max = 5.5
	_fireflies.color = Color(0.88, 0.96, 0.45, 0.65)
	_entity_layer.add_child(_fireflies)

	_pop_particles = CPUParticles2D.new()
	_pop_particles.emitting = false
	_pop_particles.one_shot = true
	_pop_particles.explosiveness = 0.92
	_pop_particles.amount = 18
	_pop_particles.lifetime = 0.45
	_pop_particles.spread = 180.0
	_pop_particles.initial_velocity_min = 90.0
	_pop_particles.initial_velocity_max = 220.0
	_pop_particles.gravity = Vector2.ZERO
	_pop_particles.scale_amount_min = 5.0
	_pop_particles.scale_amount_max = 10.0
	_entity_layer.add_child(_pop_particles)

	_fire_light = PointLight2D.new()
	_fire_light.color = Color(1.0, 0.58, 0.18, 1.0)
	_fire_light.energy = 1.8
	_fire_light.texture_scale = 3.2
	_fire_light.texture = _radial_light_tex
	_fire_light.visible = false
	_entity_layer.add_child(_fire_light)

	_orchid_light = PointLight2D.new()
	_orchid_light.energy = 1.2
	_orchid_light.texture_scale = 2.0
	_orchid_light.texture = _radial_light_tex
	_orchid_light.visible = false
	_entity_layer.add_child(_orchid_light)

func _make_shadow_tex() -> GradientTexture2D:
	var gt := GradientTexture2D.new()
	gt.width = 64
	gt.height = 32
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	var grad := Gradient.new()
	grad.set_color(0, Color(0.02, 0.03, 0.02, 0.55))
	grad.set_color(1, Color(0.02, 0.03, 0.02, 0.0))
	gt.gradient = grad
	return gt

func _trigger_pop_burst(col: Color) -> void:
	if _pop_particles == null or _session == null:
		return
	_pop_particles.position = Vector2((_session.sabreman.actor.get_xf() + 7.0) * CORE_SCALE, (_session.sabreman.actor.get_yf() + 11.0) * CORE_SCALE)
	_pop_particles.color = col
	_pop_particles.restart()
	_pop_particles.emitting = true

func _make_radial_light_tex() -> GradientTexture2D:
	var gt := GradientTexture2D.new()
	gt.width = 128
	gt.height = 128
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 1))
	grad.set_color(1, Color(1, 1, 1, 0))
	gt.gradient = grad
	return gt

func _on_room_changed(_old_room: int, _new_room: int, edge_flag: int) -> void:
	if _glide_tween != null and _glide_tween.is_valid():
		_glide_tween.kill()
	var dir := Vector2.ZERO
	if (edge_flag & SwConstants.EdgeFlag.LEFT) != 0:
		dir.x = -120.0
	elif (edge_flag & SwConstants.EdgeFlag.RIGHT) != 0:
		dir.x = 120.0
	elif (edge_flag & SwConstants.EdgeFlag.TOP) != 0:
		dir.y = -90.0
	elif (edge_flag & SwConstants.EdgeFlag.BOTTOM) != 0:
		dir.y = 90.0
	_glide_offset = dir
	_glide_tween = create_tween()
	_glide_tween.tween_property(self, "_glide_offset", Vector2.ZERO, 0.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _get_pooled_flora_shadow(idx: int) -> Sprite2D:
	while _flora_shadow_pool.size() <= idx:
		var shadow := Sprite2D.new()
		shadow.centered = false
		shadow.scale = Vector2(CORE_SCALE / 6.0, CORE_SCALE / 6.0)
		shadow.modulate = Color(0.03, 0.05, 0.03, 0.45)
		_room_layer.add_child(shadow)
		_flora_shadow_pool.append(shadow)
	return _flora_shadow_pool[idx]

func _get_pooled_flora(idx: int) -> Sprite2D:
	while _flora_pool.size() <= idx:
		var sp := Sprite2D.new()
		sp.centered = false
		sp.scale = Vector2(CORE_SCALE / 6.0, CORE_SCALE / 6.0)
		if _foliage_mat != null:
			sp.material = _foliage_mat
		_room_layer.add_child(sp)
		_flora_pool.append(sp)
	return _flora_pool[idx]

func _get_pooled_decal(idx: int) -> Sprite2D:
	while _decal_pool.size() <= idx:
		var dsp := Sprite2D.new()
		_room_layer.add_child(dsp)
		_decal_pool.append(dsp)
	return _decal_pool[idx]

func _rebuild_room(room_id: int) -> void:
	var tid := _session.world.get_template_id(room_id)
	var stamps: Array = _session.world.room_templates[tid]
	var decal_rng := RandomNumberGenerator.new()
	decal_rng.seed = int(room_id) * 2654435761 + 1984
	var pad_offset := Vector2(18.0 * (CORE_SCALE / 6.0), 18.0 * (CORE_SCALE / 6.0))
	var f_idx := 0
	var d_idx := 0
	for stamp in stamps:
		var bg_addr := str(stamp["bg_addr"])
		var ct: Texture2D = _flora_textures.get(bg_addr, null)
		if ct == null:
			continue
		var pos := Vector2(float(stamp["x"]) * CORE_SCALE, float(stamp["y"]) * CORE_SCALE) - pad_offset
		# Soft mossy contact shadow under each flora cluster (diffuse-only to avoid normal lighting pass)
		var shadow := _get_pooled_flora_shadow(f_idx)
		shadow.texture = _flora_shadow_textures.get(bg_addr, ct)
		shadow.position = pos + Vector2(6.0, 10.0)
		shadow.visible = true

		var sp := _get_pooled_flora(f_idx)
		sp.texture = ct
		sp.position = pos
		var shade := decal_rng.randf_range(0.86, 1.08)
		sp.modulate = Color(shade * decal_rng.randf_range(0.95, 1.04), shade, shade * decal_rng.randf_range(0.92, 1.03), 1.0)
		sp.visible = true
		f_idx += 1

		# Scatter 1-2 unique botanical accent decals inside the flora block
		if not _decal_textures.is_empty() and decal_rng.randf() < 0.72:
			var blk: Dictionary = _session.world.flora_blocks.get(bg_addr, {})
			var bw := float(blk.get("width_px", 24)) * CORE_SCALE
			var bh := float(blk.get("height_px", 24)) * CORE_SCALE
			var d_count := 1 if bw < 160.0 else 2
			for _di in range(d_count):
				var dsp := _get_pooled_decal(d_idx)
				dsp.texture = _decal_textures[decal_rng.randi() % _decal_textures.size()]
				dsp.flip_h = decal_rng.randf() < 0.5
				var sc := decal_rng.randf_range(0.58, 0.88)
				dsp.scale = Vector2(sc, sc)
				dsp.rotation = decal_rng.randf_range(-0.35, 0.35)
				dsp.position = Vector2(
					float(stamp["x"]) * CORE_SCALE + decal_rng.randf_range(bw * 0.2, bw * 0.8),
					float(stamp["y"]) * CORE_SCALE + decal_rng.randf_range(bh * 0.2, bh * 0.8)
				)
				dsp.visible = true
				d_idx += 1

	for i in range(f_idx, _flora_shadow_pool.size()):
		_flora_shadow_pool[i].visible = false
	for i in range(f_idx, _flora_pool.size()):
		_flora_pool[i].visible = false
	for i in range(d_idx, _decal_pool.size()):
		_decal_pool[i].visible = false

func _process(delta: float) -> void:
	if not visible or _session == null:
		return
	_anim_clock += delta
	if _shake_amp > 0.1:
		_shake_amp = lerpf(_shake_amp, 0.0, minf(1.0, delta * 14.0))
	else:
		_shake_amp = 0.0
	var shake_vec := Vector2(randf_range(-_shake_amp, _shake_amp), randf_range(-_shake_amp, _shake_amp)) if _shake_amp > 0.0 else Vector2.ZERO

	var room_id := _session.sabreman.actor.room
	if room_id != _cached_room:
		_cached_room = room_id
		_rebuild_room(room_id)

	_room_layer.position = _glide_offset + shake_vec
	_entity_layer.position = _glide_offset + shake_vec

	# Sabreman
	var s := _session.sabreman
	var walk_f := s.anim_frame & 1
	var s_tex := _sabreman_walk_tex[walk_f]
	var s_flip := not s.actor.facing_right
	match s.facing_dir:
		SwSabremanSim.FacingDir.N:
			s_tex = _sabreman_walk_n_tex[walk_f]
			s_flip = false
		SwSabremanSim.FacingDir.S:
			s_tex = _sabreman_walk_s_tex[walk_f]
			s_flip = false
		SwSabremanSim.FacingDir.NE:
			s_tex = _sabreman_walk_ne_tex[walk_f]
			s_flip = false
		SwSabremanSim.FacingDir.NW:
			s_tex = _sabreman_walk_ne_tex[walk_f]
			s_flip = true
		SwSabremanSim.FacingDir.SE:
			s_tex = _sabreman_walk_se_tex[walk_f]
			s_flip = false
		SwSabremanSim.FacingDir.SW:
			s_tex = _sabreman_walk_se_tex[walk_f]
			s_flip = true
		SwSabremanSim.FacingDir.E:
			s_tex = _sabreman_walk_tex[walk_f]
			s_flip = false
		SwSabremanSim.FacingDir.W:
			s_tex = _sabreman_walk_tex[walk_f]
			s_flip = true
	var s_rot := 0.0
	var s_mod := Color.WHITE
	if s.life_state == SwSabremanSim.LifeState.HIT_FLYING or s.life_state == SwSabremanSim.LifeState.DEAD:
		s_flip = not s.actor.facing_right
		if s.hit_timer > 30:
			var fall_t := clampf(float(55 - s.hit_timer) / 25.0, 0.0, 1.0)
			s_rot = (-PI * 0.5 if s.hit_from_right else PI * 0.5) * fall_t
			s_mod = Color(1.0, 0.45, 0.45, 1.0)
		else:
			s_tex = _sabreman_dead_tex
			s_mod = Color(1.0, 0.72, 0.72, 1.0) if ((s.hit_timer & 4) == 0) else Color.WHITE
	elif s.is_attacking():
		s_flip = not s.actor.facing_right
		@warning_ignore("integer_division")
		var af := clampi((SwConstants.ATTACK_DURATION_TICKS - s.attack_timer) / 4, 0, 3)
		s_tex = _sabreman_atk_tex[af]
	elif s.life_state == SwSabremanSim.LifeState.YELLOW_SITTING:
		s_flip = not s.actor.facing_right
		s_tex = _sabreman_sit_tex
	_sabreman_sprite.texture = s_tex
	_sabreman_sprite.rotation = s_rot
	_sabreman_sprite.flip_h = s_flip
	_sabreman_sprite.position = Vector2((s.actor.get_xf() + 7.0) * CORE_SCALE, (s.actor.get_yf() + 11.0) * CORE_SCALE)
	_sabreman_sprite.visible = not s.is_respawn_blink_off()
	_sabreman_shadow.position = _sabreman_sprite.position + Vector2(0.0, 42.0)
	_sabreman_shadow.visible = _sabreman_sprite.visible
	_sabreman_sprite.modulate = s_mod
	if s.is_orchid_warning_white_phase() or s.orchid_state == SwConstants.OrchidEffectState.NONE:
		_sabreman_aura.visible = false
	else:
		_sabreman_aura.visible = true
		_sabreman_aura.position = _sabreman_sprite.position
		match s.orchid_state:
			SwConstants.OrchidEffectState.CYAN_TURBO_INVULN:
				_sabreman_aura.modulate = Color(0.25, 0.95, 1.0, 0.65)
			SwConstants.OrchidEffectState.RED_SLOW_INVULN:
				_sabreman_aura.modulate = Color(1.0, 0.25, 0.25, 0.65)
			SwConstants.OrchidEffectState.PURPLE_INVERT_INVULN:
				_sabreman_aura.modulate = Color(0.9, 0.3, 1.0, 0.65)
			SwConstants.OrchidEffectState.YELLOW_STUN_INVULN:
				_sabreman_aura.modulate = Color(1.0, 0.9, 0.2, 0.65)

	# Orchid
	var o := _session.orchid_actor
	if o.active and o.room == room_id:
		var ost := _session._get_active_orchid_state()
		var o_idx := 0
		var o_col := Color.WHITE
		match int(ost["colour"]):
			0x45:
				o_idx = 1
				o_col = Color(0.2, 0.9, 1.0)
			0x42:
				o_idx = 2
				o_col = Color(1.0, 0.25, 0.25)
			0x43:
				o_idx = 3
				o_col = Color(0.9, 0.3, 1.0)
			0x46:
				o_idx = 4
				o_col = Color(1.0, 0.9, 0.2)
		var bloom_scale := 0.35 + (float(ost["stage"]) / 7.0) * 0.55
		_orchid_sprite.texture = _orchid_tex[o_idx]
		_orchid_sprite.scale = Vector2(bloom_scale, bloom_scale)
		_orchid_sprite.position = Vector2((o.get_xf() + 7.5) * CORE_SCALE, (o.get_yf() + 7.5) * CORE_SCALE)
		_orchid_sprite.visible = true
		_orchid_light.visible = int(ost["stage"]) >= 5
		_orchid_light.position = _orchid_sprite.position
		_orchid_light.color = o_col
	else:
		_orchid_sprite.visible = false
		_orchid_light.visible = false

	# Amulets
	for i in range(4):
		var aa := _session.amulet_actors[i]
		var sp := _amulet_sprites[i]
		if aa.active and aa.room == room_id and (s.amulet_mask & (1 << i)) == 0:
			sp.visible = true
			sp.position = Vector2((aa.get_xf() + 6.0) * CORE_SCALE, (aa.get_yf() + 6.0) * CORE_SCALE)
		else:
			sp.visible = false

	# Treasures & Extra Life statues
	for i in range(2):
		var oa := _session.object_actors[i]
		var osp := _object_sprites[i]
		if oa.active and oa.room == room_id:
			osp.visible = true
			osp.texture = _extra_life_tex if oa.flags == 5 else _treasure_tex
			osp.position = Vector2((oa.get_xf() + 6.0) * CORE_SCALE, (oa.get_yf() + 6.0) * CORE_SCALE)
		else:
			osp.visible = false

	# Nasties (2-frame gait/wing cycle + drop shadow)
	var n_frame := int(_anim_clock * 7.0) & 1
	for i in range(6):
		var n := _session.nasties[i]
		var nsp := _nasty_sprites[i]
		var nsh := _nasty_shadows[i]
		if n.active and n.room == room_id:
			nsp.visible = true
			nsh.visible = true
			var sp_idx := n.species_id % 14
			nsp.texture = _nasty_tex_0[sp_idx] if n_frame == 0 else _nasty_tex_1[sp_idx]
			nsp.flip_h = not n.facing_right
			nsp.position = Vector2((n.get_xf() + 8.0) * CORE_SCALE, (n.get_yf() + 8.0) * CORE_SCALE)
			nsh.position = nsp.position + Vector2(0.0, 28.0)
		else:
			nsp.visible = false
			nsh.visible = false

	# Immortals + Fire light + drop shadow
	_fire_light.visible = false
	for idx in range(1, 12):
		var act := _session.immortals[idx]
		var isp: Sprite2D = _immortal_sprites[idx]
		var ish: Sprite2D = _immortal_shadows[idx]
		if not act.active or act.room != room_id:
			isp.visible = false
			ish.visible = false
			continue
		var itex := _rhino_tex
		match act.kind:
			SwActor.Kind.RHINO: itex = _rhino_tex
			SwActor.Kind.TRIBESMAN: itex = _tribesman_tex
			SwActor.Kind.FLAME:
				itex = _fire_tex[int(_anim_clock * 10.0) % 3]
				_fire_light.visible = true
				_fire_light.energy = 1.65 + 0.35 * sin(_anim_clock * 18.0)
				_fire_light.position = Vector2((act.get_xf() + 8.0) * CORE_SCALE, (act.get_yf() + 8.0) * CORE_SCALE)
			SwActor.Kind.WULF: itex = _wulf_tex
			SwActor.Kind.HIPPO: itex = _hippo_tex
			SwActor.Kind.GUARDIAN: itex = _guardian_tex
		isp.visible = true
		ish.visible = act.kind != SwActor.Kind.FLAME
		isp.texture = itex
		isp.flip_h = not act.facing_right
		isp.modulate = Color(1.0, 0.85, 0.25) if (act.kind == SwActor.Kind.TRIBESMAN and act.alert_flash) else Color.WHITE
		isp.position = Vector2((act.get_xf() + float(act.width_px) * 0.5) * CORE_SCALE, (act.get_yf() + float(act.height_px) * 0.5) * CORE_SCALE)
		ish.position = isp.position + Vector2(0.0, 36.0)
