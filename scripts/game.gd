extends Node2D

signal story_replay_requested

const W := 450.0
const H := 800.0
const G := 980.0
const R := 18.0
const START_Y := 567.0
const START_X := 97.0
const GOLD := Color("#ffe8aa")
const TEAL := Color("#6dfbe1")
const DARK := Color("#092031")
const TIER := 146.0
const MODE_NAMES := ["Easy","Medium","Hard"]
# Delay, slow rise, catch-up rate and desired headroom (in world pixels).
const WATER_MODES := [
	Vector4(13.0,12.0,34.0,335.0),
	Vector4(9.0,23.0,62.0,260.0),
	Vector4(5.0,39.0,101.0,195.0)
]
const FOOT_REACH := 17.0
const WALL_LEDGE_GAP := 12.0 # Art only; does not extend the collidable span.
const TAP_MAX_TIME := 0.18
const POINTER_DRAG_DISTANCE := 12.0
const AIM_TUTORIAL_PEAK := 4
const AIM_PREVIEW_DIVISOR := 3.0
const HIT_SHAKE_DISTANCE := 5.0
const HIT_SHAKE_DURATION := 0.2
const HIT_SHAKE_FREQUENCY := 24.0
const HIT_FREEZE_DURATION := 0.06
const PERFECT_DISTANCE := 12.0
const PERFECT_DURATION := 0.6
const PERFECT_TEXT_RISE := 42.0
const PERFECT_TEXT_OFFSET := 40.0
const PERFECT_TEXT_SIZE := 22
const PERFECT_PARTICLE_COUNT := 6
const PERFECT_PARTICLE_SPREAD := 44.0
const PERFECT_PARTICLE_RISE := 34.0
const PERFECT_PARTICLE_SIZE := 2.4
const MOVING_FLOORS := [3,7,10,13,16,19,22,25,28]
const MOVING_FIRST_AMPLITUDE := 18.0
const MOVING_MAX_AMPLITUDE := 43.0
const MOVING_FIRST_PERIOD := 5.0
const MOVING_FAST_PERIOD := 3.8
const MOVING_FIRST_WIDTH := 180.0
const MOVING_TRACK_COLOR := Color("#7aa6a8")
const TRAJECTORY_STEP := 1.0/120.0
const WIND_FLOORS := [3,7,11,15,19,23,27]
const WIND_FIRST_FORCE := 65.0
const WIND_MAX_FORCE := 205.0
const WIND_FIRST_HEIGHT := 72.0
const WIND_MAX_HEIGHT := 112.0
const WIND_PARTICLES := 13
const WIND_PARTICLE_SPEED := 52.0
const WIND_COLOR := Color(0.52,0.88,0.91,0.64)
const BAT_FLOORS := [4,8,12,16,20,24,28]
const BAT_TRIGGER_RANGE := 290.0
const BAT_FIRST_SPEED := 64.0
const BAT_MAX_SPEED := 112.0
const BAT_FIRST_WARNING := 1.65
const BAT_MIN_WARNING := 1.05
const BAT_FIRST_REST := 3.5
const BAT_MIN_REST := 2.3
const BAT_MARGIN := 32.0
const BAT_HEIGHT_OFFSET := 62.0
const BAT_BOB := 9.0
const BAT_BOB_FREQUENCY := 0.8
const BAT_HIT_RADIUS := 27.0
const BAT_KNOCK := 225.0
const BAT_LIFT := -245.0
const BAT_INVULNERABILITY := 0.95
const BAT_WARNING_COLOR := Color("#ffcc81")
const BAT_BODY_COLOR := Color("#151c32")
const BAT_WING_EDGE := Color("#647e92")
const LanternAnimator = preload("res://scripts/lantern_animator.gd")
const SAVE := "user://bell_tower.cfg"
# Campaign data is deliberately separate from endless save slots and scores.
const LEVEL_SAVE := "user://bell_tower_levels.cfg"
const LEVEL_FLOORS := 30
const LEVEL_COUNT := 3
const LEVEL_SEEDS := [194731, 867539, 503891]
const LEVEL_NAMES := ["THE LOWER TOWER","THE OLD BELFRY","THE SUMMIT"]
const LEVEL_MECHANICS := ["MOVING PLATFORMS","WIND ZONES","BAT ENCOUNTERS"]
var active_level := 0 # 0 = endless, 1–3 = campaign.
var level_unlocked := 1
var level_records := {}
var level_stones: Array[Node2D] = [] # floor index -> primary ledge (0–30).
const StarWallet = preload("res://scripts/star_wallet.gd")
var wallet = StarWallet.new()
var wallet_run_id := ""
var run_claims_counted := {}
var combo := 0
var skin_notice := ""
var star_wallet: int:
	get: return wallet.balance
var tex := {}
var font: Font
var sans: Font
var gold_button: Texture2D
var rng := RandomNumberGenerator.new()
var state := "home"
var p := Vector2.ZERO
var v := Vector2.ZERO
var tier := 0
var stars := 0
var best := 0
var peak := 0
var new_best := false
var ground = null
var boost := true
var flash := 0.0
var squash := 0.0
var inv := 0.0
var bell_cd := 0.0
var spring := 0.0
var spring_target: Node2D
var spring_steps := 0
var spring_flight := false
var spring_rng := RandomNumberGenerator.new()
var difficulty := 0
var view_h := H
var aim_cache_key := Vector4.INF
var aim_cache_time := -INF
var wind_zones: Array[Dictionary] = []
var level_bats: Array[Dictionary] = []
var aim_points := PackedVector2Array()
var aim_landing := Vector2.INF
var clock := 0.0
var motion_clock := 0.0
var screen_age := 1.0
var previous_screen := "home"
var saved_runs := {}
# If an existing slot is unreadable, its run ID is unknown: defer cleanup.
var wallet_unreadable_slots := {}
var switch_motion := {}
var feedback_rect := Rect2()
var feedback_age := 1.0
var finger_point := Vector2.ZERO
var finger_age := 1.0
var score_visual := 0.0
var visual_stars := 0
var star_pulse := 0.0
var run_time := 0.0
var water := 748.0
var camera := 0.0
var next_tier := 0
var route_x := 0.0
var platforms: Array = []
var hazards: Array = []
var pickups: Array = []
var particles: Array = []
var aim := false
var pointer := -99
var down := Vector2.ZERO
var pointer_started_usec := 0
var pointer_travel := 0.0
var air_pointer := false
var cursor_point := Vector2.ZERO:
	set(value):
		cursor_point = value
		if pointer != -99:
			pointer_travel = maxf(pointer_travel,down.distance_to(value))
var shake_left := 0.0
var hit_freeze_left := 0.0
var perfect_left := 0.0
var perfect_at := Vector2.ZERO
var ui: Control
var buttons := {}
# Fresh installations have haptics enabled; explicit saved OFF is still
# loaded by read_save(). Desktop never sends handheld vibration commands.
var opts := {"Music":true, "Sound Effects":true, "Haptics":true}
# Short event pulses, rather than imperceptible 9/12ms blips or vibration
# on every rendered frame. Keep the device's native amplitude setting.
const HAPTIC_PULSES := {
	"menu":40,"enabled":95,"jump":42,"land":38,"perfect":58,
	"spring":70,"boost":55,"pickup":40,"hit":80,"complete":105,"out":110
}
const HAPTIC_GAP_MS := 15
var last_haptic_end_ms := -1
var last_haptic_duration_ms := 0
var sounds := {}
var music: AudioStreamPlayer
var active_effects: Array[AudioStreamPlayer] = []
const EFFECT_GAIN := {"jump":-9.0,"land":-13.0,"spring":-8.0,"boost":-10.0,"bell":-11.0,"star":-12.0,"hit":-10.0,"splash":-10.0,"out":-9.0,"oil":-13.0,"ui":-16.0}
var defeat_time := 0.0
var defeat_flood := false
var defeat_ui_ready := false
var airborne_time := 0.0
var hurt_left := 0.0
var aim_load := 0.0
var landing_left := 0.0
const LANDING_LENGTH := 0.24
var facing := 1.0
var floor_edges := {}
var rig = LanternAnimator.new()
var boost_seen := false
var run_seed := -1
var desktop_hosted := false

func _ready() -> void:
	for id in ["tower","lantern","unlit","stone","crack","spring","bell","spikes","star","oil","glow"]:
		var asset_path := "res://art/%s.svg" % id
		if id == "tower": asset_path = "res://art/tower.jpg"
		tex[id] = load(asset_path)
	for id in ["home","settings","out","home-fill","out-fill","switch-on","switch-off","pause-panel","left-badge","star-badge","pause-badge","boost-badge","stone","stone-right","spring","bell","star","lantern"]:
		var res: String = "res://art/reference/"+id+(".jpg" if id in ["home","settings","out"] else ".png")
		tex["ref_"+id] = load(res)
	for id in ["stone","stone-right","spring","bell","star","lantern"]:
		tex[id] = tex["ref_"+id]
	tex["stone-floating"] = load("res://art/reference/stone-floating.png")
	tex.unlit = tex.lantern
	rig.setup(tex.lantern,preload("res://art/reference/lantern-standing.png"))
	floor_edges.stone = sample_floor_edge(tex.stone)
	floor_edges["stone-right"] = sample_floor_edge(tex["stone-right"])
	floor_edges["stone-floating"] = sample_floor_edge(tex["stone-floating"])
	gold_button = load("res://art/button-gold.svg")
	font = load("res://art/title.ttf")
	sans = load("res://art/body.ttf")
	for id in ["jump","land","boost","spring","bell","star","hit","splash","out","oil","ui"]:
		sounds[id] = load("res://audio/%s.wav" % id)
	music = AudioStreamPlayer.new()
	var soundtrack: AudioStreamOggVorbis = load("res://audio/music.ogg")
	soundtrack.loop = true
	music.stream = soundtrack
	music.volume_db = -9.0
	add_child(music)
	read_save()
	read_level_progress()
	wallet.load_state()
	load_run_slots()
	for key in opts: switch_motion[key] = 1.0 if opts[key] else 0.0
	spring_rng.randomize()
	if OS.has_feature("android"):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	get_viewport().size_changed.connect(refresh_layout)
	refresh_layout()
	apply_music()

func read_save() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE) != OK: return
	best = int(cfg.get_value("run","best",0))
	difficulty = clampi(int(cfg.get_value("settings","difficulty",0)),0,2)
	for key in opts: opts[key] = bool(cfg.get_value("settings",key,opts[key]))

func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("run","best",best)
	for key in opts: cfg.set_value("settings",key,opts[key])
	cfg.set_value("settings","difficulty",difficulty)
	cfg.save(SAVE)

func read_level_progress() -> void:
	level_unlocked = 1
	level_records.clear()
	var cfg := ConfigFile.new()
	if cfg.load(LEVEL_SAVE)!=OK: return
	level_unlocked = clampi(int(cfg.get_value("campaign","unlocked",1)),1,LEVEL_COUNT)
	for n in range(1,LEVEL_COUNT+1):
		var record:Variant = cfg.get_value("campaign","level_%d"%n,{})
		if record is Dictionary and record.get("completed",false):
			level_records[n] = {"completed":true,"best_time":maxf(0.0,float(record.get("best_time",0.0))),"best_stars":maxi(0,int(record.get("best_stars",0)))}

func save_level_progress() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("campaign","unlocked",level_unlocked)
	for n in level_records:
		cfg.set_value("campaign","level_%d"%n,level_records[n])
	if cfg.save(LEVEL_SAVE+".tmp")==OK:
		DirAccess.rename_absolute(ProjectSettings.globalize_path(LEVEL_SAVE+".tmp"),ProjectSettings.globalize_path(LEVEL_SAVE))

func level_time_text(seconds:float) -> String:
	var tenths := maxi(0,roundi(seconds*10.0))
	return "%02d:%02d.%d" % [floori(tenths/600.0),floori(tenths/10.0)%60,tenths%10]

