extends Node3D
## The miniature belfry is built entirely from procedural meshes, materials,
## shaders, lights and camera animation. No photographed backgrounds or sprites.
const WIDTH:=10.4
const BELL_PIVOT:=Vector3(0,13.7,-1.0)
const LANTERN_BASE:=Vector3(0.56,4.83,0.05)
const LANTERN_TOP:=Vector3(-1.12,7.05,-0.15)
var camera:Camera3D
var bronze:ShaderMaterial
var stone:ShaderMaterial
var dark_metal:StandardMaterial3D
var gold:StandardMaterial3D
var glass:ShaderMaterial
var water_material:ShaderMaterial
var water:MeshInstance3D
var bell:Node3D
var clapper:Node3D
var lantern:Node3D
var scarf_tail:Node3D
var eye_left:MeshInstance3D
var eye_right:MeshInstance3D
var lantern_light:OmniLight3D
var bell_light:OmniLight3D
var moon_light:OmniLight3D
var fill_light:OmniLight3D
var dust:MultiMeshInstance3D
var rain:MultiMeshInstance3D
var stone_blocks:Array[Transform3D]=[]
var rng:=RandomNumberGenerator.new()
var scene_index:=0
var time:=0.0
var water_y:=0.15
var hero_glow:=0.0

func material(color:Color,metal:float,rough:float,emission:=0.0)->StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=color
	m.metallic=metal
	m.roughness=rough
	if emission>0:
		m.emission_enabled=true
		m.emission=color
		m.emission_energy_multiplier=emission
	return m

func procedural_material(code:String,params:Dictionary={}) -> ShaderMaterial:
	var shader:=Shader.new()
	shader.code=code
	var m:=ShaderMaterial.new()
	m.shader=shader
	for k in params: m.set_shader_parameter(k,params[k])
	return m

