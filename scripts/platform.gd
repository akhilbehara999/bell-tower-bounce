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