func level_record_text(level:int) -> String:
	if not level_records.has(level): return "No clear yet" if level<=level_unlocked else "Complete previous level"
	var record:Dictionary = level_records[level]
	return "Best %s  ·  %d stars"%[level_time_text(float(record.best_time)),int(record.best_stars)]

func start_level(level:int) -> void:
	if level<1 or level>LEVEL_COUNT or level>level_unlocked: return
	active_level = level
	start_run()

func select_level_difficulty(mode:int) -> void:
	choose_difficulty(mode)
	build_ui()

func complete_level() -> void:
	if active_level<=0 or state!="play" or tier!=LEVEL_FLOORS or ground==null: return
	var previous:Dictionary = level_records.get(active_level,{})
	var prior_time:float = float(previous.get("best_time",0.0))
	level_records[active_level] = {
		"completed":true,
		"best_time":run_time if prior_time<=0.0 else minf(run_time,prior_time),
		"best_stars":maxi(stars,int(previous.get("best_stars",0)))
	}
	level_unlocked = maxi(level_unlocked,mini(LEVEL_COUNT,active_level+1))
	save_level_progress()
	camera = minf(camera,p.y-view_h*0.655)
	fx(p-Vector2(0,56),GOLD,30,2.4)
	sound("bell")
	buzz("complete")
	set_screen("level_complete")

func apply_music() -> void:
	if opts.Music and not music.playing: music.play()
	if not opts.Music: music.stop()
	if not opts["Sound Effects"]:
		for effect in active_effects:
			if is_instance_valid(effect):
				effect.stop()
				effect.queue_free()
		active_effects.clear()

func sound(id:String) -> void:
	if not opts["Sound Effects"]: return
	if active_effects.size() >= 8:
		var oldest: AudioStreamPlayer = active_effects.pop_front()
		if is_instance_valid(oldest):
			oldest.stop()
			oldest.queue_free()
	var player := AudioStreamPlayer.new()
	player.stream = sounds.get(id)
	if player.stream == null:
		player.free()
		return
	player.volume_db = EFFECT_GAIN.get(id,-12.0)
	if id in ["jump","land"]: player.pitch_scale = randf_range(0.96,1.04)
	add_child(player)
	active_effects.append(player)
	player.finished.connect(func():
		active_effects.erase(player)
		player.queue_free())
	player.play()

func haptics_supported() -> bool:
	return not desktop_hosted and OS.get_name() in ["Android","iOS"]

func haptic_now_ms() -> int:
	return Time.get_ticks_msec()

func emit_haptic(ms:int) -> void:
	# Godot's native implementation handles Android/iOS and the device's
	# default motor amplitude. The Android presets include VIBRATE.
	Input.vibrate_handheld(ms,-1.0)

func buzz(event:String) -> void:
	if not opts.Haptics or not haptics_supported(): return
	var duration:=int(HAPTIC_PULSES.get(event,0))
	if duration<=0: return
	var now:=haptic_now_ms()
	# An acknowledged pickup/landing in the same tick should not replace
	# an active stronger impact. A stronger event may interrupt a weak one.
	if now<last_haptic_end_ms+HAPTIC_GAP_MS and duration<=last_haptic_duration_ms:
		return
	last_haptic_duration_ms=duration
	last_haptic_end_ms=now+duration
	emit_haptic(duration)

func set_screen(screen:String) -> void:
	if screen!=state:
		previous_screen = state
		screen_age = 0.0
		feedback_age = 1.0
	if state in ["play","pause"] and screen in ["home","pause"]:
		persist_run()
		if screen=="home": finish_record()
	cancel_pointer()
	if screen=="play": reset_action_effects()
	if screen in ["home","levels","modes","continue"]: active_level=0
	state = screen
	prune_wallet_claims()
	if state == "skins": skin_notice = "Earn stars while climbing."
	if state == "out":
		defeat_time = 0.0
		defeat_ui_ready = false
	build_ui()

func begin_wallet_run() -> void:
	wallet_run_id = wallet.fresh_run_id()
	run_claims_counted.clear()
	combo = 0

func skin_tint(id:String="") -> Color:
	return StarWallet.TINTS.get(wallet.selected if id.is_empty() else id,Color.WHITE)

func skin_glow(id:String="") -> Color:
	return StarWallet.GLOWS.get(wallet.selected if id.is_empty() else id,Color(1,0.77,0.45))

func skin_action_label(id:String) -> String:
	if wallet.selected==id: return "EQUIPPED"
	if id in wallet.owned: return "EQUIP"
	return "BUY  ·  %d" % int(StarWallet.PRICES[id])

func choose_skin(id:String) -> void:
	skin_notice = wallet.choose(id)
	build_ui()

func start_run() -> void:
	if state in ["play","pause"]: finish_record()
	begin_wallet_run()
	if run_seed < 0: rng.randomize()
	else: rng.seed = run_seed
	p = Vector2(START_X,START_Y-R)
	v = Vector2.ZERO
	tier = 0
	stars = 0
	peak = 0
	score_visual = 0.0
	visual_stars = 0
	star_pulse = 0.0
	new_best = false
	boost = true
	boost_seen = false
	inv = 0.0
	bell_cd = 0.0
	flash = 0.0
	squash = 0.0
	spring = 0.0
	spring_target = null
	spring_flight = false
	spring_steps = 0
	aim_cache_key = Vector4.INF
	camera = maxf(0.0,H-view_h)*0.65
	water = 750.0
	run_time = 0.0
	airborne_time = 0.0
	hurt_left = 0.0
	aim_load = 0.0
	landing_left = 0.0
	facing = 1.0
	defeat_flood = false
	for old in platforms+hazards: old.queue_free()
	platforms.clear()
	hazards.clear()
	pickups.clear()
	particles.clear()
	level_stones.clear()
	wind_zones.clear()
	level_bats.clear()
	if active_level>0:
		generate_level()
		configure_moving_platforms()
		configure_wind_zones()
		configure_level_bats()
		set_screen("play")
		return
	ground = platform(96,0,192,"stone")
	platform(377,1,145,"stone")
	platform(98,2,192,"stone")
	platform(275,3,134,"stone")
	var lesson_spring = platform(132,2,66,"spring")
	lesson_spring.sprite_only = true
	pickups.append({"p":Vector2(258,324),"kind":"star","taken":false})
	pickups.append({"p":Vector2(119,y_for(3)-34),"kind":"star","taken":false})
	make_hazard(398,155,"bell",0.19)
	route_x = 275.0
	next_tier = 4
	fill_tower()
	set_screen("play")
	persist_run()

# All primary ledges exist from the start, and the finite layout uses a
# dedicated seed, independent of particles, pickups, inputs and frame rate.
func generate_level() -> void:
	var layout_rng := RandomNumberGenerator.new()
	layout_rng.seed = LEVEL_SEEDS[active_level-1]
	spring_rng.seed = LEVEL_SEEDS[active_level-1]+761
	ground = platform(96,0,192,"stone")
	level_stones.append(ground)
	route_x = ground.position.x
	for t in range(1,LEVEL_FLOORS):
		var side := 1.0 if route_x<W/2.0 else -1.0
		var spread := layout_rng.randf_range(105.0,164.0)+float(active_level-1)*11.0
		var x := clampf(route_x+side*spread,76.0,374.0)
		# Leave enough space for a bonus spring just below the terminal floor.
		if t==LEVEL_FLOORS-1: x = 356.0 if side>0 else 94.0
		if not normal_route(x-route_x,TIER): x=clampf(route_x+side*112.0,76.0,374.0)
		var width:float = [152.0,132.0,114.0][active_level-1]+layout_rng.randf_range(-5.0,5.0)
		var ledge := platform(x,t,width,"stone")
		level_stones.append(ledge)
		pickups.append({"p":Vector2(x,y_for(t)-43.0),"kind":"star","taken":false})
		var other := W-x
		if t in [4,8,13,18,23,27,29] and absf(other-x)>150.0:
			platform(other,t,66.0,"spring")
			pickups.append({"p":Vector2(other,y_for(t)-65.0),"kind":"star","taken":false})
		# A dangerous side ledge is optional; the primary path always remains solid.
		elif active_level>=2 and t%5==0 and absf(other-x)>150.0:
			platform(other,t,70.0,"crack")
			make_hazard(other,y_for(t)-12.0,"spikes",0.0)
		route_x=x
	level_stones.append(platform(W*0.5,LEVEL_FLOORS,W-40.0,"stone"))
	next_tier=LEVEL_FLOORS+1

func y_for(t:int) -> float:
	return START_Y-TIER*t

func platform(x:float,t:int,width:float,kind:String) -> Node2D:
	var node = preload("res://scenes/Platform.tscn").instantiate()
	node.configure(x,y_for(t),t,width,kind)
	add_child(node)
	platforms.append(node)
	return node

# Introduce a wide, slow moving ledge on floor 3, then gradually increase travel.
func configure_moving_platforms() -> void:
	if active_level!=1: return
	for a in platforms:
		if a.kind!="stone" or not MOVING_FLOORS.has(a.tier): continue
		var difficulty_curve := float(MOVING_FLOORS.find(a.tier))/float(MOVING_FLOORS.size()-1)
		if a.tier==MOVING_FLOORS[0]: a.width=maxf(a.width,MOVING_FIRST_WIDTH)
		var amplitude := lerpf(MOVING_FIRST_AMPLITUDE,MOVING_MAX_AMPLITUDE,difficulty_curve)
		var period := lerpf(MOVING_FIRST_PERIOD,MOVING_FAST_PERIOD,difficulty_curve)
		a.set_horizontal_motion(amplitude,period,1.0 if a.tier%2==0 else -1.0,W)

func update_moving_platforms() -> void:
	if active_level!=1: return
	for a in platforms:
		var dx:float=a.advance_motion(run_time)
		if a==ground: p.x+=dx

# Wind occupies a band between two consecutive floors, leaving safe landings.
func configure_wind_zones() -> void:
	if active_level!=2: return
	for i in WIND_FLOORS.size():
		var floor_number:int=WIND_FLOORS[i]
		var curve:=float(i)/float(WIND_FLOORS.size()-1)
		var height:=lerpf(WIND_FIRST_HEIGHT,WIND_MAX_HEIGHT,curve)
		var band_y:=y_for(floor_number+1)+(TIER-height)*0.5
		var direction:=1.0 if i%2==0 else -1.0
		wind_zones.append({"rect":Rect2(0.0,band_y,W,height),"force":direction*lerpf(WIND_FIRST_FORCE,WIND_MAX_FORCE,curve)})

func wind_force_at(at:Vector2) -> float:
	# Protected spring flight must remain safe in all three modes.
	if active_level!=2 or spring_flight: return 0.0
	for zone in wind_zones:
		if zone.rect.has_point(at): return zone.force
	return 0.0

# Every bat first warns from the side before entering the tower. The first
# encounter is slow, with a long warning; later bats cross more often.
func configure_level_bats() -> void:
	if active_level!=3: return
	for i in BAT_FLOORS.size():
		var curve:=float(i)/float(BAT_FLOORS.size()-1)
		var direction:=1.0 if i%2==0 else -1.0
		# The flight lane is above the ledge, not along its safe landing surface.
		level_bats.append({"floor":BAT_FLOORS[i],"y":y_for(BAT_FLOORS[i])-BAT_HEIGHT_OFFSET,
			"direction":direction,"speed":lerpf(BAT_FIRST_SPEED,BAT_MAX_SPEED,curve),
			"warning":lerpf(BAT_FIRST_WARNING,BAT_MIN_WARNING,curve),
			"rest":lerpf(BAT_FIRST_REST,BAT_MIN_REST,curve),"triggered_at":-1.0})

