extends SceneTree
func _initialize() -> void: call_deferred("run")

func run() -> void:
	# Use an isolated user-data directory. Never clear a player's actual state.
	assert(not FileAccess.file_exists("user://bell_tower_intro.cfg"))
	var boot=load("res://scenes/Boot.tscn").instantiate()
	root.add_child(boot)
	await create_timer(1.2).timeout
	assert(boot.phase=="story" and boot.game==null)
	await create_timer(11.9).timeout
	assert(boot.phase=="title" and boot.story_seen)
	await create_timer(.8).timeout
	assert(boot.phase=="home" and boot.game.state=="home")
	print("FIRST INSTALL CAPTURE PASSED")
	await create_timer(.55).timeout
	boot.queue_free()
	await process_frame
	await process_frame
	var next=load("res://scenes/Boot.tscn").instantiate()
	root.add_child(next)
	assert(next.phase=="studio" and next.story_seen)
	await create_timer(1.1).timeout
	assert(next.phase=="title" and next.game==null)
	await create_timer(.7).timeout
	assert(next.phase=="home" and next.game.state=="home")
	print("RETURNING LAUNCH CAPTURE PASSED")
	next.queue_free()
	await process_frame
	quit()
