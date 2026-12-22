extends SceneTree

const TICK := 1.0/120.0
var g
var failures := 0

func _initialize() -> void: call_deferred("run")

func check(ok:bool,message:String) -> void:
	if ok: print("PASS ",message)
	else:
		failures+=1
		push_error("FAIL "+message)

func floor_at(floor_number:int) -> Node2D:
	for a in g.platforms:
		if a.tier==floor_number and a.kind=="stone": return a
	return null

func tick(n:int) -> void:
	for i in n: g._physics_process(TICK)

func place(a:Node2D) -> void:
	g.p=Vector2(a.position.x,a.surface_y()-g.R)
	g.v=Vector2.ZERO
	g.ground=a
	g.tier=a.tier
	g.water=g.p.y+g.R+500.0

func run() -> void:
	g=load("res://scenes/Main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	g.opts.Music=false
	g.opts["Sound Effects"]=false
	g.apply_music()
	g.start_level(1)
	var mover:=floor_at(3)
	check(mover!=null and mover.motion_amplitude>0 and mover.width>=g.MOVING_FIRST_WIDTH,"Early safe wide moving floor exists")
	var late:=floor_at(28)
	check(late.motion_amplitude>mover.motion_amplitude and late.motion_period<mover.motion_period,"Later ledges travel farther and faster")
	var origin:float=mover.position.x
	place(mover)
	g.p.x+=11
	tick(120)
	check(absf(mover.position.x-origin)>5.0 and absf(g.p.x-mover.position.x-11.0)<0.001,"Lantern rides moving platform without slipping")
	var pos:Vector2=g.p
	var at:Vector2=mover.position
	var t:float=g.run_time
	g.set_screen("pause")
	tick(120)
	check(mover.position==at and g.p==pos and g.run_time==t,"Pausing freezes platform and lantern movement")
	g.set_screen("play")
	tick(1)
	check(mover.position!=at,"Movement resumes from same phase")
	# Use the real moving-platform trajectory to predict and then perform a jump.
	g.start_level(1)
	var start:=floor_at(2)
	var target:=floor_at(3)
	place(start)
	var vy:float=-620.0
	var dy:float=start.surface_y()-target.surface_y()
	var elapsed:float=(-vy+sqrt(vy*vy-2.0*g.G*dy))/g.G
	var vx:float=(target.x_at(g.run_time+elapsed)-g.p.x)/elapsed
	var velocity:=Vector2(vx,vy)
	g.refresh_aim(velocity)
	var predicted:Vector2=g.aim_landing
	check(predicted!=Vector2.INF and absf(predicted.y-(target.surface_y()-g.R))<0.01,"Aim preview intersects the moving target at arrival time")
	g.jump(velocity)
	for i in 240:
		if g.ground!=null: break
		tick(1)
	check(g.ground==target and g.p.distance_to(predicted)<1.0,"Actual landing matches time-aware aim preview")
	# Test spring flight to a moving ordinary ledge.
	g.start_level(1)
	target=floor_at(3)
	place(floor_at(0))
	g.spring_target=target
	g.spring_steps=3
	g.launch_spring()
	for i in 360:
		if not g.spring_flight: break
		tick(1)
	check(g.ground==target and g.state=="play","Spring targets moving ledge at arrival and lands safely")
	g.set_screen("home")
	g.start_run()
	check(g.active_level==0 and g.platforms.all(func(a): return a.motion_amplitude==0.0),"Endless mode has no moving platforms")
	g.free()
	await process_frame
	print("MOVING PLATFORM QA: %d failed"%failures)
	quit(0 if failures==0 else 1)