func bat_state_at(bat:Dictionary,time:float) -> Dictionary:
	if bat.triggered_at<0.0: return {"phase":"idle","p":Vector2.INF}
	var duration:float=(W+2.0*BAT_MARGIN)/bat.speed
	var age:=fposmod(time-float(bat.triggered_at),float(bat.warning)+duration+float(bat.rest))
	var direction:float=bat.direction
	if age<bat.warning:
		return {"phase":"warning","p":Vector2(28.0 if direction>0.0 else W-28.0,bat.y)}
	if age>=bat.warning+duration: return {"phase":"rest","p":Vector2.INF}
	var flight_age:float=age-bat.warning
	var x:float=(-BAT_MARGIN if direction>0.0 else W+BAT_MARGIN)+direction*bat.speed*flight_age
	return {"phase":"flight","p":Vector2(x,bat.y+sin(flight_age*TAU*BAT_BOB_FREQUENCY)*BAT_BOB)}

func update_level_bats() -> void:
	if active_level!=3 or spring_flight or spring>0.0: return
	for bat in level_bats:
		if bat.triggered_at<0.0 and absf(p.y-bat.y)<=BAT_TRIGGER_RANGE: bat.triggered_at=run_time
		var flight:=bat_state_at(bat,run_time)
		if flight.phase!="flight" or inv>0.0: continue
		var at:Vector2=flight.p
		if p.distance_to(at)>=BAT_HIT_RADIUS: continue
		inv=BAT_INVULNERABILITY
		knock(at,BAT_KNOCK,BAT_LIFT)
		hurt_left=LanternAnimator.DAMAGE_LENGTH
		sound("hit")
		buzz("hit")
		hit_feedback()
		return

func clear_old() -> void:
	if active_level>0: return # finite route, all floors remain available for retry QA and mechanics
	for a in platforms.duplicate():
		if a.position.y > water+100 and a != ground and a != spring_target:
			platforms.erase(a)
			a.queue_free()
	for a in hazards.duplicate():
		if a.position.y > water+260:
			hazards.erase(a)
			a.queue_free()
	for a in pickups.duplicate():
		if a.p.y > water+100: pickups.erase(a)

func make_hazard(x:float,y:float,kind:String,phase:float) -> void:
	var node = preload("res://scenes/Hazard.tscn").instantiate()
	node.configure(x,y,kind,phase,run_time)
	add_child(node)
	hazards.append(node)

func normal_route(dx:float,dy:float) -> bool:
	var vy := -620.0
	var discriminant := vy*vy-2.0*G*dy
	if discriminant <= 0.0: return false
	var flight := (-vy+sqrt(discriminant))/G
	return Vector2(dx/flight,vy).length() <= 735.0

func fill_tower() -> void:
	if active_level>0: return
	while y_for(next_tier) > camera-430.0:
		add_tier()

func add_tier() -> void:
	if active_level>0: return
	var t := next_tier
	var side := 1.0 if route_x < W/2.0 else -1.0
	var d := minf((t-4)*0.018,1.0)
	var x := clampf(route_x+side*rng.randf_range(105+36*d,167+38*d),70,380)
	if not normal_route(x-route_x,TIER): x = clampf(route_x+side*112.0,74,376)
	platform(x,t,lerpf(134,78,d)+rng.randf_range(-6,6),"stone")
	var other := W-x+rng.randf_range(-25,25)
	if t%3 != 1 and absf(other-x) > 129:
		var kind := "spring" if t%4==0 else "crack"
		other = clampf(other,54,396)
		platform(other,t,70,kind)
		pickups.append({"p":Vector2(other,y_for(t)-43),"kind":"star","taken":false})
		if t >= 7 and t%5 == 0: make_hazard(other+26*signf(other-x),y_for(t)-12,"spikes",0.0)
	else:
		pickups.append({"p":Vector2(x+side*13,y_for(t)-42),"kind":"star","taken":false})
	if t%5 == 2:
		var edge := 33.0 if x > W/2.0 else W-33.0
		make_hazard(edge,y_for(t)-166,"bell",rng.randf_range(0,TAU))
	route_x = x
	next_tier += 1

func velocity(offset:Vector2) -> Vector2:
	var drag := -offset.limit_length(125.0)
	return drag*6.85

func start_pointer(id:int,at:Vector2) -> void:
	if state != "play" or spring>0.0 or pointer != -99: return
	down = at
	pointer_started_usec = Time.get_ticks_usec()
	pointer_travel = 0.0
	pointer = id
	finger_age = 0.0
	finger_point = at
	cursor_point = at
	air_pointer = ground == null
	aim = not air_pointer

func cancel_pointer() -> void:
	aim = false
	pointer = -99
	air_pointer = false
	pointer_started_usec = Time.get_ticks_usec()
	pointer_travel = 0.0

func end_pointer(id:int,at:Vector2,canceled:bool=false) -> void:
	if pointer != id: return
	cursor_point = at
	if not canceled:
		if aim and ground != null and spring<=0.0 and (at-down).length() >= POINTER_DRAG_DISTANCE:
			jump(velocity(at-down))
		elif air_pointer and ground == null and float(Time.get_ticks_usec()-pointer_started_usec)/1000000.0<TAP_MAX_TIME and pointer_travel<POINTER_DRAG_DISTANCE:
			use_boost()
	cancel_pointer()

func _input(event:InputEvent) -> void:
	if pointer == -99: return
	# Track the whole held gesture, even when it crosses a GUI control.
	if event is InputEventScreenDrag and event.index == pointer:
		cursor_point = event.position
	elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION and pointer == -1:
		cursor_point = event.position
	if event is InputEventScreenTouch and not event.pressed and event.index == pointer:
		end_pointer(event.index,event.position,event.canceled)
		get_viewport().set_input_as_handled()
	if event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed and pointer == -1:
		end_pointer(-1,event.position)
		get_viewport().set_input_as_handled()