func build_materials()->void:
	stone=procedural_material("""
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
varying vec3 wp;
float hash3(vec3 p){return fract(sin(dot(p,vec3(17.71,51.29,113.48)))*43758.5453);}
float noise3(vec3 p){vec3 i=floor(p);vec3 f=fract(p);f=f*f*(3.0-2.0*f);
return mix(mix(mix(hash3(i),hash3(i+vec3(1,0,0)),f.x),mix(hash3(i+vec3(0,1,0)),hash3(i+vec3(1,1,0)),f.x),f.y),mix(mix(hash3(i+vec3(0,0,1)),hash3(i+vec3(1,0,1)),f.x),mix(hash3(i+vec3(0,1,1)),hash3(i+vec3(1,1,1)),f.x),f.y),f.z);}
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
float n=noise3(wp*4.0)*.55+noise3(wp*18.0)*.3+noise3(wp*65.0)*.15;
float shade=.68+.32*noise3(wp*.7);
vec3 base=mix(vec3(.085,.112,.14),vec3(.35,.32,.27),n)*shade;
ALBEDO=base; ROUGHNESS=.93; SPECULAR=.18;
}
""")
	bronze=procedural_material("""
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
varying vec3 local;
float hash3(vec3 p){return fract(sin(dot(p,vec3(11.73,57.21,89.3)))*43758.5453);}
float noise3(vec3 p){vec3 i=floor(p);vec3 f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(mix(hash3(i),hash3(i+vec3(1,0,0)),f.x),mix(hash3(i+vec3(0,1,0)),hash3(i+vec3(1,1,0)),f.x),f.y),mix(mix(hash3(i+vec3(0,0,1)),hash3(i+vec3(1,0,1)),f.x),mix(hash3(i+vec3(0,1,1)),hash3(i+vec3(1,1,1)),f.x),f.y),f.z);}
void vertex(){local=VERTEX;}
void fragment(){
float pits=noise3(local*34.0);float patina=noise3(local*4.3);
float brushing=.5+.5*sin(local.y*260.0+noise3(local*20.0)*4.0);
vec3 b=mix(vec3(.24,.091,.028),vec3(.89,.51,.17),.33+.43*patina+.12*brushing);
b=mix(b,vec3(.11,.20,.16),smoothstep(.67,.89,patina)*.45);
ALBEDO=b*(.82+ .18*pits); METALLIC=.73; ROUGHNESS=.29+.24*pits; SPECULAR=.65;
}
""")
	gold=material(Color("#c98b39"),0.68,0.33)
	dark_metal=material(Color("#3e2b23"),0.65,0.42)
	glass=procedural_material("""
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
uniform float light_power:hint_range(0,1)=1.0;
varying vec3 lp;
void vertex(){lp=VERTEX;}
void fragment(){
float center=clamp(1.0-abs(lp.y-.62)*1.3,0.0,1.0);
float speckle=.94+.06*sin(lp.y*41.0+sin(lp.x*33.0)*7.0);
vec3 glow=mix(vec3(.62,.12,.018),vec3(1.0,.61,.16),center);
ALBEDO=mix(vec3(.13,.10,.04),glow,light_power*.88)*speckle;
EMISSION=glow*light_power*.72; ROUGHNESS=.34; SPECULAR=.66; METALLIC=.08;
}
""")
	water_material=procedural_material("""
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
uniform float cinema_time=0.0;
uniform float storm=0.0;
varying vec3 wp;
varying float wave;
void vertex(){
float a=VERTEX.x*4.2+VERTEX.z*2.8+cinema_time*2.7;
float b=VERTEX.x*1.8-VERTEX.z*4.5-cinema_time*1.7;
float amp=.055+storm*.085;
wave=sin(a)*amp+sin(b)*amp*.48;
VERTEX.y+=wave;
NORMAL=normalize(vec3(-(cos(a)*4.2*amp+cos(b)*1.8*amp*.48),1.0,-(cos(a)*2.8*amp-cos(b)*4.5*amp*.48)));
wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
void fragment(){
float streak=.5+.5*sin(wp.z*23.0+sin(wp.x*3.9+cinema_time*1.5)*2.0+cinema_time*3.2);
float fres=pow(1.0-clamp(abs(dot(normalize(NORMAL),normalize(VIEW))),0.0,1.0),3.0);
vec3 deep=vec3(.009,.055,.09);vec3 blue=vec3(.025,.31,.43);
ALBEDO=mix(deep,blue,clamp(fres*.73+streak*.10,0.0,1.0)); METALLIC=.44; ROUGHNESS=.19;SPECULAR=.8;
EMISSION=vec3(.018,.16,.23)*streak*(.18+fres*.82)*(.55+storm*.85);
}
""")

func mesh_node(parent:Node3D,mesh:Mesh,mat:Material,pos:Vector3=Vector3.ZERO,scale_v:Vector3=Vector3.ONE,rot:Vector3=Vector3.ZERO)->MeshInstance3D:
	var n:=MeshInstance3D.new()
	n.mesh=mesh
	n.material_override=mat
	n.position=pos
	n.scale=scale_v
	n.rotation=rot
	parent.add_child(n)
	return n

func box(parent:Node3D,size:Vector3,pos:Vector3,mat:Material,rot:Vector3=Vector3.ZERO)->MeshInstance3D:
	var m:=BoxMesh.new()
	m.size=size
	return mesh_node(parent,m,mat,pos,Vector3.ONE,rot)

func sphere(parent:Node3D,r:float,pos:Vector3,mat:Material,shape:Vector3=Vector3.ONE)->MeshInstance3D:
	var m:=SphereMesh.new()
	m.radius=r
	m.height=r*2.0
	m.radial_segments=20
	m.rings=12
	return mesh_node(parent,m,mat,pos,shape)

func torus(parent:Node3D,r:float,tube:float,pos:Vector3,mat:Material,rot:Vector3=Vector3.ZERO,shape:Vector3=Vector3.ONE)->MeshInstance3D:
	var m:=TorusMesh.new()
	m.inner_radius=maxf(.001,r-tube)
	m.outer_radius=r+tube
	m.rings=40
	m.ring_segments=12
	return mesh_node(parent,m,mat,pos,shape,rot)

