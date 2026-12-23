extends Node2D
## Original pre-cinematic game title artwork, retained at the shorter duration.
const TOWER=preload("res://art/tower.jpg")
const BELL=preload("res://art/reference/bell.png")
const STANDING=preload("res://art/reference/lantern-standing.png")
const GLOW=preload("res://art/glow.svg")
const TITLE=preload("res://art/title.ttf")
const BODY=preload("res://art/body.ttf")
var age:=0.0
func _process(_dt:float)->void: queue_redraw()
func backdrop(tex:Texture2D, dims:Vector2,zoom:float=1.0,pan:Vector2=Vector2.ZERO,tint:Color=Color.WHITE) -> void:
	var crop:=dims/(maxf(dims.x/tex.get_width(),dims.y/tex.get_height())*zoom)
	var start:Vector2=(Vector2(tex.get_size())-crop)*0.5+pan
	start.x=clampf(start.x,0.0,tex.get_width()-crop.x)
	start.y=clampf(start.y,0.0,tex.get_height()-crop.y)
	draw_texture_rect_region(tex,Rect2(Vector2.ZERO,dims),Rect2(start,crop),tint)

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

func embers(dims:Vector2,amount:float) -> void:
	for i in range(30):
		var u:=fposmod(float(i)*0.173+age*(0.045+float(i%5)*0.008),1.0)
		var x:=fposmod(float(i)*97.31+sin(age*0.9+float(i))*23,dims.x)
		var y:=dims.y*(1.0-u)
		draw_circle(Vector2(x,y),1.0+float(i%4)*0.3,Color(1.0,0.64,0.22,sin(PI*u)*amount))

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


func _draw()->void: draw_game_splash(get_viewport_rect().size)