func _unhandled_input(event:InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if state == "play": set_screen("pause")
			elif state == "pause": set_screen("play")
			elif state in ["settings","modes","levels","skins"]: set_screen("home")
			elif state=="level_complete": set_screen("levels")
			elif state=="continue": set_screen("modes")
		elif event.keycode == KEY_SPACE and state == "play":
			use_boost()
		return
	if state != "play": return
	if event is InputEventScreenTouch:
		if event.pressed: start_pointer(event.index,event.position)
		else: end_pointer(event.index,event.position,event.canceled)
	elif event is InputEventScreenDrag and pointer == event.index:
		cursor_point = event.position
	elif event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed: start_pointer(-1,event.position)
		else: end_pointer(-1,event.position)
	elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION and pointer == -1:
		cursor_point = event.position

func _notification(what:int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and state in ["play","pause"]:
		persist_run()
		finish_record()
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if state == "play": set_screen("pause")
		elif state in ["pause","settings","modes","levels","skins"]: set_screen("home")
		elif state=="level_complete": set_screen("levels")
		elif state=="continue": set_screen("modes")
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED] and state == "play":
		set_screen("pause")

func jump(launch:Vector2, spring_jump:bool=false) -> void:
	if ground == null: return
	ground = null
	v = launch
	airborne_time = 0.0
	aim_load = 0.0
	landing_left = 0.0
	squash = -0.13
	fx(p+Vector2(0,R),GOLD,9,1.0)
	sound("spring" if spring_jump else "jump")
	buzz("spring" if spring_jump else "jump")

func use_boost() -> void:
	if ground != null or not boost or state != "play" or spring_flight: return
	boost = false
	boost_seen = true
	v.y = minf(v.y, maxf(v.y-260.0,-1050.0))
	flash = 0.32
	fx(p+Vector2(0,12),Color("#ffad50"),16,1.6)
	sound("boost")
	buzz("boost")

func choose_spring_destination(level:int) -> Node2D:
	spring_steps = spring_rng.randi_range(3,5)
	var destination := level+spring_steps
	if active_level>0:
		# Near the summit the remaining floor count takes precedence over +3–5.
		destination = mini(LEVEL_FLOORS,destination)
		spring_steps = maxi(0,destination-level)
		return level_stones[destination]
	# Place the ordinary route before solving the trajectory, even off screen.
	while next_tier<=destination:
		add_tier()
	for a in platforms:
		if a.tier==destination and a.kind=="stone" and not a.broken: return a
	# A missing ledge should never turn a bonus bounce into a fall.
	return platform(clampf(p.x,75.0,W-75.0),destination,130.0,"stone")

func launch_spring() -> void:
	if ground==null or not is_instance_valid(spring_target): return
	var dy:float = spring_target.surface_y()-R-p.y
	# Apex is above the destination but below the next platform's surface.
	var vy := -sqrt(2.0*G*(-dy+75.0))
	var landing_t := (-vy+sqrt(vy*vy+2.0*G*dy))/G
	var vx:float = (spring_target.x_at(run_time+landing_t)-p.x)/landing_t
	spring_flight = true
	jump(Vector2(vx,vy),true)

func land(a:Node2D) -> void:
	var spring_arrival := spring_flight
	spring_flight = false
	spring_target = null
	spring_steps = 0
	p.y = a.surface_y()-R
	v = Vector2.ZERO
	tier = a.tier
	ground = a
	boost = true
	squash = 0.22
	landing_left = LANDING_LENGTH
	fx(p+Vector2(0,R),Color("#d4b377"),8,0.75)
	if spring_arrival:
		inv = maxf(inv,0.65)
		water = maxf(water,p.y+R+100.0)
	if a.kind == "crack" and a.warning < 0.0: a.warning = 0.82
	if a.kind == "spring":
		spring = 0.16
		spring_target = choose_spring_destination(a.tier)
	else:
		sound("land")
		var landing_haptic:="land"
		if air_pointer and pointer != -99:
			air_pointer = false
			aim = true
		if not spring_arrival:
			if absf(p.x-a.position.x)<=PERFECT_DISTANCE:
				combo += 1
				perfect_at = p
				perfect_left = PERFECT_DURATION
				landing_haptic="perfect"
			else:
				combo = 0
		buzz(landing_haptic)
	if state=="play": persist_run()

func landing_hit(before:Vector2,after:Vector2,only:Node2D=null,from_time:float=-1.0,to_time:float=-1.0) -> Dictionary:
	var step_start := run_time if from_time<0.0 else from_time
	var step_end := run_time if to_time<0.0 else to_time
	if after.y<=before.y: return {}
	var hit = null
	var earliest := 2.0
	var best_support := -INF
	for a in platforms:
		if a.broken or (only!=null and a!=only): continue
		var surface:float = a.surface_y()
		if before.y+R>surface+0.01 or after.y+R<surface: continue
		var ratio := clampf((surface-R-before.y)/(after.y-before.y),0.0,1.0)
		var cross := lerpf(before.x,after.x,ratio)
		var center:float = a.x_at(lerpf(step_start,step_end,ratio))
		var left:float = center-a.width*0.5
		var right:float = center+a.width*0.5
		var support := minf(cross-left,right-cross)
		if support < -FOOT_REACH: continue
		if ratio < earliest-0.0001 or (absf(ratio-earliest)<0.0001 and support>best_support):
			earliest = ratio
			best_support = support
			hit = a
	if hit==null: return {}
	# Keep the same offset from the moving ledge for the remainder of the tick.
	var carry:float = hit.x_at(step_end)-hit.x_at(lerpf(step_start,step_end,earliest))
	return {"ledge":hit,"point":Vector2(lerpf(before.x,after.x,earliest)+carry,hit.surface_y()-R)}

func air_step(at:Vector2,speed:Vector2,dt:float) -> Vector4:
	var wind:=wind_force_at(at)
	at += speed*dt+Vector2(wind*dt*dt*0.5,G*dt*dt*0.5)
	speed.x += wind*dt
	speed.y += G*dt
	if at.x<R or at.x>W-R:
		at.x = clampf(at.x,R,W-R)
		speed.x *= -0.18
	return Vector4(at.x,at.y,speed.x,speed.y)

func refresh_aim(launch:Vector2) -> void:
	var key := Vector4(p.x,p.y,launch.x,launch.y)
	if key==aim_cache_key and (active_level!=1 or aim_cache_time==run_time): return
	aim_cache_key = key
	aim_cache_time = run_time
	aim_points.clear()
	aim_landing = Vector2.INF
	var sim := p
	var mov := launch
	for i in range(1,241):
		var step := air_step(sim,mov,TRAJECTORY_STEP)
		var next := Vector2(step.x,step.y)
		var from_time := run_time+float(i-1)*TRAJECTORY_STEP
		var hit := landing_hit(sim,next,null,from_time,from_time+TRAJECTORY_STEP)
		if not hit.is_empty():
			aim_landing = hit.point
			break
		if i%5==0: aim_points.append(next)
		if next.y>water+30.0: break
		sim = next
		mov = Vector2(step.z,step.w)

func aim_preview_count() -> int:
	return aim_points.size() if peak<AIM_TUTORIAL_PEAK else floori(aim_points.size()/AIM_PREVIEW_DIVISOR)

func show_aim_landing() -> bool:
	return peak<AIM_TUTORIAL_PEAK and aim_landing!=Vector2.INF

func reset_action_effects() -> void:
	shake_left = 0.0
	hit_freeze_left = 0.0
	perfect_left = 0.0
	perfect_at = Vector2.ZERO

func hit_feedback() -> void:
	shake_left = HIT_SHAKE_DURATION
	hit_freeze_left = HIT_FREEZE_DURATION
	if combo>0:
		combo = 0
		if state=="play": persist_run()

func world_shake() -> Vector2:
	if shake_left<=0.0: return Vector2.ZERO
	var age := HIT_SHAKE_DURATION-shake_left
	return Vector2.from_angle(age*TAU*HIT_SHAKE_FREQUENCY)*HIT_SHAKE_DISTANCE*(shake_left/HIT_SHAKE_DURATION)

func water_height_at(previous:float,dt:float) -> float:
	var mode:Vector4 = WATER_MODES[difficulty]
	if run_time<=mode.x: return previous
	var target := minf(previous,maxf(p.y+mode.w,camera+view_h*0.83))
	return minf(previous-dt*(mode.y+minf(peak*0.12,15.0)),move_toward(previous,target,dt*mode.z))

func finish_record() -> void:
	if active_level>0: return
	if peak > best:
		best = peak
		new_best = true
		save()

func end_run(flood:bool) -> void:
	if state != "play": return
	defeat_flood = flood
	hurt_left = 0.0
	fx(p,Color("#77dbd8") if flood else GOLD,29,2.3)
	if flood: sound("splash")
	sound("out")
	buzz("out")
	finish_record()
	if active_level==0: remove_run_slot(difficulty)
	set_screen("out")

func update_effects(dt:float) -> void:
	for item in particles.duplicate():
		item.life -= dt
		if item.life <= 0:
			particles.erase(item)
		else:
			item.v.y += 150.0*dt
			item.p += item.v*dt
func pause_motion() -> float:
	return smoothstep(0.0,0.24,screen_age)

func update_presentation(dt:float) -> void:
	motion_clock += dt
	screen_age += dt
	feedback_age += dt
	finger_age += dt
	for key in opts:
		switch_motion[key] = lerpf(float(switch_motion.get(key,0.0)),1.0 if opts[key] else 0.0,1.0-exp(-dt*20.0))
	score_visual = move_toward(score_visual,float(peak),dt*maxf(16.0,absf(float(peak)-score_visual)*9.0))
	if stars!=visual_stars:
		visual_stars=stars
		star_pulse=1.0
	star_pulse=maxf(0.0,star_pulse-dt*4.2)
	if is_instance_valid(ui) and state=="pause":
		var amount := 0.94+0.06*pause_motion()
		ui.scale=Vector2.ONE*amount
		ui.position=Vector2(W,view_h)*0.5*(1.0-amount)+Vector2(0,(1.0-pause_motion())*14.0)

func _process(dt:float) -> void:
	update_presentation(dt)
	# Render even while paused, independently of the gameplay clock.
	queue_redraw()

func _physics_process(dt:float) -> void:
	if state != "pause": clock += dt
	queue_redraw()
	if state == "out":
		defeat_time += dt
		update_effects(dt)
		if not defeat_ui_ready and defeat_time >= LanternAnimator.DEFEAT_LENGTH:
			defeat_ui_ready = true
			build_ui()
		return
	if state == "level_complete":
		perfect_left = maxf(0.0,perfect_left-dt)
		shake_left = maxf(0.0,shake_left-dt)
		update_effects(dt)
		return
	if state != "play": return
	shake_left = maxf(0.0,shake_left-dt)
	perfect_left = maxf(0.0,perfect_left-dt)
	if hit_freeze_left>0.0:
		hit_freeze_left = maxf(0.0,hit_freeze_left-dt)
		return
	run_time += dt
	update_moving_platforms()
	hurt_left = maxf(0.0,hurt_left-dt)
	landing_left = maxf(0.0,landing_left-dt)
	var target_load := smoothstep(POINTER_DRAG_DISTANCE,125.0,(cursor_point-down).length()) if aim and ground!=null else 0.0
	aim_load = move_toward(aim_load,target_load,dt*7.0)
	if ground == null:
		airborne_time += dt
		if absf(v.x)>65.0:
			facing = 1.0 if v.x>0.0 else -1.0
	else:
		airborne_time = 0.0
	inv = maxf(0,inv-dt)
	bell_cd = maxf(0,bell_cd-dt)
	flash = maxf(0,flash-dt)
	squash = move_toward(squash,0.0,dt*1.5)
	for a in platforms:
		if a.kind == "crack" and a.warning >= 0 and not a.broken:
			a.warning -= dt
			if a.warning <= 0.0:
				a.broken = true
				aim_cache_key = Vector4.INF
				fx(a.position,Color("#bb9a69"),24,1.5)
				if ground == a:
					ground = null
					aim = false
					v.y = 55.0
	if spring>0.0:
		spring -= dt
		if ground!=null:
			p.y = ground.surface_y()-R+8.0*sin(clampf(spring/0.16,0.0,1.0)*PI)
		if spring<=0.0 and ground!=null:
			p.y = ground.surface_y()-R
			launch_spring()
	if ground==null:
		var before := p
		var step := air_step(p,v,dt)
		p = Vector2(step.x,step.y)
		v = Vector2(step.z,step.w)
		if v.y>0.0:
			var hit := landing_hit(before,p,spring_target if spring_flight else null,run_time-dt,run_time)
			if not hit.is_empty():
				p = hit.point
				land(hit.ledge)
	if not spring_flight and spring<=0.0 and not (active_level>0 and ground!=null and tier==LEVEL_FLOORS):
		update_hazards()
		update_level_bats()
	for item in pickups:
		if not item.taken and p.distance_to(item.p)<30.0:
			collect_pickup(item)
	peak = maxi(peak,maxi(0,floori((START_Y-R-p.y)/18.0)))
	if active_level>0 and tier==LEVEL_FLOORS and ground!=null:
		complete_level()
		return
	var target := minf(maxf(0.0,H-view_h)*0.65,p.y-view_h*0.655)
	camera = lerpf(camera,target,1.0-exp(-dt*(8.0 if spring_flight else (7.8 if v.y>0.0 else 4.5))))
	water = water_height_at(water,dt)
	if p.y+R>water and not spring_flight and spring<=0.0:
		end_run(true)
		return
	fill_tower()
	clear_old()
	update_effects(dt)

func collect_pickup(item:Dictionary) -> bool:
	if item.taken: return false
	var amount := 1
	if item.kind=="star":
		if wallet_run_id.is_empty(): begin_wallet_run()
		var claim_key:String=wallet.pickup_key(item)
		if run_claims_counted.has(claim_key):
			item.taken=true
			return false
		# Commit the global credit before marking this pickup taken in the slot.
		amount=wallet.claim(wallet_run_id,item,2 if combo>=3 else 1)
		if amount==0: return false
		run_claims_counted[claim_key]=true
	item.taken=true
	stars += amount
	fx(item.p,GOLD,13,1.3)
	sound("oil" if item.kind=="oil" else "star")
	buzz("pickup")
	return true

func restore_claimed_pickups() -> void:
	# A crash may leave a run snapshot older than the wallet transaction.
	# Mark those stars taken and restore the run tally without awarding again.
	for item in pickups:
		if item.kind!="star" or item.taken: continue
		var amount:int=wallet.claimed(wallet_run_id,item)
		if amount>0:
			item.taken=true
			var claim_key:String=wallet.pickup_key(item)
			if not run_claims_counted.has(claim_key):
				run_claims_counted[claim_key]=true
				stars+=amount
	visual_stars=stars

func update_hazards() -> void:
	for a in hazards:
		var at:Vector2 = a.hit_point(run_time)
		if a.kind == "spikes":
			if inv>0 or absf(p.x-at.x)>30 or absf(p.y-at.y)>24: continue
			inv = 0.95
			knock(at,225,-245)
			hurt_left = LanternAnimator.DAMAGE_LENGTH
			sound("hit")
			buzz("hit")
			hit_feedback()
		elif inv<=0 and bell_cd<=0 and p.distance_to(at)<40:
			bell_cd = 0.62
			knock(at,360,-170)
			hurt_left = LanternAnimator.DAMAGE_LENGTH
			sound("bell")
			buzz("hit")
			fx(p,GOLD,12,1.0)
			hit_feedback()

func knock(at:Vector2,power:float,lift:float) -> void:
	ground = null
	aim = false
	spring = 0
	var direction := 1.0 if p.x>=at.x else -1.0
	v = Vector2(direction*power,minf(v.y,lift))

func fx(at:Vector2,color:Color,count:int,speed:float) -> void:
	for i in count:
		var ang := rng.randf_range(0,TAU)
		particles.append({"p":at,"v":Vector2.from_angle(ang)*rng.randf_range(35,110)*speed,"life":rng.randf_range(0.25,0.7),"color":color,"size":rng.randf_range(1,4)})

func style(fill:Color,border:Color,radius:int=15,width:int=2) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(width)
	box.set_corner_radius_all(radius)
	box.anti_aliasing = true
	box.shadow_color = Color(0.01,0.03,0.05,0.68)
	box.shadow_size = 5
	box.shadow_offset = Vector2(0,4)
	return box

func panel(rect:Rect2,fill:Color=Color("#102738"),border:Color=Color("#a36a34"),radius:int=18) -> void:
	draw_style_box(style(fill,border,radius),rect)

func label_center(txt:String,y:float,size:int,color:Color=GOLD,face:Font=null,x:float=W/2.0) -> void:
	var used := font if face==null else face
	var wid := used.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	var at := Vector2(x-wid*0.5,y)
	draw_string(used,at+Vector2(1,3),txt,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color("#06131b"))
	draw_string(used,at,txt,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func button(id:String,txt:String,x:float,y:float,w:float,h:float,action:Callable,primary:bool=false,sz:int=24,haptic_feedback:bool=true) -> Button:
	var b := Button.new()
	b.name = id
	b.text = txt
	b.position = Vector2(x,y)
	b.size = Vector2(w,h)
	if state!="play":
		b.position *= menu_scale()
		b.scale = menu_scale()
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font",font)
	b.add_theme_font_size_override("font_size",sz)
	var bg := Color("#e8a63f") if primary else Color("#112b3c")
	var fg := Color("#152433") if primary else GOLD
	b.add_theme_color_override("font_color",fg)
	b.add_theme_color_override("font_hover_color",fg)
	b.add_theme_color_override("font_focus_color",fg)
	b.add_theme_color_override("font_pressed_color",fg)
	b.add_theme_color_override("font_outline_color",Color(0.0,0.0,0.0,0.0))
	if primary:
		var metallic := StyleBoxTexture.new()
		metallic.texture = gold_button
		metallic.set_texture_margin_all(21)
		metallic.content_margin_top = 4.0
		metallic.content_margin_bottom = 4.0
		metallic.content_margin_left = 12.0
		metallic.content_margin_right = 12.0
		b.add_theme_stylebox_override("normal",metallic)
	else:
		b.add_theme_stylebox_override("normal",style(bg,Color("#e6bb68"),16))
	b.add_theme_stylebox_override("hover",style(bg.lightened(0.15),Color("#ffeab2"),16))
	b.add_theme_stylebox_override("pressed",style(bg.darkened(0.17),Color("#edc881"),16))
	b.add_theme_stylebox_override("focus",style(Color(0,0,0,0),Color("#fff3be"),16))
	b.button_down.connect(func():
		feedback_rect=b.get_global_rect()
		feedback_age=0.0
		if haptic_feedback: buzz("menu"))
	b.pressed.connect(func(): sound("ui"); action.call())
	ui.add_child(b)
	buttons[id] = b
	return b

func action_home() -> void:
	set_screen("home")

func request_story_replay() -> void:
	if state=="settings": story_replay_requested.emit()

func ref_box(x:float,y:float,w:float,h:float) -> Rect2:
	return Rect2(x*W/941.0,y*H/1672.0,w*W/941.0,h*H/1672.0)

func skin_button(id:String,txt:String,area:Rect2,action:Callable,haptic_feedback:bool=true) -> Button:
	var b := button(id,txt,area.position.x,area.position.y,area.size.x,area.size.y,action,false,14,haptic_feedback)
	b.tooltip_text = txt
	for key in ["font_color","font_hover_color","font_focus_color","font_pressed_color","font_outline_color"]:
		b.add_theme_color_override(key,Color.TRANSPARENT)
	b.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
	b.add_theme_stylebox_override("hover",style(Color(1.0,0.83,0.51,0.045),Color(1.0,0.86,0.58,0.55),13,1))
	b.add_theme_stylebox_override("pressed",style(Color(0.008,0.027,0.035,0.23),Color(1.0,0.88,0.55,0.65),13,1))
	b.add_theme_stylebox_override("focus",style(Color.TRANSPARENT,Color("#fff0a6"),14,2))
	return b

func toggle(key:String,b:Button) -> void:
	opts[key] = not opts[key]
	b.text = "ON" if opts[key] else "OFF"
	b.tooltip_text = key + ": " + b.text
	apply_music()
	save()
	if key == "Sound Effects" and opts[key]: sound("ui")
	if key == "Haptics" and opts[key]:
		# Distinct test pulse when toggled ON; the OFF switch stays quiet.
		last_haptic_end_ms=-1
		last_haptic_duration_ms=0
		buzz("enabled")

func refresh_layout() -> void:
	view_h = maxf(400.0,get_viewport_rect().size.y)
	build_ui()

func menu_scale() -> Vector2:
	# The original art and its controls use the same full-height mapping.
	return Vector2(1.0,view_h/H)

func slot_path(mode:int) -> String:
	return "user://bell_tower_mode_%d.cfg" % mode

func slot_wallet_run_id(data:Dictionary,mode:int) -> String:
	var id:=str(data.get("wallet_run_id",""))
	return wallet.legacy_run_id(mode) if id.is_empty() else id

func prune_wallet_claims() -> bool:
	# Never guess the identity of an existing, unreadable slot. Cleanup can
	# resume once that slot has been read, replaced, or removed successfully.
	if not wallet_unreadable_slots.is_empty(): return false
	var keep:Dictionary={}
	for mode in saved_runs:
		keep[slot_wallet_run_id(saved_runs[mode],int(mode))]=true
	if state in ["play","pause"] and not wallet_run_id.is_empty():
		keep[wallet_run_id]=true
	return wallet.prune_claims(keep)

func load_run_slots() -> void:
	saved_runs.clear()
	wallet_unreadable_slots.clear()
	for mode in MODE_NAMES.size():
		var cfg := ConfigFile.new()
		var path:=slot_path(mode)
		var err:=cfg.load(path)
		if err!=OK:
			if err!=ERR_FILE_NOT_FOUND or FileAccess.file_exists(path):
				wallet_unreadable_slots[mode]=true
			continue
		var data:Variant = cfg.get_value("run","snapshot",{})
		if valid_run(data,mode):
			saved_runs[mode]=data
		else:
			wallet_unreadable_slots[mode]=true
	prune_wallet_claims()

func valid_run(data:Variant,mode:int) -> bool:
	if not data is Dictionary or data.get("version",0)!=1 or data.get("mode",-1)!=mode: return false
	if not data.get("position") is Vector2 or not data.get("velocity") is Vector2: return false
	for key in ["tier","peak","stars","time","water","camera","route_x","next_tier","rng","spring_rng","ground","spring_target","spring","spring_flight","spring_steps","boost","boost_seen","facing","inv","bell_cd","airborne","squash","platforms","hazards","pickups"]:
		if not data.has(key): return false
	for key in ["platforms","hazards","pickups"]:
		if not data[key] is Array: return false
	if data.platforms.is_empty(): return false
	for a in data.platforms:
		if not a is Dictionary or not a.has_all(["position","tier","width","kind","warning","broken","sprite_only"]) or not a.position is Vector2: return false
	for a in data.hazards:
		if not a is Dictionary or not a.has_all(["position","kind","phase","spawned"]) or not a.position is Vector2: return false
	return true

func persist_run() -> void:
	if active_level>0: return
	if state not in ["play","pause"]: return
	var floors:Array = []
	for floor_node in platforms:
		floors.append({"position":floor_node.position,"tier":floor_node.tier,"width":floor_node.width,"kind":floor_node.kind,"warning":floor_node.warning,"broken":floor_node.broken,"sprite_only":floor_node.sprite_only})
	var dangers:Array = []
	for hazard_node in hazards:
		dangers.append({"position":hazard_node.position,"kind":hazard_node.kind,"phase":hazard_node.phase,"spawned":hazard_node.spawned})
	var data := {
		"version":1,"mode":difficulty,"position":p,"velocity":v,"tier":tier,"peak":peak,"stars":stars,
		"combo":combo,"wallet_run_id":wallet_run_id,"run_claims_counted":run_claims_counted.duplicate(),
		"time":run_time,"water":water,"camera":camera,"route_x":route_x,"next_tier":next_tier,
		"rng":rng.state,"spring_rng":spring_rng.state,"ground":platforms.find(ground),
		"spring_target":platforms.find(spring_target),"spring":spring,"spring_flight":spring_flight,"spring_steps":spring_steps,
		"boost":boost,"boost_seen":boost_seen,"facing":facing,"inv":inv,"bell_cd":bell_cd,
		"airborne":airborne_time,"squash":squash,"platforms":floors,"hazards":dangers,"pickups":pickups.duplicate(true)
	}
	var cfg := ConfigFile.new()
	cfg.set_value("run","snapshot",data)
	var target := slot_path(difficulty)
	var tmp := target+".tmp"
	if cfg.save(tmp)==OK:
		var err := DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp),ProjectSettings.globalize_path(target))
		if err==OK:
			saved_runs[difficulty]=data
			wallet_unreadable_slots.erase(difficulty)
			# Slot first, ledger second: an older resumable snapshot must
			# never lose the claims which prevent duplicate awards.
			prune_wallet_claims()

