extends Node
## Studio -> first-launch story -> game title -> Home; replay keeps the same game.
const StudioArt = preload("res://scripts/studio_art.gd")
const IntroArt = preload("res://scripts/intro_art.gd")
const TitleArt = preload("res://scripts/title_splash_art.gd")
const STUDIO_TIME:=1.0
const STORY_TIME:=12.0
const TITLE_TIME:=0.5
const INTRO_SAVE:="user://bell_tower_intro.cfg"
var clock:=0.0
var phase:="studio"
var layer:CanvasLayer
var studio:Node2D
var picture:Node2D
var game:Node
var skip_button:Button
var desktop_hosted := false
var completed:=false
var story_seen:=false
var replaying:=false
var skip_pending:=false
var sounds_enabled:=true
var music_enabled:=true
var story_music:AudioStreamPlayer
var cues:Array[AudioStreamPlayer]=[]
var last_cue:=-1
# Bell, flood, waking glow, jump/landing. Trigger against the story clock,
# not wall-clock timers, so the sound cues stay aligned with the pictures.
const STORY_CUES:=[
	[0.15,"bell",-16.0],[3.05,"storm",-12.0],[4.15,"splash",-14.0],
	[6.65,"star",-13.0],[9.8,"jump",-10.0],[11.25,"land",-13.0]
]

func _ready() -> void:
	if OS.has_feature("android"): DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	var config:=ConfigFile.new()
	config.load("user://bell_tower.cfg")
	sounds_enabled=bool(config.get_value("settings","Sound Effects",true))
	music_enabled=bool(config.get_value("settings","Music",true))
	var seen:=ConfigFile.new()
	if seen.load(INTRO_SAVE)==OK: story_seen=bool(seen.get_value("intro","seen",false))
	create_layer()
	studio=StudioArt.new()
	layer.add_child(studio)
	create_skip_button()
	skip_button.hide()
	get_viewport().size_changed.connect(layout_skip_button)
	play_cue("bell",-12)
	if not story_seen: prepare_story.call_deferred()

func create_layer() -> void:
	layer=CanvasLayer.new()
	layer.layer=15
	add_child(layer)

func create_skip_button() -> void:
	skip_button=Button.new()
	skip_button.name="SkipStory"
	skip_button.text="SKIP  ›"
	skip_button.mouse_filter=Control.MOUSE_FILTER_IGNORE
	skip_button.focus_mode=Control.FOCUS_NONE
	skip_button.z_index=20
	skip_button.add_theme_font_override("font",preload("res://art/body.ttf"))
	skip_button.add_theme_font_size_override("font_size",16)
	skip_button.add_theme_color_override("font_color",Color("#ffe4a7"))
	var panel:=StyleBoxFlat.new()
	panel.bg_color=Color(0.035,0.09,0.14,0.93)
	panel.border_color=Color("#c99b59")
	panel.set_border_width_all(1)
	panel.set_corner_radius_all(13)
	skip_button.add_theme_stylebox_override("normal",panel)
	skip_button.pressed.connect(request_skip)
	layer.add_child(skip_button)
	layout_skip_button()

func layout_skip_button() -> void:
	if not is_instance_valid(skip_button): return
	var dims:=get_viewport().get_visible_rect().size
	var inset:=Vector2.ZERO
	if OS.has_feature("mobile"):
		var safe:=DisplayServer.get_display_safe_area()
		var display:=DisplayServer.screen_get_size()
		if display.x>0 and display.y>0 and safe.size.x>0 and safe.size.y>0:
			inset=Vector2(float(display.x-safe.end.x)*dims.x/display.x,float(safe.position.y)*dims.y/display.y)
	skip_button.size=Vector2(112,50)
	skip_button.position=Vector2(maxf(8,dims.x-128-inset.x),16+inset.y)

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

# Build and prewarm the live story during the studio ident on first launch.
# A hidden SubViewport still renders once its update mode is ALWAYS.
func prepare_story() -> void:
	if is_instance_valid(picture) or phase!="studio": return
	picture=IntroArt.new()
	picture.age=7.4 # Warm lantern materials and lighting before the first shot.
	picture.hide()
	layer.add_child(picture)
	layer.move_child(picture,0)
	# Render one warm-up frame, not every frame of the studio ident.
	if is_instance_valid(picture.viewport): picture.viewport.render_target_update_mode=SubViewport.UPDATE_ONCE