func cylinder(parent:Node3D,r:float,h:float,pos:Vector3,mat:Material,rot:Vector3=Vector3.ZERO,r_top:float=-1.0)->MeshInstance3D:
	var m:=CylinderMesh.new()
	m.top_radius=r if r_top<0 else r_top
	m.bottom_radius=r
	m.height=h
	m.radial_segments=24
	return mesh_node(parent,m,mat,pos,Vector3.ONE,rot)

func block(pos:Vector3,size:Vector3,angle:=0.0)->void:
	var basis:=Basis(Vector3(0,0,1),angle)*Basis.from_scale(size)
	stone_blocks.append(Transform3D(basis,pos))

func build_blocks()->void:
	var cube:=BoxMesh.new()
	cube.size=Vector3.ONE
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=cube
	mm.instance_count=stone_blocks.size()
	for i in stone_blocks.size(): mm.set_instance_transform(i,stone_blocks[i])
	var n:=MultiMeshInstance3D.new()
	n.multimesh=mm
	n.material_override=stone
	add_child(n)

func arch(x:float,y:float,z:float,span:float,height:float,thick:float)->void:
	for side in [-1.0,1.0]:
		for j in 13:
			var u0:=float(j)/13.0
			var u1:=float(j+1)/13.0
			var a:=Vector2(x+side*span*(1.0-u0),y+height*(.27*u0+.73*sin(u0*PI*.5)))
			var b:=Vector2(x+side*span*(1.0-u1),y+height*(.27*u1+.73*sin(u1*PI*.5)))
			var c:=(a+b)*.5
			block(Vector3(c.x,c.y,z),Vector3(a.distance_to(b)+.025,thick,.45),(b-a).angle())

# A true Gothic pointed window silhouette, matched to the stone voussoirs.
func window_mesh(x:float,y:float,z:float,span:float,vertical:float,arch_height:float,mat:Material)->void:
	var poly:=PackedVector2Array([Vector2(x-span,y),Vector2(x+span,y),Vector2(x+span,y+vertical)])
	for i in range(1,25):
		var u:=float(i)/24.0
		poly.append(Vector2(x+span*(1.0-u),y+vertical+arch_height*(.27*u+.73*sin(u*PI*.5))))
	for i in range(23,-1,-1):
		var u:=float(i)/24.0
		poly.append(Vector2(x-span*(1.0-u),y+vertical+arch_height*(.27*u+.73*sin(u*PI*.5))))
	var vertices:=PackedVector3Array()
	var normals:=PackedVector3Array()
	for point in poly:
		vertices.append(Vector3(point.x,point.y,z))
		normals.append(Vector3(0,0,1))
	var arrays:Array=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_INDEX]=Geometry2D.triangulate_polygon(poly)
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mesh_node(self,mesh,mat)

