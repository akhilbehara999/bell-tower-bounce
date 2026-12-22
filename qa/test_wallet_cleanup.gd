extends SceneTree
## Ledger retention follows durable endless slot lifetimes, not wallet balance.
var g
var checks:=0
var failures:=0

func _initialize() -> void: call_deferred("run")

func check(ok:bool,label:String) -> void:
	checks+=1
	if not ok:
		failures+=1
		push_error(label)

func make_game():
	var game=load("res://scenes/Main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process(false)
	game.opts["Music"]=false
	game.opts["Sound Effects"]=false
	game.apply_music()
	return game

func write_slot(mode:int,snapshot:Dictionary) -> void:
	var cfg:=ConfigFile.new()
	cfg.set_value("run","snapshot",snapshot)
	assert(cfg.save(g.slot_path(mode))==OK)

func star_copy(item:Dictionary) -> Dictionary:
	return {"kind":"star","p":item.p,"taken":false}

func run() -> void:
	g=make_game()
	for mode in 3: g.remove_run_slot(mode)
	check(g.star_wallet==0 and g.wallet.claims.is_empty(),"Fresh isolated test data")
	# Simulate a crash after the wallet was credited, before the slot update.
	g.choose_difficulty(0)
	g.start_run()
	var easy_id:String=g.wallet_run_id
	var early:Dictionary=g.saved_runs[0].duplicate(true)
	var easy_star:=star_copy(g.pickups[0])
	check(g.collect_pickup(g.pickups[0]),"Credit an easy-run star")
	g.set_screen("home")
	write_slot(0,early)
	# A pre-wallet-ID save is resumable under its legacy mode key.
	g.choose_difficulty(1)
	g.start_run()
	var legacy:Dictionary=g.saved_runs[1].duplicate(true)
	legacy.erase("wallet_run_id")
	legacy.erase("run_claims_counted")
	legacy.erase("combo")
	var legacy_star:=star_copy(g.pickups[0])
	g.set_screen("home")
	g.choose_difficulty(2)
	g.start_run()
	var hard_id:String=g.wallet_run_id
	check(g.collect_pickup(g.pickups[0]),"Third slot claim")
	g.set_screen("home")
	# Install the older legacy snapshot only after normal mode changes have
	# finished, simulating what the previous build left on disk.
	write_slot(1,legacy)
	check(g.wallet.claim(g.wallet.legacy_run_id(1),legacy_star,2)==2,"Legacy claim")
	# Fixture representing an already-used, older wallet with stale runs.
	g.wallet.balance=324
	g.wallet.owned=["Gold","Blue","Green"]
	g.wallet.selected="Green"
	check(g.wallet.claim("older-finished-run",easy_star,2)==2,"Stale prior run")
	check(g.wallet.claim("older-abandoned-level",easy_star,1)==1,"Stale campaign")
	var balance:int=g.star_wallet
	g.queue_free()
	await process_frame
	g=make_game()
	check(g.star_wallet==balance and g.wallet.owned==["Gold","Blue","Green"] and g.wallet.selected=="Green","Migration preserves balance and skins")
	check(g.wallet.claims.size()==3 and g.wallet.claims.has(easy_id) and g.wallet.claims.has(hard_id) and g.wallet.claims.has(g.wallet.legacy_run_id(1)),"Startup prunes only stale IDs")
	var loaded=g.StarWallet.new()
	loaded.load_state()
	check(loaded.claims==g.wallet.claims and loaded.balance==balance and loaded.owned==g.wallet.owned,"Cleanup persisted to existing wallet file")
	g.choose_difficulty(0)
	g.resume_saved_run()
	check(g.pickups[0].taken and g.stars==1 and g.star_wallet==balance,"Older easy snapshot reconciles without credit")
	check(not g.collect_pickup(easy_star) and easy_star.taken and g.star_wallet==balance,"Same star never credited twice")
	# A failed slot replacement cannot discard the old snapshot's claims.
	var slot_tmp:String=ProjectSettings.globalize_path(g.slot_path(0)+".tmp")
	check(DirAccess.make_dir_absolute(slot_tmp)==OK,"Block next slot save")
	g.start_run()
	var new_id:String=g.wallet_run_id
	check(new_id!=easy_id and g.saved_runs[0].wallet_run_id==easy_id and g.wallet.claims.has(easy_id),"Failed save preserves old resumable ID")
	check(g.collect_pickup(g.pickups[0]),"New current run may collect")
	check(g.wallet.claims.size()==4 and g.wallet.claims.has(new_id) and g.wallet.claims.has(easy_id) and g.wallet.claims.has(hard_id) and g.wallet.claims.has(g.wallet.legacy_run_id(1)),"Current and all three saved runs coexist")
	check(DirAccess.remove_absolute(slot_tmp)==OK,"Unblock slot save")
	# Atomic wallet commit failure must leave all previous claims in memory
	# and on disk, even when the slot replacement itself succeeds.
	var wallet_tmp:String=ProjectSettings.globalize_path(g.StarWallet.PATH+".tmp")
	var old_claims:Dictionary=g.wallet.claims.duplicate(true)
	check(DirAccess.make_dir_absolute(wallet_tmp)==OK,"Block wallet cleanup commit")
	g.persist_run()
	check(g.saved_runs[0].wallet_run_id==new_id and g.wallet.claims==old_claims,"Prune failure rolls back all claims")
	loaded=g.StarWallet.new()
	loaded.load_state()
	check(loaded.claims==old_claims,"Prune failure leaves durable wallet unchanged")
	check(DirAccess.remove_absolute(wallet_tmp)==OK,"Unblock wallet cleanup commit")
	check(g.prune_wallet_claims() and not g.wallet.claims.has(easy_id) and g.wallet.claims.has(new_id),"Successful replacement eventually retires old ID")
	balance=g.star_wallet
	g.end_run(false)
	check(not g.saved_runs.has(0) and not g.wallet.claims.has(new_id) and g.star_wallet==balance,"Defeat retires current endless ID after removing slot")
	check(g.wallet.claims.has(hard_id) and g.wallet.claims.has(g.wallet.legacy_run_id(1)),"Other endless records survive")
	g.choose_difficulty(1)
	g.resume_saved_run()
	check(g.pickups[0].taken and g.stars==2 and g.star_wallet==balance,"Legacy snapshot reconciles without credit")
	g.set_screen("home")
	g.start_level(1)
	var campaign_id:String=g.wallet_run_id
	check(g.collect_pickup(g.pickups[0]) and g.wallet.claims.has(campaign_id),"Current campaign retains claims")
	g.set_screen("pause")
	check(g.wallet.claims.has(campaign_id),"Paused campaign retains claims")
	g.set_screen("home")
	check(not g.wallet.claims.has(campaign_id),"Abandoned campaign retires claims")
	g.start_level(1)
	campaign_id=g.wallet_run_id
	check(g.collect_pickup(g.pickups[0]),"Campaign can earn on new run")
	g.tier=g.LEVEL_FLOORS
	g.ground=g.level_stones[-1]
	balance=g.star_wallet
	g.complete_level()
	check(g.state=="level_complete" and not g.wallet.claims.has(campaign_id) and g.star_wallet==balance,"Completed campaign retires only claims")
	# An unreadable/unsupported slot isn't safe to identify. Retain unknown
	# records until the slot can be removed or replaced.
	write_slot(0,{"version":99})
	check(g.wallet.claim("unknown-run",easy_star,1)==1,"Unknown historical claim")
	g.load_run_slots()
	check(g.wallet.claims.has("unknown-run") and g.wallet_unreadable_slots.has(0),"Unreadable slot defers cleanup")
	g.remove_run_slot(0)
	check(not g.wallet.claims.has("unknown-run") and g.wallet.claims.has(hard_id),"Cleanup retries after unreadable slot removed")
	# Affected platform artwork only: same collision span, surface height and
	# moving platform position regardless of which sprite is selected.
	var floating=g.platform(225.0,4,110.0,"stone")
	var left=g.platform(48.0,4,96.0,"stone")
	var right=g.platform(402.0,4,96.0,"stone")
	check(g.platform_art(floating)=="stone-floating" and g.platform_art(left)=="stone" and g.platform_art(right)=="stone-right","Actual platform edges select the right art")
	var y:float=floating.surface_y()
	var span:float=floating.width
	floating.set_horizontal_motion(18.0,4.0,1.0,g.W)
	check(g.platform_art(floating)=="stone-floating" and floating.surface_y()==y and floating.width==span,"Moving ledge artwork does not alter physics")
	check(g.floor_edges["stone-floating"].size()==64 and g.tex["stone-floating"]!=null,"New texture has sampled standing contact profile")
	g.queue_free()
	await process_frame
	print("WALLET CLEANUP QA: %d checks, %d failures; durable lifecycle, legacy slots, failed saves, preserved skins, floating art"%[checks,failures])
	quit(1 if failures>0 else 0)
