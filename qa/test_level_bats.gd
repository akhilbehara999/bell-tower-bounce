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
	g.start_level(3)
	check(g.level_bats.size()==g.BAT_FLOORS.size(),"Level 3 contains staged bat encounters")
	var bat:Dictionary=g.level_bats[0]
	var late:Dictionary=g.level_bats[-1]
	check(late.speed>bat.speed and late.warning<bat.warning,"First bat is slower and warns for longer")
	check(g.bat_state_at(bat,g.run_time).phase=="idle","Bats wait for player proximity")
	g.ground=null
	g.p=Vector2(g.W*0.5,bat.y)
	g.water=g.p.y+g.R+500.0
	g.v=Vector2.ZERO
	g.update_level_bats()
	var warning:Dictionary=g.bat_state_at(bat,g.run_time)
	check(warning.phase=="warning" and g.inv==0.0,"Warning starts before bat enters; harmless")
	g.p=warning.p
	g.update_level_bats()
	check(g.inv==0.0 and g.hit_freeze_left==0.0,"Warning itself never hits the lantern")
	g.run_time=float(bat.triggered_at)+float(bat.warning)+1.0
	var flight:Dictionary=g.bat_state_at(bat,g.run_time)
	var later:Dictionary=g.bat_state_at(bat,g.run_time+0.5)
	check(flight.phase=="flight" and later.p.x>flight.p.x,"Bat flies slowly across the tower after warning")
	var duration:float=(g.W+2.0*g.BAT_MARGIN)/bat.speed
	check(g.bat_state_at(bat,float(bat.triggered_at)+float(bat.warning)+duration+0.1).phase=="rest","Bat takes a rest before next warning")
	g.p=flight.p
	g.spring_flight=true
	g.update_level_bats()
	check(g.inv==0.0,"Protected spring flight cannot be knocked by bats")
	g.spring_flight=false
	g.combo=3
	g.update_level_bats()
	check(g.inv>0.0 and g.hurt_left>0.0 and g.hit_freeze_left>0.0 and g.v.y<0.0 and g.combo==0,"Bat contact knocks lantern, resets combo and triggers hit feedback")
	g.set_screen("pause")
	var now:float=g.run_time
	var pos:Vector2=g.p
	tick(120)
	check(g.run_time==now and g.p==pos and g.bat_state_at(bat,g.run_time).p==flight.p,"Pause freezes bat and lantern movement")
	g.set_screen("home")
	g.start_run()
	check(g.level_bats.is_empty(),"Endless mode contains no bats")
	g.free()
	await process_frame
	print("BAT QA: %d failed"%failed)
	quit(0 if failed==0 else 1)