func build_tower()->void:
	rng.seed=290183
	# Recessed masonry, window frames, buttresses and staggered stone joints.
	for row in 43:
		var y:=float(row)*.44-.1
		for col in range(-6,7):
			var x:=float(col)*.86+(.43 if row%2==0 else 0.0)
			if absf(x)>5.55: continue
			var opening:=false
			for base_y in [1.0,7.3,13.6]:
				var rel:float=y-base_y
				var half_width:=1.63 if rel<2.55 else maxf(0.0,1.63*(1.0-(rel-2.55)/1.65))
				if rel>=0.0 and rel<4.2 and absf(x)<half_width: opening=true
			if opening: continue
			block(Vector3(x,y,-5.25),Vector3(.835,.414,.53))
	# Cold moonlit window recesses behind true pointed stone arches.
	var recess:=procedural_material("""
shader_type spatial;
render_mode unshaded, cull_disabled;
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){
float rays=.5+.5*sin(p.x*11.0+sin(p.y*6.0)*.4);
float frost=.5+.5*sin(p.x*61.0+p.y*97.0)*sin(p.y*43.0);
float vertical=clamp((p.y-floor(p.y/6.3)*6.3)/6.3,0.0,1.0);
ALBEDO=mix(vec3(.013,.045,.095),vec3(.07,.23,.36),.21+.27*rays+.08*frost+.24*vertical);
}
""")
	box(self,Vector3(10.8,20,.25),Vector3(0,9.25,-5.72),stone)
	var tracery:=material(Color("#1f2c37"),0.1,.86)
	for base_y in [1.0,7.3,13.6]:
		window_mesh(0,base_y,-4.95,1.69,2.50,1.77,recess)
		box(self,Vector3(.105,3.70,.16),Vector3(0,base_y+1.85,-4.82),tracery)
		torus(self,.42,.035,Vector3(0,base_y+3.05,-4.78),tracery,Vector3(PI/2,0,0))
		for side in [-1.0,1.0]:
			for j in 6: block(Vector3(side*1.70,base_y+.23+j*.44,-4.91),Vector3(.38,.42,.53))
			box(self,Vector3(.075,2.7,.13),Vector3(side*.78,base_y+1.35,-4.82),tracery)
			block(Vector3(side*1.7,base_y-.04,-4.84),Vector3(.53,.18,.7))
		arch(0,base_y+2.50,-4.87,1.70,1.77,.38)
		box(self,Vector3(3.75,.2,.64),Vector3(0,base_y-.11,-4.85),stone)
		box(self,Vector3(3.25,.075,.12),Vector3(0,base_y+1.25,-4.80),tracery)
		for side in [-1.0,1.0]:
			var x:float=side*3.60
			window_mesh(x,base_y+.16,-4.94,.65,2.30,1.21,recess)
			arch(x,base_y+2.46,-4.76,.70,1.27,.17)
			for y in [base_y+.15,base_y+1.35]:
				block(Vector3(x,y,-4.73),Vector3(1.48,.11,.31))
	# Thick columns in depth, rough stacked courses and overhanging vault ribs.
	for z in [-3.0,.4]:
		for side in [-1.0,1.0]:
			var xx:float=side*(3.18 if z<0 else 3.88)
			for row in 44:
				block(Vector3(xx,row*.43-.15,z),Vector3(.69,.40,.80))
			for y in [1.0,6.9,12.9,18.0]:
				box(self,Vector3(1.0,.22,1.04),Vector3(xx,y,z),stone)
				cylinder(self,.48,.19,Vector3(xx,y+.2,z),stone)
			for y in [6.9,12.9,18.0]:
				arch(0,y,z,absf(xx),2.4,.32)
	# Side wall masonry extends out of the camera's frame.
	for side in [-1.0,1.0]:
		for row in 42:
			for col in range(-6,5):
				block(Vector3(side*5.18,row*.44-.1,float(col)*.86),Vector3(.58,.415,.835))
	# A series of iron-bound stone landings with actual depth.
	ledge(Vector3(.55,4.83,.05),2.20,1.14)
	ledge(Vector3(-1.12,7.05,-.15),2.15,1.04)
	ledge(Vector3(2.03,9.38,-.9),1.65,1.0)
	ledge(Vector3(-2.45,2.68,-1.0),1.60,1.04)
	ledge(Vector3(2.53,11.0,-1.5),1.70,1.0)
	build_blocks()

func ledge(at:Vector3,width:float,depth:float)->void:
	block(at-Vector3(0,.13,0),Vector3(width,.26,depth))
	for i in 5:
		var u:=float(i)/4.0
		var foot_width:=width*lerpf(.85,.25,u)
		block(at-Vector3(0,.30+.12*i,.08*u),Vector3(foot_width,.115,depth*lerpf(.96,.64,u)))
	var moss:=material(Color("#334b31"),0,.91)
	for i in 12:
		var x:=at.x+(-.48+float(i)/11)*width
		var z:=at.z+depth*.46
		box(self,Vector3(width/12.0+.02,.028+.028*rng.randf(),.1+.08*rng.randf()),Vector3(x,at.y+.015,z),moss)

