extends Node
## Studio -> once-per-installation story -> recurring game title -> Home.
const StudioArt = preload("res://scripts/studio_art.gd")
const IntroArt = preload("res://scripts/intro_art.gd")
const STUDIO_TIME:=3.0
const STORY_TIME:=25.0
const TITLE_TIME:=1.90
const INTRO_SAVE:="user://bell_tower_intro.cfg"
var clock:=0.0
var phase:="studio"
var layer:CanvasLayer
var studio:Node2D
var picture:Node2D
var game:Node
var desktop_hosted := false
var completed:=false
var story_seen:=false
var sounds_enabled:=true
var music_enabled:=true
var story_music:AudioStreamPlayer
var cues:Array[AudioStreamPlayer]=[]
var last_cue:=-1
const STORY_CUES:=[
	[0.0,"bell",-16.0],[5.0,"storm",-11.0],[10.0,"splash",-15.0],
	[16.25,"star",-13.0],[20.52,"jump",-10.0],[21.41,"land",-13.0],
	[21.69,"jump",-10.0],[22.58,"land",-13.0],[22.86,"jump",-10.0],[23.75,"land",-13.0]
]

func _ready() -> void:
	if OS.has_feature("android"): DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	var config:=ConfigFile.new()
	config.load("user://bell_tower.cfg")
	sounds_enabled=bool(config.get_value("settings","Sound Effects",true))
	music_enabled=bool(config.get_value("settings","Music",true))
	var seen:=ConfigFile.new()
	if seen.load(INTRO_SAVE)==OK: story_seen=bool(seen.get_value("intro","seen",false))
	layer=CanvasLayer.new()
	layer.layer=15
	add_child(layer)
	studio=StudioArt.new()
	layer.add_child(studio)
	play_cue("bell",-12)

func play_cue(id:String,gain:float) -> void:
	if not sounds_enabled: return
	var chime:=AudioStreamPlayer.new()
	chime.stream=load("res://audio/%s.wav"%id)
	chime.volume_db=gain
	layer.add_child(chime)
	cues.append(chime)
	chime.finished.connect(func(): cues.erase(chime); chime.queue_free())
	chime.play()

func clear_audio() -> void:
	for cue in cues:
		if is_instance_valid(cue):
			cue.stop()
			cue.queue_free()
	cues.clear()
	if is_instance_valid(story_music):
		story_music.stop()
		story_music.queue_free()
		story_music=null

func start_story() -> void:
	clear_audio()
	studio.queue_free()
	studio=null
	phase="story"
	clock=0.0
	picture=IntroArt.new()
	picture.mode="story"
	layer.add_child(picture)
	last_cue=-1
	if music_enabled:
		story_music=AudioStreamPlayer.new()
		story_music.stream=load("res://audio/music.ogg")
		story_music.volume_db=-15
		layer.add_child(story_music)
		story_music.play()

func remember_story() -> void:
	var cfg:=ConfigFile.new()
	cfg.set_value("intro","seen",true)
	var tmp:=INTRO_SAVE+".tmp"
	if cfg.save(tmp)==OK:
		if DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp),ProjectSettings.globalize_path(INTRO_SAVE))==OK:
			story_seen=true
	else: push_warning("Unable to store first-launch completion")

func start_title() -> void:
	if phase not in ["story","studio"]: return
	if phase=="story": remember_story()
	clear_audio()
	if is_instance_valid(studio): studio.queue_free(); studio=null
	if is_instance_valid(picture): picture.queue_free()
	phase="title"
	clock=0.0
	picture=IntroArt.new()
	picture.mode="title"
	layer.add_child(picture)
	play_cue("bell",-16)

func mount_home() -> void:
	if is_instance_valid(game): return
	game=preload("res://scenes/Main.tscn").instantiate()
	game.desktop_hosted=desktop_hosted
	add_child(game)

func _process(delta:float) -> void:
	clock+=delta
	match phase:
		"studio":
			studio.age=clock
			studio.modulate.a=1.0-smoothstep(2.7,STUDIO_TIME,clock)
			if clock>=STUDIO_TIME:
				if story_seen: start_title()
				else: start_story()
		"story":
			picture.age=clock
			while last_cue+1 < STORY_CUES.size() and clock >= STORY_CUES[last_cue+1][0]:
				last_cue += 1
				var cue:Array=STORY_CUES[last_cue]
				play_cue(str(cue[1]),float(cue[2]))
			if is_instance_valid(story_music):
				story_music.volume_db=lerpf(-28.0,-7.0,smoothstep(0.0,0.7,clock))-24.0*smoothstep(24.0,STORY_TIME,clock)
			if clock>=STORY_TIME: start_title()
		"title":
			picture.age=clock
			if clock>=TITLE_TIME: finish()

func _input(event:InputEvent) -> void:
	if completed: return
	var tapped:bool=(event is InputEventScreenTouch and not event.pressed) or (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed) or (event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_SPACE,KEY_ENTER,KEY_ESCAPE])
	# Consume intro input, never allow the same tap to trigger Home/Play.
	get_viewport().set_input_as_handled()
	if tapped and phase=="story" and clock>=1.0: start_title.call_deferred()

func finish() -> void:
	if completed: return
	completed=true
	phase="home"
	clear_audio()
	mount_home()
	layer.visible=false
	layer.queue_free()
	set_process(false)
	set_process_input(false)
