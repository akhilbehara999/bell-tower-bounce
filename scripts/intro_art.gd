extends Node2D
## A code-built cinematic: real 3D geometry is rendered live into this UI layer.
const World=preload("res://scripts/cinematic_world.gd")
const TITLE=preload("res://art/title.ttf")
const BODY=preload("res://art/body.ttf")
const GOLD:=Color("#ffe3a7")
const STORY_LENGTH:=12.0
const SHOT_LENGTH:=3.0
const CAPTIONS:=[
	["The tower glowed","in the quiet night."],
	["The bell fell silent.","Water surged upward."],
	["A tiny lantern awoke."],
	["One light. One leap.","The bell awaits."]
]
var mode:="story"
var age:=0.0
var viewport:SubViewport
var world:Node3D
var shade:GradientTexture2D
var top_shade:GradientTexture2D
var hero_glow:GradientTexture2D
var last_dims:=Vector2.ZERO

func veil(a:Color,b:Color,radial:=false)->GradientTexture2D:
	var gradient:=Gradient.new()
	gradient.colors=PackedColorArray([a,b])
	gradient.offsets=PackedFloat32Array([0.0,1.0])
	var t:=GradientTexture2D.new()
	t.gradient=gradient
	t.width=128 if radial else 4
	t.height=128 if radial else 256
	t.fill=GradientTexture2D.FILL_RADIAL if radial else GradientTexture2D.FILL_LINEAR
	t.fill_from=Vector2(.5,.5) if radial else Vector2(.5,0)
	t.fill_to=Vector2(1,.5) if radial else Vector2(.5,1)
	return t

func _ready()->void:
	# The headless test suite checks actual Boot transitions without allocating
	# a drawing surface. Graphical previews exercise the very same scene.
	if DisplayServer.get_name()=="headless": return
	shade=veil(Color(0.015,.03,.053,0),Color(.008,.019,.035,.96))
	top_shade=veil(Color(.009,.02,.037,.42),Color(.009,.02,.037,0))
	hero_glow=veil(Color(1,.55,.15,.44),Color(1,.55,.15,0),true)
	viewport=SubViewport.new()
	viewport.own_world_3d=true
	viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	viewport.transparent_bg=false
	add_child(viewport)
	world=World.new()
	viewport.add_child(world)
	resize_view()
	world.pose(age,mode,last_dims.x/maxf(1,last_dims.y))

func resize_view()->void:
	if not is_instance_valid(viewport): return
	var dims:=get_viewport_rect().size
	if dims==last_dims: return
	last_dims=dims
	var scale_factor:=minf(1.0,minf(1000.0/maxf(dims.x,1),1100.0/maxf(dims.y,1)))
	viewport.size=Vector2i(maxi(1,roundi(dims.x*scale_factor)),maxi(1,roundi(dims.y*scale_factor)))

func _process(_delta:float)->void:
	if is_instance_valid(world):
		resize_view()
		world.pose(age,mode,last_dims.x/maxf(1,last_dims.y))
	queue_redraw()

func centered(face:Font,text:String,at:Vector2,sz:int,target:Color=GOLD)->void:
	var wide:=face.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
	draw_string(face,at-Vector2(wide*.5,0)+Vector2(0,2),text,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,Color(.003,.01,.025,target.a*.95))
	draw_string(face,at-Vector2(wide*.5,0),text,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,target)

func gold_title(text:String,at:Vector2,sz:int,alpha:float)->void:
	var width:=TITLE.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
	var p:=at-Vector2(width*.5,0)
	for i in range(5,0,-1):
		draw_string(TITLE,p+Vector2(0,i),text,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,Color(.20,.09,.022,alpha))
	draw_string_outline(TITLE,p,text,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,3,Color(.032,.050,.065,alpha))
	draw_string(TITLE,p,text,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,Color(1.0,.84,.53,alpha))

func rule(at:Vector2,w:float,alpha:float)->void:
	draw_line(at-Vector2(w*.5,0),at-Vector2(9,0),Color(.81,.61,.31,alpha),1.1,true)
	draw_line(at+Vector2(9,0),at+Vector2(w*.5,0),Color(.81,.61,.31,alpha),1.1,true)
	draw_colored_polygon(PackedVector2Array([at-Vector2(0,4),at+Vector2(4,0),at+Vector2(0,4),at-Vector2(4,0)]),Color(1,.83,.48,alpha))