func lathe(profile:Array[Vector2],segments:=64)->ArrayMesh:
	# Profile x is radius, profile y is height; continuous inner and outer wall.
	var vertices:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var indices:=PackedInt32Array()
	var uv:=PackedVector2Array()
	for row in profile.size():
		var prev:Vector2=profile[maxi(0,row-1)]
		var next:Vector2=profile[mini(profile.size()-1,row+1)]
		var dr:float=next.x-prev.x
		var dy:float=next.y-prev.y
		var n2:=Vector2(-dy,dr).normalized()
		for i in range(segments+1):
			var angle:=float(i)*TAU/segments
			var c:=cos(angle)
			var s:=sin(angle)
			vertices.append(Vector3(profile[row].x*c,profile[row].y,profile[row].x*s))
			normals.append(Vector3(n2.x*c,n2.y,n2.x*s).normalized())
			uv.append(Vector2(float(i)/segments,float(row)/float(profile.size()-1)))
	for r in range(profile.size()-1):
		for i in segments:
			var k:=r*(segments+1)+i
			var q:=k+segments+1
			indices.append_array(PackedInt32Array([k,q,k+1,k+1,q,q+1]))
	var arrays:Array=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_INDEX]=indices
	arrays[Mesh.ARRAY_TEX_UV]=uv
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

func build_bell()->void:
	bell=Node3D.new()
	bell.position=BELL_PIVOT
	add_child(bell)
	var profile:Array[Vector2]=[
		Vector2(.01,-.11),Vector2(.25,-.11),Vector2(.37,-.20),Vector2(.46,-.30),
		Vector2(.56,-.39),Vector2(.64,-.53),Vector2(.70,-.70),Vector2(.77,-.93),
		Vector2(.86,-1.14),Vector2(.99,-1.39),Vector2(1.13,-1.60),Vector2(1.29,-1.79),
		Vector2(1.36,-1.88),Vector2(1.36,-1.98),Vector2(1.29,-2.04),Vector2(1.17,-2.03),
		Vector2(1.14,-1.91),Vector2(1.08,-1.80),Vector2(.94,-1.60),Vector2(.80,-1.39),
		Vector2(.68,-1.14),Vector2(.58,-.89),Vector2(.49,-.69),Vector2(.42,-.50),
		Vector2(.29,-.33),Vector2(.01,-.27)]
	mesh_node(bell,lathe(profile,80),bronze)
	for band in [Vector2(.63,-.51),Vector2(.75,-.89),Vector2(1.05,-1.52),Vector2(1.33,-1.88),Vector2(1.29,-2.01)]:
		torus(bell,band.x,.025 if band.x<1.0 else .038,Vector3(0,band.y,0),gold)
	# Raised casting ornaments and riveted bands; integrated into the bronze surface.
	for i in 20:
		var theta:=float(i)*TAU/20.0
		var pos:=Vector3(cos(theta)*.99,-1.40,sin(theta)*.99)
		sphere(bell,.035,pos,gold,Vector3.ONE)
	torus(bell,.17,.068,Vector3(0,.035,0),bronze,Vector3(PI/2,0,0),Vector3(1,1,1.14))
	clapper=Node3D.new()
	clapper.position=Vector3(0,-.40,0)
	bell.add_child(clapper)
	cylinder(clapper,.043,1.58,Vector3(0,-.79,0),dark_metal)
	sphere(clapper,.19,Vector3(0,-1.60,0),bronze,Vector3(.94,1.10,.94))
	# Chain links are separate interlocked three-dimensional rings, attached to the bell eye.
	for i in 13:
		var y:=BELL_PIVOT.y+.27+float(i)*.212
		torus(self,.107,.035,Vector3(0,y,BELL_PIVOT.z),dark_metal,Vector3(PI/2,0 if i%2==0 else PI/2,0),Vector3(.78,1,1.28))
	box(self,Vector3(3.45,.35,.48),Vector3(0,16.85,-1),stone)