func remove_run_slot(mode:int) -> void:
	var path:=slot_path(mode)
	if FileAccess.file_exists(path):
		if DirAccess.remove_absolute(ProjectSettings.globalize_path(path))!=OK:
			# The old snapshot remains authoritative and may still be resumed.
			return
	else:
		# An access error must not be read as an absent slot.
		var missing:=ConfigFile.new()
		if missing.load(path)!=ERR_FILE_NOT_FOUND: return
	saved_runs.erase(mode)
	wallet_unreadable_slots.erase(mode)
	prune_wallet_claims()

func choose_difficulty(mode:int) -> void:
	difficulty = clampi(mode,0,2)
	save()

func enter_mode(mode:int) -> void:
	active_level=0
	choose_difficulty(mode)
	if saved_runs.has(difficulty): set_screen("continue")
	else: start_run()

func resume_saved_run() -> void:
	active_level=0
	level_stones.clear()
	wind_zones.clear()
	level_bats.clear()
	if not saved_runs.has(difficulty):
		start_run()
		return
	var data:Dictionary = saved_runs[difficulty]
	for old in platforms+hazards: old.queue_free()
	platforms.clear()
	hazards.clear()
	particles.clear()
	ground=null
	spring_target=null
	p = data.position
	v = data.velocity
	tier=int(data.tier)
	peak=int(data.peak)
	stars=int(data.stars)
	combo=maxi(0,int(data.get("combo",0)))
	wallet_run_id=slot_wallet_run_id(data,difficulty)
	var counted:Variant=data.get("run_claims_counted",{})
	run_claims_counted=counted.duplicate() if counted is Dictionary else {}
	score_visual=float(peak)
	visual_stars=stars
	star_pulse=0.0
	run_time=float(data.time)
	water=float(data.water)
	camera=float(data.camera)
	route_x=float(data.route_x)
	next_tier=int(data.next_tier)
	rng.state=int(data.rng)
	spring_rng.state=int(data.spring_rng)
	boost=bool(data.boost)
	boost_seen=bool(data.boost_seen)
	facing=float(data.facing)
	inv=float(data.inv)
	bell_cd=float(data.bell_cd)
	airborne_time=float(data.airborne)
	squash=float(data.squash)
	flash=0.0
	hurt_left=0.0
	landing_left=0.0
	aim_load=0.0
	new_best=false
	defeat_flood=false
	aim_cache_key=Vector4.INF
	for floor_data in data.platforms:
		var a=platform(floor_data.position.x,int(floor_data.tier),float(floor_data.width),str(floor_data.kind))
		a.position=floor_data.position
		a.warning=floor_data.warning
		a.broken=floor_data.broken
		a.sprite_only=floor_data.sprite_only
	for hazard_data in data.hazards:
		make_hazard(hazard_data.position.x,hazard_data.position.y,str(hazard_data.kind),float(hazard_data.phase))
		hazards[-1].spawned=float(hazard_data.spawned)
	var ground_index:=int(data.ground)
	if ground_index>=0 and ground_index<platforms.size(): ground=platforms[ground_index]
	var spring_index:=int(data.spring_target)
	if spring_index>=0 and spring_index<platforms.size(): spring_target=platforms[spring_index]
	spring=float(data.spring)
	spring_flight=bool(data.spring_flight) and is_instance_valid(spring_target)
	spring_steps=int(data.spring_steps)
	pickups=data.pickups.duplicate(true)
	restore_claimed_pickups()
	set_screen("play")

