extends SceneTree
var boot
var game
func _initialize() -> void: call_deferred("run")
func pause_for(t:float) -> void: await create_timer(t).timeout

func tap(id:String) -> void:
	var b:Button = game.buttons[id]
	var pos := b.get_global_rect().get_center()
	for pressed in [true,false]:
		var e:=InputEventMouseButton.new()
		e.position=pos
		e.global_position=pos
		e.button_index=MOUSE_BUTTON_LEFT
		e.button_mask=MOUSE_BUTTON_MASK_LEFT if pressed else 0
		e.pressed=pressed
		root.push_input(e,true)
		await pause_for(0.078)

func aim_jump() -> void:
	var at := Vector2(220,470)
	var drag := Vector2(7,116)
	var press:=InputEventScreenTouch.new()
	press.index=0
	press.position=at
	press.pressed=true
	root.push_input(press,true)
	for i in range(1,10):
		var e:=InputEventScreenDrag.new()
		e.index=0
		e.position=at+drag*float(i)/9.0
		root.push_input(e,true)
		await pause_for(0.033)
	await pause_for(0.23)
	var release:=InputEventScreenTouch.new()
	release.index=0
	release.position=at+drag
	release.pressed=false
	root.push_input(release,true)

func run() -> void:
	var seen:=ConfigFile.new()
	seen.set_value("intro","seen",true)
	seen.save("user://bell_tower_intro.cfg")
	boot=load("res://scenes/Boot.tscn").instantiate()
	root.add_child(boot)
	await pause_for(5.2)
	assert(boot.completed)
	game=boot.game
	assert(game.state=="home" and absf(game.view_h-1000)<1.0)
	print("MARK home")
	await tap("Settings")
	await pause_for(0.43)
	assert(game.state=="settings")
	await tap("Toggle2")
	await pause_for(0.35)
	await tap("Toggle2")
	await pause_for(0.30)
	await tap("Done")
	await pause_for(0.37)
	assert(game.state=="home" and not game.buttons.has("Mode0"))
	await tap("Play")
	await pause_for(0.65)
	assert(game.state=="modes")
	print("MARK modes")
	await tap("Mode0")
	await pause_for(0.33)
	assert(game.state=="play")
	await aim_jump()
	await pause_for(1.25)
	await tap("Pause")
	await pause_for(0.44)
	assert(game.state=="pause")
	print("MARK pause")
	var height:int=game.peak
	var time:float=game.run_time
	var water:float=game.water
	await tap("Home")
	await pause_for(0.22)
	await tap("Play")
	await pause_for(0.32)
	await tap("Mode0")
	await pause_for(0.67)
	assert(game.state=="continue")
	assert(game.saved_runs[0].peak==height)
	print("MARK continue")
	await tap("Continue")
	await pause_for(0.16)
	assert(game.state=="play" and game.peak>=height and game.run_time>=time and game.water<=water)
	await pause_for(0.30)
	print("CAPTURE PASSED themed startup, settings, mode picker, jump, pause/home, Continue restoring run")
	boot.queue_free()
	await process_frame
	quit()