func cloth_tail(parent:Node3D,length:float,width:float,offset:Vector3,mat:Material)->void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 12:
		var u:float=float(i)/12.0
		var v:float=float(i+1)/12.0
		var a:=Vector3(-length*u,-.12*u+.055*sin(u*PI),.035*sin(u*TAU))
		var b:=Vector3(-length*v,-.12*v+.055*sin(v*PI),.035*sin(v*TAU))
		var wa:=width*(1.0-.40*u)
		var wb:=width*(1.0-.40*v)
		var p0:=a+Vector3(0,wa*.5,0)
		var p1:=a-Vector3(0,wa*.5,0)
		var p2:=b+Vector3(0,wb*.5,0)
		var p3:=b-Vector3(0,wb*.5,0)
		for point in [p0,p1,p2,p2,p1,p3]: st.add_vertex(point)
	st.generate_normals()
	mesh_node(parent,st.commit(),mat,offset)

func build_lantern()->void:
	lantern=Node3D.new()
	add_child(lantern)
	var body:Array[Vector2]=[Vector2(.24,.20),Vector2(.31,.24),Vector2(.365,.34),Vector2(.38,.72),Vector2(.34,.92),Vector2(.25,.99),Vector2(.01,1.00)]
	body.reverse()
	mesh_node(lantern,lathe(body,48),glass)
	var base:Array[Vector2]=[Vector2(.01,.29),Vector2(.32,.29),Vector2(.36,.26),Vector2(.37,.20),Vector2(.29,.13),Vector2(.01,.12)]
	mesh_node(lantern,lathe(base,48),bronze)
	var cap:Array[Vector2]=[Vector2(.01,1.23),Vector2(.12,1.22),Vector2(.20,1.16),Vector2(.33,1.05),Vector2(.40,.98),Vector2(.39,.94),Vector2(.33,.91),Vector2(.01,.91)]
	mesh_node(lantern,lathe(cap,48),bronze)
	for band in [Vector2(.35,.26),Vector2(.36,.34),Vector2(.36,.90),Vector2(.385,.98)]:
		torus(lantern,band.x,.025,Vector3(0,band.y,0),gold)
	for i in 6:
		var angle:float=TAU*float(i)/6.0+PI/6.0
		if absf(sin(angle)-1.0)<.1: continue
		var x:=cos(angle)*.355
		var z:=sin(angle)*.355
		cylinder(lantern,.027,.61,Vector3(x,.62,z),bronze)
	torus(lantern,.135,.035,Vector3(0,1.32,0),gold,Vector3(PI/2,0,0))
	var eye:=material(Color("#241810"),.1,.6)
	eye_left=sphere(lantern,.063,Vector3(-.112,.665,.349),eye,Vector3(.60,1.35,.36))
	eye_right=sphere(lantern,.063,Vector3(.112,.665,.349),eye,Vector3(.60,1.35,.36))
	var scarf:=material(Color("#20796e"),0,.91)
	scarf.cull_mode=BaseMaterial3D.CULL_DISABLED
	torus(lantern,.346,.072,Vector3(0,.39,0),scarf,Vector3(.03,0,.08),Vector3(1,.66,1.03))
	scarf_tail=Node3D.new()
	scarf_tail.position=Vector3(-.33,.40,.06)
	lantern.add_child(scarf_tail)
	cloth_tail(scarf_tail,.54,.15,Vector3(0,.025,.01),scarf)
	cloth_tail(scarf_tail,.39,.13,Vector3(0,-.085,.055),scarf)
	for side in [-1.0,1.0]:
		cylinder(lantern,.055,.092,Vector3(side*.16,.10,.035),dark_metal)
		sphere(lantern,.105,Vector3(side*.16,.055,.10),bronze,Vector3(.82,.48,1.24))
	lantern_light=omni(lantern,Vector3(0,.62,.05),Color("#ffb445"),2.5,3.5)

func omni(parent:Node3D,pos:Vector3,color:Color,energy:float,distance:float)->OmniLight3D:
	var light:=OmniLight3D.new()
	light.position=pos
	light.light_color=color
	light.light_energy=energy
	light.omni_range=distance
	light.omni_attenuation=1.2
	parent.add_child(light)
	return light

