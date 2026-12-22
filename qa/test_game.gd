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
	game.free()
	await process_frame
	await process_frame
	print("RESULT %d passed, %d failed" % [passed,failed])
	quit(0 if failed==0 else 1)