func draw_story_caption(dims:Vector2)->void:
	var stage:=mini(3,floori(age/SHOT_LENGTH))
	var t:=clampf(age-stage*SHOT_LENGTH,0,SHOT_LENGTH)
	var fit:=minf(dims.x/450,dims.y/800)
	var caption_size:=roundi(24*fit) if dims.x<dims.y else roundi(29*minf(1.1,dims.y/720))
	var alpha:=smoothstep(.12,.50,t)*(1.0-smoothstep(2.66,2.98,t))
	var lines:Array=CAPTIONS[stage]
	var y:=dims.y*.825
	rule(Vector2(dims.x*.5,y-38*fit),182*fit,alpha*.86)
	for i in lines.size():
		centered(TITLE,lines[i],Vector2(dims.x*.5,y+i*caption_size*1.26),caption_size,Color(GOLD,alpha))
	for i in 4:
		var r:=3.0 if i==stage else 1.8
		draw_circle(Vector2(dims.x*.5+float(i-1.5)*13*fit,dims.y*.953),r*fit,Color(GOLD,.95 if i==stage else .38))

func _draw()->void:
	var dims:=get_viewport_rect().size
	if not is_instance_valid(viewport):
		draw_rect(Rect2(Vector2.ZERO,dims),Color("#071625"))
		return
	draw_texture_rect(viewport.get_texture(),Rect2(Vector2.ZERO,dims),false)
	# Smooth, code-generated grading layers and restrained lens bloom.
	draw_texture_rect(top_shade,Rect2(0,0,dims.x,dims.y*.23),false)
	if mode=="story":
		var stage:=mini(3,floori(age/SHOT_LENGTH))
		if stage>=2 and is_instance_valid(world.camera) and world.lantern.visible:
			var pos:Vector3=world.lantern.position+Vector3(0,.66,.1)
			if not world.camera.is_position_behind(pos):
				var screen:Vector2=world.camera.unproject_position(pos)*dims/Vector2(viewport.size)
				var r:=dims.y*.115
				draw_texture_rect(hero_glow,Rect2(screen-Vector2.ONE*r,Vector2.ONE*r*2.0),false,Color(1,1,1,.38*world.hero_glow))
		draw_texture_rect(shade,Rect2(0,dims.y*.68,dims.x,dims.y*.32),false)
		draw_story_caption(dims)
		# Short cinematic dissolves separated by true camera moves.
		var t:=clampf(age-stage*SHOT_LENGTH,0,SHOT_LENGTH)
		var fade:=1.0-smoothstep(0,.16,t)*(1.0-smoothstep(2.84,3.0,t))
		draw_rect(Rect2(Vector2.ZERO,dims),Color(.006,.016,.029,fade))
	else:
		draw_texture_rect(shade,Rect2(0,dims.y*.42,dims.x,dims.y*.58),false)
		var reveal:=smoothstep(.08,.48,age)
		var f:=minf(dims.x/450,dims.y/800)
		var y:=dims.y*.69
		if mode=="studio":
			gold_title("AK GAMES",Vector2(dims.x*.5,y),roundi(58*f),reveal)
			rule(Vector2(dims.x*.5,y+24*f),210*f,reveal)
			centered(BODY,"P R E S E N T S",Vector2(dims.x*.5,y+53*f),roundi(13*f),Color(GOLD,reveal))
		else:
			gold_title("BELL TOWER",Vector2(dims.x*.5,y-16*f),roundi(47*f),reveal)
			gold_title("BOUNCE",Vector2(dims.x*.5,y+51*f),roundi(64*f),reveal)
			rule(Vector2(dims.x*.5,y+76*f),210*f,reveal)
			centered(BODY,"T H E   L A S T   L I G H T",Vector2(dims.x*.5,y+108*f),roundi(13*f),Color(GOLD,reveal))
		var fade:=1.0-reveal*(1.0-smoothstep(1.64,2.0,age))
		draw_rect(Rect2(Vector2.ZERO,dims),Color(.007,.017,.029,fade))