func build_lighting()->void:
	var world_env:=WorldEnvironment.new()
	var e:=Environment.new()
	e.background_mode=Environment.BG_COLOR
	e.background_color=Color("#071724")
	e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color=Color("#54789b")
	e.ambient_light_energy=.42
	e.fog_enabled=true
	e.fog_light_color=Color("#142e49")
	e.fog_density=.024
	e.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	world_env.environment=e
	add_child(world_env)
	var key:=DirectionalLight3D.new()
	key.light_color=Color("#bad9fd")
	key.light_energy=.52
	key.rotation_degrees=Vector3(-53,-25,0)
	add_child(key)
	bell_light=omni(self,Vector3(-2.0,12.5,2.2),Color("#ffbd64"),5.2,8.2)
	bell_light.shadow_enabled=true
	moon_light=omni(self,Vector3(2.7,10.2,-3.45),Color("#54a9f1"),3.0,11.0)
	fill_light=omni(self,Vector3(-1.3,5.5,3.0),Color("#ffbc75"),2.0,6.8)
	omni(self,Vector3(-3.15,7.1,-1.5),Color("#ff9f43"),1.6,4.5)
	omni(self,Vector3(3.0,2.7,-2.0),Color("#77d4fa"),1.1,5.0)
	# Tiny modeled sconces, warm flame centers, and functional lighting in depth.
	for y in [3.1,9.4,15.7]:
		for side in [-1.0,1.0]:
			var x:float=side*3.0
			var emissive:=material(Color("#ffc06a"),0,.35,1.7)
			box(self,Vector3(.24,.4,.18),Vector3(x,y,-1.95),dark_metal)
			sphere(self,.12,Vector3(x,y+.13,-1.79),emissive,Vector3(.75,1.65,.75))

func build_water()->void:
	var plane:=PlaneMesh.new()
	plane.size=Vector2(11.1,12.6)
	plane.subdivide_width=42
	plane.subdivide_depth=42
	water=mesh_node(self,plane,water_material,Vector3(0,.15,-1.3))
	water.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func make_particle_batch(count:int,mesh:Mesh,mat:Material)->MultiMeshInstance3D:
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=mesh
	mm.instance_count=count
	var n:=MultiMeshInstance3D.new()
	n.multimesh=mm
	n.material_override=mat
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return n

func build_particles()->void:
	var spark:=SphereMesh.new()
	spark.radius=.019
	spark.height=.038
	spark.radial_segments=6
	spark.rings=4
	dust=make_particle_batch(45,spark,material(Color("#fbc16a"),0,.9,1.6))
	var drop:=BoxMesh.new()
	drop.size=Vector3(.013,.36,.013)
	rain=make_particle_batch(58,drop,material(Color("#5389b0"),0,.8,.48))

func _ready()->void:
	build_materials()
	build_tower()
	build_bell()
	build_lantern()
	build_lighting()
	build_water()
	build_particles()
	camera=Camera3D.new()
	camera.current=true
	camera.fov=47.0
	camera.near=.10
	camera.far=45
	add_child(camera)
	pose(1.0,"story",.45)

func view(pos:Vector3,target:Vector3,fov:float)->void:
	camera.position=pos
	camera.fov=fov
	camera.look_at(target,Vector3.UP)

