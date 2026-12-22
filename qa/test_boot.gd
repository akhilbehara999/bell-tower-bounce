extends SceneTree
func _initialize() -> void: call_deferred("run")
func new_boot():
	var boot=load("res://scenes/Boot.tscn").instantiate()
	root.add_child(boot)
	boot.set_process(false)
	return boot
func free_boot(boot) -> void:
	boot.queue_free()
	await process_frame
	await process_frame
func run() -> void:
	if FileAccess.file_exists("user://bell_tower_intro.cfg"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://bell_tower_intro.cfg"))
	var boot=new_boot()
	assert(boot.phase=="studio" and boot.game==null and not boot.story_seen)
	boot._process(2.65)
	assert(boot.phase=="studio")
	boot._process(.40)
	assert(boot.phase=="story" and not boot.completed and boot.game==null)
	boot._process(24.9)
	assert(boot.phase=="story" and not FileAccess.file_exists("user://bell_tower_intro.cfg"))
	boot._process(.2)
	assert(boot.phase=="title" and boot.story_seen and FileAccess.file_exists("user://bell_tower_intro.cfg"))
	boot._process(1.88)
	assert(boot.phase=="title" and boot.game==null)
	boot._process(.1)
	assert(boot.phase=="home" and boot.completed and boot.game.state=="home")
	var home=boot.game
	home.start_run()
	home.set_screen("home")
	assert(boot.game==home and boot.phase=="home" and not home.buttons.has("Intro") and not home.buttons.has("Replay"))
	boot.finish()
	assert(boot.game==home)
	await free_boot(boot)
	var normal=new_boot()
	assert(normal.story_seen and normal.phase=="studio")
	normal._process(3.05)
	assert(normal.phase=="title" and normal.game==null)
	normal._process(2.0)
	assert(normal.completed and normal.game.state=="home")
	await free_boot(normal)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://bell_tower_intro.cfg"))
	var skipped=new_boot()
	skipped._process(3.05)
	skipped._process(1.3)
	var tap:=InputEventMouseButton.new()
	tap.button_index=MOUSE_BUTTON_LEFT
	tap.pressed=false
	skipped._input(tap)
	await process_frame
	assert(skipped.phase=="title" and skipped.story_seen and not skipped.completed)
	skipped._process(2.0)
	assert(skipped.game.state=="home")
	await free_boot(skipped)
	var after_skip=new_boot()
	after_skip._process(3.1)
	assert(after_skip.phase=="title" and after_skip.story_seen)
	await free_boot(after_skip)
	print("BOOT PASS: first-launch 3s studio -> 25s story -> 1.9s game title -> Home; later launches omit story, skip persists, no replay")
	quit()
