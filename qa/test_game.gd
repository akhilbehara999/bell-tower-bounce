extends SceneTree

const TICK := 1.0/120.0
var game
var passed := 0
var failed := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok:bool,label:String) -> void:
	if ok:
		passed += 1
		print("PASS ",label)
	else:
		failed += 1
		push_error("FAIL "+label)

func tick(n:int) -> void:
	for i in n: game._physics_process(TICK)

func aim_at(horizontal:float,vy:float) -> void:
	var up:float = game.TIER*2.0
	var flight:float = (-vy+sqrt(vy*vy-2.0*game.G*up))/game.G
	var velocity := Vector2((horizontal-game.p.x)/flight,vy)
	var start := Vector2(220,460)
	var end := start-velocity/6.85
	var down := InputEventScreenTouch.new()
	down.index = 0
	down.position = start
	down.pressed = true
	game._unhandled_input(down)
	var pull := InputEventScreenDrag.new()
	pull.index = 0
	pull.position = end
	game._unhandled_input(pull)

func release() -> void:
	var up := InputEventScreenTouch.new()
	up.index = 0
	up.position = game.cursor_point
	up.pressed = false
	game._input(up)

# Controlled descent over the bottom platform, using normal physics.
func falling_at(x:float) -> Node2D:
	game.start_run()
	var ledge:Node2D=game.ground
	game.ground=null
	game.p=Vector2(x,ledge.surface_y()-game.R-15.0)
	game.v=Vector2(0,220)
	return ledge

func touch_down(at:Vector2) -> void:
	var e:=InputEventScreenTouch.new()
	e.index=0
	e.position=at
	e.pressed=true
	game._unhandled_input(e)

func touch_move(at:Vector2) -> void:
	var e:=InputEventScreenDrag.new()
	e.index=0
	e.position=at
	game._input(e)

func touch_up(at:Vector2,canceled:bool=false) -> void:
	var e:=InputEventScreenTouch.new()
	e.index=0
	e.position=at
	e.canceled=canceled
	game._input(e)

func pointer_tests() -> void:
	var at:=Vector2(220,460)
	falling_at(96.0)
	touch_down(at)
	check(game.boost and not game.aim,"Touch down in air does not spend boost")
	touch_up(at+Vector2(5,0))
	check(not game.boost and game.pointer==-99,"Quick touch release spends boost")
	falling_at(96.0)
	touch_down(at)
	game.pointer_started_usec-=int(game.TAP_MAX_TIME*1000000.0)+1000
	touch_up(at)
	check(game.boost,"Long air hold leaves boost intact")
	falling_at(96.0)
	touch_down(at)
	touch_move(at+Vector2(32,0))
	touch_move(at)
	touch_up(at)
	check(game.boost,"Air drag returning to origin still cannot boost")
	falling_at(96.0)
	touch_down(at)
	touch_up(at+Vector2(game.POINTER_DRAG_DISTANCE,0))
	check(game.boost,"Exactly 12 pixels is not a quick tap")
	falling_at(96.0)
	touch_down(at)
	touch_up(at,true)
	check(game.boost and game.pointer==-99,"Canceled touch cannot boost")
	var ledge:=falling_at(96.0)
	touch_down(at)
	touch_move(at+Vector2(0,90))
	tick(20)
	check(game.ground==ledge and game.aim and game.down==at and game.cursor_point==at+Vector2(0,90) and game.boost,"Held touch begins aiming on landing from original touch position")
	touch_up(at+Vector2(0,90))
	check(game.ground==null and game.v.y<0 and game.boost,"Release after buffered landing jumps, preserving boost")
	falling_at(96.0)
	var mouse:=InputEventMouseButton.new()
	mouse.button_index=MOUSE_BUTTON_LEFT
	mouse.position=at
	mouse.pressed=true
	game._unhandled_input(mouse)
	check(game.boost and game.pointer==-1,"Mouse down in air does not boost")
	mouse.pressed=false
	game._input(mouse)
	check(not game.boost,"Quick mouse release boosts")
	falling_at(96.0)
	var key:=InputEventKey.new()
	key.keycode=KEY_SPACE
	key.pressed=true
	game._unhandled_input(key)
	check(not game.boost,"Space still boosts immediately")

