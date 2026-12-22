extends SceneTree
func wait(t:float) -> void: await create_timer(t).timeout
func shot(name:String) -> void:
	await process_frame
	await process_frame
	var im:=root.get_texture().get_image()
	assert(im.get_width()>=960 and im.get_height()>=540)
	var output:=OS.get_environment("BELL_DESKTOP_ARTIFACTS")
	if output.is_empty(): output=ProjectSettings.globalize_path("user://desktop-captures")
	assert(DirAccess.make_dir_recursive_absolute(output)==OK)
	assert(im.save_png(output.path_join(name))==OK)
func press(shell,id:String) -> void:
	assert(shell.buttons.has(id),id)
	shell.buttons[id].pressed.emit()
	await wait(.16)
func run() -> void:
	var cfg:=ConfigFile.new()
	cfg.set_value("intro","seen",true)
	cfg.save("user://bell_tower_intro.cfg")
	root.content_scale_size=Vector2i(1280,720)
	root.size=Vector2i(1280,720)
	var launcher=load("res://scenes/Launcher.tscn").instantiate()
	root.add_child(launcher)
	await wait(5.3)
	var shell=launcher.get_child(0)
	assert(shell.shown=="home")
	assert(shell.world.size==Vector2i(450,800))
	await shot("Bell-Tower-Bounce-Desktop-Home.png")
	await press(shell,"Settings")
	assert(shell.shown=="settings")
	await shot("Bell-Tower-Bounce-Desktop-Settings.png")
	var saved:bool=shell.game.opts.Music
	await press(shell,"Music")
	assert(shell.game.opts.Music!=saved)
	await press(shell,"Music")
	await press(shell,"Done")
	await press(shell,"Play")
	assert(shell.shown=="modes")
	await shot("Bell-Tower-Bounce-Desktop-Difficulty.png")
	await press(shell,"Mode0")
	assert(shell.game.state=="play")
	await shot("Bell-Tower-Bounce-Desktop-Gameplay.png")
	# Actual root input route: drag from inside the viewport and release outside
	# the original touch starting point. Game receives world-space coordinates.
	var center:Vector2=shell.layout_origin+(shell.FIELD.position+Vector2(112,370)) * shell.layout_scale
	var event:=InputEventMouseButton.new()
	event.button_index=MOUSE_BUTTON_LEFT
	event.pressed=true
	event.position=center
	shell._input(event)
	assert(shell.game.aim)
	var motion:=InputEventMouseMotion.new()
	motion.position=center+Vector2(-45,74)*shell.layout_scale
	shell._input(motion)
	event.pressed=false
	event.position=motion.position
	shell._input(event)
	assert(not shell.game.aim and shell.game.ground==null and shell.game.v.y<0)
	var key:=InputEventKey.new()
	key.pressed=true
	key.keycode=KEY_SPACE
	shell._input(key)
	assert(not shell.game.boost)
	key.keycode=KEY_ESCAPE
	shell._input(key)
	await wait(.18)
	assert(shell.game.state=="pause")
	await shot("Bell-Tower-Bounce-Desktop-Pause.png")
	await press(shell,"Home")
	assert(shell.game.state=="home")
	await press(shell,"Play")
	await press(shell,"Mode0")
	assert(shell.game.state=="continue")
	await press(shell,"Continue")
	assert(shell.game.state=="play")
	root.size=Vector2i(1050,630)
	await wait(.3)
	assert(shell.layout_scale>0 and shell.world.size==Vector2i(450,800))
	print("DESKTOP QA PASS: startup, settings, modes, mouse aim/release, boost, pause, home, continue, resize and captures")
	quit()
func _initialize() -> void: call_deferred("run")
