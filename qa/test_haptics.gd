extends SceneTree
## Intercept only the native motor call; exercise real game event paths.
class HapticGame extends "res://scripts/game.gd":
	var simulated_supported:=true
	var test_clock:=1000
	var pulses:Array[int]=[]
	func haptics_supported() -> bool:
		return simulated_supported and not desktop_hosted
	func haptic_now_ms() -> int:
		return test_clock
	func emit_haptic(ms:int) -> void:
		pulses.append(ms)
	func advance() -> void:
		test_clock+=250

var checks:=0
var failures:=0
func _initialize() -> void: call_deferred("run")
func check(ok:bool,label:String) -> void:
	checks+=1
	if not ok:
		failures+=1
		push_error(label)
func run() -> void:
	var game:=HapticGame.new()
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process(false)
	game.opts.Music=false
	game.opts["Sound Effects"]=false
	game.apply_music()
	check(game.opts.Haptics,"Fresh installation has haptics on")
	game.buttons.Play.button_down.emit()
	check(game.pulses==[game.HAPTIC_PULSES.menu],"Actual menu button emits a tactile press")
	game.set_screen("settings")
	var toggle_button:Button=game.buttons.Toggle2
	game.advance()
	toggle_button.button_down.emit()
	toggle_button.pressed.emit()
	check(not game.opts.Haptics and game.pulses.size()==1,"Turning OFF is quiet")
	game.opts.Haptics=true
	game.read_save()
	check(not game.opts.Haptics,"Explicit OFF persists across save/reload")
	game.advance()
	game.buzz("hit")
	check(game.pulses.size()==1,"Disabled setting silences game effects")
	toggle_button.button_down.emit()
	toggle_button.pressed.emit()
	check(game.opts.Haptics and game.pulses[-1]==game.HAPTIC_PULSES.enabled and game.pulses.size()==2,"Turning ON has clear test pulse")
	game.opts.Haptics=false
	game.read_save()
	check(game.opts.Haptics,"Explicit ON persists across save/reload")

	# A platform-independent event router is verified separately from the
	# actual native Android/iOS motor, which needs a physical device.
	game.advance()
	game.simulated_supported=false
	game.buzz("hit")
	check(game.pulses.size()==2,"Unsupported platform is silent")
	game.simulated_supported=true
	game.desktop_hosted=true
	game.buzz("hit")
	check(game.pulses.size()==2,"Desktop-hosted gameplay is silent")
	game.desktop_hosted=false
	var desktop=load("res://scripts/game.gd").new()
	check(not desktop.haptics_supported(),"Real Linux/headless host is not treated as mobile")
	desktop.free()

	game.start_run()
	var ledge:Node2D=game.ground
	game.advance()
	game.jump(Vector2(0,-500))
	check(game.pulses[-1]==game.HAPTIC_PULSES.jump and game.pulses.size()==3,"Jump routes once")
	game.advance()
	game.use_boost()
	check(game.pulses[-1]==game.HAPTIC_PULSES.boost and game.pulses.size()==4,"Boost routes once")
	game.use_boost()
	check(game.pulses.size()==4,"Consumed boost cannot retrigger motor")
	game.advance()
	game.p.x=ledge.position.x+25.0
	game.land(ledge)
	check(game.pulses[-1]==game.HAPTIC_PULSES.land and game.pulses.size()==5,"Ordinary landing routes")
	game.advance()
	game.p.x=ledge.position.x
	game.land(ledge)
	check(game.pulses[-1]==game.HAPTIC_PULSES.perfect and game.pulses.size()==6,"Perfect landing routes a stronger pulse")

	# Repeated low-strength requests in the same instant do not restart
	# the active pulse, while stronger gameplay impacts can override it.
	for n in 30: game.buzz("pickup")
	check(game.pulses.size()==6,"No repeated motor restart in a single instant")
	game.buzz("hit")
	check(game.pulses[-1]==game.HAPTIC_PULSES.hit and game.pulses.size()==7,"A stronger physical hit may override a weak pulse")
	game.advance()
	var star:Dictionary=game.pickups[0]
	check(game.collect_pickup(star) and game.pulses[-1]==game.HAPTIC_PULSES.pickup and game.pulses.size()==8,"New pickup routes once")
	check(not game.collect_pickup(star) and game.pulses.size()==8,"Already-collected star does not buzz")
	game.advance()
	game.jump(Vector2(0,-550),true)
	check(game.pulses[-1]==game.HAPTIC_PULSES.spring and game.pulses.size()==9,"Spring jump routes stronger pulse")
	for kind in ["spikes","bell"]:
		game.start_run()
		game.advance()
		game.make_hazard(game.p.x,game.p.y,kind,0.0)
		var hazard=game.hazards[-1]
		hazard.position+=game.p-hazard.hit_point(game.run_time)
		var before:int=game.pulses.size()
		game.update_hazards()
		check(game.pulses.size()==before+1 and game.pulses[-1]==game.HAPTIC_PULSES.hit,kind+" collision routes once")
		game.update_hazards()
		check(game.pulses.size()==before+1,kind+" cooldown protects from repeated collision pulses")
	game.advance()
	game.end_run(true)
	check(game.pulses[-1]==game.HAPTIC_PULSES.out,"Flood/defeat routes strong pulse")
	game.start_level(1)
	game.advance()
	game.tier=game.LEVEL_FLOORS
	game.ground=game.level_stones[-1]
	game.complete_level()
	check(game.pulses[-1]==game.HAPTIC_PULSES.complete,"Completion routes pulse")

	var presets:=ConfigFile.new()
	check(presets.load("res://export_presets.cfg")==OK,"Read export presets")
	var android_count:=0
	for section in presets.get_sections():
		if presets.get_value(section,"platform","")!="Android": continue
		android_count+=1
		check(bool(presets.get_value(section+".options","permissions/vibrate",false)),section+" retains Android VIBRATE permission")
	check(android_count==3,"Three Android ABI presets checked")

	game.queue_free()
	await process_frame
	print("HAPTICS QA: %d checks, %d failures; default and stored setting, event routes, throttling, Android permissions; no physical motor simulated as hardware"%[checks,failures])
	quit(1 if failures else 0)
