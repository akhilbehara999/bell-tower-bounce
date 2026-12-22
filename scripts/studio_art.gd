extends "res://scripts/intro_art.gd"
## The studio ident uses the same procedural 3D world, not a painted image.
func _ready() -> void:
	mode="studio"
	super._ready()
