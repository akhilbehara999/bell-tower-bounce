extends SceneTree
func _initialize() -> void: call_deferred("run")

func select_mode(game,mode:int) -> void:
	assert(game.state=="home")
	game.buttons.Play.pressed.emit()
	assert(game.state=="modes")
	game.buttons["Mode"+str(mode)].pressed.emit()

func run() -> void:
	var g = load("res://scenes/Main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	g.opts["Sound Effects"]=false
	g.opts.Music=false
	g.apply_music()
	for i in 3: g.remove_run_slot(i)
	select_mode(g,0)
	assert(g.state=="play" and g.difficulty==0)
	g.tier=2
	g.p=Vector2(63,252)
	g.v=Vector2(11,-15)
	g.ground=null
	g.peak=24
	g.stars=2
	g.run_time=13.8
	g.water=602.5
	g.boost=false
	var before_rng:int=g.rng.state
	g.set_screen("pause")
	g.buttons.Home.pressed.emit()
	assert(g.state=="home" and g.saved_runs.has(0))
	select_mode(g,1)
	assert(g.state=="play" and g.difficulty==1 and g.peak==0 and g.water==750)
	g.peak=9
	g.stars=1
	g.set_screen("home")
	select_mode(g,0)
	assert(g.state=="continue" and g.buttons.has("Continue") and g.buttons.has("NewGame"))
	g.buttons.Continue.pressed.emit()
	assert(g.state=="play" and g.p==Vector2(63,252) and g.v==Vector2(11,-15) and g.peak==24 and g.stars==2 and is_equal_approx(g.run_time,13.8) and is_equal_approx(g.water,602.5) and g.rng.state==before_rng and not g.boost)
	g.set_screen("home")
	select_mode(g,0)
	g.buttons.NewGame.pressed.emit()
	assert(g.state=="play" and g.tier==0 and g.peak==0 and g.stars==0 and g.saved_runs[0].peak==0 and g.saved_runs[1].peak==9)
	g.set_screen("home")
	g.queue_free()
	await process_frame
	var fresh=load("res://scenes/Main.tscn").instantiate()
	root.add_child(fresh)
	fresh.set_process(false)
	fresh.set_physics_process(false)
	select_mode(fresh,1)
	assert(fresh.state=="continue")
	fresh.buttons.Continue.pressed.emit()
	assert(fresh.state=="play" and fresh.difficulty==1 and fresh.peak==9 and fresh.stars==1)
	fresh.end_run(true)
	assert(not fresh.saved_runs.has(1) and fresh.saved_runs.has(0))
	fresh.set_screen("home")
	select_mode(fresh,1)
	assert(fresh.state=="play" and fresh.peak==0)
	fresh.queue_free()
	await process_frame
	print("SAVE PASS: independent modes, Continue restores world/timer/boost, New Game resets only selected slot, persists after relaunch, defeat removes only finished slot")
	quit()