func action_effect_tests() -> void:
	var ledge:=falling_at(96.0)
	tick(20)
	check(game.ground==ledge and game.perfect_left>0.0 and game.perfect_at.x==96.0,"Centered ordinary landing triggers PERFECT")
	tick(ceili(game.PERFECT_DURATION/TICK)+1)
	check(game.perfect_left==0.0,"Perfect effect expires after 0.6 seconds")
	falling_at(109.0)
	tick(20)
	check(game.perfect_left==0.0,"Landing outside 12 pixels does not trigger PERFECT")
	falling_at(108.0)
	tick(20)
	check(game.perfect_left>0.0,"Landing exactly 12 pixels from center qualifies")
	game.start_run()
	var pad=game.platforms.filter(func(a): return a.kind=="spring")[0]
	game.p.x=pad.position.x
	game.land(pad)
	check(game.perfect_left==0.0,"Spring platform never triggers PERFECT")
	var frames:=0
	while (game.spring>0 or game.spring_flight) and frames<360:
		tick(1)
		frames+=1
	check(game.ground!=null and not game.spring_flight and game.perfect_left==0.0,"Protected spring destination never triggers PERFECT")
	for kind in ["spikes","bell"]:
		game.start_run()
		game.make_hazard(game.p.x,game.p.y,kind,0.0)
		var hazard=game.hazards[-1]
		hazard.position+=game.p-hazard.hit_point(game.run_time)
		game.update_hazards()
		check(game.hit_freeze_left==game.HIT_FREEZE_DURATION and game.shake_left==game.HIT_SHAKE_DURATION,kind+" triggers hit freeze and shake")
		var before:Vector2=game.p
		var speed:Vector2=game.v
		var water:float=game.water
		var camera:float=game.camera
		var time:float=game.run_time
		var shake:Vector2=game.world_shake()
		check(absf(shake.length()-game.HIT_SHAKE_DISTANCE)<0.001 and game.camera==camera,"Shake offset is drawing-only and limited to 5 pixels")
		tick(ceili(game.HIT_FREEZE_DURATION/TICK))
		check(game.p==before and game.v==speed and game.water==water and game.camera==camera and game.run_time==time and game.hit_freeze_left==0.0,kind+" freeze stops physics, water, camera and run timer")
		tick(1)
		check(game.run_time>time and game.p!=before,"Gameplay resumes when freeze expires")
		tick(ceili(game.HIT_SHAKE_DURATION/TICK)+1)
		check(game.world_shake()==Vector2.ZERO,"Shake expires automatically")
	game.hit_feedback()
	game.perfect_left=game.PERFECT_DURATION
	game.set_screen("pause")
	game.set_screen("play")
	check(game.shake_left==0.0 and game.hit_freeze_left==0.0 and game.perfect_left==0.0,"Pause resume resets action effects")
	game.hit_feedback()
	game.perfect_left=game.PERFECT_DURATION
	game.persist_run()
	game.resume_saved_run()
	check(game.shake_left==0.0 and game.hit_freeze_left==0.0 and game.perfect_left==0.0,"Saved-run resume resets action effects")
	game.hit_feedback()
	game.perfect_left=game.PERFECT_DURATION
	game.start_run()
	check(game.shake_left==0.0 and game.hit_freeze_left==0.0 and game.perfect_left==0.0,"New run resets action effects")

