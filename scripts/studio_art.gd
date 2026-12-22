extends Node2D
## A live, game-specific studio ident using the original tower, lantern and bell artwork.
const TOWER = preload("res://art/tower.jpg")
const BELL = preload("res://art/reference/bell.png")
const LANTERN = preload("res://art/reference/lantern-standing.png")
const GLOW = preload("res://art/glow.svg")
const TITLE = preload("res://art/title.ttf")
const BODY = preload("res://art/body.ttf")
var age := 0.0
var fade := 1.0

func _process(_dt:float) -> void:
	queue_redraw()

func gold_type(word:String,at:Vector2,font_size:int,opacity:float) -> void:
	var width := TITLE.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
	var origin := at-Vector2(width/2.0,0)
	for i in range(8,0,-1):
		draw_string(TITLE,origin+Vector2(0,i),word,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,Color(0.25,0.115,0.041,opacity))
	draw_string_outline(TITLE,origin,word,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,7,Color(0.055,0.083,0.10,opacity))
	draw_string(TITLE,origin,word,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,Color(1,0.76,0.34,opacity))
	draw_string(TITLE,origin-Vector2(0,1.8),word,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,Color(1,0.89,0.61,opacity))

func star(at:Vector2,r:float,alpha:float) -> void:
	draw_colored_polygon(PackedVector2Array([at+Vector2(0,-r),at+Vector2(r*0.22,-r*0.22),at+Vector2(r,0),at+Vector2(r*0.22,r*0.22),at+Vector2(0,r),at+Vector2(-r*0.22,r*0.22),at+Vector2(-r,0),at+Vector2(-r*0.22,-r*0.22)]),Color(1,0.83,0.43,alpha))

func _draw() -> void:
	var dims := get_viewport_rect().size
	var c := dims/2.0
	var fit := minf(dims.x/450.0,dims.y/800.0)
	var reveal := smoothstep(0.0,0.36,age)
	var crop := dims/(maxf(dims.x/TOWER.get_width(),dims.y/TOWER.get_height())*1.02)
	draw_rect(Rect2(Vector2.ZERO,dims),Color("#07131e"))
	draw_texture_rect_region(TOWER,Rect2(Vector2.ZERO,dims),Rect2((TOWER.get_size()-crop)/2.0,crop),Color(0.27,0.42,0.52,1))
	draw_rect(Rect2(Vector2.ZERO,dims),Color(0.012,0.032,0.055,0.54))
	# Quiet floating embers around the studio badge, not over the title.
	for i in 26:
		var u := fposmod(float(i)*0.173+age*(0.055+float(i%5)*0.017),1.0)
		var at := Vector2(fposmod(float(i)*97.31+sin(age*0.8+float(i))*13.0,dims.x),dims.y*(1.0-u))
		draw_circle(at, (1.0+float(i%4)*0.46)*fit,Color(1,0.66,0.22,sin(PI*u)*0.34*reveal))
	draw_set_transform(c,0.0,Vector2.ONE*fit)
	var title_alpha := smoothstep(0.48,1.12,age)
	var medallion_alpha := smoothstep(0.1,0.65,age)
	var medallion := Vector2(0,-134)
	draw_texture_rect(GLOW,Rect2(medallion-Vector2(156,156),Vector2(312,312)),false,Color(1,0.64,0.21,0.7*medallion_alpha))
	draw_arc(medallion,87,0,TAU,84,Color(0.87,0.61,0.32,0.66*medallion_alpha),2.2,true)
	draw_arc(medallion,95,-PI*0.135,PI*1.135,68,Color(0.97,0.76,0.45,0.55*medallion_alpha),1.3,true)
	var swing := sin(age*7.8)*0.28*exp(-age*1.25)
	draw_set_transform(c+Vector2(0,-207)*fit,swing,Vector2.ONE*fit)
	draw_texture_rect(BELL,Rect2(-39,-5,78,129),false,Color(1,0.88,0.69,medallion_alpha))
	draw_set_transform(c,0.0,Vector2.ONE*fit)
	var lift := (1.0-smoothstep(0.40,1.15,age))*18.0
	gold_type("AK GAMES",Vector2(0,40+lift),64,title_alpha)
	var line := 124.0*smoothstep(0.74,1.28,age)
	draw_line(Vector2(-line,67),Vector2(-9,67),Color(0.87,0.65,0.37,title_alpha),1.5,true)
	draw_line(Vector2(9,67),Vector2(line,67),Color(0.87,0.65,0.37,title_alpha),1.5,true)
	star(Vector2(0,67),7.0,title_alpha)
	var info := "P R E S E N T S"
	var text_width := BODY.get_string_size(info,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x
	draw_string(BODY,Vector2(-text_width/2.0,101),info,HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color(0.96,0.8,0.54,smoothstep(0.95,1.48,age)))
	var t := smoothstep(0.9,1.62,age)
	var loc := Vector2(153*(1.0-t),144-36*sin(t*PI))
	draw_texture_rect(GLOW,Rect2(loc-Vector2(49,53),Vector2(98,98)),false,Color(1,0.73,0.36,title_alpha*0.42))
	draw_texture_rect(LANTERN,Rect2(loc-Vector2(21,30),Vector2(42,48)),false,Color(1,1,1,title_alpha))
	var glint := 1.0-absf(age-1.86)/0.23
	if glint>0.0: star(Vector2(118,-16),13.0*glint,glint)
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(Vector2.ZERO,dims),Color(0.02,0.047,0.077,(1.0-reveal)*0.95))
