extends Node2D

const W := 720.0
const H := 1280.0
const PLAYER_RADIUS := 19.0
const PLAYER_SPEED := 760.0
const LASER_WIDTH := 92.0
const ENERGY_COLOR := Color(0.20, 0.95, 1.0)
const PAUSE_RECT := Rect2(548.0, 24.0, 148.0, 92.0)
const PLAY_RECT := Rect2(150.0, 640.0, 420.0, 82.0)
const RESUME_RECT := Rect2(150.0, 620.0, 420.0, 88.0)
const RESTART_RECT := Rect2(150.0, 730.0, 420.0, 82.0)
const HOME_RECT := Rect2(150.0, 930.0, 420.0, 82.0)
const SETTINGS_RECT := Rect2(150.0, 745.0, 420.0, 82.0)
const SETTINGS_HIT_RECT := Rect2(120.0, 725.0, 480.0, 122.0)
const SOUND_RECT := Rect2(150.0, 500.0, 420.0, 82.0)
const SOUND_SWITCH_RECT := Rect2(455.0, 522.0, 82.0, 38.0)
const SOUND_SWITCH_HIT_RECT := Rect2(420.0, 475.0, 160.0, 132.0)
const SKIN_CORE_RECT := Rect2(18.0, 780.0, 158.0, 88.0)
const SKIN_ROCKET_RECT := Rect2(194.0, 780.0, 158.0, 88.0)
const SKIN_CAR_RECT := Rect2(370.0, 780.0, 158.0, 88.0)
const SKIN_UFO_RECT := Rect2(546.0, 780.0, 158.0, 88.0)
const MISSIONS_RECT := Rect2(150.0, 850.0, 420.0, 82.0)
const SHOP_RECT := Rect2(150.0, 955.0, 420.0, 82.0)
const MISSION_HOME_RECT := Rect2(150.0, 1080.0, 420.0, 82.0)
const MISSION_CLAIM_RECTS := [Rect2(500.0, 498.0, 170.0, 76.0), Rect2(500.0, 638.0, 170.0, 76.0), Rect2(500.0, 778.0, 170.0, 76.0)]
const SHOP_TABS := [Rect2(20.0, 420.0, 128.0, 58.0), Rect2(160.0, 420.0, 128.0, 58.0), Rect2(300.0, 420.0, 128.0, 58.0), Rect2(440.0, 420.0, 128.0, 58.0), Rect2(580.0, 420.0, 120.0, 58.0)]
const SHOP_ITEM_RECTS := [Rect2(42.0, 520.0, 636.0, 142.0), Rect2(42.0, 680.0, 636.0, 142.0), Rect2(42.0, 840.0, 636.0, 142.0)]
const SHOP_PREV_RECT := Rect2(190.0, 1000.0, 130.0, 58.0)
const SHOP_NEXT_RECT := Rect2(400.0, 1000.0, 130.0, 58.0)
const SHOP_HOME_RECT := Rect2(150.0, 1100.0, 420.0, 82.0)
const CORE_COLOR := Color(1.0, 0.62, 0.16)
const CORE_GLOW := Color(1.0, 0.42, 0.08, 0.16)

var player := Vector2(W * 0.5, H * 0.72)
var target := Vector2(W * 0.5, H * 0.72)
var hazards: Array[Dictionary] = []
var energy_orbs: Array[Dictionary] = []
var super_orbs: Array[Dictionary] = []
var laser_debris: Array[Dictionary] = []
var laser_flash := 0.0
var next_super_score := 500
var next_crystal_reward_score := 150
var elapsed := 0.0
var score := 0
var best := 0
var combo := 0
var combo_timer := 0.0
var spawn_clock := 0.0
var energy_clock := 0.0
var grace_remaining := 0.0
var game_state := "menu" # menu, settings, playing, paused, game_over
var dragging := false
var active_touch_id := -1
var language := "en"
var ui_font: Font
var pickup_sound: AudioStreamWAV
var pickup_player: AudioStreamPlayer
var laser_sound: AudioStreamWAV
var laser_player: AudioStreamPlayer
var destruction_sound: AudioStreamWAV
var destruction_player: AudioStreamPlayer
var music_player: AudioStreamPlayer
var sound_switch_button: Button
var player_skin := 0
var sound_enabled := true
const dark_theme := true
var recent_scores: Array[int] = []
var coins := 0
var unlocked_skins: Array[int] = [0, 1, 2, 3]
var shop_category := 0
var shop_page := 0
var selected_world := 0
var selected_trail := 0
var selected_burst := 0
var selected_hud := 0
var owned_cosmetics: Array[String] = ["skin_0", "skin_1", "skin_2", "skin_3", "skin_4", "skin_5", "skin_6", "world_0", "trail_0", "burst_0", "hud_0"]
var mission_progress: Array[int] = [0, 0, 0]
var mission_claimed: Array[bool] = [false, false, false]
var run_energy_collected := 0
var run_laser_cleared := 0
var ability_timer := 0.0
var ability_cooldown := 0.0
var shield_charges := 0
var ability_crystal_bonus := false
var cosmetic_time := 0.0

func _ready() -> void:
	language = "ru" if OS.get_locale_language() == "ru" else "en"
	ui_font = ThemeDB.fallback_font
	_load_stats()
	_start_background_music()
	_set_master_audio_muted(not sound_enabled)
	pickup_sound = _build_pickup_sound()
	pickup_player = AudioStreamPlayer.new()
	pickup_player.name = "PickupSound"
	pickup_player.volume_db = -5.0
	add_child(pickup_player)
	laser_sound = _build_laser_sound()
	laser_player = AudioStreamPlayer.new()
	laser_player.name = "LaserSound"
	laser_player.volume_db = -2.0
	laser_player.stream = laser_sound
	add_child(laser_player)
	destruction_sound = _build_destruction_sound()
	destruction_player = AudioStreamPlayer.new()
	destruction_player.name = "LaserImpactSound"
	destruction_player.volume_db = -4.0
	destruction_player.stream = destruction_sound
	add_child(destruction_player)
	_create_sound_switch_button()
	queue_redraw()

func _create_sound_switch_button() -> void:
	# Use a real Godot Control for Android hit testing instead of relying on
	# manually transformed touch coordinates in the custom _draw() interface.
	sound_switch_button = Button.new()
	sound_switch_button.name = "SoundSwitchButton"
	sound_switch_button.position = SOUND_SWITCH_HIT_RECT.position
	sound_switch_button.size = SOUND_SWITCH_HIT_RECT.size
	sound_switch_button.flat = true
	sound_switch_button.focus_mode = Control.FOCUS_NONE
	sound_switch_button.mouse_filter = Control.MOUSE_FILTER_STOP
	for style_name in ["normal", "hover", "pressed", "focus", "disabled"]:
		sound_switch_button.add_theme_stylebox_override(style_name, StyleBoxEmpty.new())
	sound_switch_button.pressed.connect(_on_sound_switch_pressed)
	sound_switch_button.visible = false
	add_child(sound_switch_button)

func _on_sound_switch_pressed() -> void:
	if game_state != "settings":
		return
	_set_sound_enabled(not sound_enabled)
	print("VECTOR_SOUND_CONTROL_PRESSED enabled=", sound_enabled)
	queue_redraw()

func _start_background_music() -> void:
	var music_stream := _build_background_music()
	if music_stream == null:
		push_warning("Vector background music could not be initialized.")
		return
	music_player = AudioStreamPlayer.new()
	music_player.name = "BackgroundMusic"
	music_player.stream = music_stream
	music_player.volume_db = -17.0
	add_child(music_player)
	music_player.play()
	music_player.stream_paused = not sound_enabled
	print("VECTOR_MUSIC_PLAYBACK_STATE=", music_player.playing)

