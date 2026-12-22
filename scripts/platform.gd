extends Node2D
var tier: int
var width: float
var kind: String
var warning := -1.0
var broken := false
var sprite_only := false
func configure(x:float,y:float,level:int,span:float,type:String) -> void:
	position = Vector2(x,y)
	tier = level
	width = span
	kind = type


func surface_y() -> float:
	return position.y-24.0 if kind=="spring" else position.y

# Campaign-only motion is analytic in simulation time. No Tween or wall clock.
var motion_origin_x := 0.0
var motion_amplitude := 0.0
var motion_period := 4.0
var motion_direction := 1.0

func set_horizontal_motion(amplitude:float,period:float,direction:float,field_width:float) -> void:
	motion_amplitude = amplitude
	motion_period = period
	motion_direction = direction
	# Keep the entire ledge on-screen throughout the cycle.
	var inset:=width*0.5+amplitude
	motion_origin_x = clampf(position.x,inset,field_width-inset)
	position.x = motion_origin_x

func x_at(time:float) -> float:
	if motion_amplitude<=0.0: return position.x
	return motion_origin_x+motion_direction*motion_amplitude*sin(time*TAU/motion_period)

func advance_motion(time:float) -> float:
	if motion_amplitude<=0.0: return 0.0
	var previous:=position.x
	position.x=x_at(time)
	return position.x-previous
