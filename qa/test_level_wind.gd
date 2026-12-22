extends SceneTree

const TICK := 1.0/120.0
var g
var failed := 0

func _initialize() -> void: call_deferred("run")
func check(ok:bool,description:String) -> void:
	if ok: print("PASS ",description)
	else:
		failed+=1
		push_error("FAIL "+description)

func tick(n:int) -> void:
	for i in n: g._physics_process(TICK)

func run() -> void:
	g=load("res://scenes/Main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	g.opts.Music=false
	g.opts["Sound Effects"]=false
	g.apply_music()
	g.level_unlocked=3
	g.start_level(2)
	check(g.wind_zones.size()==g.WIND_FLOORS.size(),"Level 2 has authored wind bands")
	var first:Dictionary=g.wind_zones[0]
	var last:Dictionary=g.wind_zones[-1]
	check(absf(last.force)>absf(first.force),"First wind zone is gentler than late zones")
	var at:Vector2=first.rect.get_center()
	var force:float=g.wind_force_at(at)
	var wind_step:Vector4=g.air_step(at,Vector2.ZERO,0.1)
	check(force>0 and wind_step.z>0 and wind_step.x>at.x,"Wind accelerates lantern sideways in the particle direction")
	var reverse:Dictionary=g.wind_zones[1]
	check(g.wind_force_at(reverse.rect.get_center())<0.0,"Later zone reverses direction")
	g.spring_flight=true
	check(g.wind_force_at(at)==0.0,"Protected spring flight ignores wind")
	g.spring_flight=false
	# Aim from floor 3 to 4 through the first band. A real launch and the
	# preview use the same wind integration and collision test.
	var start:Node2D=g.level_stones[3]
	var target:Node2D=g.level_stones[4]
	g.p=Vector2(start.position.x,start.surface_y()-g.R)
	g.ground=start
	g.tier=start.tier
	g.water=g.p.y+g.R+500.0
	var vy:float=-620.0
	var dy:float=start.surface_y()-target.surface_y()
	var flight:float=(-vy+sqrt(vy*vy-2.0*g.G*dy))/g.G
	var launch:=Vector2((target.position.x-g.p.x)/flight,vy)
	g.refresh_aim(launch)
	var prediction:Vector2=g.aim_landing
	check(prediction!=Vector2.INF and absf(prediction.y-(target.surface_y()-g.R))<0.01,"Wind-adjusted aim preview reaches the next platform")
	g.jump(launch)
	for i in 240:
		if g.ground!=null: break
		tick(1)
	check(g.ground==target and g.p.distance_to(prediction)<1.0,"Wind-adjusted actual landing matches aim preview")
	g.set_screen("pause")
	var now:float=g.run_time
	var pos:Vector2=g.p
	tick(120)
	check(g.run_time==now and g.p==pos,"Pause freezes wind particle clock and physics")
	g.set_screen("home")
	g.start_run()
	check(g.wind_zones.is_empty() and g.wind_force_at(at)==0.0,"Endless mode has no wind")
	g.free()
	await process_frame
	print("WIND QA: %d failed"%failed)
	quit(0 if failed==0 else 1)
