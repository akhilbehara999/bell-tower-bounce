extends SceneTree
# Headless test of the actual desktop shell controls and state wiring.
# Graphical screenshot assertions are separately covered by test_desktop.gd.
var failures:=0
func _initialize() -> void: call_deferred("run")
func require(ok:bool,message:String) -> void:
	if not ok:
		failures+=1
		push_error(message)
func press(shell,id:String) -> void:
	require(shell.buttons.has(id),"Desktop button missing: "+id)
	if not shell.buttons.has(id): return
	shell.buttons[id].pressed.emit()
	shell._process(0.0)
func run() -> void:
	var shell=load("res://scripts/desktop_shell.gd").new()
	root.add_child(shell)
	shell.set_process(false)
	shell.boot.finish()
	shell._process(0.0)
	var game=shell.game
	game.set_physics_process(false)
	game.set_process(false)
	game.opts.Music=false
	game.opts["Sound Effects"]=false
	game.apply_music()
	game.level_unlocked=1
	game.level_records.clear()
	require(shell.shown=="home" and shell.buttons.has("Play") and shell.buttons.has("Levels"),"Endless and campaign entry points are separate")
	press(shell,"Levels")
	require(shell.shown=="levels" and not shell.buttons.Level1.disabled and shell.buttons.Level2.disabled and shell.buttons.Level3.disabled,"Locked desktop levels")
	press(shell,"LevelDifficulty2")
	require(game.difficulty==2 and shell.buttons.LevelDifficulty2.text.contains("HARD"),"Hard campaign difficulty")
	press(shell,"Level1")
	require(shell.shown=="play" and game.active_level==1 and game.tier==0,"Desktop starts campaign at bottom")
	press(shell,"Pause")
	require(shell.shown=="pause","Desktop campaign pause")
	press(shell,"Restart")
	require(shell.shown=="play" and game.tier==0,"Desktop campaign retry")
	# Locate a real final ledge and descend onto it; this is a UI wiring test,
	# not a full level traversal (test_levels.gd handles all 90 actual jumps).
	var goal:Node2D=game.level_stones[30]
	game.ground=null
	game.p=Vector2(goal.position.x,goal.surface_y()-game.R-17.0)
	game.v=Vector2(0,220)
	for i in 40:
		game._physics_process(1.0/120.0)
		if game.state=="level_complete": break
	shell._process(0.0)
	require(shell.shown=="level_complete" and shell.buttons.has("NextLevel") and shell.buttons.has("RetryLevel") and shell.buttons.has("Levels") and shell.container.visible,"Desktop level complete result panel")
	press(shell,"NextLevel")
	require(shell.shown=="play" and game.active_level==2 and game.tier==0,"Desktop Next Level starts next climb")
	press(shell,"Pause")
	press(shell,"Home")
	press(shell,"Play")
	require(shell.shown=="modes" and game.active_level==0,"Desktop Endless menu still accessible")
	goal=null
	game=null
	shell.queue_free()
	shell=null
	await process_frame
	await process_frame
	await process_frame
	print("DESKTOP LEVEL CONTROL QA: ",failures," failures")
	quit(0 if failures==0 else 1)