func run() -> void:
	game=load("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.opts.Music=false
	game.opts["Sound Effects"]=false
	game.apply_music()
	game.run_seed=25
	check(game.state=="home" and not game.buttons.has("Mode0"),"Home stays free of the difficulty picker")
	game.buttons.Play.pressed.emit()
	check(game.state=="modes" and game.buttons.has("Mode0") and game.buttons.has("Mode1") and game.buttons.has("Mode2"),"Play opens all three modes")
	game.buttons.Mode1.pressed.emit()
	check(game.difficulty==1 and game.state in ["play","continue"],"Selecting Medium begins or offers its saved run")
	game.difficulty=0
	game.read_save()
	check(game.difficulty==1,"Difficulty is saved locally")
	var heights:Array[float]=[]
	for mode in 3:
		game.choose_difficulty(mode)
		game.start_run()
		tick(720)
		heights.append(game.water)
	check(heights[0]==750.0 and heights[1]==750.0 and heights[2]<750.0,"Hard starts rising first")
	heights.clear()
	for mode in 3:
		game.choose_difficulty(mode)
		game.start_run()
		game.run_time=14.0
		heights.append(game.water_height_at(750.0,1.0))
	check(heights[0]>heights[1] and heights[1]>heights[2],"Easy, Medium and Hard differ in the rate of water rise")
	game.choose_difficulty(0)
	game.start_run()
	check(not ("hp" in game),"Health state removed entirely")
	aim_at(52.0,-815.0)
	tick(10)
	game.refresh_aim(game.velocity(game.cursor_point-game.down))
	check(game.ground!=null and game.aim_load>0.5 and game.aim_landing!=Vector2.INF,"Touch pullback holds the ground and shows a reachable landing")
	var predicted:Vector2=game.aim_landing
	var full_count:int=game.aim_points.size()
	check(game.aim_preview_count()==full_count and game.show_aim_landing(),"Tutorial shows full path and landing ring")
	game.peak=game.AIM_TUTORIAL_PEAK
	check(game.aim_preview_count()==floori(full_count/game.AIM_PREVIEW_DIVISOR) and not game.show_aim_landing() and game.aim_landing==predicted,"After tutorial only first third of path is drawn; prediction unchanged")
	game.peak=0
	release()
	check(game.lantern_clip()=="jump","Touch release plays the jump animation")
	tick(174)
	check(game.ground!=null and game.tier==2 and game.ground.kind=="stone" and game.p.distance_to(predicted)<1.0,"Normal jump skips the next platform and lands at the exact preview marker")
	var bottom=game.platforms.filter(func(a): return a.tier==0)[0]
	game.ground=null
	game.p=Vector2(74.0,bottom.surface_y()-game.R-15.0)
	game.v=Vector2(0,220)
	tick(20)
	check(game.ground==bottom and game.state=="play","Dropping two levels onto a solid ledge is safe without health")
	var hit:Dictionary = game.landing_hit(Vector2(200,510),Vector2(200,560))
	var miss:Dictionary = game.landing_hit(Vector2(214,510),Vector2(214,560))
	check(not hit.is_empty() and miss.is_empty(),"Foot overlap catches the ledge edge without snapping across a real gap")
	var ascending:Dictionary = game.landing_hit(Vector2(100,590),Vector2(100,510))
	check(ascending.is_empty(),"One-way platforms never stop an ascending jump")
	game.make_hazard(game.p.x-10.0,game.p.y,"spikes",0.0)
	tick(12)
	check(game.state=="play" and game.hurt_pose()>0.5 and game.ground==null,"Spikes still visibly knock the lantern back without draining health")
	var seen := {}
	var all_safe := true
	var boost_held := true
	for seed in 24:
		game.start_run()
		game.spring_rng.seed=seed
		var pad=game.platforms.filter(func(a): return a.kind=="spring")[0]
		game.p.x=pad.position.x
		game.land(pad)
		var steps:int=game.spring_steps
		var target=game.spring_target
		seen[steps]=true
		game.make_hazard(target.position.x,target.surface_y()-game.R,"spikes",0)
		tick(25)
		game.use_boost()
		boost_held = boost_held and game.boost and game.spring_flight
		# A forced high flood during the spring flight must not end the run.
		game.water=game.p.y-1.0
		var frames:=0
		while game.spring_flight and frames<360:
			tick(1)
			frames+=1
		all_safe = all_safe and game.state=="play" and game.ground==target and game.tier==pad.tier+steps and target.kind=="stone" and game.inv>0.0 and game.water>game.p.y+game.R
	check(seen.size()==3 and seen.has(3) and seen.has(4) and seen.has(5),"Random spring produces 3, 4 and 5 with no out-of-range result")
	check(all_safe,"24 springs at all heights land on the intended safe solid ledge despite flood and spikes")
	check(boost_held,"Midair tap cannot divert a protected spring bonus")
	game.start_run()
	game.peak=37
	game.set_screen("pause")
	var time:float=game.run_time
	tick(35)
	check(game.run_time==time,"Pause stops the water and timer")
	game.buttons.Resume.pressed.emit()
	game.water=game.p.y+5.0
	tick(1)
	check(game.state=="out" and game.defeat_flood and game.best>=37 and not game.buttons.has("Retry"),"Water ends the run and plays defeat before showing Retry")
	tick(150)
	check(game.buttons.has("Retry"),"Retry appears after the defeat animation")
	game.buttons.Retry.pressed.emit()
	check(game.state=="play" and game.tier==0 and game.stars==0 and game.difficulty==0,"Retry clears the run but keeps difficulty")
	pointer_tests()
	action_effect_tests()
	game.free()
	await process_frame
	await process_frame
	print("RESULT %d passed, %d failed" % [passed,failed])
	quit(0 if failed==0 else 1)
