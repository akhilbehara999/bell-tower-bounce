extends Node2D
## Real-time cinematic: original game sprites, mesh poses, water and particles.
## No baked film, photo panels or exterior storyboard images.
const TOWER=preload("res://art/tower.jpg")
const BELL=preload("res://art/reference/bell.png")
const STANDING=preload("res://art/reference/lantern-standing.png")
const JUMP=preload("res://art/reference/lantern.png")
const STONE=preload("res://art/reference/stone.png")
const STONE_RIGHT=preload("res://art/reference/stone-right.png")
const STAR=preload("res://art/reference/star.png")
const Rig=preload("res://scripts/lantern_animator.gd")
const GLOW=preload("res://art/glow.svg")
const TITLE=preload("res://art/title.ttf")
const BODY=preload("res://art/body.ttf")
const GOLD=Color("#ffe4a7")
const STORY_LENGTH=25.0
const SHOT_LENGTH=5.0
var age:=0.0
var mode:="story"
var rig=Rig.new()
var water_tex:Texture2D

func _ready() -> void:
	rig.setup(JUMP,STANDING)
	var source:=TOWER.get_image()
	if source.is_compressed(): source.decompress()
	var region:=Rect2i(roundi(source.get_width()*.15),roundi(source.get_height()*.75),roundi(source.get_width()*.70),roundi(source.get_height()*.22))
	water_tex=ImageTexture.create_from_image(source.get_region(region))

func _process(_dt:float) -> void: queue_redraw()

func backdrop(tex:Texture2D, dims:Vector2,zoom:float=1.0,pan:Vector2=Vector2.ZERO,tint:Color=Color.WHITE) -> void:
	var crop:=dims/(maxf(dims.x/tex.get_width(),dims.y/tex.get_height())*zoom)
	var start:Vector2=(Vector2(tex.get_size())-crop)*0.5+pan
	start.x=clampf(start.x,0.0,tex.get_width()-crop.x)
	start.y=clampf(start.y,0.0,tex.get_height()-crop.y)
	draw_texture_rect_region(tex,Rect2(Vector2.ZERO,dims),Rect2(start,crop),tint)

func shade(dims:Vector2,depth:float=0.85) -> void:
	for i in 28:
		var u:=float(i)/28.0
		var a:=pow(1.0-u,1.7)*depth
		draw_rect(Rect2(0,dims.y*(1.0-float(i+1)*0.014),dims.x,dims.y*0.014+1),Color(0.013,0.027,0.042,a))
	draw_rect(Rect2(0,0,dims.x,dims.y*0.09),Color(0.012,0.024,0.035,0.15))

func centered(font:Font,txt:String,at:Vector2,sz:int,color:Color) -> void:
	var width:=font.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
	draw_string(font,at-Vector2(width/2.0,0),txt,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,color)

func gold_title(txt:String,at:Vector2,sz:int,alpha:float) -> void:
	var width:=TITLE.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
	var from:=at-Vector2(width/2.0,0)
	for i in range(6,0,-1):
		draw_string(TITLE,from+Vector2(0,i),txt,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,Color(0.21,0.10,0.035,alpha))
	draw_string_outline(TITLE,from,txt,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,6,Color(0.025,0.06,0.09,alpha))
	draw_string(TITLE,from,txt,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,Color(1.0,0.73,0.29,alpha))
	draw_string(TITLE,from-Vector2(0,1.4),txt,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,Color(1.0,0.91,0.64,alpha))

func spark(at:Vector2,r:float,alpha:float) -> void:
	if r <= 0.1 or alpha <= 0.0: return
	draw_colored_polygon(PackedVector2Array([at+Vector2(0,-r),at+Vector2(r*.22,-r*.22),at+Vector2(r,0),at+Vector2(r*.22,r*.22),at+Vector2(0,r),at+Vector2(-r*.22,r*.22),at+Vector2(-r,0),at+Vector2(-r*.22,-r*.22)]),Color(1.0,0.78,0.36,alpha))

func embers(dims:Vector2,amount:float) -> void:
	for i in range(30):
		var u:=fposmod(float(i)*0.173+age*(0.045+float(i%5)*0.008),1.0)
		var x:=fposmod(float(i)*97.31+sin(age*0.9+float(i))*23,dims.x)
		var y:=dims.y*(1.0-u)
		draw_circle(Vector2(x,y),1.0+float(i%4)*0.3,Color(1.0,0.64,0.22,sin(PI*u)*amount))

