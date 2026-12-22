extends SceneTree
## Exercises the real landing and motion code via touch-style launches.
const TICK := 1.0/120.0
var game
var checks := 0
var failed := 0

func _initialize() -> void: call_deferred("run")

func check(ok:bool,label:String) -> void:
	if ok:
		checks+=1
		print("PASS ",label)
	else:
		failed+=1
		push_error("FAIL "+label)

func tick(n:int) -> void:
	for i in n: game._physics_process(TICK)

func layout_signature() -> Array:
	var signature:Array=[]
	for ledge in game.platforms:
		signature.append([ledge.tier,ledge.position,ledge.kind,ledge.width])
	for hazard in game.hazards:
		signature.append([hazard.position,hazard.kind,hazard.phase])
	for item in game.pickups:
		signature.append([item.p,item.kind])
	return signature

# Solve and validate an ordinary jump by running the exact trajectory and
# collision routines. No teleport, platform snapping, physics overrides or
# hazard suppression is used for per-floor progression.
func solve_launch(target:Node2D) -> Vector2:
	var best_launch:=Vector2.INF
	var best_error:=INF
	for vy:float in [-610.0,-630.0,-655.0,-680.0,-705.0]:
		var dy:float = target.surface_y()-game.R-game.p.y
		var discriminant:float=vy*vy+2.0*game.G*dy
		if discriminant<=0.0: continue
		var flight:float=(-vy+sqrt(discriminant))/game.G
		var center_velocity:float=(target.x_at(game.run_time+flight)-game.p.x)/flight
		# Crosswind changes horizontal acceleration: solve by trying small
		# aim corrections through the same simulation as the live game.
		for correction:float in [0.0,-10.0,10.0,-25.0,25.0,-45.0,45.0,-70.0,70.0]:
			var launch:=Vector2(center_velocity+correction,vy)
			if launch.length()>125.0*6.85: continue
			var at:Vector2=game.p
			var speed:=launch
			for frame in 240:
				var next:Vector4=game.air_step(at,speed,TICK)
				var moved:=Vector2(next.x,next.y)
				var from_time:float=game.run_time+float(frame)*TICK
				var hit:Dictionary=game.landing_hit(at,moved,null,from_time,from_time+TICK)
				if not hit.is_empty():
					if hit.ledge==target:
						var error:float=absf(hit.point.x-target.x_at(from_time+TICK))
						if error<2.0: return launch
						if error<best_error:
							best_error=error
							best_launch=launch
					break
				at=moved
				speed=Vector2(next.z,next.w)
	return best_launch

func jump_to(target:Node2D) -> bool:
	var launch:=solve_launch(target)
	if launch==Vector2.INF: return false
	var at:=Vector2(220,460)
	game.start_pointer(42,at)
	game.cursor_point=at-launch/6.85
	game.end_pointer(42,game.cursor_point)
	if game.ground!=null: return false
	for frame in 240:
		tick(1)
		if game.ground!=null: return game.ground==target
		if game.state!="play": return false
	return false

