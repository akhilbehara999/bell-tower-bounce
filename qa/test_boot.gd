extends SceneTree
const Intro=preload("res://scripts/intro_art.gd")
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
func hit_skip(boot) -> void:
	assert(is_instance_valid(boot.skip_button) and boot.skip_button.visible and boot.skip_button.size.y>=48.0)
	var tap:=InputEventMouseButton.new()
	tap.button_index=MOUSE_BUTTON_LEFT
	tap.position=boot.skip_button.get_global_rect().get_center()
	tap.pressed=false
	boot._input(tap)
	await process_frame
func run() -> void:
	var intro_path:="user://bell_tower_intro.cfg"
	if FileAccess.file_exists(intro_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(intro_path))
	var boot=new_boot()
	assert(boot.STUDIO_TIME==1.0 and boot.TITLE_TIME==0.5 and boot.STORY_TIME<=12.0)
	assert(Intro.CAPTIONS.size()==4 and Intro.SHOT_LENGTH*4==boot.STORY_TIME)
	for lines in Intro.CAPTIONS:
		assert(" ".join(lines).split(" ",false).size()<=8)
	assert(boot.phase=="studio" and boot.game==null and not boot.story_seen and not boot.skip_button.visible)
	var opening_picture:Node2D=boot.studio
	boot.request_skip()
	assert(not boot.skip_pending and not boot.pointer_skips(boot.skip_button.position))
	boot._process(.99)
	assert(boot.phase=="studio")
	boot._process(.02)
	assert(boot.phase=="story" and not boot.completed and boot.game==null and boot.picture!=opening_picture and boot.skip_button.visible)
	boot._process(11.99)
	assert(boot.phase=="story" and not FileAccess.file_exists(intro_path))
	boot._process(.02)
	assert(boot.phase=="title" and boot.story_seen and FileAccess.file_exists(intro_path) and not boot.skip_button.visible)
	boot._process(.49)
	assert(boot.phase=="title" and boot.game==null)
	boot._process(.02)
	assert(boot.phase=="home" and boot.completed and boot.game.state=="home")
	var home=boot.game
	home.start_run()
	home.set_screen("home")
	assert(boot.game==home and boot.phase=="home" and not home.buttons.has("ReplayStory"))
	home.set_screen("settings")
	assert(home.buttons.has("ReplayStory"))
	var before:Dictionary=home.saved_runs.duplicate(true)
	var wallet_balance:int=home.star_wallet
	var intro_bytes:=FileAccess.get_file_as_bytes(intro_path)
	home.opts.Music=false
	home.opts["Sound Effects"]=false
	home.apply_music()
	home.buttons.ReplayStory.pressed.emit()
	boot.set_process(false)
	assert(boot.phase=="story" and boot.replaying and not boot.completed)
	assert(boot.game==home and home.state=="settings" and not home.visible)
	boot._process(6.9)
	assert(boot.story_music==null and boot.cues.is_empty() and boot.last_cue>=3)
	boot._process(5.2)
	assert(boot.phase=="title" and boot.cues.is_empty())
	boot._process(.51)
	assert(boot.phase=="home" and home.state=="home" and home.visible and not home.music.playing)
	assert(home.saved_runs==before and home.star_wallet==wallet_balance)
	assert(FileAccess.get_file_as_bytes(intro_path)==intro_bytes)
	# Replay can be skipped immediately and independently honors each audio setting.
	home.set_screen("settings")
	home.opts.Music=true
	home.opts["Sound Effects"]=false
	home.apply_music()
	home.buttons.ReplayStory.pressed.emit()
	boot.set_process(false)
	assert(is_instance_valid(boot.story_music) and boot.story_music.playing and not home.music.playing)
	await hit_skip(boot)
	assert(boot.phase=="title" and boot.story_music==null and boot.cues.is_empty())
	boot.request_skip()
	assert(not boot.skip_pending and not boot.skip_button.visible)
	boot._process(.51)
	assert(boot.completed and home.state=="home" and home.music.playing)
	boot.finish()
	assert(boot.game==home)
	await free_boot(boot)
	var normal=new_boot()
	assert(normal.story_seen and normal.phase=="studio")
	normal._process(1.01)
	assert(normal.phase=="title" and normal.game==null)
	normal._process(.51)
	assert(normal.completed and normal.game.state=="home")
	await free_boot(normal)
	# Skip is inactive during the studio/title; story skip remembers completion.
	DirAccess.remove_absolute(ProjectSettings.globalize_path(intro_path))
	var skipped=new_boot()
	skipped.request_skip()
	assert(not skipped.skip_pending and skipped.phase=="studio")
	skipped._process(1.01)
	await hit_skip(skipped)
	assert(skipped.phase=="title" and skipped.story_seen and not skipped.completed and not skipped.skip_button.visible)
	skipped._process(.51)
	assert(skipped.game.state=="home")
	await free_boot(skipped)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(intro_path))
	var story_skip=new_boot()
	story_skip._process(1.01)
	assert(story_skip.phase=="story" and story_skip.clock<.01)
	await hit_skip(story_skip)
	assert(story_skip.phase=="title" and story_skip.story_seen)
	await free_boot(story_skip)
	var after_skip=new_boot()
	after_skip._process(1.01)
	assert(after_skip.phase=="title" and after_skip.story_seen)
	await free_boot(after_skip)
	# Desktop retains the same Boot instance and routes the Replay and Skip controls.
	var shell=load("res://scripts/desktop_shell.gd").new()
	root.add_child(shell)
	shell.set_process(false)
	shell.boot.finish()
	shell._process(0.0)
	var desktop_game=shell.game
	shell.buttons.Settings.pressed.emit()
	shell._process(0.0)
	assert(shell.shown=="settings" and shell.buttons.has("ReplayStory"))
	shell.buttons.ReplayStory.pressed.emit()
	shell.boot.set_process(false)
	shell._process(0.0)
	assert(shell.shown=="intro" and shell.boot.replaying and shell.container.visible and shell.world.size==Vector2i(shell.SIZE))
	var click:=InputEventMouseButton.new()
	click.button_index=MOUSE_BUTTON_LEFT
	click.pressed=false
	var at:Vector2=shell.boot.skip_button.get_global_rect().get_center()
	click.position=shell.layout_origin+(shell.container.position+at*shell.container.scale)*shell.layout_scale
	shell._input(click)
	await process_frame
	assert(shell.boot.phase=="title")
	shell.boot._process(.51)
	shell._process(0.0)
	assert(shell.shown=="home" and shell.game==desktop_game and not shell.container.visible and shell.world.size==Vector2i(450,800))
	shell.queue_free()
	await process_frame
	await process_frame
	print("BOOT PASS: 1s studio / 12s 4-scene story / .5s title; first-launch once, story-only visible Skip, settings replay on mobile & desktop, audio toggles and saved runs preserved")
	quit()
