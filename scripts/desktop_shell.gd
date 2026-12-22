extends Node2D
## Responsive landscape desktop presentation. A 450x800 world viewport preserves the
## original game's physics and controls. Menus and HUD are drawn separately on PC.
const SIZE := Vector2(1280,720)
const FIELD := Rect2(451,20,378,672)
const GOLD := Color("#f8dda0")
const MUTED := Color("#a6bfc8")
const TEAL := Color("#75e5d3")
const INK := Color("#091824")
const PANEL := Color(0.035,0.095,0.14,0.93)
const TITLE = preload("res://art/title.ttf")
const BODY = preload("res://art/body.ttf")
const TOWER = preload("res://art/tower.jpg")
const LANTERN = preload("res://art/reference/lantern-standing.png")
const BELL = preload("res://art/reference/bell.png")
const GLOW = preload("res://art/glow.svg")
const STONE = preload("res://art/reference/stone.png")
const STAR = preload("res://art/reference/star.png")
const MODE_NAMES := ["EASY","MEDIUM","HARD"]
const MODE_DESC := ["A generous head start","Balanced climbing","Fast-rising water"]
const MODE_COLORS := [Color("#79d5ba"),Color("#e4bf80"),Color("#e28c76")]
var display_root: Node2D
var container: SubViewportContainer
var world: SubViewport
var boot: Node
var game: Node
var controls: Control
var buttons := {}
var shown := ""
var elapsed := 0.0
var layout_origin := Vector2.ZERO
var layout_scale := 1.0
var fullscreen := false

func _ready() -> void:
	display_root = Node2D.new()
	add_child(display_root)
	container = SubViewportContainer.new()
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	container.position = FIELD.position
	container.size = Vector2(450,800)
	container.scale = Vector2.ONE*.84
	display_root.add_child(container)
	world = SubViewport.new()
	world.size = Vector2i(450,800)
	world.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	container.add_child(world)
	boot = preload("res://scenes/Boot.tscn").instantiate()
	boot.desktop_hosted = true
	world.add_child(boot)
	controls = Control.new()
	controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	controls.size = SIZE
	display_root.add_child(controls)
	get_viewport().size_changed.connect(layout)
	layout()

func layout() -> void:
	var dims := get_viewport_rect().size
	layout_scale = minf(dims.x/SIZE.x,dims.y/SIZE.y)
	layout_origin = (dims-SIZE*layout_scale)/2.0
	display_root.position = layout_origin
	display_root.scale = Vector2.ONE*layout_scale

func current() -> String:
	return str(game.state) if is_instance_valid(game) else "intro"

func _process(dt:float) -> void:
	elapsed += dt
	if not is_instance_valid(game) and is_instance_valid(boot.game): game = boot.game
	var state := current()
	container.visible = state in ["intro","play","pause","out"]
	if state!=shown:
		shown=state
		build_controls()
	if state=="settings":
		for key in ["Music","Sound Effects"]:
			if buttons.has(key): buttons[key].text = "ON" if game.opts[key] else "OFF"
		if buttons.has("Window"): buttons.Window.text = "FULLSCREEN" if fullscreen else "WINDOWED"
	queue_redraw()

func box(rect:Rect2,fill:Color=PANEL,border:Color=Color("#aa8554"),radius:int=15,width:int=1) -> void:
	var s := make_style(fill,border,radius,width)
	draw_style_box(s,rect)

