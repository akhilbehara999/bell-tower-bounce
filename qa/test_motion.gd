extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var game=load("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process(false)
	game.opts.Music=false
	game.opts["Sound Effects"]=false
	game.apply_music()
	game.buttons.Play.pressed.emit()
	assert(game.state=="modes")
	game.set_screen("settings")
	var key="Haptics"
	game.opts[key]=true
	game.switch_motion[key]=0.0
	for i in 12: game.update_presentation(1.0/60.0)
	var sixty:float=game.switch_motion[key]
	game.switch_motion[key]=0.0
	for i in 6: game.update_presentation(1.0/30.0)
	assert(absf(game.switch_motion[key]-sixty)<0.0001 and sixty>0.94)
	game.opts[key]=false
	game.switch_motion[key]=0.0
	game.toggle(key,game.buttons.Toggle2)
	game.update_presentation(0.025)
	assert(game.switch_motion[key]>0.0 and game.switch_motion[key]<1.0)
	game.update_presentation(0.3)
	assert(game.switch_motion[key]>0.98)
	game.start_run()
	game.set_screen("pause")
	game.update_presentation(0.04)
	assert(game.ui.scale.x<1.0 and game.ui.scale.x>0.90)
	var held:float=game.run_time
	game.update_presentation(0.32)
	assert(game.ui.scale==Vector2.ONE and game.run_time==held)
	game.buttons.Resume.pressed.emit()
	assert(game.state=="play")
	game.peak=12
	game.stars=1
	game.update_presentation(0.08)
	assert(game.score_visual>0 and game.visual_stars==1 and game.star_pulse>0.0)
	game.start_pointer(0,Vector2(120,321))
	assert(game.finger_age==0.0 and game.aim)
	game.end_pointer(0,Vector2(120,321))
	assert(game.ground!=null)
	game.queue_free()
	await process_frame
	print("MOTION PASS: time-based animated switches, moving pause controls, score and touch feedback")
	quit()
