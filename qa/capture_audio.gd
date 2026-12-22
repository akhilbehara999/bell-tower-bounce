extends SceneTree
var game
var boot
func _initialize() -> void: call_deferred("run")
func wait(t:float) -> void: await create_timer(t).timeout
func tap(id:String) -> void:
	var pos:Vector2=game.buttons[id].get_global_rect().get_center()
	for pressed in [true,false]:
		var e:=InputEventMouseButton.new()
		e.position=pos
		e.global_position=pos
		e.button_index=MOUSE_BUTTON_LEFT
		e.button_mask=MOUSE_BUTTON_MASK_LEFT if pressed else 0
		e.pressed=pressed
		root.push_input(e,true)
		await wait(.08)
func run() -> void:
	var seen:=ConfigFile.new()
	seen.set_value("intro","seen",true)
	seen.save("user://bell_tower_intro.cfg")
	boot=load("res://scenes/Boot.tscn").instantiate()
	root.add_child(boot)
	await wait(5.2)
	game=boot.game
	assert(game.state=="home")
	game.run_seed=25
	await tap("Settings")
	await wait(.45)
	await tap("Toggle0")
	await wait(.7)
	assert(not game.music.playing)
	await tap("Toggle0")
	await wait(.5)
	await tap("Toggle1")
	await wait(.4)
	assert(game.active_effects.is_empty() and game.music.playing)
	await tap("Toggle1")
	await wait(.4)
	await tap("Done")
	await wait(.3)
	await tap("Play")
	await wait(.4)
	await tap("Mode0")
	await wait(.45)
	assert(game.state=="play")
	# Normal jump to the second floor, then a staged spring event for the sound preview.
	var velocity:=Vector2(-22,-815)
	game.jump(velocity)
	await wait(1.55)
	var pad=game.platforms.filter(func(a): return a.kind=="spring")[0]
	game.p.x=pad.position.x
	game.land(pad)
	await wait(3.0)
	assert(not game.spring_flight)
	game.sound("star")
	await wait(.7)
	game.end_run(true)
	await wait(2.6)
	print("AUDIO CAPTURE PASSED")
	boot.queue_free()
	await process_frame
	quit()