func make_style(fill:Color,border:Color,radius:int=13,width:int=1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color=fill
	s.border_color=border
	s.set_border_width_all(width)
	s.set_corner_radius_all(radius)
	s.shadow_color=Color(0,0,0,.45)
	s.shadow_size=5
	s.shadow_offset=Vector2(0,3)
	return s

func write(txt:String,at:Vector2,size:int,color:Color=GOLD,face:Font=TITLE) -> void:
	draw_string(face,at,txt,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func centered(txt:String,at:Vector2,size:int,color:Color=GOLD,face:Font=TITLE) -> void:
	write(txt,at-Vector2(face.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x*.5,0),size,color,face)

func rule(x1:float,x2:float,y:float) -> void:
	draw_line(Vector2(x1,y),Vector2(x2,y),Color("#795e42"),1.0,true)

func eyebrow(txt:String,at:Vector2) -> void:
	write(txt,at,13,Color("#c1a778"),BODY)

func button(id:String,txt:String,rect:Rect2,action:Callable,primary:bool=false) -> void:
	var b:=Button.new()
	b.name=id.replace(" ","_")
	b.text=txt
	b.position=rect.position
	b.size=rect.size
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.focus_mode=Control.FOCUS_NONE
	b.add_theme_font_override("font",TITLE)
	b.add_theme_font_size_override("font_size",22)
	var fill:=Color("#d7a34d") if primary else Color("#173344")
	var ink:=Color("#162622") if primary else GOLD
	for k in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]: b.add_theme_color_override(k,ink)
	b.add_theme_stylebox_override("normal",make_style(fill,Color("#d9b77c"),12,1))
	b.add_theme_stylebox_override("hover",make_style(fill.lightened(.16),Color("#fff0b5"),12,2))
	b.add_theme_stylebox_override("pressed",make_style(fill.darkened(.18),Color("#d9b77c"),12,1))
	b.pressed.connect(func():
		if is_instance_valid(game): game.sound("ui")
		action.call())
	controls.add_child(b)
	buttons[id]=b

func screen(state:String) -> void:
	if is_instance_valid(game): game.set_screen(state)

func toggle_sound(key:String) -> void:
	game.opts[key]=not game.opts[key]
	game.apply_music()
	game.save()

func toggle_window() -> void:
	fullscreen=not fullscreen
	get_window().mode=Window.MODE_FULLSCREEN if fullscreen else Window.MODE_WINDOWED

func build_controls() -> void:
	for child in controls.get_children():
		controls.remove_child(child)
		child.queue_free()
	buttons.clear()
	match shown:
		"home":
			button("Play","CLIMB THE TOWER",Rect2(94,430,404,62),func():screen("modes"),true)
			button("Settings","SETTINGS",Rect2(94,506,194,52),func():screen("settings"))
			button("Quit","EXIT GAME",Rect2(304,506,194,52),func():get_tree().quit())
		"modes":
			for i in 3:
				button("Mode"+str(i),"BEGIN" if not game.saved_runs.has(i) else "SAVED RUN",Rect2(102+i*370,476,336,54),game.enter_mode.bind(i),true)
			button("Back","BACK",Rect2(60,60,144,46),func():screen("home"))
		"continue":
			button("Continue","CONTINUE CLIMB",Rect2(131,450,438,58),game.resume_saved_run,true)
			button("NewGame","NEW GAME",Rect2(131,522,438,58),game.start_run)
			button("Back","BACK",Rect2(60,60,144,46),func():screen("modes"))
		"settings":
			button("Back","BACK",Rect2(60,60,144,46),func():screen("home"))
			button("Music","ON",Rect2(818,274,176,49),toggle_sound.bind("Music"))
			button("Sound Effects","ON",Rect2(818,358,176,49),toggle_sound.bind("Sound Effects"))
			button("Window","WINDOWED",Rect2(818,442,176,49),toggle_window)
			button("Done","DONE",Rect2(478,554,324,58),func():screen("home"),true)
		"play":
			button("Pause","PAUSE  ·  ESC",Rect2(910,566,286,58),func():screen("pause"))
			button("Window","FULLSCREEN  ·  F11",Rect2(910,636,286,48),toggle_window)
		"pause":
			button("Resume","RESUME",Rect2(910,380,286,58),func():screen("play"),true)
			button("Restart","RESTART",Rect2(910,451,286,52),game.start_run)
			button("Home","RETURN HOME",Rect2(910,515,286,52),func():screen("home"))
		"out":
			button("Retry","CLIMB AGAIN",Rect2(910,395,286,60),game.start_run,true)
			button("Home","RETURN HOME",Rect2(910,469,286,53),func():screen("home"))
		"intro":
			button("Window","F11  FULLSCREEN",Rect2(928,630,262,48),toggle_window)

func _input(event:InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_F11:
			toggle_window()
			get_viewport().set_input_as_handled()
			return
		if not is_instance_valid(game):
			if boot.phase=="story" and boot.clock>=1.0 and event.keycode in [KEY_SPACE,KEY_ENTER,KEY_ESCAPE]:
				boot.start_title.call_deferred()
			return
		if event.keycode==KEY_ESCAPE:
			match shown:
				"play": screen("pause")
				"pause": screen("play")
				"modes","settings","out": screen("home")
				"continue": screen("modes")
			get_viewport().set_input_as_handled()
			return
		if shown=="play" and event.keycode in [KEY_A,KEY_D,KEY_W,KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_SPACE]:
			if game.ground!=null and game.spring<=0.0 and not game.spring_flight:
				var direction:= -1.0 if event.keycode in [KEY_A,KEY_LEFT] else (1.0 if event.keycode in [KEY_D,KEY_RIGHT] else 0.0)
				game.jump(Vector2(direction*225.0,-805.0))
			elif event.keycode==KEY_SPACE: game.use_boost()
			get_viewport().set_input_as_handled()
			return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		var local:Vector2=(event.position-layout_origin)/layout_scale
		if not is_instance_valid(game):
			if not event.pressed and FIELD.has_point(local) and boot.phase=="story" and boot.clock>=1.0: boot.start_title.call_deferred()
			return
		if shown=="play" and ((event.pressed and FIELD.has_point(local)) or (not event.pressed and game.pointer==-1)):
			var at:Vector2=(local-FIELD.position)/.84
			if event.pressed: game.start_pointer(-1,at)
			else: game.end_pointer(-1,at)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and is_instance_valid(game) and shown=="play" and game.pointer==-1:
		game.cursor_point=((event.position-layout_origin)/layout_scale-FIELD.position)/.84

func _notification(what:int) -> void:
	if is_instance_valid(game):
		if what==NOTIFICATION_WM_CLOSE_REQUEST and game.state in ["play","pause"]:
			game.persist_run()
			game.finish_record()
		if what==NOTIFICATION_APPLICATION_FOCUS_OUT and game.state=="play": game.set_screen("pause")

func bg() -> void:
	var dims:=get_viewport_rect().size
	var fit:=maxf(dims.x/TOWER.get_width(),dims.y/TOWER.get_height())
	var crop:=dims/fit
	draw_texture_rect_region(TOWER,Rect2(Vector2.ZERO,dims),Rect2((Vector2(TOWER.get_size())-crop)*.5,crop),Color(.50,.64,.72))
	draw_rect(Rect2(Vector2.ZERO,dims),Color(.011,.035,.06,.67))
	for n in 50:
		var t:=fposmod(elapsed*(.023+float(n%5)*.006)+float(n)*.103,1.0)
		var x:=fposmod(float(n)*161.52+sin(t*5+float(n))*37,dims.x)
		draw_circle(Vector2(x,dims.y*(1.0-t)),1.0+float(n%3)*.65,Color(1,.70,.31,.58*sin(t*PI)))

func header(title:String,caption:String) -> void:
	centered(title,Vector2(640,107),38)
	centered(caption,Vector2(640,140),16,MUTED,BODY)

func stat(rect:Rect2,label:String,value:String,color:Color=GOLD) -> void:
	box(rect,Color("#112c3b"),Color("#6e674d"),12)
	eyebrow(label,rect.position+Vector2(18,25))
	write(value,rect.position+Vector2(18,63),32,color)

func hero(x:float,y:float,zoom:float) -> void:
	var wobble:=sin(elapsed*2.2)*5
	draw_texture_rect(GLOW,Rect2(x-170*zoom,y-190*zoom,340*zoom,340*zoom),false,Color(1,.65,.27,.80))
	draw_texture_rect(STONE,Rect2(x-170*zoom,y+56*zoom,340*zoom,177*zoom),false)
	draw_texture_rect(LANTERN,Rect2(x-85*zoom,y-133*zoom+wobble,170*zoom,190*zoom),false)

func home() -> void:
	box(Rect2(52,55,512,566),Color(.029,.070,.11,.91),Color("#826d50"),22)
	eyebrow("A K   G A M E S   /   P R E S E N T S",Vector2(94,108))
	write("BELL TOWER",Vector2(90,191),49)
	write("BOUNCE",Vector2(89,260),68)
	rule(94,498,292)
	write("THE LAST LIGHT",Vector2(94,330),21,TEAL,BODY)
	write("Climb above the flood. Keep the lantern",Vector2(94,365),15,MUTED,BODY)
	write("burning and reach a new height.",Vector2(94,388),15,MUTED,BODY)
	draw_texture_rect_region(TOWER,Rect2(605,56,617,566),Rect2(0,0,TOWER.get_width(),TOWER.get_height()*.65),Color(.75,.86,.93))
	draw_rect(Rect2(605,56,617,566),Color(.01,.03,.04,.31))
	box(Rect2(605,56,617,566),Color(0,0,0,0),Color("#af8b55"),14,2)
	draw_texture_rect(BELL,Rect2(1045,100,105,174),false)
	hero(910,365,1.20)
	stat(Rect2(650,503,218,96),"PERSONAL BEST","%d m" % game.best)
	box(Rect2(884,503,294,96),Color("#102937"),Color("#806749"),13)
	eyebrow("DESKTOP EDITION",Vector2(904,533))
	write("Mouse + keyboard",Vector2(904,568),22)
	centered("DRAG TO AIM  ·  A / D TO JUMP  ·  F11 FULLSCREEN",Vector2(640,674),13,MUTED,BODY)

func modes() -> void:
	header("CHOOSE YOUR CHALLENGE","Each difficulty has its own saved run.")
	for i in 3:
		var x:=80.0+i*370.0
		var tint:Color=MODE_COLORS[i]
		box(Rect2(x,181,380,376),PANEL,tint.darkened(.38),18)
		eyebrow("DIFFICULTY  0"+str(i+1),Vector2(x+24,223))
		write(MODE_NAMES[i],Vector2(x+24,280),39,tint)
		write(MODE_DESC[i],Vector2(x+24,317),17,MUTED,BODY)
		rule(x+24,x+350,342)
		var info:String="%d m saved height" % int(game.saved_runs[i].peak) if game.saved_runs.has(i) else "No saved run"
		write(info,Vector2(x+24,383),20,GOLD)
		write("Water speed",Vector2(x+24,423),14,MUTED,BODY)
		for j in 3:
			box(Rect2(x+160+j*54,410,43,13),tint if j<=i else Color("#213946"),Color("#385560"),4,0)

func resume_menu() -> void:
	header("RESUME YOUR CLIMB","Your progress is saved separately for every difficulty.")
	var data:Dictionary=game.saved_runs.get(game.difficulty,{})
	box(Rect2(90,166,520,443),PANEL,Color("#a88a57"),20)
	eyebrow(MODE_NAMES[game.difficulty]+" MODE",Vector2(131,222))
	write("RETURN TO THE TOWER",Vector2(131,271),30)
	write("Continue from your last saved position.",Vector2(131,322),17,MUTED,BODY)
	write("New Game resets this difficulty only.",Vector2(131,358),15,MUTED,BODY)
	stat(Rect2(680,190,240,100),"HEIGHT","%d m"%int(data.get("peak",0)))
	stat(Rect2(940,190,240,100),"STARS",str(data.get("stars",0)),TEAL)
	hero(924,430,1.08)

func settings() -> void:
	header("SETTINGS","Customize your desktop experience.")
	box(Rect2(246,190,788,446),PANEL,Color("#a1885e"),20)
	eyebrow("AUDIO AND DISPLAY",Vector2(286,238))
	for i in 3:
		var y:=274+i*84
		rule(286,994,y-9)
		write(["Music","Sound effects","Display mode"][i],Vector2(286,y+22),25)
		write(["Background soundtrack","Bell, jump and water effects","Switch between windowed and fullscreen"][i],Vector2(286,y+48),14,MUTED,BODY)

func intro_sides() -> void:
	box(Rect2(54,60,345,600),Color(.025,.072,.112,.83),Color("#796a50"),19)
	eyebrow("A K   G A M E S",Vector2(90,121))
	write("THE",Vector2(90,235),60)
	write("LAST",Vector2(90,318),68)
	write("LIGHT",Vector2(90,402),73)
	rule(90,361,443)
	write("The story of a small lantern",Vector2(90,486),16,MUTED,BODY)
	write("in a tower swallowed by water.",Vector2(90,512),16,MUTED,BODY)
	box(Rect2(876,60,346,600),Color(.025,.072,.112,.80),Color("#796a50"),19)
	hero(1048,332,.91)
	centered("THE TOWER AWAITS",Vector2(1048,518),24)
	centered("Live cinematic",Vector2(1048,551),15,MUTED,BODY)

func running(state:String) -> void:
	box(Rect2(54,20,358,672),Color(.025,.072,.112,.94),Color("#9b7a4d"),18)
	eyebrow("BELL TOWER BOUNCE",Vector2(83,65))
	write(MODE_NAMES[game.difficulty]+" MODE",Vector2(83,103),28,MODE_COLORS[game.difficulty])
	stat(Rect2(82,126,302,91),"CURRENT HEIGHT","%d m"%roundi(game.score_visual))
	stat(Rect2(82,229,146,91),"STARS",str(game.stars),TEAL)
	stat(Rect2(238,229,146,91),"BEST",str(maxi(game.best,game.peak))+" m")
	eyebrow("LANTERN STATUS",Vector2(82,367))
	rule(82,384,380)
	write("BOOST READY" if game.boost else "BOOST USED",Vector2(82,417),23,TEAL if game.boost else MUTED)
	var remaining:float=maxf(0.0,float(game.WATER_MODES[game.difficulty].x)-game.run_time)
	write("Water rises in %.1fs"%remaining if remaining>0 else "Water rising",Vector2(82,449),15,MUTED,BODY)
	draw_texture_rect(GLOW,Rect2(126,455,210,210),false,Color(1,.65,.23,.55))
	draw_texture_rect(LANTERN,Rect2(181,493+sin(elapsed*2.8)*4,104,118),false)
	box(Rect2(868,20,358,672),Color(.025,.072,.112,.94),Color("#9b7a4d"),18)
	eyebrow("CLIMBER'S GUIDE",Vector2(900,65))
	if state=="play":
		write("CONTROLS",Vector2(900,112),34)
		rule(900,1193,132)
		var actions:= [["MOUSE","Drag opposite the jump direction."],["A / D","Leap left or right."],["W / UP","Leap vertically."],["SPACE","Jump or boost in midair."],["ESC","Pause / resume."]]
		for i in actions.size():
			var y:=174.0+i*74
			write(actions[i][0],Vector2(900,y),21,GOLD)
			write(actions[i][1],Vector2(900,y+29),14,MUTED,BODY)
	elif state=="pause":
		write("PAUSED",Vector2(900,130),39)
		write("Your climb is saved.",Vector2(900,176),18,MUTED,BODY)
		write("Resume whenever you're ready.",Vector2(900,206),15,MUTED,BODY)
		draw_texture_rect(BELL,Rect2(1010,231,80,134),false)
	else:
		write("LANTERN OUT",Vector2(900,130),34)
		write("The water caught up.",Vector2(900,176),16,MUTED,BODY)
		write("Highest point  %d m"%game.peak,Vector2(900,223),25)
		write("Stars collected  %d"%game.stars,Vector2(900,259),19)
		eyebrow("TRY ANOTHER CLIMB",Vector2(900,345))

func _draw() -> void:
	bg()
	draw_set_transform(layout_origin,0,Vector2.ONE*layout_scale)
	match current():
		"intro": intro_sides()
		"home": home()
		"modes": modes()
		"continue": resume_menu()
		"settings": settings()
		"play","pause","out": running(current())
	if current() in ["intro","play","pause","out"]:
		box(FIELD.grow(5),Color(0,0,0,0),Color("#e5bb72"),7,2)
	draw_set_transform(Vector2.ZERO)
