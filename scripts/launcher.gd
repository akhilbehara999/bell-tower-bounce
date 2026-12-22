extends Node

func _ready() -> void:
	var desktop := OS.get_name() in ["Windows","macOS","Linux","FreeBSD","NetBSD","OpenBSD","BSD"] and DisplayServer.get_name() != "headless" and not "--mobile-preview" in OS.get_cmdline_user_args()
	if desktop:
		var win := get_window()
		win.content_scale_size = Vector2i(1280,720)
		win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		win.min_size = Vector2i(960,540)
		if not "--desktop-keep-size" in OS.get_cmdline_user_args():
			var available := DisplayServer.screen_get_usable_rect()
			var factor := minf(1.0,minf(float(available.size.x-80)/1280.0,float(available.size.y-80)/720.0))
			win.size = Vector2i(Vector2(1280,720)*maxf(.70,factor))
			win.position = available.position + (available.size-win.size)/2
		add_child(preload("res://scripts/desktop_shell.gd").new())
	else:
		add_child(preload("res://scenes/Boot.tscn").instantiate())