func show_cinematic(next_mode:String) -> void:
	if is_instance_valid(studio):
		studio.queue_free()
		studio=null
	if next_mode=="story":
		if not is_instance_valid(picture):
			picture=IntroArt.new()
			layer.add_child(picture)
		picture.show()
		if is_instance_valid(picture.viewport): picture.viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		picture.age=0.0
		picture.queue_redraw()
		skip_button.show()
	else:
		if is_instance_valid(picture):
			picture.hide()
			picture.queue_free()
		picture=TitleArt.new()
		layer.add_child(picture)
		skip_button.hide()

func start_story() -> void:
	clear_audio()
	phase="story"
	clock=0.0
	show_cinematic("story")
	last_cue=-1
	if music_enabled:
		story_music=AudioStreamPlayer.new()
		story_music.stream=load("res://audio/music.ogg")
		story_music.volume_db=-26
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
	if phase=="story" and not replaying and not story_seen: remember_story()
	clear_audio()
	phase="title"
	clock=0.0
	show_cinematic("title")
	play_cue("bell",-16)

func mount_home() -> void:
	if is_instance_valid(game): return
	game=preload("res://scenes/Main.tscn").instantiate()
	game.desktop_hosted=desktop_hosted
	add_child(game)
	game.story_replay_requested.connect(replay_story)

func replay_story() -> void:
	if not completed or not is_instance_valid(game) or game.state!="settings": return
	# Replay belongs to the existing game instance. No fresh game, slot writes,
	# progression reset or change to the first-launch flag is needed.
	replaying=true
	completed=false
	skip_pending=false
	sounds_enabled=bool(game.opts["Sound Effects"])
	music_enabled=bool(game.opts.Music)
	game.music.stop()
	game.hide()
	game.set_process_input(false)
	game.set_process_unhandled_input(false)
	create_layer()
	create_skip_button()
	start_story()
	set_process(true)
	set_process_input(true)

func _process(delta:float) -> void:
	clock+=delta
	match phase:
		"studio":
			studio.age=clock*3.0/STUDIO_TIME
			studio.modulate.a=1.0-smoothstep(.90,STUDIO_TIME,clock)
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
				story_music.volume_db=lerpf(-26.0,-13.0,smoothstep(0.0,0.65,clock))-20.0*smoothstep(11.2,STORY_TIME,clock)
			if clock>=STORY_TIME: start_title()
		"title":
			picture.age=clock*1.90/TITLE_TIME
			if clock>=TITLE_TIME: finish()

func request_skip() -> void:
	if completed or phase!="story" or skip_pending: return
	skip_pending=true
	skip_intro.call_deferred()

func skip_intro() -> void:
	skip_pending=false
	if completed or phase!="story": return
	start_title()

func pointer_skips(at:Vector2) -> bool:
	return phase=="story" and is_instance_valid(skip_button) and skip_button.visible and skip_button.get_global_rect().has_point(at)

func _input(event:InputEvent) -> void:
	if completed: return
	# Consume intro input so the same release cannot click the newly shown Home.
	var key:bool=event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_SPACE,KEY_ENTER,KEY_ESCAPE]
	var tap:bool=(event is InputEventScreenTouch and not event.pressed) or (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed)
	if key or (tap and pointer_skips(event.position)): request_skip()
	get_viewport().set_input_as_handled()

func finish() -> void:
	if completed: return
	completed=true
	phase="home"
	clear_audio()
	mount_home()
	game.show()
	game.set_process_input(true)
	game.set_process_unhandled_input(true)
	game.set_screen("home")
	game.screen_age=0.0 # Existing home fade-in continues the title's fade-out.
	game.apply_music()
	replaying=false
	layer.visible=false
	layer.queue_free()
	studio=null
	picture=null
	skip_button=null
	set_process(false)
	set_process_input(false)