func _build_background_music() -> AudioStreamWAV:
	# A small original synth loop is generated locally: no network, permissions,
	# external audio plugin, or imported media is required at app startup.
	const SAMPLE_RATE := 11025
	const TEMPO := 118.0
	const BEATS := 16.0
	var sample_count := int(SAMPLE_RATE * BEATS * 60.0 / TEMPO)
	var samples := PackedByteArray()
	samples.resize(sample_count * 2)
	var roots := [57.0, 53.0, 60.0, 55.0]
	var arp := [12.0, 16.0, 19.0, 23.0, 19.0, 16.0, 14.0, 7.0]
	for i in range(sample_count):
		var t := float(i) / float(SAMPLE_RATE)
		var beat_position := t * TEMPO / 60.0
		var bar_index := int(floor(beat_position / 4.0)) % 4
		var root: float = float(roots[bar_index])
		var bass_hz := 440.0 * pow(2.0, (root - 12.0 - 69.0) / 12.0)
		var pad_hz := 440.0 * pow(2.0, (root + 12.0 - 69.0) / 12.0)
		var step_index := int(floor(beat_position * 2.0)) % 8
		var melody_midi: float = root + 12.0 + float(arp[step_index])
		var melody_hz := 440.0 * pow(2.0, (melody_midi - 69.0) / 12.0)
		var step_phase := fposmod(beat_position * 2.0, 1.0)
		var pluck_envelope := exp(-step_phase * 5.0)
		var beat_phase := fposmod(beat_position, 1.0)
		var bass_envelope := 0.72 + 0.28 * exp(-beat_phase * 3.0)
		var value := 0.18 * sin(TAU * bass_hz * t) * bass_envelope
		value += 0.055 * sin(TAU * pad_hz * t + 0.35 * sin(TAU * 0.22 * t))
		value += 0.095 * (sin(TAU * melody_hz * t) + 0.22 * sin(TAU * melody_hz * 2.01 * t)) * pluck_envelope
		value = clampf(value, -0.92, 0.92)
		samples.encode_s16(i * 2, int(value * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.data = samples
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = sample_count
	return stream

func _build_pickup_sound() -> AudioStreamWAV:
	# Short original liquid "blup" synthesized locally.
	const SAMPLE_RATE := 22050
	const DURATION := 0.19
	var count := int(SAMPLE_RATE * DURATION)
	var samples := PackedByteArray()
	samples.resize(count * 2)
	for i in range(count):
		var t := float(i) / float(SAMPLE_RATE)
		var progress := t / DURATION
		# Two soft descending resonances make the pickup read as a clear liquid "blup".
		var frequency := 560.0 - 310.0 * progress + 34.0 * sin(TAU * 8.0 * t)
		var envelope := pow(1.0 - progress, 2.0)
		var bubble := sin(TAU * frequency * t) * 0.68
		bubble += sin(TAU * (frequency * 1.92) * t + 0.25) * 0.22
		bubble += sin(TAU * (frequency * 2.65) * t) * 0.10
		var value := bubble * envelope * 0.62
		samples.encode_s16(i * 2, int(clampf(value, -0.95, 0.95) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.data = samples
	return stream

func _play_pickup_sound() -> void:
	if not sound_enabled or pickup_player == null or pickup_sound == null:
		return
	pickup_player.stream = pickup_sound
	pickup_player.play()

func _build_laser_sound() -> AudioStreamWAV:
	# Original VECTOR sci-fi laser: compressed ignition click, rising power
	# whine, bright electrical discharge, descending beam tone and sub tail.
	const SAMPLE_RATE := 22050
	const DURATION := 1.08
	var count := int(SAMPLE_RATE * DURATION)
	var samples := PackedByteArray()
	samples.resize(count * 2)
	for i in range(count):
		var t := float(i) / float(SAMPLE_RATE)
		var ignition := exp(-pow((t - 0.035) / 0.022, 2.0))
		var charge := exp(-pow((t - 0.19) / 0.105, 2.0))
		var discharge := clampf((t - 0.25) * 18.0, 0.0, 1.0) * exp(-maxf(0.0, t - 0.28) * 3.9)
		var tail := exp(-maxf(0.0, t - 0.72) * 8.5)
		var sweep := 1780.0 - 1160.0 * clampf((t - 0.24) / 0.56, 0.0, 1.0)
		var vibrato := 1.0 + 0.018 * sin(TAU * 31.0 * t)
		var phase := TAU * sweep * t * vibrato
		var focused_tone := sin(phase) * 0.48
		focused_tone += sin(phase * 2.02 + 0.4) * 0.19
		focused_tone += sin(phase * 3.97) * 0.08
		var charge_whine := sin(TAU * (520.0 + 1700.0 * t) * t) * charge * 0.25
		var electric_noise := (randf_range(-1.0, 1.0) * 0.7 + sin(TAU * 3920.0 * t) * 0.3) * discharge
		var sub_punch := sin(TAU * (104.0 - 34.0 * t) * t) * exp(-t * 13.0)
		var resonant_tail := (sin(TAU * 286.0 * t + sin(TAU * 13.0 * t) * 1.4) + 0.35 * sin(TAU * 574.0 * t)) * tail
		var click := sin(TAU * 118.0 * t) * ignition
		var value := click * 0.34 + sub_punch * 0.38 + charge_whine + focused_tone * discharge * 0.62 + electric_noise * 0.12 + resonant_tail * 0.17
		value = clampf(value * 0.88, -0.96, 0.96)
		samples.encode_s16(i * 2, int(value * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.data = samples
	return stream

func _play_laser_sound() -> void:
	if not sound_enabled or laser_player == null or laser_sound == null:
		return
	laser_player.stop()
	laser_player.play()

func _build_destruction_sound() -> AudioStreamWAV:
	# Punchy impact followed by metallic, glass-like fragments scattering.
	const SAMPLE_RATE := 22050
	const DURATION := 0.46
	var count := int(SAMPLE_RATE * DURATION)
	var samples := PackedByteArray()
	samples.resize(count * 2)
	for i in range(count):
		var t := float(i) / float(SAMPLE_RATE)
		var progress := t / DURATION
		var thump := sin(TAU * (118.0 - 45.0 * progress) * t) * exp(-t * 20.0) * 0.58
		var burst_env := exp(-maxf(0.0, t - 0.035) * 9.0) * clampf(t * 40.0, 0.0, 1.0)
		var noise := randf_range(-1.0, 1.0) * burst_env * 0.48
		var shard_freq := 1450.0 + 850.0 * sin(TAU * 4.0 * t)
		var shards := (sin(TAU * shard_freq * t) * 0.6 + sin(TAU * 2470.0 * t) * 0.25) * exp(-maxf(0.0, t - 0.055) * 12.0)
		var value := thump + noise + shards * 0.22
		samples.encode_s16(i * 2, int(clampf(value, -0.95, 0.95) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.data = samples
	return stream

func _play_destruction_sound() -> void:
	if not sound_enabled or destruction_player == null:
		return
	destruction_player.stop()
	destruction_player.play()

func _set_master_audio_muted(muted: bool) -> void:
	# Resolve the Master bus by name instead of assuming its array index.
	var master_bus := AudioServer.get_bus_index("Master")
	if master_bus >= 0:
		AudioServer.set_bus_mute(master_bus, muted)

func _set_sound_enabled(enabled: bool) -> void:
	sound_enabled = enabled
	_set_master_audio_muted(not enabled)
	if music_player != null:
		music_player.stream_paused = not enabled
		if enabled and not music_player.playing:
			music_player.play()
	if not enabled:
		if pickup_player != null:
			pickup_player.stop()
		if laser_player != null:
			laser_player.stop()
		if destruction_player != null:
			destruction_player.stop()
	_save_stats()
	print("VECTOR_AUDIO_ENABLED=", sound_enabled)

func _load_stats() -> void:
	var cfg := ConfigFile.new()
	if cfg.load("user://vector.cfg") == OK:
		best = int(cfg.get_value("stats", "best", 0))
		sound_enabled = bool(cfg.get_value("settings", "sound", true))
		player_skin = clampi(int(cfg.get_value("settings", "player_skin", 0)), 0, 16)
		recent_scores = []
		for value in cfg.get_value("stats", "recent", []):
			recent_scores.append(int(value))
		coins = maxi(0, int(cfg.get_value("wallet", "coins", 0)))
		shield_charges = maxi(0, int(cfg.get_value("wallet", "shield_charges", 0)))
		unlocked_skins = [0, 1, 2, 3]
		for value in cfg.get_value("wallet", "unlocked_skins", [0, 1, 2, 3]):
			var skin_id := int(value)
			if skin_id >= 0 and skin_id <= 16 and not unlocked_skins.has(skin_id):
				unlocked_skins.append(skin_id)
		player_skin = clampi(int(cfg.get_value("settings", "player_skin", player_skin)), 0, 16)
		selected_world = clampi(int(cfg.get_value("cosmetics", "world", 0)), 0, 9)
		selected_trail = clampi(int(cfg.get_value("cosmetics", "trail", 0)), 0, 9)
		selected_burst = clampi(int(cfg.get_value("cosmetics", "burst", 0)), 0, 9)
		selected_hud = clampi(int(cfg.get_value("cosmetics", "hud", 0)), 0, 9)
		owned_cosmetics = cfg.get_value("cosmetics", "owned", owned_cosmetics)
		var saved_progress = cfg.get_value("missions", "progress", [0, 0, 0])
		var saved_claimed = cfg.get_value("missions", "claimed", [false, false, false])
		for i in range(3):
			if i < saved_progress.size():
				mission_progress[i] = maxi(0, int(saved_progress[i]))
			if i < saved_claimed.size():
				mission_claimed[i] = bool(saved_claimed[i])

func _save_stats() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("stats", "best", best)
	cfg.set_value("settings", "sound", sound_enabled)
	cfg.set_value("settings", "player_skin", player_skin)
	cfg.set_value("stats", "recent", recent_scores.slice(0, 5))
	cfg.set_value("wallet", "coins", coins)
	cfg.set_value("wallet", "unlocked_skins", unlocked_skins)
	cfg.set_value("cosmetics", "owned", owned_cosmetics)
	cfg.set_value("cosmetics", "world", selected_world)
	cfg.set_value("cosmetics", "trail", selected_trail)
	cfg.set_value("cosmetics", "burst", selected_burst)
	cfg.set_value("cosmetics", "hud", selected_hud)
	cfg.set_value("wallet", "shield_charges", shield_charges)
	cfg.set_value("missions", "progress", mission_progress)
	cfg.set_value("missions", "claimed", mission_claimed)
	cfg.save("user://vector.cfg")

func _start_game() -> void:
	player = Vector2(W * 0.5, H * 0.73)
	target = player
	run_energy_collected = 0
	run_laser_cleared = 0
	hazards.clear()
	energy_orbs.clear()
	super_orbs.clear()
	laser_debris.clear()
	laser_flash = 0.0
	next_super_score = 500
	next_crystal_reward_score = 150
	ability_timer = 0.0
	ability_cooldown = 0.0
	ability_crystal_bonus = false
	elapsed = 0.0
	score = 0
	combo = 0
	combo_timer = 0.0
	spawn_clock = 1.25
	energy_clock = 2.4
	grace_remaining = 1.8
	game_state = "playing"
	dragging = false
	active_touch_id = -1
	queue_redraw()

func _process(delta: float) -> void:
	cosmetic_time += delta
	if game_state == "shop":
		queue_redraw()
	if sound_switch_button != null:
		sound_switch_button.visible = game_state == "settings"
	if game_state != "playing":
		return
	elapsed += delta
	grace_remaining = maxf(0.0, grace_remaining - delta)
	combo_timer = maxf(0.0, combo_timer - delta)
	if combo_timer <= 0.0:
		combo = 0
	laser_flash = maxf(0.0, laser_flash - delta)
	if score >= next_super_score and super_orbs.is_empty():
		_spawn_super_orb()
		next_super_score += 500
	# Keep the controlled core above the finger so the thumb never hides it.
	var direction := target - player
	if direction.length() > 2.0:
		player += direction.normalized() * minf(direction.length(), PLAYER_SPEED * delta)
	player.x = clampf(player.x, 42.0, W - 42.0)
	player.y = clampf(player.y, 240.0, H - 170.0)

	spawn_clock -= delta
	if spawn_clock <= 0.0:
		_spawn_pattern()
		spawn_clock = maxf(0.43, 1.05 - elapsed * 0.009) * randf_range(0.82, 1.18)
	energy_clock -= delta
	if energy_clock <= 0.0:
		_spawn_energy()
		energy_clock = randf_range(2.0, 3.0)

	# Survival points plus a temporary combo multiplier reward risky collections.
	if int(elapsed * 2.0) > int((elapsed - delta) * 2.0):
		score += 1 + combo
		_award_score_crystals()
		_update_mission_progress(0, score)
	# Laser debris is visual-only: fragments fly away from the beam and fade out.
	for i in range(laser_debris.size() - 1, -1, -1):
		var fragment: Dictionary = laser_debris[i]
		fragment.position += fragment.velocity * delta
		fragment.rotation = float(fragment.rotation) + float(fragment.spin) * delta
		fragment.life = float(fragment.life) - delta
		if float(fragment.life) <= 0.0:
			laser_debris.remove_at(i)
		else:
			laser_debris[i] = fragment

	# Difficulty rises every 500 points; existing and newly spawned hazards speed up together.
	var difficulty_multiplier := _difficulty_multiplier()
	if ability_timer > 0.0:
		ability_timer = maxf(0.0, ability_timer - delta)
	if ability_cooldown > 0.0:
		ability_cooldown = maxf(0.0, ability_cooldown - delta)
	if player_skin == 6 and ability_timer > 0.0:
		difficulty_multiplier = 0.0
	elif player_skin == 2 and ability_timer > 0.0:
		difficulty_multiplier *= 0.48
	# Move hazards first. Shards retain their base velocity while movement scales with difficulty.
	for i in range(hazards.size() - 1, -1, -1):
		var h: Dictionary = hazards[i]
		if h.shape == "shard" or h.shape == "star" or h.shape == "diamond":
			var moving_velocity: Vector2 = h.get("velocity", Vector2(0.0, float(h.speed)))
			h.position += moving_velocity * delta * difficulty_multiplier
			if h.position.x < 48.0 or h.position.x > W - 48.0:
				moving_velocity.x = -moving_velocity.x
				h.position.x = clampf(h.position.x, 48.0, W - 48.0)
			h.velocity = moving_velocity
		else:
			h.position.y += float(h.speed) * delta * difficulty_multiplier
		hazards[i] = h
	if laser_flash > 0.0:
		_clear_laser_path()
	_resolve_shard_collisions()
	for i in range(hazards.size() - 1, -1, -1):
		var h: Dictionary = hazards[i]
		if grace_remaining <= 0.0 and not (player_skin == 0 and ability_timer > 0.0) and not (player_skin == 5 and ability_timer > 0.0) and _player_hits_hazard(h):
			if shield_charges > 0:
				shield_charges -= 1
				grace_remaining = 1.35
				_save_stats()
				_play_destruction_sound()
			else:
				_end_game()
				return
		if h.position.y > H + 100.0 or h.position.x < -160.0 or h.position.x > W + 160.0:
			hazards.remove_at(i)

	# Energy orbs are solid bodies too: they bounce off obstacle faces instead of
	# passing through them. Their vertical speed is preserved unless they hit a
	# horizontal face.
	for i in range(super_orbs.size() - 1, -1, -1):
		var super_orb: Dictionary = super_orbs[i]
		super_orb.position.y += float(super_orb.speed) * delta
		super_orbs[i] = super_orb
		if player.distance_to(super_orb.position) < PLAYER_RADIUS + 25.5:
			_activate_skin_ability()
			super_orbs.remove_at(i)
			continue
		if super_orb.position.y > H + 45.0:
			super_orbs.remove_at(i)

	for i in range(energy_orbs.size() - 1, -1, -1):
		var orb: Dictionary = energy_orbs[i]
		var orb_velocity: Vector2 = orb.get("velocity", Vector2(0.0, float(orb.speed)))
		if player_skin == 3 and ability_timer > 0.0:
			orb_velocity = orb_velocity.lerp((player - orb.position).normalized() * 420.0, minf(delta * 2.2, 1.0))
		var next_position: Vector2 = orb.position + orb_velocity * delta
		for h in hazards:
			var normal := _circle_aabb_normal(next_position, 17.0, h.position, h.size)
			if normal != Vector2.ZERO:
				next_position += normal * 2.0
				var obstacle_velocity := Vector2(0.0, float(h.speed))
				if h.shape == "shard":
					obstacle_velocity = h.velocity
				var relative_velocity := orb_velocity - obstacle_velocity
				if relative_velocity.dot(normal) < 0.0:
					relative_velocity = relative_velocity.bounce(normal) * 0.72
					orb_velocity = relative_velocity + obstacle_velocity
		orb.position = next_position
		orb.velocity = orb_velocity
		energy_orbs[i] = orb
		if player.distance_to(orb.position) < PLAYER_RADIUS + 18.0:
			combo += 1
			run_energy_collected += 1
			_update_mission_progress(1, run_energy_collected)
			combo_timer = 4.0
			score += 15 * combo
			_award_score_crystals()
			_play_pickup_sound()
			energy_orbs.remove_at(i)
			continue
		if orb.position.y > H + 40.0:
			energy_orbs.remove_at(i)
	queue_redraw()

func _spawn_pattern() -> void:
	# Faster obstacle stream; difficulty still scales at each 500-point milestone.
	var speed := randf_range(390.0, 485.0) + elapsed * 3.2
	var kind := randi_range(0, 4)
	if kind == 0:
		var width := randf_range(80.0, 145.0)
		var x := randf_range(65.0 + width * 0.5, W - 65.0 - width * 0.5)
		_add_hazard(Vector2(x, -70.0), Vector2(width, randf_range(28.0, 48.0)), speed, "bar")
	elif kind == 1:
		var gap_center := randf_range(190.0, 530.0)
		var gap := randf_range(150.0, 205.0)
		var left_width := maxf(45.0, gap_center - gap * 0.5)
		var right_start := gap_center + gap * 0.5
		_add_hazard(Vector2(left_width * 0.5, -62.0), Vector2(left_width, 34.0), speed * 0.96, "block")
		var right_width := W - right_start
		_add_hazard(Vector2(right_start + right_width * 0.5, -62.0), Vector2(right_width, 34.0), speed * 0.96, "block")
	elif kind == 2:
		var x := randf_range(100.0, W - 100.0)
		_add_hazard(Vector2(x, -75.0), Vector2(118.0, 82.0), speed * 0.94, "triangle")
	elif kind == 3:
		var x := randf_range(90.0, W - 90.0)
		_add_hazard(Vector2(x, -70.0), Vector2(76.0, 76.0), speed * 1.02, "diamond")
	else:
		var x := randf_range(90.0, W - 90.0)
		_add_hazard(Vector2(x, -70.0), Vector2(88.0, 88.0), speed, "star")
	if elapsed > 12.0 and randf() < 0.55:
		var x2 := randf_range(75.0, W - 75.0)
		_add_hazard(Vector2(x2, -230.0), Vector2(72.0, 58.0), speed * 1.12, "shard")

func _add_hazard(pos: Vector2, size: Vector2, speed: float, shape: String) -> void:
	var hazard := {"position": pos, "size": size, "speed": speed, "shape": shape}
	if shape == "shard" or shape == "star" or shape == "diamond":
		# Polygon obstacles drift sideways and bounce from other polygon obstacles.
		hazard["velocity"] = Vector2(randf_range(-155.0, 155.0), speed * randf_range(0.92, 1.08))
	hazards.append(hazard)

func _spawn_energy() -> void:
	energy_orbs.append({
		"position": Vector2(randf_range(55.0, W - 55.0), -35.0),
		"speed": randf_range(250.0, 320.0),
		"velocity": Vector2(0.0, randf_range(250.0, 320.0))
	})

func _spawn_super_orb() -> void:
	super_orbs.append({
		"position": Vector2(randf_range(90.0, W - 90.0), -42.0),
		"speed": randf_range(230.0, 285.0)
	})

func _activate_skin_ability() -> void:
	ability_timer = 4.0
	ability_cooldown = 8.0
	match player_skin:
		0: # Core: protective energy shield.
			ability_timer = 4.0
		1: # Rocket: focused laser barrage.
			laser_flash = 3.0
			_clear_laser_path()
		2: # Racing car: slows the obstacle field.
			ability_timer = 5.0
		3: # UFO: magnetic field pulls energy orbs in.
			ability_timer = 6.0
		4: # Violet crystal: doubles score-crystal rewards for a short time.
			ability_timer = 8.0
			ability_crystal_bonus = true
		5: # Golden comet: brief high-speed invulnerability.
			ability_timer = 2.8
			grace_remaining = maxf(grace_remaining, 2.8)
		6: # Matrix: freezes the hazard field.
			ability_timer = 2.4
	if player_skin == 1:
		_play_laser_sound()
	queue_redraw()

func _fire_super_laser() -> void:
	# Compatibility wrapper for older calls.
	_activate_skin_ability()

func _clear_laser_path() -> void:
	var cleared := 0
	for i in range(hazards.size() - 1, -1, -1):
		var hazard: Dictionary = hazards[i]
		# The beam travels forward (up-screen) from the player and clears its full width.
		if float(hazard.position.y) >= player.y:
			continue
		var center: Vector2 = hazard.position
		var half: Vector2 = hazard.size * 0.5
		if absf(center.x - player.x) > LASER_WIDTH * 0.5 + half.x:
			continue
		cleared += 1
		var shard_count := 6
		for piece in range(shard_count):
			var angle := TAU * float(piece) / float(shard_count) + randf_range(-0.22, 0.22)
			var direction := Vector2(cos(angle), sin(angle))
			laser_debris.append({
				"position": center + Vector2(randf_range(-half.x * 0.45, half.x * 0.45), randf_range(-half.y * 0.45, half.y * 0.45)),
				"velocity": direction * randf_range(150.0, 390.0) + Vector2(0.0, -100.0),
				"rotation": randf_range(0.0, TAU),
				"spin": randf_range(-9.0, 9.0),
				"life": randf_range(0.42, 0.78),
				"size": randf_range(5.0, 12.0)
			})
		hazards.remove_at(i)
	if cleared > 0:
		run_laser_cleared += cleared
		_update_mission_progress(2, run_laser_cleared)
		score += cleared * 10
		combo += cleared
		combo_timer = 4.0
		_play_destruction_sound()
		print("VECTOR_SUPER_LASER_CLEARED=", cleared)

func _resolve_shard_collisions() -> void:
	# Stars, diamonds and shards are dynamic bodies. Resolve each pair once,
	# separating them before reflecting relative velocity to avoid tunnelling.
	for i in range(hazards.size()):
		var moving: Dictionary = hazards[i]
		if not ["shard", "star", "diamond"].has(str(moving.shape)):
			continue
		var velocity: Vector2 = moving.get("velocity", Vector2(0.0, float(moving.get("speed", 0.0))))
		for j in range(hazards.size()):
			if i == j:
				continue
			var other: Dictionary = hazards[j]
			var other_is_dynamic := ["shard", "star", "diamond"].has(str(other.shape))
			if other_is_dynamic and j < i:
				continue
			var overlap_x := (float(moving.size.x) + float(other.size.x)) * 0.5 - absf(moving.position.x - other.position.x)
			var overlap_y := (float(moving.size.y) + float(other.size.y)) * 0.5 - absf(moving.position.y - other.position.y)
			if overlap_x <= 0.0 or overlap_y <= 0.0:
				continue
			var normal := Vector2.ZERO
			if overlap_x < overlap_y:
				normal.x = signf(moving.position.x - other.position.x)
				if is_zero_approx(normal.x):
					normal.x = -signf(velocity.x) if not is_zero_approx(velocity.x) else 1.0
				moving.position.x += normal.x * (overlap_x + 0.5)
			else:
				normal.y = signf(moving.position.y - other.position.y)
				if is_zero_approx(normal.y):
					normal.y = -1.0
				moving.position.y += normal.y * (overlap_y + 0.5)
			var other_velocity := Vector2.ZERO
			if other_is_dynamic:
				other_velocity = other.get("velocity", Vector2(0.0, float(other.get("speed", 0.0))))
			else:
				other_velocity.y = float(other.get("speed", 0.0))
			var relative := velocity - other_velocity
			if relative.dot(normal) < 0.0:
				velocity = relative.bounce(normal) * 0.86 + other_velocity
				if other_is_dynamic:
					var other_relative: Vector2 = other_velocity - velocity
					other.velocity = other_relative.bounce(-normal) * 0.86 + velocity
					hazards[j] = other
		moving.velocity = velocity
		hazards[i] = moving

func _circle_aabb_normal(circle: Vector2, radius: float, rect_center: Vector2, rect_size: Vector2) -> Vector2:
	var half := rect_size * 0.5
	var nearest := Vector2(
		clampf(circle.x, rect_center.x - half.x, rect_center.x + half.x),
		clampf(circle.y, rect_center.y - half.y, rect_center.y + half.y)
	)
	var offset := circle - nearest
	if offset.length_squared() > radius * radius:
		return Vector2.ZERO
	if offset.length_squared() > 0.0001:
		return offset.normalized()
	var distances := [
		absf(circle.x - (rect_center.x - half.x)),
		absf((rect_center.x + half.x) - circle.x),
		absf(circle.y - (rect_center.y - half.y)),
		absf((rect_center.y + half.y) - circle.y)
	]
	var side: int = distances.find(distances.min())
	match side:
		0: return Vector2.LEFT
		1: return Vector2.RIGHT
		2: return Vector2.UP
		_: return Vector2.DOWN

func _player_hits_hazard(hazard: Dictionary) -> bool:
	var p: Vector2 = hazard.position
	var size: Vector2 = hazard.size
	var shape: String = hazard.shape
	# Collision follows the exact visible polygon, not the rectangular spawn bounds.
	return _circle_polygon_hit(player, PLAYER_RADIUS, _hazard_polygon(p, size, shape, int(score / 1000) % 4))

func _circle_polygon_hit(circle: Vector2, radius: float, polygon: PackedVector2Array) -> bool:
	if Geometry2D.is_point_in_polygon(circle, polygon):
		return true
	for i in range(polygon.size()):
		var a: Vector2 = polygon[i]
		var b: Vector2 = polygon[(i + 1) % polygon.size()]
		var edge := b - a
		var t := clampf((circle - a).dot(edge) / maxf(edge.length_squared(), 0.0001), 0.0, 1.0)
		var closest := a + edge * t
		if circle.distance_squared_to(closest) <= radius * radius:
			return true
	return false

func _circle_rect_hit(circle: Vector2, radius: float, rect_center: Vector2, rect_size: Vector2) -> bool:
	# Inclusive tangency: the run ends on the first frame the visible player rim touches a hazard.
	var nearest := Vector2(clampf(circle.x, rect_center.x - rect_size.x * 0.5, rect_center.x + rect_size.x * 0.5), clampf(circle.y, rect_center.y - rect_size.y * 0.5, rect_center.y + rect_size.y * 0.5))
	return circle.distance_squared_to(nearest) <= radius * radius

func _difficulty_multiplier() -> float:
	var level := int(score / 500)
	return minf(1.0 + float(level) * 0.12, 2.2)

func _current_hazard_color() -> Color:
	var palettes: Array[Color] = [
		Color(1.0, 0.22, 0.38), # crimson
		Color(1.0, 0.55, 0.12), # amber
		Color(0.72, 0.35, 1.0), # violet
		Color(0.12, 0.88, 0.62), # emerald
		Color(0.20, 0.62, 1.0) # electric blue
	]
	var palette_index := int(score / 1000) % palettes.size()
	return palettes[palette_index]

func _end_game() -> void:
	_update_mission_progress(0, score)
	game_state = "game_over"
	dragging = false
	active_touch_id = -1
	recent_scores.push_front(score)
	if recent_scores.size() > 5:
		recent_scores.resize(5)
	if score > best:
		best = score
	_save_stats()
	queue_redraw()

func _input_local_position(input_event: InputEvent) -> Vector2:
	# Let Godot convert the original event into this CanvasItem's local space.
	# This handles Android touch coordinates and canvas stretch consistently.
	var local_event := make_input_local(input_event)
	if local_event is InputEventScreenTouch:
		return (local_event as InputEventScreenTouch).position
	if local_event is InputEventScreenDrag:
		return (local_event as InputEventScreenDrag).position
	if local_event is InputEventMouseButton:
		return (local_event as InputEventMouseButton).position
	if local_event is InputEventMouseMotion:
		return (local_event as InputEventMouseMotion).position
	return Vector2.ZERO

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			if active_touch_id == -1:
				active_touch_id = touch.index
				_handle_press(_input_local_position(touch))
		else:
			if touch.index == active_touch_id:
				active_touch_id = -1
				dragging = false
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if dragging and game_state == "playing" and drag.index == active_touch_id:
			_set_target(_input_local_position(drag))
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var click := event as InputEventMouseButton
		if click.pressed:
			_handle_press(_input_local_position(click))
		else:
			dragging = false
			active_touch_id = -1
	elif event is InputEventMouseMotion and dragging and game_state == "playing":
		_set_target(_input_local_position(event))

func _pause_game() -> void:
	if game_state != "playing":
		return
	game_state = "paused"
	dragging = false
	active_touch_id = -1
	queue_redraw()

func _resume_game() -> void:
	if game_state != "paused":
		return
	game_state = "playing"
	dragging = false
	active_touch_id = -1
	grace_remaining = maxf(grace_remaining, 0.65)
	queue_redraw()

func _set_target(pointer: Vector2) -> void:
	target = Vector2(pointer.x, pointer.y - 135.0)
	target.x = clampf(target.x, 42.0, W - 42.0)
	target.y = clampf(target.y, 250.0, H - 175.0)

func _handle_press(position: Vector2) -> void:
	if game_state == "menu":
		# Dedicated, enlarged settings hit target; keep it separate from Play.
		if SETTINGS_HIT_RECT.has_point(position) or SETTINGS_RECT.grow(34.0).has_point(position):
			game_state = "settings"
			print("VECTOR_SETTINGS_OPENED")
		elif PLAY_RECT.has_point(position):
			_start_game()
		elif MISSIONS_RECT.has_point(position):
			game_state = "missions"
		elif SHOP_RECT.has_point(position):
			game_state = "shop"
		queue_redraw()
		return
	if game_state == "missions":
		for i in range(3):
			if MISSION_CLAIM_RECTS[i].grow(12.0).has_point(position):
				_claim_mission(i)
				queue_redraw()
				return
		# Tapping a mission card starts a normal run; progress is tracked automatically.
		for i in range(3):
			var mission_card := Rect2(42.0, 480.0 + float(i) * 140.0, 636.0, 112.0)
			if mission_card.has_point(position):
				_start_game()
				return
		if MISSION_HOME_RECT.grow(28.0).has_point(position):
			game_state = "menu"
		queue_redraw()
		return
	if game_state == "shop":
		for i in range(5):
			if SHOP_TABS[i].has_point(position):
				shop_category = i
				shop_page = 0
				queue_redraw()
				return
		if SHOP_PREV_RECT.has_point(position):
			shop_page = maxi(0, shop_page - 1)
			queue_redraw()
			return
		if SHOP_NEXT_RECT.has_point(position):
			shop_page = mini(3, shop_page + 1)
			queue_redraw()
			return
		for i in range(3):
			if SHOP_ITEM_RECTS[i].has_point(position):
				_shop_purchase_or_equip(shop_category, shop_page * 3 + i)
				queue_redraw()
				return
		if SHOP_HOME_RECT.grow(18.0).has_point(position):
			game_state = "menu"
		queue_redraw()
		return
	if game_state == "settings":
		# The sound switch is handled by SoundSwitchButton, a native Control.
		# Keep custom hit-testing only for the remaining drawn settings actions.
		if SKIN_CORE_RECT.grow(12.0).has_point(position):
			player_skin = 0
		elif SKIN_ROCKET_RECT.grow(12.0).has_point(position):
			player_skin = 1
		elif SKIN_CAR_RECT.grow(12.0).has_point(position):
			player_skin = 2
		elif SKIN_UFO_RECT.grow(12.0).has_point(position):
			player_skin = 3
		elif HOME_RECT.grow(24.0).has_point(position):
			game_state = "menu"
		_save_stats()
		queue_redraw()
		return
	if game_state == "playing":
		if PAUSE_RECT.has_point(position):
			_pause_game()
			return
		dragging = true
		_set_target(position)
		return
	if game_state == "paused":
		if RESUME_RECT.has_point(position):
			_resume_game()
		elif RESTART_RECT.has_point(position):
			_start_game()
		elif HOME_RECT.has_point(position):
			game_state = "menu"
			active_touch_id = -1
		queue_redraw()
		return
	if game_state == "game_over":
		if RESTART_RECT.has_point(position):
			_start_game()
		elif HOME_RECT.has_point(position):
			game_state = "menu"
			queue_redraw()
		return

func _draw() -> void:
	_draw_background()
	if game_state == "missions":
		_draw_missions()
		return
	if game_state == "shop":
		_draw_shop()
		return
	if game_state == "menu":
		_draw_menu()
		return
	if game_state == "settings":
		_draw_settings()
		return
	for h in hazards:
		_draw_hazard(h)
	for orb in energy_orbs:
		var p: Vector2 = orb.position
		draw_circle(p, 17.0, ENERGY_COLOR)
		draw_circle(p, 26.0, Color(0.2, 0.95, 1.0, 0.14))
	for super_orb in super_orbs:
		var sp: Vector2 = super_orb.position
		# High-visibility orange power core with layered neon bloom.
		draw_circle(sp, 39.0, Color(1.0, 0.30, 0.025, 0.075))
		draw_circle(sp, 34.0, Color(1.0, 0.36, 0.025, 0.14))
		draw_circle(sp, 29.0, Color(1.0, 0.48, 0.035, 0.24))
		draw_arc(sp, 31.0, 0.0, TAU, 64, Color(1.0, 0.34, 0.035, 0.48), 7.0, true)
		draw_arc(sp, 28.0, 0.0, TAU, 64, Color(1.0, 0.72, 0.20, 1.0), 3.5, true)
		draw_circle(sp, 25.3, Color(1.0, 0.34, 0.025, 1.0))
		draw_circle(sp, 19.0, Color(1.0, 0.68, 0.12, 1.0))
		draw_circle(sp + Vector2(-7.0, -8.0), 6.0, Color(1.0, 0.94, 0.62, 0.95))
		draw_circle(sp + Vector2(8.0, 9.0), 3.0, Color(1.0, 0.92, 0.52, 0.9))
	for fragment in laser_debris:
		var fp: Vector2 = fragment.position
		var fs: float = float(fragment.size)
		var points := PackedVector2Array([fp + Vector2(0, -fs), fp + Vector2(fs * 0.75, fs * 0.45), fp + Vector2(-fs * 0.6, fs * 0.7)])
		var burst_colors := [Color(1.0,0.55,0.18),Color(0.25,0.85,1.0),Color(1.0,0.3,0.12),Color(0.72,0.35,1.0),Color(1.0,0.85,0.35),Color(0.3,1.0,0.55),Color(1.0,0.35,0.65),Color(0.7,0.9,1.0),Color(0.25,1.0,0.9),Color(1.0,0.65,0.2)]
		var bc: Color = burst_colors[selected_burst]
		var fade := clampf(float(fragment.life)*1.8,0.0,1.0)
		var fc := Color(bc.r,bc.g,bc.b,fade)
		match selected_burst:
			0, 4, 9: draw_colored_polygon(points,fc)
			1, 5: draw_circle(fp,fs*0.65,fc)
			2, 6: draw_polyline(PackedVector2Array([fp+Vector2(-fs,0),fp,fp+Vector2(fs,0)]),fc,3.0,true)
			3, 7: draw_rect(Rect2(fp-Vector2(fs*0.5,fs*0.5),Vector2(fs,fs)),fc,true)
			8: draw_arc(fp,fs,0.0,TAU,16,fc,2.0,true)
	if laser_flash > 0.0:
		var beam_rect := Rect2(player.x - LASER_WIDTH * 0.5, 0.0, LASER_WIDTH, player.y - 20.0)
		draw_rect(beam_rect, Color(0.2, 0.9, 1.0, 0.10))
		draw_line(Vector2(player.x, player.y - 20.0), Vector2(player.x, 0.0), Color(0.45, 0.95, 1.0, 0.95), 14.0)
		draw_line(Vector2(player.x - 15.0, player.y - 20.0), Vector2(player.x - 15.0, 0.0), Color(0.75, 0.98, 1.0, 0.65), 3.0)
		draw_line(Vector2(player.x + 15.0, player.y - 20.0), Vector2(player.x + 15.0, 0.0), Color(0.75, 0.98, 1.0, 0.65), 3.0)
	_draw_player()
	_draw_hud()
	if grace_remaining > 0.0 and game_state == "playing":
		_draw_text(ui_text("READY"), Vector2(0, H * 0.29), 22, Color(0.55, 0.9, 1.0), true)
	if game_state == "paused":
		_draw_pause_overlay()
	elif game_state == "game_over":
		_draw_game_over()

func _draw_background() -> void:
	var palettes := [
		[Color(0.018,0.025,0.055), Color(0.12,0.2,0.32,0.16)],
		[Color(0.012,0.035,0.09), Color(0.12,0.55,0.95,0.22)],
		[Color(0.035,0.012,0.075), Color(0.65,0.25,0.95,0.18)],
		[Color(0.055,0.012,0.008), Color(1.0,0.28,0.04,0.18)],
		[Color(0.008,0.045,0.055), Color(0.12,0.95,0.82,0.18)],
		[Color(0.035,0.045,0.075), Color(0.9,0.82,0.58,0.16)],
		[Color(0.018,0.018,0.045), Color(0.95,0.2,0.55,0.18)],
		[Color(0.008,0.055,0.025), Color(0.2,1.0,0.4,0.18)],
		[Color(0.055,0.055,0.065), Color(0.8,0.85,1.0,0.17)],
		[Color(0.035,0.025,0.008), Color(1.0,0.72,0.15,0.18)]
	]
	var world := clampi(selected_world, 0, 9)
	var palette: Array = palettes[world]
	var base: Color = palette[0]
	var accent: Color = palette[1]
	draw_rect(Rect2(Vector2.ZERO, Vector2(W, H)), base, true)
	var drift := fposmod(cosmetic_time * (24.0 + float(world) * 3.0), 120.0)
	match world:
		0: # Vector grid
			for x in range(0, int(W) + 1, 60):
				draw_line(Vector2(x, 0), Vector2(x, H), accent, 1.0)
			for y in range(0, int(H) + 1, 60):
				draw_line(Vector2(0, y), Vector2(W, y), accent, 1.0)
		1: # Deep space
			for i in range(72):
				var p := Vector2(fposmod(float(i * 173 + 41), W), fposmod(float(i * 293 + 17) + drift * float(i % 3 + 1), H))
				draw_circle(p, 1.0 + float(i % 4) * 0.55, Color(0.68,0.84,1.0,0.45 + float(i % 3) * 0.15))
		2: # Nebula
			for i in range(14):
				var p := Vector2(fposmod(float(i * 137 + 60) + sin(cosmetic_time * 0.22 + i) * 34.0, W), fposmod(float(i * 211 + 80), H))
				draw_circle(p, 42.0 + float(i % 4) * 19.0, Color(0.56,0.22,0.95,0.035))
				draw_arc(p, 48.0 + float(i % 4) * 18.0, cosmetic_time * 0.08, cosmetic_time * 0.08 + PI, 32, accent, 1.2)
		3: # Magma
			for i in range(16):
				var x := float(i) * 52.0
				var sway := sin(cosmetic_time * 0.7 + i) * 34.0
				draw_line(Vector2(x + sway, 0), Vector2(x - 100.0 - sway, H), Color(1.0,0.22,0.035,0.09), 7.0)
		4: # Neon city
			for i in range(12):
				var x := float(i) * 66.0
				var building_h := 110.0 + float((i * 73) % 250)
				draw_rect(Rect2(x, H - building_h, 44.0, building_h), Color(0.02,0.12,0.16,0.72), true)
				for wy in range(0, int(building_h) - 12, 32):
					draw_rect(Rect2(x + 9.0, H - building_h + float(wy) + 8.0, 5.0, 9.0), Color(0.12,0.95,0.82,0.38), true)
		5: # Matrix rain
			for i in range(22):
				var x := float(i) * 34.0
				var y := fposmod(float(i * 83) + drift * float(i % 4 + 1), H)
				for k in range(5):
					draw_line(Vector2(x, y - float(k) * 22.0), Vector2(x, y - float(k) * 22.0 + 10.0), Color(0.25,1.0,0.48,0.65 - float(k) * 0.1), 2.0)
		6: # Synthwave horizon
			for y in range(0, 900, 70):
				draw_line(Vector2(0, float(y)), Vector2(W, float(y)), accent, 1.0)
			for x in range(-400, 1200, 80):
				draw_line(Vector2(W * 0.5, 720.0), Vector2(float(x), H), Color(1.0,0.2,0.55,0.2), 1.5)
			draw_arc(Vector2(W * 0.5, 700.0), 170.0, PI, TAU, 48, accent, 3.0)
		7: # Ice fracture
			for i in range(18):
				var p := Vector2(fposmod(float(i * 97), W), fposmod(float(i * 211) + drift, H))
				draw_line(p, p + Vector2(26.0 + float(i % 4) * 9.0, -58.0), Color(0.5,1.0,0.78,0.2), 2.0)
		8: # Lunar surface
			for i in range(16):
				var p := Vector2(fposmod(float(i * 113 + 22), W), fposmod(float(i * 197 + 40), H))
				draw_arc(p, 18.0 + float(i % 5) * 7.0, 0.0, TAU, 24, Color(0.85,0.9,1.0,0.17), 2.0)
				draw_circle(p, 2.0, Color(0.9,0.95,1.0,0.25))
		9: # Solar storm
			for i in range(24):
				var a := TAU * float(i) / 24.0 + cosmetic_time * 0.045
				var inner := 170.0 + float(i % 4) * 36.0
				var outer := 440.0 + float(i % 5) * 45.0
				draw_line(Vector2(W * 0.5, H * 0.38) + Vector2(cos(a),sin(a))*inner, Vector2(W * 0.5,H*0.38) + Vector2(cos(a),sin(a))*outer, Color(1.0,0.65,0.12,0.11), 3.0)
	# A subtle edge frame ties every environment into the same VECTOR visual language.
	draw_rect(Rect2(12.0, 12.0, W - 24.0, H - 24.0), Color(accent.r,accent.g,accent.b,0.06), false, 2.0, true)

func _draw_hazard(h: Dictionary) -> void:
	var hazard_color := _current_hazard_color()
	var points := _hazard_polygon(h.position, h.size, h.shape, int(score / 1000) % 4)
	var outline := points.duplicate()
	outline.append(points[0])
	draw_colored_polygon(points, hazard_color)
	draw_polyline(outline, hazard_color.lightened(0.35), 3.0, true)

func _hazard_polygon(p: Vector2, s: Vector2, kind: String, theme_index: int) -> PackedVector2Array:
	# The same polygon drives both drawing and collision: no invisible AABB corners.
	var points := PackedVector2Array()
	if kind == "triangle":
		match theme_index:
			0: points = PackedVector2Array([Vector2(0, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)])
			1: points = PackedVector2Array([Vector2(-0.5, -0.35), Vector2(0.5, -0.35), Vector2(0, 0.5)])
			2: points = PackedVector2Array([Vector2(0, -0.5), Vector2(0.5, -0.15), Vector2(0.3, 0.5), Vector2(-0.3, 0.5), Vector2(-0.5, -0.15)])
			_: points = PackedVector2Array([Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.15), Vector2(0, 0.5), Vector2(-0.5, 0.15)])
	elif kind == "star":
		for i in range(10):
			var angle := -PI * 0.5 + TAU * float(i) / 10.0
			var radius := 0.5 if i % 2 == 0 else 0.23
			points.append(Vector2(cos(angle) * radius, sin(angle) * radius))
	elif kind == "bar" or kind == "block":
		if theme_index == 0:
			points = PackedVector2Array([Vector2(-0.5,-0.5), Vector2(0.5,-0.5), Vector2(0.5,0.5), Vector2(-0.5,0.5)])
		elif theme_index == 1:
			points = PackedVector2Array([Vector2(-0.5,-0.25), Vector2(-0.25,-0.5), Vector2(0.5,-0.5), Vector2(0.5,0.25), Vector2(0.25,0.5), Vector2(-0.5,0.5)])
		elif theme_index == 2:
			points = PackedVector2Array([Vector2(0,-0.5), Vector2(0.5,0), Vector2(0,0.5), Vector2(-0.5,0)])
		else:
			points = PackedVector2Array([Vector2(-0.5,-0.5), Vector2(0.5,-0.5), Vector2(0,0.5)])
	else:
		match theme_index:
			0: points = PackedVector2Array([Vector2(0,-0.5), Vector2(0.5,0), Vector2(0,0.5), Vector2(-0.5,0)])
			1: points = PackedVector2Array([Vector2(-0.38,-0.5), Vector2(0.38,-0.5), Vector2(0.5,0.25), Vector2(0,0.5), Vector2(-0.5,0.25)])
			2: points = PackedVector2Array([Vector2(0,-0.5), Vector2(0.5,-0.25), Vector2(0.38,0.38), Vector2(0,0.5), Vector2(-0.38,0.38), Vector2(-0.5,-0.25)])
			_: points = PackedVector2Array([Vector2(0,-0.5), Vector2(0.5,-0.1), Vector2(0.25,0.5), Vector2(-0.25,0.5), Vector2(-0.5,-0.1)])
	for i in range(points.size()):
		points[i] = p + Vector2(points[i].x * s.x, points[i].y * s.y)
	return points

func _draw_player() -> void:
	_draw_cosmetic_trail()
	if selected_trail > 0:
		var trail_colors := [Color(0.2,0.95,1.0), Color(1.0,0.42,0.08), Color(0.7,0.25,1.0), Color(0.2,1.0,0.48), Color(1.0,0.82,0.18), Color(1.0,0.25,0.55), Color(0.35,0.55,1.0), Color(0.95,0.95,1.0), Color(0.2,1.0,0.85), Color(1.0,0.45,0.2)]
		var tc: Color = trail_colors[selected_trail]
		for i in range(5):
			draw_circle(player + Vector2(0, 20.0 + float(i) * 10.0), 9.0 - float(i) * 1.35, Color(tc.r,tc.g,tc.b,0.48 - float(i)*0.07))
	draw_circle(player, 42.0, CORE_GLOW)
	if player_skin == 0 and ability_timer > 0.0:
		draw_arc(player, 48.0, 0.0, TAU, 64, Color(0.35, 1.0, 0.82, 0.95), 5.0)
	if player_skin == 5 and ability_timer > 0.0:
		draw_circle(player, 38.0, Color(1.0, 0.68, 0.12, 0.22))
	var accent := Color(0.45, 0.95, 1.0)
	match player_skin:
		0: # Energy core — the original dot, polished with a halo.
			draw_circle(player, PLAYER_RADIUS, CORE_COLOR)
			draw_circle(player, 8.0, Color(1.0, 0.92, 0.72))
			draw_arc(player, PLAYER_RADIUS + 5.0, 0.0, TAU, 48, Color(1.0, 0.82, 0.48, 0.9), 2.5)
		1: # Rocket, nose pointing upward.
			var rocket := PackedVector2Array([player + Vector2(0, -31), player + Vector2(18, 12), player + Vector2(10, 25), player + Vector2(-10, 25), player + Vector2(-18, 12)])
			draw_colored_polygon(rocket, Color(0.88, 0.94, 1.0))
			draw_colored_polygon(PackedVector2Array([player + Vector2(-11, 12), player + Vector2(-27, 24), player + Vector2(-10, 23)]), Color(1.0, 0.32, 0.48))
			draw_colored_polygon(PackedVector2Array([player + Vector2(11, 12), player + Vector2(27, 24), player + Vector2(10, 23)]), Color(1.0, 0.32, 0.48))
			draw_circle(player + Vector2(0, 3), 7.0, accent)
			draw_colored_polygon(PackedVector2Array([player + Vector2(-7, 24), player + Vector2(0, 39), player + Vector2(7, 24)]), Color(1.0, 0.55, 0.12))
		2: # Clearly readable top-down neon racing car, nose toward the top.
			# Four visible tyres frame the low, wide body.
			for wheel_x in [-20.0, 20.0]:
				for wheel_y in [-17.0, 17.0]:
					draw_rect(Rect2(player + Vector2(wheel_x - 5.0, wheel_y - 9.0), Vector2(10.0, 18.0)), Color(0.025, 0.035, 0.065), true)
					draw_rect(Rect2(player + Vector2(wheel_x - 3.0, wheel_y - 6.0), Vector2(6.0, 12.0)), Color(0.25, 0.34, 0.46), true)
			var car_body := PackedVector2Array([player + Vector2(-14, -31), player + Vector2(14, -31), player + Vector2(23, -18), player + Vector2(25, 16), player + Vector2(18, 28), player + Vector2(-18, 28), player + Vector2(-25, 16), player + Vector2(-23, -18)])
			draw_colored_polygon(car_body, Color(0.08, 0.72, 0.98))
			var windshield := PackedVector2Array([player + Vector2(-13, -18), player + Vector2(13, -18), player + Vector2(10, -5), player + Vector2(-10, -5)])
			draw_colored_polygon(windshield, Color(0.025, 0.13, 0.23))
			var rear_glass := PackedVector2Array([player + Vector2(-10, 8), player + Vector2(10, 8), player + Vector2(13, 18), player + Vector2(-13, 18)])
			draw_colored_polygon(rear_glass, Color(0.04, 0.20, 0.31))
			draw_line(player + Vector2(-17, -25), player + Vector2(17, -25), Color(0.55, 0.96, 1.0), 2.0)
			draw_circle(player + Vector2(-15, -27), 3.2, Color(1.0, 0.96, 0.62))
			draw_circle(player + Vector2(15, -27), 3.2, Color(1.0, 0.96, 0.62))
			draw_rect(Rect2(player + Vector2(-17, 22), Vector2(7, 4)), Color(1.0, 0.18, 0.28), true)
			draw_rect(Rect2(player + Vector2(10, 22), Vector2(7, 4)), Color(1.0, 0.18, 0.28), true)
			draw_line(player + Vector2(-19, 0), player + Vector2(19, 0), Color(0.55, 0.95, 1.0, 0.75), 2.0)
		3: # Compact flying saucer.
			var saucer := PackedVector2Array()
			for segment in range(24):
				var angle := TAU * float(segment) / 24.0
				saucer.append(player + Vector2(cos(angle) * 29.0, sin(angle) * 13.0))
			draw_colored_polygon(saucer, Color(0.72, 0.42, 1.0))
			draw_arc(player + Vector2(0, -7), 17.0, PI, TAU, 32, Color(0.75, 0.95, 1.0), 5.0)
			for light_x in [-14.0, 0.0, 14.0]:
				draw_circle(player + Vector2(light_x, 7), 3.0, Color(1.0, 0.9, 0.42))
		4: # Violet crystal.
			var crystal := PackedVector2Array([player + Vector2(0, -31), player + Vector2(22, -4), player + Vector2(12, 27), player + Vector2(-12, 27), player + Vector2(-22, -4)])
			draw_colored_polygon(crystal, Color(0.72, 0.35, 1.0))
			draw_polyline(PackedVector2Array([crystal[0], crystal[1], crystal[2], crystal[3], crystal[4], crystal[0]]), Color(0.95, 0.78, 1.0), 3.0)
			draw_line(player + Vector2(0, -24), player + Vector2(0, 22), Color(0.95, 0.85, 1.0), 3.0)
		5: # Golden comet.
			draw_circle(player, 22.0, Color(1.0, 0.68, 0.12))
			draw_circle(player, 10.0, Color(1.0, 0.94, 0.55))
			draw_colored_polygon(PackedVector2Array([player + Vector2(-12, 12), player + Vector2(-34, 34), player + Vector2(-7, 24)]), Color(1.0, 0.35, 0.08, 0.9))
		6: # Matrix pulse.
			draw_circle(player, 22.0, Color(0.25, 1.0, 0.48))
			draw_circle(player, 11.0, Color(0.02, 0.15, 0.08))
			draw_arc(player, 31.0, 0.0, TAU, 48, Color(0.45, 1.0, 0.65), 4.0)
			draw_line(player + Vector2(-28, 0), player + Vector2(28, 0), Color(0.8, 1.0, 0.85), 2.0)
		7, 8, 9, 10, 11, 12, 13, 14, 15, 16:
			var skin_colors := [Color(0.2,0.95,1.0),Color(1.0,0.38,0.08),Color(0.72,0.28,1.0),Color(0.2,1.0,0.48),Color(1.0,0.82,0.18),Color(1.0,0.25,0.55),Color(0.35,0.55,1.0),Color(0.95,0.95,1.0),Color(0.2,1.0,0.85),Color(1.0,0.45,0.2)]
			var sc: Color = skin_colors[player_skin - 7]
			draw_circle(player, 23.0, sc)
			draw_circle(player, 14.0, sc.lightened(0.38))
			match player_skin - 7:
				0:
					draw_arc(player,31.0,cosmetic_time,cosmetic_time+TAU*0.8,48,Color.WHITE,3.0,true)
					for k in range(3):
						var a := cosmetic_time*1.6+k*TAU/3.0
						draw_circle(player+Vector2(cos(a),sin(a))*36.0,3.5,Color.WHITE)
				1:
					draw_colored_polygon(PackedVector2Array([player+Vector2(0,-38),player+Vector2(9,-9),player,player+Vector2(-9,-9)]),Color(1.0,0.95,0.72))
					draw_arc(player,30.0,PI*0.1,PI*0.9,24,Color(1.0,0.35,0.08),5.0)
				2:
					for k in range(6):
						var a := cosmetic_time*0.6+k*TAU/6.0
						draw_line(player,player+Vector2(cos(a),sin(a))*38.0,sc.lightened(0.4),2.5)
				3:
					draw_arc(player,34.0,0.0,TAU,48,Color(0.8,1.0,0.85),2.0)
					for k in range(4): draw_rect(Rect2(player+Vector2(-16+k*10,-5),Vector2(5,10)),Color(0.02,0.12,0.06),true)
				4:
					draw_arc(player,37.0,cosmetic_time,cosmetic_time+TAU,48,Color(1.0,0.9,0.5),4.0)
					draw_circle(player+Vector2(0,-32),4.0,Color.WHITE)
				5:
					for k in range(8):
						var a := k*TAU/8.0
						draw_circle(player+Vector2(cos(a),sin(a))*35.0,3.0,Color(1.0,0.8,0.95))
				6:
					draw_arc(player,38.0,-0.5,2.8,48,Color(0.7,0.85,1.0),2.0)
					draw_arc(player,38.0,2.8,5.7,48,Color(0.7,0.85,1.0),2.0)
				7:
					for k in range(5): draw_line(player+Vector2(-20,-16+k*8),player+Vector2(20,-16+k*8),Color.WHITE,1.5)
				8:
					draw_arc(player,35.0,cosmetic_time,cosmetic_time+PI,32,Color.WHITE,3.0)
					draw_arc(player,35.0,cosmetic_time+PI,cosmetic_time+TAU,32,sc.lightened(0.4),3.0)
				9:
					for k in range(4):
						var a := cosmetic_time+k*PI*0.5
						draw_colored_polygon(PackedVector2Array([player+Vector2(cos(a),sin(a))*39.0,player+Vector2(cos(a+0.22),sin(a+0.22))*25.0,player+Vector2(cos(a-0.22),sin(a-0.22))*25.0]),Color(1.0,0.8,0.35))

func _draw_hud() -> void:
	var hud_colors := [Color(0.55,0.9,1.0),Color(1.0,0.68,0.28),Color(0.78,0.55,1.0),Color(0.45,1.0,0.65),Color(1.0,0.86,0.4),Color(1.0,0.48,0.68),Color(0.5,0.72,1.0),Color(0.9,0.96,1.0),Color(0.42,1.0,0.9),Color(1.0,0.62,0.3)]
	var hud_accent: Color = hud_colors[selected_hud]
	_draw_text("VECTOR", Vector2(36, 58), 30, hud_accent)
	_draw_text(ui_text("SCORE") + "  " + str(score), Vector2(36, 112), 27, Color(0.03, 0.10, 0.18) if not dark_theme else Color.WHITE)
	_draw_text(ui_text("BEST") + "  " + str(best), Vector2(36, 151), 19, Color(0.18, 0.30, 0.42) if not dark_theme else Color(0.58, 0.68, 0.8))
	_draw_text(ui_text("LEVEL") + "  " + str(int(score / 500) + 1), Vector2(36, 184), 17, Color(0.12, 0.28, 0.42) if not dark_theme else Color(0.72, 0.82, 0.96))
	_draw_text(ui_text("WALLET") + "  " + str(coins) + " ◆", Vector2(W - 245, 58), 22, Color(0.04, 0.38, 0.62) if not dark_theme else Color(0.35, 0.9, 1.0))
	if shield_charges > 0:
		_draw_text("SHIELD " + str(shield_charges), Vector2(W - 245, 90), 16, Color(0.4, 1.0, 0.8))
	if combo > 1:
		# Anchor the changing-width label to the screen center so x2…x5 never drift.
		var combo_label := "COMBO x" + str(combo)
		_draw_text(combo_label, Vector2(0, 226), 22, Color(0.85, 0.55, 1.0), true, 0.0, W)
	if not super_orbs.is_empty():
		_draw_text(ui_text("SUPER_READY"), Vector2(36, 254), 17, hud_accent)
	if ability_timer > 0.0:
		_draw_text(ui_text("ABILITY_ACTIVE") + "  " + str(snappedf(ability_timer, 0.1)), Vector2(36, 280), 17, Color(0.4, 1.0, 0.75))
	draw_rect(PAUSE_RECT, Color(0.12, 0.2, 0.32, 0.8), true)
	draw_rect(PAUSE_RECT, Color(0.35, 0.75, 0.95, 0.8), false, 2.0)
	_draw_text("Ⅱ", PAUSE_RECT.position + Vector2(0, 49), 30, Color.WHITE, true, PAUSE_RECT.position.x, PAUSE_RECT.size.x)
	_draw_text(ui_text("INSTRUCTION"), Vector2(22, H - 42), 16, Color(0.18, 0.30, 0.42) if not dark_theme else Color(0.58, 0.68, 0.8))

func _draw_menu() -> void:
	var primary_text := Color(0.08, 0.22, 0.34) if not dark_theme else Color(0.58, 0.68, 0.8)
	var title_color := Color(0.02, 0.38, 0.62) if not dark_theme else Color(0.55, 0.9, 1.0)
	var secondary_text := Color(0.16, 0.28, 0.40) if not dark_theme else Color(0.78, 0.86, 0.96)
	_draw_text("PROJECT", Vector2(0, 300), 28, primary_text, true)
	_draw_text("VECTOR", Vector2(0, 390), 76, title_color, true)
	_draw_text(ui_text("TAGLINE"), Vector2(0, 455), 20, secondary_text, true)
	draw_circle(Vector2(W * 0.5, 565), 54.0, Color(0.15, 0.85, 1.0, 0.12))
	draw_circle(Vector2(W * 0.5, 565), 25.0, ENERGY_COLOR)
	# All four primary actions share one centered vertical column.
	_draw_button(PLAY_RECT, ui_text("PLAY"))
	_draw_button(SETTINGS_RECT, ui_text("SETTINGS"))
	_draw_button(MISSIONS_RECT, ui_text("MISSIONS"))
	_draw_button(SHOP_RECT, ui_text("SHOP"))
	_draw_text(ui_text("WALLET") + "  " + str(coins) + " ◆", Vector2(0, 1070), 20, title_color, true)
	_draw_text(ui_text("BEST") + "  " + str(best), Vector2(0, 1104), 20, primary_text, true)
	_draw_text(ui_text("RECENT") + "  " + _recent_text(), Vector2(0, 1140), 16, primary_text, true)
	_draw_text(ui_text("HOWTO"), Vector2(0, 1200), 14, primary_text, true)

func _draw_missions() -> void:
	_draw_text(ui_text("MISSIONS"), Vector2(0, 365), 46, Color(0.02, 0.38, 0.62) if not dark_theme else Color(0.55, 0.9, 1.0), true)
	_draw_text(ui_text("WALLET") + "  " + str(coins) + " ◆", Vector2(0, 420), 22, Color(0.04, 0.38, 0.62) if not dark_theme else Color(0.35, 0.9, 1.0), true)
	var titles := [ui_text("MISSION_SCORE"), ui_text("MISSION_ENERGY"), ui_text("MISSION_LASER")]
	var goals := [300, 10, 8]
	var rewards := [50, 75, 100]
	for i in range(3):
		var rect := Rect2(42.0, 480.0 + float(i) * 140.0, 636.0, 112.0)
		draw_rect(rect, Color(0.06, 0.15, 0.25, 0.96) if dark_theme else Color(0.96, 0.98, 1.0, 0.98), true)
		draw_rect(rect, Color(0.22, 0.75, 0.95, 0.85) if dark_theme else Color(0.10, 0.40, 0.65, 0.9), false, 2.0)
		# Keep mission copy inside its own left column; the claim button has a
		# separate right column so long Russian labels never run underneath it.
		var copy_width := 420.0
		_draw_text(titles[i], rect.position + Vector2(12, 38), 19, Color.WHITE if dark_theme else Color(0.03, 0.10, 0.18), true, rect.position.x + 8.0, copy_width)
		_draw_text(str(mini(mission_progress[i], goals[i])) + " / " + str(goals[i]) + "     +" + str(rewards[i]) + " ◆", rect.position + Vector2(12, 80), 18, Color(0.4, 0.9, 1.0) if dark_theme else Color(0.04, 0.38, 0.62), true, rect.position.x + 8.0, copy_width)
		var status := ui_text("CLAIM") if mission_progress[i] >= goals[i] and not mission_claimed[i] else (ui_text("CLAIMED") if mission_claimed[i] else ui_text("IN_PROGRESS"))
		_draw_button(MISSION_CLAIM_RECTS[i], status)
	_draw_button(MISSION_HOME_RECT, ui_text("HOME"))

func _shop_catalog(category: int) -> Array:
	var names := [
		["Aurora Core","Solar Flare","Void Crystal","Pulse Green","Holo Drone","Golden Comet","Rose Nova","Arctic Star","Quantum Ring","Prism Heart"],
		["Cyber Grid","Deep Space","Nebula","Magma Core","Neon City","Matrix Rain","Synthwave","Frozen Rift","Moon Dust","Solar Storm"],
		["Aqua Stream","Fire Trail","Violet Arc","Emerald Pulse","Gold Sparks","Rose Dust","Blue Comet","Prism Ribbon","Ion Wake","Solar Flare"],
		["Glass Burst","Firework","Electric Shatter","Pixel Dissolve","Nova Shock","Crystal Bloom","Plasma Wave","Star Scatter","Quantum Fracture","Solar Impact"],
		["Minimal Cyan","Amber Glass","Violet Frame","Matrix HUD","Gold Elite","Rose Neon","Arctic UI","Holo Panels","Prism Display","Vector Prime"]
	]
	if language == "ru":
		names = [
			["Северное сияние","Солнечная вспышка","Кристалл пустоты","Зелёный импульс","Голографический дрон","Золотая комета","Розовая нова","Арктическая звезда","Квантовое кольцо","Призматическое сердце"],
			["Киберсетка","Глубокий космос","Туманность","Магматическое ядро","Неоновый город","Матрица","Синтвейв","Ледяной разлом","Лунная пыль","Солнечный шторм"],
			["Акваслед","Огненный след","Фиолетовая дуга","Изумрудный импульс","Золотые искры","Розовая пыль","Синяя комета","Призматическая лента","Ионный след","Солнечный шлейф"],
			["Стеклянный взрыв","Фейерверк","Электроосколки","Пиксельное растворение","Ударная нова","Кристальный всплеск","Плазменная волна","Звёздный разлёт","Квантовый разлом","Солнечный удар"],
			["Минимализм","Янтарное стекло","Фиолетовая рамка","Матрица HUD","Золотой элитный","Розовый неон","Арктический UI","Голографические панели","Призматический экран","Vector Prime"]
		]
	var prices := [180,220,260,300,350,420,480,550,650,800]
	var items: Array = []
	for i in range(10):
		items.append({"name": names[category][i], "price": prices[i] + category * 20, "id": _shop_item_id(category,i)})
	return items

func _shop_item_id(category: int, index: int) -> String:
	return ["skin","world","trail","burst","hud"][category] + "_" + str(index)

func _shop_is_equipped(category: int, index: int) -> bool:
	match category:
		0: return player_skin == index + 7
		1: return selected_world == index
		2: return selected_trail == index
		3: return selected_burst == index
		4: return selected_hud == index
	return false

func _shop_purchase_or_equip(category: int, index: int) -> void:
	if index < 0 or index >= 10:
		return
	var item: Dictionary = _shop_catalog(category)[index]
	var item_id: String = item.id
	if not owned_cosmetics.has(item_id):
		var price := int(item.price)
		if coins < price:
			return
		coins -= price
		owned_cosmetics.append(item_id)
	match category:
		0:
			player_skin = index + 7
			if not unlocked_skins.has(player_skin): unlocked_skins.append(player_skin)
		1: selected_world = index
		2: selected_trail = index
		3: selected_burst = index
		4: selected_hud = index
	_save_stats()


func _draw_cosmetic_trail() -> void:
	var colors := [Color(0.2,0.95,1.0),Color(1.0,0.42,0.08),Color(0.7,0.25,1.0),Color(0.2,1.0,0.48),Color(1.0,0.82,0.18),Color(1.0,0.25,0.55),Color(0.35,0.55,1.0),Color(0.95,0.95,1.0),Color(0.2,1.0,0.85),Color(1.0,0.45,0.2)]
	var c: Color = colors[clampi(selected_trail,0,9)]
	for i in range(7):
		var p := player + Vector2(sin(cosmetic_time*2.0+i*0.7)*float(selected_trail+1)*2.5,24.0+i*10.0)
		var alpha := 0.55-float(i)*0.065
		match selected_trail:
			0: draw_circle(p,8.0-float(i)*0.7,Color(c.r,c.g,c.b,alpha))
			1: draw_colored_polygon(PackedVector2Array([p+Vector2(0,-5),p+Vector2(5,5),p+Vector2(-5,5)]),Color(c.r,c.g,c.b,alpha))
			2: draw_arc(p,7.0,cosmetic_time,cosmetic_time+PI*1.6,16,Color(c.r,c.g,c.b,alpha),2.5)
			3: draw_rect(Rect2(p-Vector2(4,4),Vector2(8,8)),Color(c.r,c.g,c.b,alpha),true)
			4: draw_line(p+Vector2(-5,0),p+Vector2(5,0),Color(c.r,c.g,c.b,alpha),3.0)
			5: draw_circle(p,4.0+float(i%2)*2.0,Color(c.r,c.g,c.b,alpha))
			6: draw_colored_polygon(PackedVector2Array([p+Vector2(0,-7),p+Vector2(2,-2),p+Vector2(7,0),p+Vector2(2,2),p+Vector2(0,7),p+Vector2(-2,2),p+Vector2(-7,0),p+Vector2(-2,-2)]),Color(c.r,c.g,c.b,alpha))
			7: draw_line(p+Vector2(-7,-3),p+Vector2(7,3),Color(c.r,c.g,c.b,alpha),2.0)
			8: draw_arc(p,5.0,0.0,TAU,16,Color(c.r,c.g,c.b,alpha),2.0)
			9: draw_line(p+Vector2(-4,-5),p+Vector2(4,5),Color(c.r,c.g,c.b,alpha),4.0)

func _draw_burst_preview(center: Vector2, style: int, color: Color) -> void:
	for k in range(10):
		var a := TAU*float(k)/10.0 + cosmetic_time*0.25
		var tip := center+Vector2(cos(a),sin(a))*(20.0+float((k+style)%3)*5.0)
		match style%5:
			0: draw_line(center,tip,color,2.5)
			1: draw_circle(tip,3.0,color)
			2: draw_colored_polygon(PackedVector2Array([tip,center+Vector2(cos(a+0.2),sin(a+0.2))*12.0,center+Vector2(cos(a-0.2),sin(a-0.2))*12.0]),color)
			3: draw_rect(Rect2(tip-Vector2(3,3),Vector2(6,6)),color,true)
			4: draw_arc(center,20.0,a,a+PI*0.65,16,color,2.5)

func _draw_shop() -> void:
	_draw_text("VECTOR / CUSTOMIZE", Vector2(0, 340), 36, Color(0.55,0.9,1.0), true)
	_draw_text("◆  " + str(coins), Vector2(0, 390), 22, Color(1.0,0.78,0.22), true)
	var tab_names := ["SKINS","WORLDS","TRAILS","BURSTS","HUD"] if language == "en" else ["СКИНЫ","МИРЫ","СЛЕДЫ","ВЗРЫВЫ","ИНТЕРФЕЙС"]
	for i in range(5):
		var tab: Rect2 = SHOP_TABS[i]
		var active := shop_category == i
		var fill := Color(0.08,0.32,0.48,0.98) if active else Color(0.035,0.09,0.16,0.96)
		draw_rect(tab, fill, true)
		draw_rect(tab, Color(0.22,0.85,1.0,0.95) if active else Color(0.18,0.36,0.5,0.8), false, 2.0, true)
		_draw_text(tab_names[i], tab.position + Vector2(0,37), 15, Color.WHITE if active else Color(0.58,0.72,0.85), true, tab.position.x, tab.size.x)
	var items := _shop_catalog(shop_category)
	for slot in range(3):
		var index := shop_page * 3 + slot
		if index >= items.size(): continue
		var item: Dictionary = items[index]
		var rect: Rect2 = SHOP_ITEM_RECTS[slot]
		var equipped := _shop_is_equipped(shop_category,index)
		var owned := owned_cosmetics.has(str(item.id))
		draw_rect(rect, Color(0.025,0.075,0.13,0.98), true)
		draw_rect(rect, Color(0.25,0.85,1.0,0.95) if equipped else Color(0.14,0.38,0.54,0.85), false, 2.0, true)
		var accent_colors := [Color(0.25,0.9,1.0),Color(1.0,0.48,0.12),Color(0.72,0.35,1.0),Color(0.2,1.0,0.55),Color(1.0,0.82,0.2),Color(1.0,0.3,0.58),Color(0.35,0.58,1.0),Color(0.9,0.95,1.0),Color(0.2,1.0,0.85),Color(1.0,0.55,0.25)]
		var accent: Color = accent_colors[index]
		var preview := rect.position + Vector2(76,70)
		draw_circle(preview,43.0,Color(accent.r,accent.g,accent.b,0.09))
		draw_circle(preview,28.0,Color(accent.r,accent.g,accent.b,0.18))
		match shop_category:
			0:
				draw_circle(preview,19.0,accent)
				draw_arc(preview,29.0,cosmetic_time,cosmetic_time+PI*1.5,32,Color.WHITE,3.0)
				for k in range(index%4+1):
					var a := TAU*float(k)/float(index%4+1)+cosmetic_time
					draw_circle(preview+Vector2(cos(a),sin(a))*34.0,3.0,accent.lightened(0.4))
			1:
				draw_circle(preview,25.0,Color(accent.r,accent.g,accent.b,0.15))
				for k in range(8):
					draw_line(preview,preview+Vector2(cos(k*TAU/8.0),sin(k*TAU/8.0))*36.0,accent,2.0)
			2:
				for k in range(5):
					draw_circle(preview+Vector2(sin(cosmetic_time+k)*9.0,float(k-2)*9.0),5.0,accent)
			3:
				_draw_burst_preview(preview,index,accent)
			4:
				draw_rect(Rect2(preview-Vector2(29,25),Vector2(58,50)),Color(accent.r,accent.g,accent.b,0.12),true)
				draw_rect(Rect2(preview-Vector2(29,25),Vector2(58,50)),accent,false,2.0,true)
				draw_circle(preview,7.0,accent)
		_draw_text(str(item.name), rect.position + Vector2(140,57), 23, Color.WHITE)
		_draw_text(("COLLECTION  /  " if language == "en" else "КОЛЛЕКЦИЯ  /  ") + str(index+1).pad_zeros(2), rect.position + Vector2(140,84), 13, Color(0.48,0.68,0.82))
		var status := ("EQUIPPED" if language == "en" else "ВЫБРАНО") if equipped else (("OWNED • TAP TO USE" if language == "en" else "КУПЛЕНО • НАЖМИ") if owned else str(item.price) + " ◆")
		_draw_text(status, rect.position + Vector2(140,119), 17, Color(0.35,1.0,0.75) if owned else Color(1.0,0.78,0.22))
	_draw_button(SHOP_PREV_RECT, "< " + ("PREV" if language == "en" else "НАЗАД"))
	_draw_text(str(shop_page+1) + " / 4", Vector2(0,1040), 18, Color(0.65,0.78,0.9), true)
	_draw_button(SHOP_NEXT_RECT, ("NEXT" if language == "en" else "ДАЛЕЕ") + " >")
	_draw_button(SHOP_HOME_RECT, ui_text("HOME"))

func _award_score_crystals() -> void:
	while score >= next_crystal_reward_score:
		coins += 20 if player_skin == 4 and ability_crystal_bonus and ability_timer > 0.0 else 10
		next_crystal_reward_score += 150
		_save_stats()
		print("VECTOR_SCORE_CRYSTALS_AWARDED=10 TOTAL=", coins)

func _update_mission_progress(index: int, value: int) -> void:
	if index < 0 or index >= 3 or mission_claimed[index]:
		return
	mission_progress[index] = maxi(mission_progress[index], value)
	_save_stats()

func _claim_mission(index: int) -> void:
	var goals := [300, 10, 8]
	var rewards := [50, 75, 100]
	if index < 0 or index >= 3:
		return
	if mission_claimed[index] or mission_progress[index] < goals[index]:
		return
	mission_claimed[index] = true
	coins += rewards[index]
	_save_stats()
	print("VECTOR_MISSION_REWARD=", rewards[index])

func _buy_skin(skin_id: int) -> void:
	var prices := {4: 100, 5: 200, 6: 300}
	if not prices.has(skin_id):
		return
	if unlocked_skins.has(skin_id):
		player_skin = skin_id
		_save_stats()
		return
	var price := int(prices[skin_id])
	if coins < price:
		return
	coins -= price
	unlocked_skins.append(skin_id)
	player_skin = skin_id
	_save_stats()
	print("VECTOR_SKIN_UNLOCKED=", skin_id)

func _draw_settings() -> void:
	_draw_text(ui_text("SETTINGS"), Vector2(0, 390), 48, Color(0.10, 0.48, 0.70) if not dark_theme else Color(0.55, 0.9, 1.0), true)
	# Sound control is a clearly visible, tappable two-position switch.
	var sound_track := Rect2(SOUND_SWITCH_RECT.position, SOUND_SWITCH_RECT.size)
	var track_color := Color(0.10, 0.82, 0.58) if sound_enabled else Color(0.30, 0.38, 0.48)
	draw_rect(sound_track, track_color, true)
	draw_rect(sound_track, Color(0.72, 0.90, 1.0, 0.75), false, 2.0, true)
	var knob_x := SOUND_SWITCH_RECT.position.x + (SOUND_SWITCH_RECT.size.x - 19.0 if sound_enabled else 19.0)
	draw_circle(Vector2(knob_x, SOUND_SWITCH_RECT.position.y + SOUND_SWITCH_RECT.size.y * 0.5), 14.0, Color.WHITE)
	var sound_label := ui_text("SOUND_ON") if sound_enabled else ui_text("SOUND_OFF")
	_draw_text(sound_label, Vector2(0, SOUND_RECT.position.y + 52.0), 25, Color.WHITE, true, SOUND_RECT.position.x + 12.0, 270.0)
	_draw_text(ui_text("SKIN"), Vector2(0, 752), 22, Color(0.18, 0.30, 0.42) if not dark_theme else Color(0.65, 0.78, 0.92), true)
	_draw_skin_option(SKIN_CORE_RECT, _skin_name_at(0), 0)
	_draw_skin_option(SKIN_ROCKET_RECT, _skin_name_at(1), 1)
	_draw_skin_option(SKIN_CAR_RECT, _skin_name_at(2), 2)
	_draw_skin_option(SKIN_UFO_RECT, _skin_name_at(3), 3)
	_draw_button(HOME_RECT, ui_text("HOME"))

func _skin_name_at(index: int) -> String:
	var names := ["CORE", "ROCKET", "RACING CAR", "UFO"] if language == "en" else ["ЯДРО", "РАКЕТА", "МАШИНКА", "НЛО"]
	return names[index]

func _draw_skin_option(rect: Rect2, label: String, skin_index: int) -> void:
	var selected := player_skin == skin_index
	var outline := (Color(0.25, 0.95, 1.0, 1.0) if dark_theme else Color(0.04, 0.30, 0.52, 1.0)) if selected else (Color(0.24, 0.43, 0.58, 0.85) if dark_theme else Color(0.35, 0.52, 0.66, 0.85))
	var fill_color := (Color(0.12, 0.34, 0.48, 0.98) if dark_theme else Color(0.55, 0.78, 0.93, 1.0)) if selected else (Color(0.08, 0.16, 0.27, 0.96) if dark_theme else Color(0.82, 0.90, 0.97, 0.98))
	var text_color := (Color.WHITE if dark_theme else Color(0.02, 0.10, 0.18)) if selected else (Color(0.72, 0.82, 0.92) if dark_theme else Color(0.12, 0.24, 0.36))
	draw_rect(rect, fill_color, true)
	draw_rect(rect, outline, false, 3.0 if selected else 2.0)
	_draw_text(label, rect.position + Vector2(0, rect.size.y * 0.64), 18, text_color, true, rect.position.x, rect.size.x)

func _skin_name() -> String:
	return _skin_name_at(player_skin)

func _draw_pause_overlay() -> void:
	_draw_overlay()
	_draw_text(ui_text("PAUSED"), Vector2(0, 430), 50, Color(0.55, 0.9, 1.0), true)
	_draw_button(RESUME_RECT, ui_text("RESUME"))
	_draw_button(RESTART_RECT, ui_text("RESTART"))
	_draw_button(HOME_RECT, ui_text("HOME"))

func _draw_game_over() -> void:
	_draw_overlay()
	_draw_text(ui_text("GAME_OVER"), Vector2(0, 420), 45, Color(1.0, 0.35, 0.5), true)
	_draw_text(ui_text("FINAL") + "  " + str(score), Vector2(0, 490), 30, Color.WHITE, true)
	_draw_text(ui_text("BEST") + "  " + str(best), Vector2(0, 535), 22, Color(0.65, 0.75, 0.9), true)
	_draw_button(RESTART_RECT, ui_text("RETRY"))
	_draw_button(HOME_RECT, ui_text("HOME"))

func _draw_overlay() -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2(W, H)), Color(0.005, 0.01, 0.025, 0.84), true)

func _rounded_rect_points(rect: Rect2, radius: float, segments_per_corner := 8) -> PackedVector2Array:
	var points := PackedVector2Array()
	var r := minf(radius, minf(rect.size.x, rect.size.y) * 0.5)
	var centers := [
		rect.position + Vector2(rect.size.x - r, r),
		rect.position + Vector2(rect.size.x - r, rect.size.y - r),
		rect.position + Vector2(r, rect.size.y - r),
		rect.position + Vector2(r, r)
	]
	var starts := [-PI * 0.5, 0.0, PI * 0.5, PI]
	for corner in range(4):
		for step in range(segments_per_corner + 1):
			var angle: float = starts[corner] + (PI * 0.5) * float(step) / float(segments_per_corner)
			points.append(centers[corner] + Vector2(cos(angle), sin(angle)) * r)
	return points

func _draw_button(rect: Rect2, label: String) -> void:
	var fill := Color(0.10, 0.25, 0.38, 0.96) if dark_theme else Color(0.78, 0.88, 0.97, 0.98)
	var outline := Color(0.25, 0.85, 1.0, 0.9) if dark_theme else Color(0.08, 0.38, 0.62, 0.95)
	var text_color := Color.WHITE if dark_theme else Color(0.035, 0.09, 0.16)
	var rounded_points := _rounded_rect_points(rect, 14.0)
	draw_colored_polygon(rounded_points, fill)
	var closed_outline := rounded_points.duplicate()
	closed_outline.append(rounded_points[0])
	draw_polyline(closed_outline, outline, 3.0, true)
	var baseline := rect.position.y + rect.size.y * 0.5 + (ui_font.get_ascent(27) - ui_font.get_descent(27)) * 0.5
	_draw_text(label, Vector2(0, baseline), 27, text_color, true, rect.position.x, rect.size.x)

func _recent_text() -> String:
	if recent_scores.is_empty():
		return "—"
	var values: Array[String] = []
	for value in recent_scores:
		values.append(str(value))
	return "  •  ".join(values)

func _draw_text(value: String, pos: Vector2, size: int, color: Color, centered := false, center_x := 0.0, center_width := W) -> void:
	# Fit single-line labels to the available viewport width instead of letting
	# long Russian/English strings run into neighboring controls or off-screen.
	var draw_size := size
	var available_width := center_width if centered else maxf(80.0, W - pos.x - 24.0)
	var measured_width := ui_font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, draw_size).x
	if measured_width > available_width:
		draw_size = maxi(12, int(floor(float(size) * available_width / measured_width)))
		measured_width = ui_font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, draw_size).x
	var x := center_x + (center_width - measured_width) * 0.5 if centered else pos.x
	draw_string(ui_font, Vector2(x, pos.y), value, HORIZONTAL_ALIGNMENT_LEFT, -1, draw_size, color)

func ui_text(key: String) -> String:
	var strings := {
		"en": {"MISSIONS":"MISSIONS", "SHOP":"SKIN SHOP", "WALLET":"CRYSTALS", "CLAIM":"CLAIM", "CLAIMED":"CLAIMED", "IN_PROGRESS":"IN PROGRESS", "BUY":"BUY", "OWNED":"OWNED", "EQUIPPED":"EQUIPPED", "UNLOCKED":"UNLOCKED", "MISSION_SCORE":"Survive and reach 300 points", "MISSION_ENERGY":"Collect 10 energy orbs", "MISSION_LASER":"Destroy 8 obstacles with laser", "SKIN_VIOLET":"Violet crystal", "SKIN_GOLD":"Golden comet", "SKIN_MATRIX":"Matrix pulse", "SCORE":"SCORE", "BEST":"BEST", "LEVEL":"LEVEL", "SUPER_READY":"SUPER BALL READY • COLLECT IT TO FIRE LASER", "ABILITY_ACTIVE":"ABILITY", "SHIELD_ITEM":"Emergency shield charge", "SHIELD_PRICE":"BUY / CHARGES", "INSTRUCTION":"DRAG TO GUIDE THE CORE • DODGE • COLLECT", "GAME_OVER":"GAME FINISHED", "FINAL":"SCORE", "RETRY":"TRY AGAIN", "PAUSED":"PAUSED", "RESUME":"RESUME GAME", "RESTART":"RESTART RUN", "HOME":"MAIN MENU", "PLAY":"START RUN", "TAGLINE":"DODGE THE SHAPES. BEAT YOUR RECORD.", "RECENT":"LAST RUNS", "HOWTO":"MOVE YOUR FINGER — THE CORE STAYS ABOVE IT", "READY":"GET READY", "SETTINGS":"SETTINGS", "SOUND_ON":"SOUND: ON", "SOUND_OFF":"SOUND: OFF", "SKIN":"PLAYER SKIN"},
		"ru": {"MISSIONS":"МИССИИ", "SHOP":"МАГАЗИН СКИНОВ", "WALLET":"КРИСТАЛЛЫ", "CLAIM":"ЗАБРАТЬ", "CLAIMED":"ПОЛУЧЕНО", "IN_PROGRESS":"ИДЁТ", "BUY":"КУПИТЬ", "OWNED":"КУПЛЕНО", "EQUIPPED":"ВЫБРАНО", "UNLOCKED":"ОТКРЫТО", "MISSION_SCORE":"Набери 300 очков за забег", "MISSION_ENERGY":"Собери 10 энергетических сфер", "MISSION_LASER":"Уничтожь лазером 8 препятствий", "SKIN_VIOLET":"Фиолетовый кристалл", "SKIN_GOLD":"Золотая комета", "SKIN_MATRIX":"Матричный импульс", "SCORE":"СЧЁТ", "BEST":"РЕКОРД", "LEVEL":"УРОВЕНЬ", "SUPER_READY":"СУПЕР-ШАР • СОБЕРИ ДЛЯ СПОСОБНОСТИ", "ABILITY_ACTIVE":"СПОСОБНОСТЬ", "SHIELD_ITEM":"Запасной защитный заряд", "SHIELD_PRICE":"КУПИТЬ / ЗАРЯДЫ", "INSTRUCTION":"ВЕДИ ПАЛЬЦЕМ • УКЛОНЯЙСЯ • СОБИРАЙ", "GAME_OVER":"ИГРА ЗАВЕРШЕНА", "FINAL":"СЧЁТ", "RETRY":"ЕЩЁ РАЗ", "PAUSED":"ПАУЗА", "RESUME":"ПРОДОЛЖИТЬ ИГРУ", "RESTART":"НАЧАТЬ ЗАНОВО", "HOME":"ГЛАВНОЕ МЕНЮ", "PLAY":"НАЧАТЬ ИГРУ", "TAGLINE":"УКЛОНЯЙСЯ. СОБИРАЙ. ПОБЕЙ РЕКОРД.", "RECENT":"ПОСЛЕДНИЕ ЗАБЕГИ", "HOWTO":"ВЕДИ ПАЛЬЦЕМ — ЯДРО ОСТАЁТСЯ ВЫШЕ НЕГО", "READY":"ПРИГОТОВЬСЯ", "SETTINGS":"НАСТРОЙКИ", "SOUND_ON":"ЗВУК: ВКЛ", "SOUND_OFF":"ЗВУК: ВЫКЛ", "SKIN":"СКИН ИГРОКА"}
	}
	return strings[language].get(key, key)