func setup() -> void:
	game=load("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process(false)
	game.opts.Music=false
	game.opts["Sound Effects"]=false
	game.apply_music()

func run() -> void:
	# QA storage is isolated by the invocation's XDG_DATA_HOME.
	setup()
	for n in 3: game.remove_run_slot(n)
	var empty_cfg:=ConfigFile.new()
	empty_cfg.set_value("campaign","unlocked",1)
	empty_cfg.save(game.LEVEL_SAVE)
	game.read_level_progress()
	check(game.level_unlocked==1 and game.level_records.is_empty(),"Only level 1 initially unlocked")
	game.buttons.Levels.pressed.emit()
	check(game.state=="levels" and game.buttons.has("Level1") and game.buttons.Level2.disabled and game.buttons.Level3.disabled,"Mobile level selector locks later levels")
	game.start_level(2)
	check(game.state=="levels" and game.active_level==0,"Locked level cannot start directly")
	game.choose_difficulty(0)
	game.start_run()
	game.peak=73
	game.persist_run()
	game.set_screen("home")
	var endless_best:int=game.best
	var endless_snapshot:Dictionary=game.saved_runs[0].duplicate(true)
	var endless_file:PackedByteArray=FileAccess.get_file_as_bytes(game.slot_path(0))
	# Each of the three campaigns is completed by actual user-style launch inputs.
	for level in range(1,4):
		game.choose_difficulty(2 if "--all-hard" in OS.get_cmdline_user_args() else level-1)
		game.start_level(level)
		check(game.active_level==level and game.state=="play" and game.tier==0,"Level %d starts from bottom"%level)
		check(game.level_stones.size()==31 and game.next_tier==31 and game.platforms.filter(func(a): return a.tier==30).size()==1 and game.platforms.all(func(a): return a.tier<=30),"Level %d has 30 upper floors and one summit ledge"%level)
		check(game.level_stones[30].width>=380.0,"Wide summit platform")
		var before:=layout_signature()
		game.fx(game.p,Color.WHITE,20,1.0)
		var summit:Node2D=game.choose_spring_destination(29)
		check(summit==game.level_stones[30] and game.spring_steps==1,"Spring destination clips to remaining floor count")
		game.start_run()
		check(before==layout_signature(),"Level %d retry layout deterministic despite effects and spring RNG use"%level)
		for t in range(1,31):
			check(jump_to(game.level_stones[t]),"Level %d floor %d reached by normal jump"%[level,t])
		check(game.state=="level_complete" and game.tier==30 and game.level_records.has(level),"Level %d real landing rings summit and completes"%level)
		check(game.stars>=25 and game.run_time>0.0,"Level %d records collected stars and time"%level)
		check(game.level_unlocked==mini(level+1,3),"Next level unlock saved")
		var water:float=game.water
		var finish:float=game.run_time
		tick(120)
		check(game.water==water and game.run_time==finish,"Water and clock stop on completion")
		check(game.perfect_left==0.0 and game.shake_left==0.0,"Action effects fade on the result while gameplay remains stopped")
		check(game.best==endless_best and game.saved_runs[0]==endless_snapshot,"Campaign cannot overwrite endless best or snapshot")
		if level<3: check(game.buttons.has("NextLevel"),"Next level button")
		else: check(not game.buttons.has("NextLevel"),"No fourth level")
		game.set_screen("levels")
	# Boundary spring is tested with real spring flight rather than a direct
	# teleport to completion; initial placement on a spring isolates this edge case.
	game.start_level(3)
	var spring_pad:Node2D=game.platforms.filter(func(a): return a.kind=="spring" and a.tier==29)[0]
	game.p.x=spring_pad.position.x
	game.land(spring_pad)
	check(game.spring_steps==1 and game.spring_target==game.level_stones[30],"Floor 29 spring targets summit, never above")
	for frame in 360:
		tick(1)
		if game.state=="level_complete": break
	check(game.state=="level_complete" and game.tier==30 and game.platforms.all(func(a): return a.tier<=30),"Summit spring finishes with no floor 31")
	game.set_screen("levels")
	game.start_level(1)
	game.end_run(true)
	check(game.saved_runs[0]==endless_snapshot,"Campaign defeat never removes endless slot")
	game.start_run()
	check(game.active_level==1 and game.tier==0 and game.run_time==0.0,"Campaign Retry restarts instead of restoring a saved midway position")
	game.set_screen("pause")
	game.set_screen("home")
	check(game.saved_runs[0]==endless_snapshot and not game.saved_runs.has(1) and not game.saved_runs.has(2),"Campaign pause/home creates no endless snapshots")
	game.queue_free()
	await process_frame
	setup()
	check(game.level_unlocked==3 and game.level_records.size()==3,"All campaign levels and result records survive fresh game instance")
	# ConfigFile rounds some floating-point values on serialization, so compare
	# the actual untouched file bytes and the restored gameplay fields.
	check(FileAccess.get_file_as_bytes(game.slot_path(0))==endless_file and game.best==endless_best and game.saved_runs[0].peak==endless_snapshot.peak and game.saved_runs[0].rng==endless_snapshot.rng,"Endless save file is byte-identical and best restored after relaunch")
	game.set_screen("modes")
	game.enter_mode(0)
	check(game.state=="continue" and game.active_level==0,"Endless mode still offers Continue")
	game.resume_saved_run()
	check(game.state=="play" and game.active_level==0 and game.peak==endless_snapshot.peak,"Endless Continue restores prior snapshot")
	game.queue_free()
	await process_frame
	print("CAMPAIGN QA: ",checks," passed, ",failed," failed")
	quit(0 if failed==0 else 1)