func build_ui() -> void:
	if is_instance_valid(ui):
		remove_child(ui)
		ui.queue_free()
	buttons.clear()
	ui = Control.new()
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.size = Vector2(W,view_h)
	add_child(ui)
	if desktop_hosted: return
	var safe := get_safe_offsets()
	match state:
		"home":
			button("Play","ENDLESS",40,576,178,80,func(): set_screen("modes"),true,22)
			button("Levels","LEVELS",232,576,178,80,func(): set_screen("levels"),true,22)
			skin_button("Settings","SETTINGS",ref_box(221,1495,501,110),func(): set_screen("settings"))
			button("Skins","SKINS",232,510,186,46,func():set_screen("skins"),false,21)
		"skins":
			button("Back","‹",23,28,52,48,action_home,false,28)
			var ids:Array=StarWallet.PRICES.keys()
			for i in ids.size():
				var id:String=ids[i]
				var x := 25.0+207.0*float(i%2)
				var y := 205.0+216.0*floorf(float(i)/2.0)
				var b:=button("Skin"+id,skin_action_label(id),x+10,y+145,172,41,choose_skin.bind(id),wallet.selected!=id and id not in wallet.owned,16)
				b.disabled=wallet.selected==id
				b.add_theme_color_override("font_disabled_color",Color("#f7e0a5"))
				b.add_theme_stylebox_override("disabled",style(Color("#1e4251"),Color("#6cae9c"),13))
		"modes":
			button("Back","‹",23,28,52,48,action_home,false,28)
			for i in MODE_NAMES.size():
				skin_button("Mode"+str(i),MODE_NAMES[i],Rect2(36,205+float(i)*133,378,113),enter_mode.bind(i))
		"levels":
			button("Back","‹",23,28,52,48,action_home,false,28)
			for i in MODE_NAMES.size():
				button("LevelDifficulty"+str(i),MODE_NAMES[i],35+float(i)*129,180,122,48,select_level_difficulty.bind(i),difficulty==i,17)
			for i in range(1,LEVEL_COUNT+1):
				var y:=253.0+float(i-1)*130.0
				var b:=button("Level"+str(i),"PLAY" if i<=level_unlocked else "LOCKED",284,y+57,112,44,start_level.bind(i),i<=level_unlocked,16)
				b.disabled=i>level_unlocked
		"level_complete":
			if active_level<LEVEL_COUNT:
				button("NextLevel","NEXT LEVEL",49,557,352,60,start_level.bind(active_level+1),true,23)
			button("RetryLevel","RETRY",49,630,167,53,start_run,false,20)
			button("Levels","LEVELS",234,630,167,53,func():set_screen("levels"),false,20)
		"continue":
			button("Back","‹",23,28,52,48,func():set_screen("modes"),false,28)
			button("Continue","CONTINUE",55,445,340,66,resume_saved_run,true,24)
			button("NewGame","NEW GAME",55,528,340,58,start_run,false,22)
			button("Cancel","Back to modes",96,615,258,45,func():set_screen("modes"),false,17)
		"settings":
			skin_button("Back","Back",ref_box(28,36,141,139),action_home)
			for i in range(opts.size()):
				var key:String = opts.keys()[i]
				var b := skin_button("Toggle"+str(i),"ON" if opts[key] else "OFF",ref_box(665,520+i*133,178,91),func(): pass,key!="Haptics")
				b.tooltip_text = key + ": " + b.text
				b.pressed.connect(toggle.bind(key,b))
			skin_button("Done","DONE",ref_box(76,996,789,158),action_home)
			button("ReplayStory","REPLAY STORY",212,576,208,56,request_story_replay,false,17)
		"play":
			var rect := ref_box(805,22,113,108)
			rect.position.y += safe.x
			skin_button("Pause","Pause",rect,func(): set_screen("pause"))
		"pause":
			skin_button("Resume","RESUME",ref_box(255,736,433,117),func(): set_screen("play"))
			skin_button("Restart","RESTART",ref_box(256,886,430,110),start_run)
			skin_button("Home","HOME",ref_box(256,1022,428,112),action_home)
		"out":
			if not defeat_ui_ready: return
			skin_button("Retry","RETRY",ref_box(108,1056,726,205),start_run)
			skin_button("Home","HOME",ref_box(207,1294,528,118),action_home)

func get_safe_offsets() -> Vector2:
	if not OS.has_feature("mobile"): return Vector2.ZERO
	var a := DisplayServer.get_display_safe_area()
	var h := DisplayServer.screen_get_size().y
	if h<=0 or a.size.y<=0: return Vector2.ZERO
	return Vector2(minf(34.0,float(a.position.y)*view_h/h),minf(34.0,float(h-a.end.y)*view_h/h))

func sprite(id:String,rect:Rect2,modulate:Color=Color.WHITE) -> void:
	if tex.get(id)!=null: draw_texture_rect(tex[id],rect,false,modulate)

func draw_background(game:bool) -> void:
	draw_rect(Rect2(0,0,W,view_h),Color("#081a28"))
	var offset := sin(camera*0.002)*12.0 if game else 0.0
	var tower_texture:Texture2D = tex.tower
	var size := Vector2(W,view_h+26.0)
	var src := tower_texture.get_size()
	var cover := maxf(size.x/src.x,size.y/src.y)
	var cut := size/cover
	draw_texture_rect_region(tower_texture,Rect2(Vector2(0,-13+offset),size),Rect2((src-cut)*0.5,cut))
	draw_rect(Rect2(0,0,W,view_h),Color(0.015,0.07,0.11,0.13 if game else 0.22))
	for i in 28:
		var x := fposmod(i*89.27+sin(clock*0.31+i)*14.0,W)
		var y := fposmod(i*137.45-clock*(9.0+float(i%6))+offset,view_h)
		var a := (0.22+0.18*sin(clock*2+i))*0.7
		draw_circle(Vector2(x,y),1.2+float(i%4)*0.37,Color(1.0,0.73,0.32,a))

func render_wind_zones() -> void:
	if active_level!=2: return
	for zone in wind_zones:
		var rect:Rect2=zone.rect
		var top:=rect.position.y-camera
		if top>view_h or top+rect.size.y<0: continue
		var direction:=signf(zone.force)
		for i in WIND_PARTICLES:
			var drift:=run_time*(WIND_PARTICLE_SPEED+absf(zone.force)*0.3)
			var x:=fposmod(float(i)*63.7+direction*drift,W+50.0)-25.0
			var y:=top+fposmod(float(i)*34.1,rect.size.y)
			var start:=Vector2(x,y)
			var end:=start+Vector2(direction*(13.0+float(i%3)*7.0),0)
			draw_line(start,end,WIND_COLOR,1.7,true)
			draw_line(end,end+Vector2(-direction*5.0,-4.0),WIND_COLOR,1.5,true)
			draw_line(end,end+Vector2(-direction*5.0,4.0),WIND_COLOR,1.5,true)

func render_level_bats() -> void:
	if active_level!=3: return
	for bat in level_bats:
		var flight:=bat_state_at(bat,run_time)
		if flight.phase not in ["warning","flight"]: continue
		var at:Vector2=flight.p-Vector2(0,camera)
		if at.y<-40 or at.y>view_h+40: continue
		if flight.phase=="warning":
			var glow:=0.65+0.35*sin(run_time*TAU*2.0)
			var color:=Color(BAT_WARNING_COLOR,glow)
			draw_arc(at,17.0,0,TAU,24,color,2.0,true)
			var arrow:=at+Vector2(bat.direction*21.0,0)
			draw_line(at,arrow,color,2.0,true)
			draw_colored_polygon(PackedVector2Array([arrow+Vector2(bat.direction*7.0,0),arrow+Vector2(0,-5),arrow+Vector2(0,5)]),color)
			label_center("BAT",at.y-24.0,13,BAT_WARNING_COLOR,sans,clampf(at.x,25.0,W-25.0))
			continue
		# A compact silhouette with flapping wing tips, ears and warm eyes.
		var flap:=sin(run_time*TAU*4.0)*8.0
		for side in [-1.0,1.0]:
			var wing:=PackedVector2Array([at+Vector2(side*5,-2),at+Vector2(side*15,-11),at+Vector2(side*30,-4+flap),at+Vector2(side*24,5+flap*0.55),at+Vector2(side*14,2),at+Vector2(side*8,9)])
			draw_colored_polygon(wing,BAT_BODY_COLOR)
			draw_polyline(wing,BAT_WING_EDGE,1.2,true)
		draw_circle(at,8.0,BAT_BODY_COLOR)
		draw_colored_polygon(PackedVector2Array([at+Vector2(-6,-5),at+Vector2(-5,-13),at+Vector2(-1,-7),at+Vector2(2,-7),at+Vector2(6,-13),at+Vector2(7,-5)]),BAT_BODY_COLOR)
		draw_circle(at+Vector2(-2.5,-1.5),1.4,BAT_WARNING_COLOR)
		draw_circle(at+Vector2(2.5,-1.5),1.4,BAT_WARNING_COLOR)

# Select the art using the actual ledge edges, not its center alone.
# Moving ledges are always free-standing, avoiding an art swap in motion.
func platform_art(a:Node2D) -> String:
	if a.motion_amplitude>0.0: return "stone-floating"
	if a.position.x-a.width*0.5<=WALL_LEDGE_GAP: return "stone"
	if a.position.x+a.width*0.5>=W-WALL_LEDGE_GAP: return "stone-right"
	return "stone-floating"

func render_platform(a:Node2D) -> void:
	var y := a.position.y-camera
	if a.broken or y<-110 or y>view_h+45: return
	if a.motion_amplitude>0.0:
		# Rail and ticks make a moving platform recognizable before the jump.
		var rail_y:float=y+12.0
		draw_line(Vector2(a.motion_origin_x-a.motion_amplitude-a.width*0.5,rail_y),Vector2(a.motion_origin_x+a.motion_amplitude+a.width*0.5,rail_y),MOVING_TRACK_COLOR,2.0,true)
		for side in [-1.0,1.0]:
			var rail_x:float=a.motion_origin_x+side*(a.motion_amplitude+a.width*0.5)
			draw_circle(Vector2(rail_x,rail_y),3.0,MOVING_TRACK_COLOR)
	var wobble := sin(run_time*90.0)*2.5 if a.warning>=0.0 else 0.0
	var r := Rect2(a.position.x-a.width/2.0+wobble,y-4,a.width,clampf(a.width*0.58,35,100))
	if not a.sprite_only:
		sprite(platform_art(a),r,Color(1,0.73,0.55) if a.warning>=0 else Color.WHITE)
	if a.kind=="crack":
		var color := Color("#f09758") if a.warning>=0.0 else Color("#7c4c33")
		draw_polyline(PackedVector2Array([r.position+Vector2(r.size.x*0.55,2),r.position+Vector2(r.size.x*0.48,11),r.position+Vector2(r.size.x*0.54,16),r.position+Vector2(r.size.x*0.42,27)]),color,2.0,true)
	if a.kind == "spring":
		var sy := 30.0 - (13.0*sin(clampf(spring/0.13,0.0,1.0)*PI) if a==ground and spring>0 else 0.0)
		sprite("spring",Rect2(a.position.x-33,y-sy+4,66,sy))

func render_goal_bell(shake:Vector2) -> void:
	if active_level<=0 or level_stones.size()<=LEVEL_FLOORS: return
	var goal:Node2D = level_stones[LEVEL_FLOORS]
	var y := goal.position.y-camera
	if y < -95 or y > view_h+275: return
	var at := Vector2(goal.position.x,y-218.0)
	var sway := sin(screen_age*TAU*1.85)*0.35*exp(-screen_age*1.6) if state=="level_complete" else sin(run_time*1.3)*0.027
	sprite("glow",Rect2(at-Vector2(115,12),Vector2(230,230)),Color(1,0.70,0.27,0.68))
	panel(Rect2(at.x-52,at.y-7,104,18),Color("#67462c"),Color("#b1814a"),5)
	draw_set_transform(at+shake,sway,Vector2.ONE)
	draw_line(Vector2.ZERO,Vector2(0,37),Color("#d4a35f"),8.0,true)
	sprite("bell",Rect2(-60,31,120,177))
	draw_set_transform(shake)
	if state=="level_complete" and screen_age<0.9:
		for i in 2:
			var pulse := fposmod(screen_age*1.8+float(i)*0.4,1.0)
			draw_arc(at+Vector2(0,136),55.0+pulse*60.0,0,TAU,48,Color(1,0.84,0.46,(1.0-pulse)*0.65),3.0,true)

func render_hazards(shake:Vector2=Vector2.ZERO) -> void:
	for a in hazards:
		var pt:Vector2 = a.hit_point(run_time)
		if pt.y-camera< -145 or pt.y-camera>view_h+110: continue
		if a.kind=="spikes":
			sprite("spikes",Rect2(pt.x-28,pt.y-camera-15,56,28))
		else:
			var pivot:Vector2 = a.position-Vector2(0,camera)
			panel(Rect2(pivot.x-23,pivot.y-7,46,14),Color("#64452c"),Color("#b1814a"),5)
			draw_set_transform(pivot+shake,a.angle_at(run_time),Vector2.ONE)
			draw_line(Vector2(0,2),Vector2(0,32),Color("#ae7745"),6.0,true)
			sprite("bell",Rect2(-36,28,72,119))
			draw_set_transform(shake)