func pose(age:float,mode:String,aspect:float)->void:
	if not is_instance_valid(camera): return
	time=age
	var landscape:=aspect>1.0
	var stage:=mini(3,floori(age/3.0))
	var t:=fposmod(age,3.0)
	var a:=smoothstep(0,3,t)
	scene_index=stage
	var storm:=0.0
	var glow:=1.0
	var bell_swing:=0.0
	var lantern_at:=LANTERN_BASE
	lantern.visible=mode=="story" and stage>=2
	bell.visible=true
	if mode=="studio" or mode=="title":
		scene_index=0
		var z:=lerpf(9.3,8.6,smoothstep(0,2,age)) if not landscape else lerpf(7.4,6.8,smoothstep(0,2,age))
		view(Vector3(.36,12.4,z),Vector3(0,11.8,-1),47.0 if not landscape else 43.0)
		bell_swing=sin(age*2.1)*.025
		water_y=.1
		lantern.visible=false
	else:
		match stage:
			0:
				# Real lens movement through the belfry: the camera pushes inward.
				var z:=lerpf(10.1,8.7,a) if not landscape else lerpf(7.8,6.7,a)
				view(Vector3(lerpf(.62,-.12,a),lerpf(11.25,11.55,a),z),Vector3(0,11.9,-1.0),47.0 if not landscape else 43.0)
				bell_swing=sin(t*2.45)*.095
				water_y=.10
			1:
				storm=1.0
				var drop:=smoothstep(0,1.8,t)
				var y:=lerpf(10.7,8.55,drop)
				view(Vector3(lerpf(-.15,.62,a),y+.5,13.6 if not landscape else 13.0),Vector3(0,y-.35,-2.0),48.0 if not landscape else 46.0)
				water_y=lerpf(.20,4.36,smoothstep(.05,2.82,t))
				bell_swing=sin(t*5.7)*.058*exp(-t*2.2)
				glow=.12
			2:
				glow=smoothstep(.15,1.35,t)
				water_y=4.36+.05*sin(t*1.6)
				var z:=lerpf(5.1,4.55,a) if not landscape else lerpf(3.85,3.4,a)
				view(Vector3(1.06-.27*a,6.02,z),Vector3(.54,5.43,-.04),40.0 if not landscape else 45.0)
				lantern_at.y+=.010*sin(t*3.4)
				bell.visible=false
			3:
				water_y=4.39+smoothstep(0,3,t)*.25
				var leap:=smoothstep(.65,2.4,t)
				# Rise above the destination before traveling left so the 3D
				# lantern never intersects the solid platform in the cinematic.
				var lift:=smoothstep(.65,1.38,t)
				var across:=smoothstep(1.24,2.30,t)
				lantern_at=LANTERN_BASE.lerp(LANTERN_TOP,across)
				lantern_at.y=lerpf(LANTERN_BASE.y,LANTERN_TOP.y,lift)+sin(leap*PI)*.63
				lantern_at.z+=sin(leap*PI)*.50
				var target_y:=lerpf(8.0,9.25,smoothstep(.20,2.60,t))
				view(Vector3(lerpf(.55,-.7,a),target_y-.65,14.2 if not landscape else 13.1),Vector3(0,target_y,-1),47.0 if not landscape else 46.0)
				lantern.rotation.z=sin(leap*PI)*.16
	bell.rotation.z=bell_swing
	clapper.rotation.z=-bell_swing*1.8+sin(age*5.3)*.025
	bell_light.light_energy=5.2 if storm<.1 else 1.15
	moon_light.light_energy=3.5 if storm>.1 else 2.5
	fill_light.light_energy=2.2 if storm<.1 else .48
	lantern.position=lantern_at
	if stage!=3: lantern.rotation.z=sin(t*3.4)*.02 if stage==2 else 0.0
	lantern.rotation.y=.08*sin(t*1.8)
	scarf_tail.rotation.z=sin(t*5.3)*.12
	var blink:=.18 if stage==2 and glow<.24 else 1.0
	eye_left.scale.y=1.35*blink
	eye_right.scale.y=1.35*blink
	glass.set_shader_parameter("light_power",glow)
	lantern_light.light_energy=glow*(2.3+.14*sin(age*11))
	hero_glow=glow
	water.position.y=water_y
	water_material.set_shader_parameter("cinema_time",age)
	water_material.set_shader_parameter("storm",storm)
	for i in dust.multimesh.instance_count:
		var x:=fposmod(float(i)*1.37+sin(age*.5+i)*.18,8.5)-4.25
		var y:=fposmod(float(i)*2.01+age*(.24+float(i%3)*.11),15.4)+.4
		var z:=fposmod(float(i)*1.71,7.1)-3.8
		dust.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3(x,y,z)))
	rain.visible=storm>.1
	if rain.visible:
		for i in rain.multimesh.instance_count:
			var x:=fposmod(float(i)*1.71-age*.8,9.4)-4.7
			var y:=fposmod(float(i)*1.57-age*7.1,16.0)+.2
			var z:=fposmod(float(i)*1.19,8.8)-4.4
			rain.multimesh.set_instance_transform(i,Transform3D(Basis(Vector3(0,0,1),-.13),Vector3(x,y,z)))
