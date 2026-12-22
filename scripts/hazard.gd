extends Node2D
var kind: String
var phase: float
var spawned: float
func configure(x:float,y:float,type:String,start_phase:float,created:float) -> void:
	position = Vector2(x,y)
	kind = type
	phase = start_phase
	spawned = created
func angle_at(t:float) -> float:
	return sin((t-spawned)*2.25+phase)*0.63
func hit_point(t:float) -> Vector2:
	if kind == "spikes": return position
	return position+Vector2(0,124).rotated(angle_at(t))