func render_water(y:float,phase:float) -> void:
	if y>=view_h+5: return
	var verts := PackedVector2Array()
	for x in range(0,461,10):
		verts.append(Vector2(x,minf(view_h-0.25,y+sin(x*0.045+phase*2.5)*3.0+sin(x*0.028-phase)*3.0)))
	verts.append(Vector2(460,view_h+1))
	verts.append(Vector2(0,view_h+1))
	draw_colored_polygon(verts,Color(0.03,0.26,0.30,0.79))
	for x in range(0,450,10):
		draw_line(verts[x/10],verts[x/10+1],Color("#6fb8ad"),1.3,true)
	for i in 49:
		var yy := y+9+fposmod(i*17.0+sin(i*4.0+phase)*3.0,150.0)
		var xx := fposmod(i*49.23+phase*9.0,W)
		draw_line(Vector2(xx,yy),Vector2(xx+10.0+(i%8)*4,yy),Color(0.22,0.69,0.69,0.10+float(5-i%6)*0.031),1.3,true)

func sample_floor_edge(art:Texture2D) -> PackedFloat32Array:
	var bitmap := art.get_image()
	if bitmap.is_compressed(): bitmap.decompress()
	var profile := PackedFloat32Array()
	for slice in 64:
		var px := roundi(float(slice)/63*(bitmap.get_width()-1))
		var row := 0
		while row < bitmap.get_height()/3:
			if bitmap.get_pixel(px,row).a > 0.72 and bitmap.get_pixel(px,row+3).a > 0.72:
				break
			row+=1
		profile.append(float(row)/bitmap.get_height())
	return profile

func idle_floor_offset() -> float:
	if ground==null or ground.kind=="spring": return 0.0
	var key := platform_art(ground)
	var prof:PackedFloat32Array = floor_edges.get(key,PackedFloat32Array())
	if prof.is_empty(): return 0.0
	var relative := clampf((p.x-ground.position.x)/ground.width+0.5,0.0,1.0)*float(prof.size()-1)
	var low := floori(relative)
	var high := mini(low+1,prof.size()-1)
	var top := lerpf(prof[low],prof[high],relative-float(low))
	# Contact matches the texture's actual mossy lip, not the sprite bounds.
	return clampf(-4.0+top*clampf(ground.width*0.58,35.0,100.0)+1.4,-2.0,13.0)

func lantern_clip() -> String:
	if state=="out": return "defeat"
	if ground==null: return "jump"
	return "idle"

func hurt_pose() -> float:
	var age := LanternAnimator.DAMAGE_LENGTH-hurt_left
	return smoothstep(0.0,0.044,age)*(1.0-smoothstep(0.09,LanternAnimator.DAMAGE_LENGTH,age)) if hurt_left>0.0 else 0.0

func render_lantern(at:Vector2) -> void:
	var clip := lantern_clip()
	var defeated := clip=="defeat"
	var flying := clip=="jump"
	var t := defeat_time if defeated else (airborne_time if flying else run_time)
	var fade := smoothstep(0.08,0.53,t) if defeated else 0.0
	var rotation := clampf(v.x*0.00043,-0.23,0.23) if flying else 0.0
	var stretch := squash
	var where := at
	var tint := skin_tint()
	var hurt := hurt_pose()
	if clip=="idle":
		where.y += idle_floor_offset()
		stretch += 0.24*aim_load + 0.024*sin(run_time*TAU/LanternAnimator.IDLE_LENGTH)
		var landing_phase := 1.0-landing_left/LANDING_LENGTH
		stretch -= 0.11*sin(PI*smoothstep(0.14,0.94,landing_phase))
		stretch += 0.17*hurt
	if flying:
		# Rising, apex, falling: blend through vertical speed, not a hard flip at zero.
		var falling := smoothstep(-150.0,215.0,v.y)
		stretch += -0.12*(1.0-smoothstep(0.0,0.21,airborne_time))+0.08*(1.0-absf(2.0*falling-1.0))
		rotation += lerpf(-0.23,0.23,falling)*facing - 0.29*hurt*facing
		where.x += hurt*facing*5.0
		if flash>0.0 and not boost: tint = tint.lerp(Color("#ffe0a1"),flash)
	if defeated:
		# A short recoil reads before the flame gutters and the lantern tips over.
		var recoil := sin(PI*smoothstep(0.0,0.23,t))
		var tumble := smoothstep(0.12,0.79,t)
		rotation = facing*(-0.31*recoil+1.43*tumble)
		where += Vector2(facing*(25.0*tumble-5.5*recoil), (34.0 if defeat_flood else 15.0)*tumble-12.0*recoil)
		stretch = 0.18*recoil+0.07*sin(tumble*PI)
		tint = tint.lerp(Color("#475468"),fade)
		tint.a = 1.0-smoothstep(0.49,LanternAnimator.DEFEAT_BODY_END,t)*(0.93 if defeat_flood else 0.55)
	elif hurt_left>0.0:
		tint = tint.lerp(Color("#ff8059"),sqrt(hurt)*0.72)
	elif inv>0 and int(inv*16)%2==0:
		tint.a=0.78
	var flicker := 1.0-hurt*(0.55+0.20*sin(hurt_left*91.0))
	var r := (110.0+5.0*sin(t*11.0)+flash*31.0)*(1.0-fade*0.6)
	if fade<0.99:
		var glow := skin_glow().lerp(Color("#f97843"),hurt*0.55)
		glow.a=(0.83+flash*0.68)*(1.0-fade)*flicker
		sprite("glow",Rect2(where-Vector2(r*0.45,r*0.61),Vector2(r,r)),glow)
	rig.draw_pose(self,where,0.94,facing,rotation,stretch,clip,t,tint,hurt)
	if hurt>0.0:
		var age := LanternAnimator.DAMAGE_LENGTH-hurt_left
		for i in 6:
			var angle := float(i)*TAU/6.0 + 0.26
			var spark := at+Vector2(0,-18)+Vector2.from_angle(angle)*(20.0+age*(83.0+7.0*float(i)))
			draw_circle(spark,1.8+0.8*float(i%2),Color(1.0,0.57,0.25,hurt*0.87))
	if defeated:
		for i in 6:
			var age := t-float(i)*0.057-0.10
			if age<=0.0 or age>=0.66: continue
			var steam := at+Vector2(sin(age*8.9+float(i))*age*17.0,-28.0-age*55.0)
			draw_circle(steam,2.2+age*9.0,Color(0.55,0.74,0.76,0.31*(1.0-age/0.66)))
		if defeat_flood and t<0.9:
			var waterline := water-camera
			draw_arc(Vector2(at.x,waterline),6.0+46.0*t,0,TAU,40,Color(0.57,0.9,0.9,0.48*(1.0-t/0.9)),1.8,true)

func render_perfect() -> void:
	if perfect_left<=0.0: return
	var age := 1.0-perfect_left/PERFECT_DURATION
	var alpha := 1.0-age
	var at := perfect_at-Vector2(0,camera)
	var text_at := at-Vector2(0,PERFECT_TEXT_OFFSET+age*PERFECT_TEXT_RISE)
	var width := font.get_string_size("PERFECT!",HORIZONTAL_ALIGNMENT_LEFT,-1,PERFECT_TEXT_SIZE).x
	text_at.x = clampf(text_at.x-width*0.5,0.0,W-width)
	draw_string(font,text_at,"PERFECT!",HORIZONTAL_ALIGNMENT_LEFT,-1,PERFECT_TEXT_SIZE,Color(GOLD,alpha))
	for i in PERFECT_PARTICLE_COUNT:
		var angle := float(i)*TAU/PERFECT_PARTICLE_COUNT
		var pos := at+Vector2.from_angle(angle)*PERFECT_PARTICLE_SPREAD*age-Vector2(0,age*PERFECT_PARTICLE_RISE)
		draw_circle(pos,PERFECT_PARTICLE_SIZE,Color(GOLD,alpha))

func draw_game() -> void:
	draw_background(true)
	var shake := world_shake()
	draw_set_transform(shake)
	render_wind_zones()
	for a in platforms: render_platform(a)
	render_goal_bell(shake)
	render_hazards(shake)
	render_level_bats()
	for item in pickups:
		if item.taken: continue
		var at:Vector2 = item.p-Vector2(0,camera)+Vector2(0,sin(run_time*3.6+item.p.x)*4.0)
		if at.y<-40 or at.y>view_h+30: continue
		sprite("glow",Rect2(at-Vector2(28,28),Vector2(56,56)),Color(0.4,1,0.85,0.6) if item.kind=="oil" else Color(1,0.85,0.4,0.6))
		sprite(item.kind,Rect2(at-Vector2(16,16),Vector2(32,32)))
	render_water(water-camera,run_time)
	var at := p-Vector2(0,camera)
	if state!="out" or defeat_time<LanternAnimator.DEFEAT_BODY_END:
		render_lantern(at)
	for e in particles:
		var c:Color = e.color
		c.a = clampf(e.life*3.0,0.0,1.0)
		draw_circle(e.p-Vector2(0,camera),e.size,c)
	render_perfect()
	# Finger feedback and the aim-power arc are screen-space UI.
	draw_set_transform(Vector2.ZERO)
	if finger_age<0.30 and state=="play":
		var f := smoothstep(0.0,0.30,finger_age)
		draw_arc(finger_point,12.0+f*23.0,0,TAU,32,Color(0.58,0.93,0.88,0.54*(1.0-f)),2.0,true)
	if aim and ground!=null and (cursor_point-down).length()>=POINTER_DRAG_DISTANCE:
		var power := clampf((cursor_point-down).length()/125.0,0.0,1.0)
		draw_arc(down,21.0,-PI*0.5,TAU*power-PI*0.5,32,TEAL,2.3,true)
		refresh_aim(velocity(cursor_point-down))
		draw_set_transform(shake)
		for i in aim_preview_count():
			draw_circle(aim_points[i]-Vector2(0,camera),maxf(1.5,3.2-float(i)*0.038),Color(1,0.9,0.61,maxf(0.35,1.0-float(i)*0.018)))
		if show_aim_landing():
			var ring := aim_landing+Vector2(0,R-camera)
			draw_arc(ring,9.0+1.5*sin(clock*8.0),0,TAU,22,TEAL,2.2,true)
	draw_set_transform(shake)
	if is_instance_valid(spring_target):
		var marker := spring_target.position-Vector2(0,camera+11)
		if marker.y>78.0 and marker.y<view_h-105.0:
			draw_line(marker-Vector2(28,0),marker+Vector2(28,0),TEAL,3.0,true)
	draw_set_transform(Vector2.ZERO)
	if not desktop_hosted: render_reference_hud()
	if state=="play" and not desktop_hosted:
		var bottom := view_h-H-get_safe_offsets().y
		if peak<AIM_TUTORIAL_PEAK and ground!=null and spring<=0.0:
			var hint_y := clampf(at.y-122.0,110.0,view_h-157.0)
			panel(Rect2(44,hint_y,160,38),Color("#111827"),Color("#f5ce7d"),17)
			label_center("RELEASE TO JUMP" if aim_load>0.05 else "DRAG TO AIM",hint_y+26,15 if aim_load>0.05 else 17,GOLD,font,124)
		elif ground==null and boost and not boost_seen and not aim and peak>0 and not spring_flight:
			panel(Rect2(126,656+bottom,198,34),Color("#163245"),Color("#d3aa66"),11)
			label_center("Tap in air to boost",679+bottom,16,GOLD,sans)

func divider(y:float) -> void:
	draw_line(Vector2(92,y),Vector2(200,y),Color("#be8a4d"),1.5,true)
	draw_line(Vector2(250,y),Vector2(358,y),Color("#be8a4d"),1.5,true)
	draw_colored_polygon(PackedVector2Array([Vector2(225,y-8),Vector2(234,y),Vector2(225,y+8),Vector2(216,y)]),GOLD)