func rain(dims:Vector2,alpha:float) -> void:
	for i in range(78):
		var x:=fposmod(float(i)*83.19+age*87.0,dims.x+30)-15
		var y:=fposmod(float(i)*137.3+age*(410+float(i%4)*38),dims.y+36)-18
		draw_line(Vector2(x,y),Vector2(x-8,y-25),Color(.62,.83,.91,alpha*(.3+float(i%5)*.14)),1.1,true)

# The animated text layout is deterministic: words keep their final line position,
# but arrive one by one with an eased upward motion, scale and opacity.
func caption(dims:Vector2,lines:Array[String],t:float,shot:int) -> void:
	var vis:=smoothstep(0.15,0.48,t)*(1.0-smoothstep(4.45,4.98,t))
	var sz:=25
	var y:=dims.y*.817
	draw_rect(Rect2(0,dims.y*.736,dims.x,dims.y*.264),Color(.012,.027,.04,.52*vis))
	var line_w:=80.0*smoothstep(.20,.85,t)
	draw_line(Vector2(dims.x/2-12-line_w,y-44),Vector2(dims.x/2-12,y-44),Color(.79,.59,.31,vis*.95),1.0,true)
	draw_line(Vector2(dims.x/2+12,y-44),Vector2(dims.x/2+12+line_w,y-44),Color(.79,.59,.31,vis*.95),1.0,true)
	spark(Vector2(dims.x/2,y-44),5.0,vis)
	var index:=0
	var space:=TITLE.get_string_size(" ",HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
	for i in lines.size():
		var words:=lines[i].split(" ",false)
		var widths:Array[float]=[]
		var total:=0.0
		for word in words:
			var width:=TITLE.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
			widths.append(width)
			total+=width
		total+=space*float(maxi(0,words.size()-1))
		var x:=(dims.x-total)*.5
		for j in words.size():
			var word:=words[j]
			var u:=clampf((t-.26-float(index)*.16)/.32,0.0,1.0)
			var enter:=1.0-pow(1.0-u,3.0)
			if u>0.0:
				var emphasis:=word.to_lower().strip_edges().trim_suffix(".").trim_suffix(",") in ["bell","kingdom","silent","waters","lantern","hope","climb","light"]
				var ink:=Color(1.0,.82,.43,vis*u) if emphasis else Color(1.0,.94,.81,vis*u)
				var scale:=lerpf(.88,1.0,enter)
				var center:=Vector2(x+widths[j]*.5,y+float(i)*31.0+13.0*(1.0-enter))
				draw_set_transform(center,0.0,Vector2.ONE*scale)
				draw_string_outline(TITLE,Vector2(-widths[j]*.5,0),word,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,4,Color(.012,.02,.035,vis*u*.8))
				draw_string(TITLE,Vector2(-widths[j]*.5,0),word,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,ink)
				draw_set_transform(Vector2.ZERO)
			x+=widths[j]+space
			index+=1
	for i in 5:
		draw_circle(Vector2(dims.x/2+(float(i)-2)*13,dims.y-38),2.7 if shot==i else 1.7,Color(.95,.76,.45,vis*(1.0 if i==shot else .28)))
	centered(BODY,"Tap to skip",Vector2(dims.x/2,dims.y-15),11,Color(.84,.82,.73,.59*vis))

func light(at:Vector2,radius:float,power:float,color:Color=Color(1,.67,.24)) -> void:
	var r:=Vector2.ONE*radius
	draw_texture_rect(GLOW,Rect2(at-r,r*2),false,Color(color.r,color.g,color.b,power))

func ledge(at:Vector2,w:float,tint:Color=Color.WHITE) -> void:
	draw_texture_rect(STONE if at.x<225 else STONE_RIGHT,Rect2(at-Vector2(w*.5,8),Vector2(w,w*.52)),false,tint)

func bell_scene(pivot:Vector2,size:float,swing:float,power:float) -> void:
	# The bell is the actual gameplay bell sprite; real pivot, chain and a swinging clapper.
	var end:=pivot+Vector2(0,size*.88).rotated(swing)
	light(end,size*1.45,power*.72)
	# The chain is anchored to the tower ceiling while the bell pivots at its bottom.
	draw_line(Vector2(pivot.x,-10),pivot,Color("#422d20"),size*.085,true)
	for y in range(-3,floori(pivot.y),13):
		draw_arc(Vector2(pivot.x,float(y)),size*.047,0,TAU,14,Color("#9e7849"),2.0,true)
	draw_set_transform(pivot,swing)
	draw_texture_rect(BELL,Rect2(-size*.5,0,size,size*1.65),false,Color(.48,.58,.69).lerp(Color.WHITE,power))
	draw_set_transform(Vector2.ZERO)

func waves(dims:Vector2,y:float,strength:float,warm:float=0.0) -> void:
	if y > dims.y+5: return
	var surface:=PackedVector2Array()
	var uv:=PackedVector2Array()
	for i in range(46):
		var x:=dims.x*float(i)/45.0
		var h:=y+sin(x*.041+age*2.7)*strength+sin(x*.021-age*1.8)*strength*.55
		surface.append(Vector2(x,h))
		uv.append(Vector2(float(i)/45.0,0))
	surface.append(Vector2(dims.x,dims.y+2))
	surface.append(Vector2(0,dims.y+2))
	uv.append(Vector2(1,1))
	uv.append(Vector2(0,1))
	if is_instance_valid(water_tex):
		draw_colored_polygon(surface,Color(.59,.84,.95,.96),uv,water_tex)
	else: draw_colored_polygon(surface,Color(.03,.25,.3,.94))
	for i in 45:
		draw_line(surface[i],surface[i+1],Color(.44,.87,.91,.74),1.5,true)
	for i in 51:
		var u:=fposmod(float(i)*.137+age*(.04+float(i%3)*.002),1.0)
		var yy:=y+14+u*(dims.y-y)
		var xx:=fposmod(float(i)*61.23+age*(12.0+float(i%4)*9),dims.x)
		var width:=8+u*18+float(i%7)*4.0
		draw_line(Vector2(xx,yy),Vector2(xx+width,yy),Color(.27,.74,.79,(1.0-u)*.38+.03),1.0+u*.8,true)
	if warm>0.0:
		for i in range(20):
			var q:=float(i)/20.0
			var xx:=dims.x*.5+sin(age*4.4+float(i)*1.8)*28*q
			var yy:=y+q*(dims.y-y)
			draw_line(Vector2(xx-18*q,yy),Vector2(xx+18*q,yy),Color(1,.69,.30,warm*(1.0-q)*.28),1.5,true)

func droplets(at:Vector2,phase:float,amount:float) -> void:
	for i in 14:
		var u:=fposmod(phase+float(i)*.071,1.0)
		var angle:=float(i)*2.399
		var p:=at+Vector2(cos(angle)*(16+u*73),-sin(u*PI)*(20+float(i%5)*8))
		draw_circle(p,1.4+float(i%3),Color(.46,.88,.94,(1.0-u)*amount))

func lantern(at:Vector2,zoom:float,facing:float,clip:String,t:float,power:float,squash:float=0.0,tilt:float=0.0) -> void:
	light(at+Vector2(0,-22*zoom),68*zoom,power*(.75+.09*sin(age*12.0)))
	var tint:=Color(.27,.39,.49).lerp(Color.WHITE,power)
	rig.draw_pose(self,at,zoom,facing,tilt,squash,clip,t,tint,0.0)

func draw_story(dims:Vector2) -> void:
	var shot:=clampi(floori(age/SHOT_LENGTH),0,4)
	var t:=clampf(age-float(shot)*SHOT_LENGTH,0.0,SHOT_LENGTH)
	var a:=smoothstep(0,SHOT_LENGTH,t)
	var cx:=dims.x*.5
	var h:=dims.y
	var lines:Array[String]=[]
	match shot:
		0:
			# Warm belfry. Pan towards the bell while the independently animated sprite rings.
			backdrop(TOWER,dims,1.16+.13*a,Vector2(0,-TOWER.get_height()*.10*a),Color(.92,.87,.76))
			var p:=Vector2(cx,h*.20+24.0*(1.0-a))
			var swing:=sin(t*TAU*.47)*.19
			light(Vector2(70,h*.46),122,.45)
			light(Vector2(dims.x-54,h*.30),120,.32)
			bell_scene(p,145+12*a,swing,1.0)
			for i in range(3):
				var u:=fposmod(t*.47+float(i)/3.0,1.0)
				var radius:=35+u*172
				draw_arc(p+Vector2(0,120),radius,.12,PI-.12,56,Color(1,.75,.36,(1.0-u)*.16),1.4,true)
			embers(dims,.55)
			lines=["Long ago, a great bell","guarded a peaceful kingdom."]
		1:
			# Wind and a dying bell: movement slows, the warm lights fade, lightning flashes.
			var wind:=sin(t*11.0)*exp(-t*.44)*7.0
			backdrop(TOWER,dims,1.33,Vector2(wind,-TOWER.get_height()*.13),Color(.42,.60,.81))
			var dying:=1.0-smoothstep(.35,2.4,t)
			var p:=Vector2(cx+wind,h*.19)
			bell_scene(p,157,sin(t*TAU*.61)*.26*dying,.24+.76*dying)
			rain(dims,.75)
			var flash:=maxf(0,1.0-absf(t-1.15)/.19)*.32+maxf(0,1.0-absf(t-2.85)/.13)*.21
			if flash>0.0:
				draw_polyline(PackedVector2Array([Vector2(dims.x*.78,0),Vector2(dims.x*.69,h*.16),Vector2(dims.x*.77,h*.18),Vector2(dims.x*.60,h*.39)]),Color(.77,.93,1,flash*2),2.5,true)
				draw_rect(Rect2(Vector2.ZERO,dims),Color(.63,.84,1.0,flash))
			lines=["One stormy night,","the great bell fell silent."]
		2:
			# The live water surface rises through the game's platform assets.
			backdrop(TOWER,dims,1.16+.08*a,Vector2(0,TOWER.get_height()*.07*a),Color(.63,.78,.89))
			for i in range(4):
				ledge(Vector2(cx+(-130 if i%2==0 else 120),h*(.29+.15*float(i))),157,Color(.66,.77,.84))
			var wave_y:=h*lerpf(.84,.43,a)
			waves(dims,wave_y,6+7*a)
			for i in range(3):
				droplets(Vector2(fposmod(80.0+float(i)*149+age*22,dims.x),wave_y),t*.8+float(i)*.26,.66)
			rain(dims,.37)
			lines=["The waters rose,","and the kingdom began to sink."]
		3:
			# Lantern wakes using the game's mesh idle pose and boot-anchored squash.
			backdrop(TOWER,dims,1.19+.10*a,Vector2(0,TOWER.get_height()*.06),Color(.55,.7,.83))
			var wake:=smoothstep(.55,2.0,t)
			var floor_y:=h*.59
			var z:=2.45
			var at:=Vector2(cx+14,floor_y-19.15*z+3.0*(1.0-wake))
			ledge(Vector2(cx+14,floor_y),274)
			waves(dims,h*(.72-.06*a),5,.25*wake)
			lantern(at,z,1.0,"idle",t,wake*.82+.18,0.16*(1.0-wake)+.028*sin(t*TAU/2.4))
			var burst:=smoothstep(.8,1.35,t)*(1.0-smoothstep(1.35,2.7,t))
			for i in range(16):
				var v:=Vector2.from_angle(float(i)*TAU/16.0)
				var p:=at+Vector2(0,-45)+v*(40+maxf(0,t-1.0)*46)
				spark(p,3.5+float(i%4),burst*.8)
			embers(dims,.16+.5*wake)
			lines=["Deep in the tower,","a tiny lantern awoke.","It held the last spark of hope."]
		4:
			# Choreographed game-sprite jumps, landed poses, camera tracking and rising water.
			var progress:=clampf((t-.4)/1.17,0.0,3.0)
			var leg:=mini(floori(progress),2)
			var j:=clampf(progress-float(leg),0.0,1.0)
			var moving:=clampf((j-.10)/.76,0.0,1.0)
			var follow:=h*.28*smoothstep(0,3.0,progress)
			backdrop(TOWER,dims,1.19+.06*a,Vector2(0,-follow*.45),Color(.79,.86,.95))
			var steps:Array[Vector2]=[]
			var z:=1.46
			for i in 4:
				var at:=Vector2(cx+(112 if i%2==0 else -105),h*(.69-float(i)*.154)+follow)
				ledge(at,146)
				steps.append(at-Vector2(0,19.15*z-2))
			var target:=Vector2(cx+12,h*.075+follow*.48)
			bell_scene(target,77,sin(t*.9)*.03,.72)
			var pos:=steps[leg].lerp(steps[leg+1],moving)
			pos.y-=sin(moving*PI)*h*.104
			var facing:=signf(steps[leg+1].x-steps[leg].x)
			var flying:=moving>.001 and moving<.999
			var squash:=.12*sin(clampf(j/.10,0,1)*PI) if j<.10 else (.20*sin(clampf((j-.86)/.14,0,1)*PI) if j>.86 else -.075*sin(moving*PI))
			var rise_y:=h*(.78-.16*progress)+follow
			waves(dims,rise_y,5,.45)
			if flying:
				for i in range(7):
					var u:=float(i+1)/8
					var q:=pos+Vector2(-facing*u*34,8+u*18)
					spark(q,2.9*(1.0-u),.5*(1.0-u))
			lantern(pos,z,facing,"jump" if flying else "idle",moving*.82 if flying else t,1.0,squash,facing*lerpf(-.16,.12,moving) if flying else 0.0)
			for i in range(3):
				var star_pos:=steps[i+1]-Vector2(0,76)
				if progress<float(i+1):
					light(star_pos,31,.58)
					draw_texture_rect(STAR,Rect2(star_pos-Vector2(13,13),Vector2(26,26)),false,Color(1,1,1,.85+.15*sin(t*5+i)))
				elif progress<float(i+1)+.23:
					spark(star_pos,13*(1.0-smoothstep(float(i+1),float(i+1)+.23,progress)),.9)
			embers(dims,.46)
			lines=["Climb before the waters rise.","Ring the bell once more.","Save the last light."]
	shade(dims,.95)
	caption(dims,lines,t,shot)
	var fade:=1.0-smoothstep(0,0.26,t)*(1.0-smoothstep(4.73,5.0,t))
	draw_rect(Rect2(Vector2.ZERO,dims),Color(.012,.025,.04,fade))

func draw_game_splash(dims:Vector2) -> void:
	var at:=dims*.5
	var reveal:=smoothstep(0.08,.5,age)
	var fade:=1.0-smoothstep(1.45,1.90,age)
	backdrop(TOWER,dims,1.12+age*.018,Vector2.ZERO,Color(.56,.73,.82))
	draw_rect(Rect2(Vector2.ZERO,dims),Color(.009,.027,.045,.34))
	embers(dims,.45)
	var bell:=at+Vector2(0,-180)
	draw_texture_rect(GLOW,Rect2(bell-Vector2(126,126),Vector2(252,252)),false,Color(1,.68,.24,.70*reveal))
	draw_set_transform(bell+Vector2(0,-57),sin(age*5)*exp(-age*2)*0.15)
	draw_texture_rect(BELL,Rect2(-35,0,70,116),false,Color(1,1,1,reveal))
	draw_set_transform(Vector2.ZERO)
	var lift:=14*(1-reveal)
	gold_title("BELL TOWER",at+Vector2(0,-38+lift),47,reveal)
	gold_title("BOUNCE",at+Vector2(0,20+lift),64,reveal)
	var p:=at+Vector2(0,107+sin(age*3.5)*4)
	draw_texture_rect(GLOW,Rect2(p-Vector2(65,65),Vector2(130,130)),false,Color(1,.64,.2,.6*reveal))
	draw_texture_rect(STANDING,Rect2(p-Vector2(29,34),Vector2(58,68)),false,Color(1,1,1,reveal))
	centered(BODY,"T H E   L A S T   L I G H T",at+Vector2(0,180),13,Color(.98,.83,.52,reveal))
	draw_rect(Rect2(Vector2.ZERO,dims),Color(.012,.025,.04,1.0-reveal*fade))

func _draw() -> void:
	var dims:=get_viewport_rect().size
	if mode=="title": draw_game_splash(dims)
	else: draw_story(dims)
