extends SceneTree
func _initialize() -> void: call_deferred("run")

func make_game():
	var g=load("res://scenes/Main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	g.opts["Music"]=false
	g.opts["Sound Effects"]=false
	g.apply_music()
	return g

func run() -> void:
	var g=make_game()
	for i in 3: g.remove_run_slot(i)
	assert(g.star_wallet==0 and g.wallet.selected=="Gold" and g.wallet.owned==["Gold"],"Default wallet and Gold")
	g.start_run()
	var run_id:String=g.wallet_run_id
	var a=g.ground
	g.p.x=a.position.x
	g.land(a)
	assert(g.combo==1)
	g.land(a)
	assert(g.combo==2)
	g.land(a)
	assert(g.combo==3)
	var start_snapshot:Dictionary=g.saved_runs[0].duplicate(true)
	var star:Dictionary=g.pickups[0]
	assert(g.collect_pickup(star))
	assert(g.stars==2 and g.star_wallet==2 and star.taken)
	assert(not g.collect_pickup(star) and g.star_wallet==2)
	# Spring arrivals and spring platforms are neutral, even with off-center landings.
	g.spring_flight=true
	g.p.x=a.position.x+20
	g.land(a)
	assert(g.combo==3)
	var spring_platform=g.platform(225.0,5,70.0,"spring")
	g.p.x=spring_platform.position.x
	g.land(spring_platform)
	assert(g.combo==3)
	g.land(a)
	assert(g.combo==0)
	g.p.x=a.position.x
	g.land(a)
	g.land(a)
	assert(g.combo==2)
	g.hit_feedback()
	assert(g.combo==0)
	# Old run snapshot restored after wallet commit. Reconcile credit, never award it again.
	var cfg:=ConfigFile.new()
	cfg.set_value("run","snapshot",start_snapshot)
	assert(cfg.save(g.slot_path(0))==OK)
	g.load_run_slots()
	g.resume_saved_run()
	assert(g.wallet_run_id==run_id and g.combo==3 and g.stars==2 and g.pickups[0].taken and g.star_wallet==2)
	assert(not g.collect_pickup(g.pickups[0]) and g.star_wallet==2)
	# Pending persisted pickup not yet in snapshot is deduplicated even if re-created.
	var next_star:Dictionary={"p":Vector2(78,-10000),"kind":"star","taken":false}
	assert(g.collect_pickup(next_star))
	var recreated:Dictionary={"p":Vector2(78,-10000),"kind":"star","taken":false}
	assert(not g.collect_pickup(recreated) and recreated.taken and g.star_wallet==4 and g.stars==4)
	# A new run must get independent claim identity, while wallet persists across difficulties.
	g.set_screen("home")
	g.choose_difficulty(1)
	g.start_run()
	assert(g.wallet_run_id!=run_id and g.combo==0 and g.star_wallet==4)
	assert(g.collect_pickup(g.pickups[0]) and g.star_wallet==5)
	# Real earning reaches prices without editing global wallet values.
	for i in 420:
		var item:Dictionary={"p":Vector2(44,float(-30000-i*100)),"kind":"star","taken":false}
		assert(g.collect_pickup(item))
	assert(g.star_wallet==425)
	g.set_screen("home")
	g.buttons.Skins.pressed.emit()
	assert(g.state=="skins" and g.buttons.has("SkinGold") and g.buttons.has("SkinBlue") and g.buttons.has("SkinGreen") and g.buttons.has("SkinPurple"))
	g.buttons.SkinBlue.pressed.emit()
	assert(g.star_wallet==375 and g.wallet.selected=="Blue" and "Blue" in g.wallet.owned)
	g.choose_skin("Blue")
	assert(g.star_wallet==375)
	g.buttons.SkinGreen.pressed.emit()
	assert(g.star_wallet==255 and g.wallet.selected=="Green")
	g.buttons.SkinPurple.pressed.emit()
	assert(g.star_wallet==5 and g.wallet.selected=="Purple")
	g.buttons.SkinGold.pressed.emit()
	assert(g.star_wallet==5 and g.wallet.selected=="Gold")
	g.buttons.SkinBlue.pressed.emit()
	assert(g.star_wallet==5 and g.wallet.selected=="Blue")
	assert(g.skin_tint()!=Color.WHITE)
	g.buttons.Back.pressed.emit()
	assert(g.state=="home")
	# Legacy slot with no new keys remains readable and old stars aren't re-credited.
	g.choose_difficulty(1)
	var old:Dictionary=g.saved_runs[1].duplicate(true)
	old.erase("combo")
	old.erase("wallet_run_id")
	old.erase("run_claims_counted")
	cfg.set_value("run","snapshot",old)
	assert(cfg.save(g.slot_path(1))==OK)
	g.queue_free()
	await process_frame
	g=make_game()
	g.choose_difficulty(1)
	assert(g.star_wallet==5 and g.wallet.selected=="Blue" and g.wallet.owned.size()==4)
	assert(g.saved_runs.has(1))
	g.resume_saved_run()
	assert(g.combo==0 and g.wallet_run_id=="legacy-mode-1" and g.stars==int(old.stars) and g.star_wallet==5)
	# Insufficient balance cannot purchase an unowned skin or change selected state.
	var isolated=g.StarWallet.new()
	assert(isolated.balance==0)
	assert(isolated.choose("Blue")=="Need 50 more stars." and isolated.balance==0 and isolated.selected=="Gold")
	g.queue_free()
	await process_frame
	print("COMBO WALLET PASS: combo/normal/hit/spring behavior, x2 pickup credit, older-slot crash recovery, duplicate identity, independent modes, four skins, price/double-buy/insufficient funds, legacy save and relaunch")
	quit()