func render_reference_hud() -> void:
	var safe := get_safe_offsets()
	draw_set_transform(Vector2(0,safe.x))
	sprite("ref_left-badge",ref_box(18,31,302,92))
	sprite("ref_star-badge",ref_box(379,30,239,92))
	sprite("ref_pause-badge",ref_box(805,23,111,111))
	draw_rect(ref_box(92,46,165,56),Color("#171d28"))
	draw_rect(ref_box(516,46,75,59),Color("#181e2a"))
	label_center("%d/%d" % [tier,LEVEL_FLOORS] if active_level>0 else "%d m" % roundi(score_visual),46,26 if active_level>0 else 29,GOLD,font,83)
	label_center(str(stars),46,28+roundi(star_pulse*3.0),GOLD,font,263)
	panel(Rect2(19,67,97,24),Color("#122839"),Color("#ac8658"),10)
	label_center(("L%d · "%active_level if active_level>0 else "")+MODE_NAMES[difficulty].to_upper(),84,11 if active_level>0 else 12,GOLD,sans,67)
	if combo>=2:
		panel(Rect2(184,67,148,28),Color("#122839"),Color("#d9b66f"),10)
		label_center("COMBO x%d"%combo,86,15,GOLD,sans,258)
	draw_set_transform(Vector2(0,view_h-H-safe.y))
	sprite("ref_boost-badge",ref_box(206,1521,523,119))
	if spring_flight or spring_steps>0:
		draw_rect(ref_box(354,1556,344,54),Color("#112d37"))
		label_center("SPRING +%d" % spring_steps,761,24,TEAL,font,251)
	elif not boost:
		draw_rect(ref_box(354,1556,344,54),Color("#112d37"))
		label_center("BOOST USED",761,24,Color("#dec192"),font,251)
	draw_set_transform(Vector2.ZERO)

func render_reference_menus() -> void:
	var blend := smoothstep(LanternAnimator.DEFEAT_LENGTH-0.28,LanternAnimator.DEFEAT_LENGTH,defeat_time)
	if state=="pause": draw_rect(Rect2(0,0,W,view_h),Color(0.025,0.067,0.10,0.50*pause_motion()))
	if state=="out" and blend>0.0:
		draw_rect(Rect2(0,0,W,view_h),Color(0.015,0.055,0.08,0.65*blend))
	draw_set_transform(Vector2.ZERO,0.0,menu_scale())
	match state:
		"home":
			sprite("ref_home",Rect2(0,0,W,H))
			sprite("glow",Rect2(131,287,123,123),Color(1,0.66,0.24,0.12+0.05*sin(clock*5.5)))
			for i in 12:
				var t := fposmod(clock*(0.24+float(i%4)*0.067)+float(i)*0.125,1.0)
				var at := Vector2(198+sin(float(i)*4.0+t*4)*47,416-t*110)
				draw_circle(at,1.2+float(i%3)*0.36,Color(1,0.83,0.37,sin(t*PI)*0.53))
			sprite("ref_home-fill",ref_box(218,1415,516,58))
			panel(Rect2(28,563,394,107),Color("#102738"),Color("#d4aa65"),16)
			label_center("BEST HEIGHT  %d m" % best,696,23,GOLD,font)
			panel(Rect2(31,510,189,46),Color("#102b3e"),Color("#d9b66f"),13)
			sprite("star",Rect2(42,520,27,27))
			label_center("%d STARS"%wallet.balance,540,19,GOLD,sans,144)
		"skins":
			label_center("LANTERN SKINS",116,33,GOLD,font)
			label_center("Make the climb your own",146,14,Color("#c0d3d8"),sans)
			panel(Rect2(108,160,234,35),Color("#102b3e"),Color("#d9b66f"),12)
			sprite("star",Rect2(121,165,24,24))
			label_center("WALLET  %d"%wallet.balance,184,18,GOLD,sans,236)
			var ids:Array=StarWallet.PRICES.keys()
			for i in ids.size():
				var id:String=ids[i]
				var x := 25.0+207.0*float(i%2)
				var y := 205.0+216.0*floorf(float(i)/2.0)
				var color:=skin_glow(id)
				panel(Rect2(x,y,192,202),Color("#0e2737"),color if wallet.selected==id else Color("#776953"),16)
				label_center(id.to_upper(),y+27,22,GOLD,font,x+96)
				sprite("glow",Rect2(x+43,y+37,106,100),Color(color,0.65))
				draw_texture_rect(rig.standing_texture,Rect2(x+64,y+39,65,78),false,skin_tint(id))
				var info:="FREE" if id=="Gold" else ("OWNED" if id in wallet.owned else "%d STARS"%int(StarWallet.PRICES[id]))
				label_center(info,y+137,12,color,sans,x+96)
			label_center(skin_notice,659,14,GOLD,sans)
			label_center("Skins are cosmetic and work in every mode.",691,12,Color("#c1d3d9"),sans)
		"modes":
			label_center("CHOOSE YOUR",109,29,GOLD,font)
			label_center("CHALLENGE",145,40,GOLD,font)
			label_center("Water rises at a different speed",176,13,Color("#afc6cd"),sans)
			var colors := [Color("#8edbc2"),Color("#edc281"),Color("#f19e83")]
			var descriptions := ["More time · Gentle water rise","A balanced climbing challenge","Short head start · Fast water rise"]
			for i in MODE_NAMES.size():
				var y:=205.0+float(i)*133.0
				panel(Rect2(36,y,378,113),Color("#102b3e"),colors[i].darkened(0.30),16)
				draw_circle(Vector2(72,y+37),23.0,colors[i].darkened(0.63))
				for n in range(1,i+2):
					draw_rect(Rect2(61+float(n-1)*7,y+44-float(n)*5,5,float(n)*5),colors[i])
				label_center(MODE_NAMES[i],y+39,25,GOLD,font,214)
				label_center(descriptions[i],y+65,12,Color("#c1d3d9"),sans,214)
				var summary := "%d m  ·  Saved run" % int(saved_runs[i].peak) if saved_runs.has(i) else "No saved run"
				label_center(summary,y+89,13,colors[i],sans,214)
				label_center("›",y+67,30,GOLD,font,386)
			label_center("Progress is saved separately for each mode.",660,12,Color("#b1c7d2"),sans)
		"levels":
			label_center("ASCEND THE TOWER",111,34,GOLD,font)
			label_center("Three climbs  ·  30 floors each",142,15,Color("#bfd3d8"),sans)
			label_center("WATER DIFFICULTY",168,12,Color("#c7ab7c"),sans)
			for i in range(1,LEVEL_COUNT+1):
				var y:=253.0+float(i-1)*130.0
				var unlocked:=i<=level_unlocked
				var tint := Color("#d0aa66") if unlocked else Color("#6b7b81")
				panel(Rect2(33,y,384,113),Color("#102b3e") if unlocked else Color("#142631"),tint,15)
				sprite("bell",Rect2(48,y+18,42,71),Color.WHITE if unlocked else Color(0.46,0.53,0.55,0.9))
				draw_string(font,Vector2(102,y+30),"LEVEL %d"%i,HORIZONTAL_ALIGNMENT_LEFT,-1,22,GOLD if unlocked else tint)
				draw_string(sans,Vector2(102,y+50),LEVEL_MECHANICS[i-1],HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("#9ebec9"))
				draw_string(sans,Vector2(102,y+81),level_record_text(i),HORIZONTAL_ALIGNMENT_LEFT,-1,11,GOLD if unlocked else tint)
			label_center("Every retry starts at the base of the tower.",697,15,Color("#bfd3d8"),sans)
		"level_complete":
			panel(Rect2(27,254,396,473),Color(0.04,0.11,0.15,0.97),Color("#d9b974"),21)
			sprite("glow",Rect2(145,105,160,160),Color(1,0.74,0.30,0.65))
			sprite("bell",Rect2(181,115,88,143))
			label_center("LEVEL COMPLETE",311,34,GOLD,font)
			label_center("LEVEL %d  ·  30 / 30 FLOORS"%active_level,342,15,TEAL,sans)
			divider(366)
			sprite("star",Rect2(74,393,46,46))
			label_center(str(stars),438,36,GOLD,font,156)
			label_center("STARS",462,13,Color("#bfd3d8"),sans,135)
			label_center(level_time_text(run_time),435,30,GOLD,font,320)
			label_center("TIME",462,13,Color("#bfd3d8"),sans,320)
			label_center("All three levels cleared!" if active_level==LEVEL_COUNT else "Level %d unlocked!"%(active_level+1),509,20,TEAL,sans)
			label_center("Progress saved",534,13,Color("#bfd3d8"),sans)
		"continue":
			var data:Dictionary = saved_runs.get(difficulty,{})
			label_center(MODE_NAMES[difficulty].to_upper()+" MODE",174,35,GOLD,font)
			panel(Rect2(36,223,378,170),Color("#102b3e"),Color("#cba76a"),18)
			label_center("RESUME YOUR CLIMB",263,21,GOLD,font)
			label_center("%d m" % int(data.get("peak",0)),323,41,GOLD,font)
			label_center("%d stars  ·  Floor %d" % [int(data.get("stars",0)),int(data.get("tier",0))],356,15,Color("#a9d5d7"),sans)
			label_center("New Game replaces this mode’s saved run.",415,12,Color("#e3c590"),sans)
		"settings":
			sprite("ref_settings",Rect2(0,0,W,H))
			for i in range(opts.size()):
				var key:String = opts.keys()[i]
				var t:float = switch_motion.get(key,1.0 if opts[key] else 0.0)
				var area := ref_box(657,522+i*133,188,87)
				panel(area.grow(2.0),Color("#0b202f"),Color("#805c36"),17)
				panel(area.grow(-4.0),Color("#26313a").lerp(Color("#88612c"),t),Color("#d9b279"),14)
				var knob := Vector2(lerpf(area.position.x+17.0,area.end.x-17.0,t),area.get_center().y)
				draw_circle(knob,12.8,Color("#361f12"))
				draw_circle(knob-Vector2(0,1),11.3,Color("#e8c68a"))
				label_center("ON" if opts[key] else "OFF",area.get_center().y+5,12,GOLD,sans,area.position.x+(22.0 if opts[key] else 65.0))
		"pause":
			var amount := 0.94+0.06*pause_motion()
			var offset := Vector2(W,view_h)*0.5*(1.0-amount)+Vector2(0,(1.0-pause_motion())*14.0)
			draw_set_transform(offset,0.0,menu_scale()*amount)
			sprite("ref_pause-panel",ref_box(214,446,512,767))
		"out":
			if blend>0:
				sprite("ref_out",Rect2(0,0,W,H),Color(1,1,1,blend))
			if defeat_ui_ready:
				sprite("ref_out-fill",ref_box(550,835,166,58))
				sprite("ref_out-fill",ref_box(513,936,153,65))
				label_center("%d m" % peak,423,26,GOLD,font,296)
				label_center(str(stars),475,26,GOLD,font,287)
				label_center(("NEW BEST" if new_best else "BEST")+"   %d m" % best,685,12,GOLD,sans)

func _draw() -> void:
	if tex.is_empty() or font==null: return
	if state in ["home","settings","modes","continue","levels","skins"]: draw_background(false)
	if state in ["play","pause","out","level_complete"]:
		draw_game()
		if state=="level_complete" and not desktop_hosted: draw_rect(Rect2(0,0,W,view_h),Color(0.01,0.045,0.072,0.50))
	if state!="play" and not desktop_hosted:
		render_reference_menus()
		draw_set_transform(Vector2.ZERO)
	if feedback_age<0.27 and feedback_rect.has_area():
		var t := smoothstep(0.0,0.27,feedback_age)
		var ring := feedback_rect.grow(t*6.0)
		draw_style_box(style(Color(0,0,0,0),Color(1.0,0.82,0.45,0.72*(1.0-t)),14,2),ring)
	if screen_age<0.23 and state!="pause" and state!="out" and previous_screen!="pause":
		draw_rect(Rect2(0,0,W,view_h),Color(0.016,0.052,0.08,0.78*(1.0-smoothstep(0.0,0.23,screen_age))))
