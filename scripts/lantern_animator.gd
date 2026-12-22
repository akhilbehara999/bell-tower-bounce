extends RefCounted
## Mesh poses deform the same original reference sprite without changing its artwork.

const DEFEAT_LENGTH := 1.12
const DEFEAT_BODY_END := 0.90
const IDLE_LENGTH := 2.40
const DAMAGE_LENGTH := 0.36
const POSE_STEPS := 40
const GRID := 16
const BOUNDS := Rect2(-45.0,-63.0,87.0,81.0)
const IDLE_BOUNDS := Rect2(-51.0,-61.85,73.0,81.0)
var texture: Texture2D
var standing_texture: Texture2D
var eyelids: Texture2D
var mesh_cache := {}
var verts_uv := PackedVector2Array()
var indices := PackedInt32Array()

func setup(source:Texture2D, standing:Texture2D) -> void:
	texture = source
	standing_texture = standing
	for row in range(GRID+1):
		for col in range(GRID+1):
			verts_uv.append(Vector2(float(col)/GRID,float(row)/GRID))
	for row in GRID:
		for col in GRID:
			var a := row*(GRID+1)+col
			indices.append_array(PackedInt32Array([a,a+1,a+GRID+1,a+1,a+GRID+2,a+GRID+1]))
	eyelids = make_blink(standing_texture)

func make_blink(source:Texture2D) -> Texture2D:
	var src := source.get_image()
	if src == null: return source
	if src.is_compressed(): src.decompress()
	src.convert(Image.FORMAT_RGBA8)
	var output: Image = src.duplicate()
	var dims := Vector2(src.get_size())
	for eye in [Vector2(247,191),Vector2(292,188)]:
		var center:Vector2 = eye*dims/Vector2(349,394)
		var span := Vector2(15,24)*dims/Vector2(349,394)
		for y in range(maxi(0,floori(center.y-span.y)),mini(src.get_height(),ceili(center.y+span.y))):
			for x in range(maxi(0,floori(center.x-span.x)),mini(src.get_width(),ceili(center.x+span.x))):
				var offset := Vector2(x,y)-center
				var edge := maxf(absf(offset.x)/span.x,absf(offset.y)/span.y)
				var sample_x := clampi(roundi(x - offset.y*0.27),0,src.get_width()-1)
				var sample_y := clampi(roundi(center.y+offset.y*3.75),roundi(center.y-span.y),roundi(center.y+span.y))
				output.set_pixel(x,y,src.get_pixel(x,y).lerp(src.get_pixel(sample_x,sample_y),1.0-smoothstep(0.66,1.0,edge)))
	return ImageTexture.create_from_image(output)

func mesh_for(clip:String,frame:int) -> ArrayMesh:
	var key := clip+str(frame)
	if mesh_cache.has(key): return mesh_cache[key]
	var vertices := PackedVector2Array()
	var t := float(frame)/POSE_STEPS
	var phase := t*TAU
	for uv in verts_uv:
		var bounds := IDLE_BOUNDS if clip=="idle" else BOUNDS
		var pt := bounds.position+uv*bounds.size
		var scarf := (1.0-smoothstep(0.0,0.55,uv.x))*smoothstep(0.32,0.50,uv.y)*(1.0-smoothstep(0.76,0.89,uv.y))
		var boot := smoothstep(0.77,0.99,uv.y)*smoothstep(0.36,0.79,uv.x)
		var ring := 1.0-smoothstep(0.03,0.24,uv.y)
		match clip:
			"idle":
				var upper_body := 1.0-smoothstep(0.68,0.87,uv.y)
				var idle_scarf := (1.0-smoothstep(0.08,0.62,uv.x))*smoothstep(0.47,0.58,uv.y)*(1.0-smoothstep(0.79,0.87,uv.y))
				pt.x += sin(phase)*2.9*upper_body + sin(phase+0.65)*2.25*ring
				pt.y += sin(phase*2.0+uv.x*7.0)*7.4*idle_scarf+sin(phase+0.22)*3.4*upper_body
			"jump":
				var tuck := smoothstep(0.02,0.36,t)*(1.0-smoothstep(0.56,0.95,t))
				pt.x -= (7.0+4.2*sin(phase*2.0+uv.x*4.0))*scarf
				pt.y += sin(phase*3.0+uv.x*7.0)*5.6*scarf
				pt.y -= (11.0*tuck+1.9*sin(phase*2.0+uv.x*11.0))*boot
				pt.x -= 4.2*tuck*ring
			"defeat":
				pt.y += (t*7.0+sin(phase+uv.x*5.0)*2.7)*scarf
				pt.x += t*3.5*scarf
				pt.y -= (sin(t*PI)*5.0)*boot
				pt.x -= t*3.0*ring
		vertices.append(pt)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_TEX_UV]=verts_uv
	arrays[Mesh.ARRAY_INDEX]=indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},Mesh.ARRAY_FLAG_USE_2D_VERTICES)
	mesh_cache[key]=mesh
	return mesh

func draw_pose(canvas:Node2D,at:Vector2,zoom:float,orientation:float,tilt:float,compression:float,clip:String,elapsed:float,tint:Color,hurt:float) -> void:
	var pose := fposmod(elapsed,IDLE_LENGTH)/IDLE_LENGTH if clip=="idle" else clampf(elapsed/(DEFEAT_BODY_END if clip=="defeat" else 0.82),0.0,1.0)
	var frame := clampi(roundi(pose*POSE_STEPS),0,POSE_STEPS)
	var x_scale := zoom*(1.0+compression*0.57)
	var y_scale := zoom*(1.0-compression)
	# Vertical squash pivots at the boots rather than changing contact height.
	var base := IDLE_BOUNDS.end.y if clip=="idle" else BOUNDS.end.y
	var pin := Vector2(0,base*(zoom-y_scale)) if clip!="defeat" else Vector2.ZERO
	var transform := Transform2D(tilt,Vector2(x_scale*orientation,y_scale),0.0,at+pin)
	var blink := clip=="idle" and ((pose>0.69 and pose<0.745) or hurt>0.36)
	var art := texture if clip!="idle" else (eyelids if blink else standing_texture)
	canvas.draw_mesh(mesh_for(clip,frame),art,transform,tint)
