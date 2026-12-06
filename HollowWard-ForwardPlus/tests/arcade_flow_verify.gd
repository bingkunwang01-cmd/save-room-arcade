extends SceneTree
var game
var failures: Array=[]
func _initialize() -> void:call_deferred("run")
func check(ok: bool,label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:failures.append(label)
func frames(n: int=3) -> void:
	for i in range(n):await physics_frame
func mouse(b: Button,pressed: bool) -> void:
	var e=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.position=b.get_global_rect().get_center();e.pressed=pressed;e.device=InputEvent.DEVICE_ID_EMULATION;root.push_input(e,true)
func find_button(text: String) -> Button:
	for node in game.ui.panel.get_children():
		if node is Button and node.text==text:return node
	return null
func fresh(character: String="boundary") -> void:
	game.selected_mode="arcade";game.selected_character=character;game.start_new();game.state="play";game.world.visible=true;game.ui.show_hud();game.immunity=999;game.player.rotation.y=0;game.player.camera.rotation=Vector3.ZERO
	for m in game.monsters:m.floor=2
	game.enemy_motion.sync_all();await frames()
func save_continue() -> void:
	game.test_mode=false;game.save_run();game.test_mode=true;game.continue_run();await frames()
func run() -> void:
	game=load("res://scripts/game.gd").new();root.add_child(game);await process_frame;game.test_mode=true;game.set_process(false);game.set_physics_process(false);game.game_audio.set_process(false);game.save_path="user://arcade-flow-verification.json";game.erase_run();game.menu()
	var enter=find_button("ENTER THE HOSPITAL");mouse(enter,true);mouse(enter,false);await frames();check(game.state=="mode","The native menu input opens mode selection")
	var mode=find_button("PLAY ARCADE");mouse(mode,true);mouse(mode,false);await frames();check(game.state=="select" and game.selected_mode=="arcade","The real mode button selects arcade before character choice")
	await fresh();game.ui.show_machine();var spin=find_button("SPIN");mouse(spin,true);mouse(spin,false);await frames();check(game.arcade.credits==2 and not game.arcade.pending.is_empty(),"The real native spin button consumes exactly one credit and starts one draw")
	game.ui.close_arcade();check(game.state=="play" and not game.arcade.pending.is_empty(),"Leaving the machine preserves its already committed draw")
	await save_continue();var pending=game.arcade.pending;game.arcade.update(3);check(game.arcade.pending.is_empty() and game.arcade.last_result==pending,"An interrupted real UI draw completes with its saved outcome")
	await fresh("sorcerer");game.arcade.apply_effect("cherry");game.arcade.apply_effect("diamond");game.arcade.apply_effect("pear");game.sorcerer.blink();game.arcade.update(12);game.arcade.shields=7;await save_continue()
	check(is_equal_approx(game.arcade.cherry_left,588) and game.arcade.diamond and game.arcade.shields==7 and is_equal_approx(game.player.arcade_multiplier,2.5),"A timed speed prize, permanent diamond, remaining shield charges and their combined movement survive saving")
	game.state="pause";game.arcade.update(60);check(game.arcade.cherry_left==588,"Pausing does not consume active arcade prize durations")
	await fresh("sorcerer");game.arcade.status_hit("bleed");game.arcade.bandage_held=true;game.arcade.update(4);game.arcade.status_hit("root");game.arcade.break_held=true;game.arcade.update(1);game.arcade.status_hit("fire");await save_continue()
	check(game.arcade.bleeding and game.arcade.bandage_progress==5 and game.arcade.rooted and game.arcade.break_progress==1 and game.arcade.burning,"Continuation restores injuries and partially earned self-help progress")
	check(not game.arcade.bandage_held and not game.arcade.break_held,"Continuation never restores a finger or keyboard key as stuck held")
	await fresh("sorcerer");game.arcade.apply_effect("777");game.caught(game.monsters[0]);game.skills.set_recovering(true);game.skills.update(.4);await save_continue()
	check(game.arcade.jackpot and game.arcade.jackpot_fall_used and game.skills.fallen and is_equal_approx(game.skills.recovery,.4),"Jackpot's used first-knockdown flag and partial one-second recovery persist together")
	await fresh();game.arcade.projectiles.fireball(game.player.position+Vector3(1,1,-5),Vector3.BACK,1);game.arcade.projectiles.throw_bomb(game.player.position+Vector3(1,2,-5),game.player.position+Vector3.FORWARD*7,1);game.arcade.projectiles.update(1.7);var saved: Array=game.arcade.projectiles.serialize();await save_continue()
	check(game.arcade.projectiles.items.size()==saved.size() and game.arcade.projectiles.items.size()==2 and is_equal_approx(game.arcade.projectiles.items[1].age,1.7),"An active fireball and a landed bomb resume with their saved flight and fuse times")
	if game.arcade.projectiles.items.size()==2:
		var bomb=game.arcade.projectiles.items[1];check(not bomb.node.visible and not bomb.ring.visible and not bomb.fill.visible,"Off-floor saved bombs restore without leaking their blast circle into the current floor")
		check(bomb.node.position==bomb.pos,"A restored projectile appears immediately at its saved position")
		game.state="pause";game.arcade.update(30);check(is_equal_approx(bomb.age,1.7),"Pausing freezes the bomb fuse")
	await fresh();game.arcade.apply_effect("666");game.monsters[0].floor=0;game.monsters[0].pos=game.player.position+Vector3.FORWARD*3;game.player.camera.look_at(game.monsters[0].pos+Vector3.UP*1.3,Vector3.UP);game.survival.loaded=true;game.survival.fire()
	check(game.monsters[0].flee==0 and is_inf(game.worm.shot_distance(Vector3.ZERO,Vector3.FORWARD,32)) and is_inf(game.hound.shot_distance(Vector3.ZERO,Vector3.FORWARD,32)),"Hidden original enemies cannot still be hit after the curse removes them")
	await fresh();game.arcade.apply_effect("666");var demon=game.arcade.enemies.actors[0];var vent=game.map.vents[0];var c: Vector2i=vent.cells[1];var mouth=vent.mouths[0]
	game.player.set_crouched(true);game.player.position=game.map.world(Vector3i(c.x,0,c.y))+Vector3.UP*.08;game.survival.hidden_kind="vent";game.survival.hidden_id=vent.id
	demon.data.pos=game.map.world(Vector3i(mouth.outer.x,0,mouth.outer.y));demon.data.floor=0;demon.data.repath=0;demon.attack_cd=999;demon.sync();await frames()
	for i in range(300):
		demon.update(1.0/30);await physics_frame
		if demon.data.pos.distance_to(game.player.position)<.6:break
	var cell: Vector3i=game.map.cell_at(demon.data.pos,0)
	check(game.map.vent_cells[0].has(Vector2i(cell.x,cell.z)) and demon.data.pos.distance_to(game.player.position)<.7 and demon.data.sprite.scale.y<.5,"The demon physically crawls into the player's vent through its actual entrance")
	demon.attack_cd=0;demon.update(0);check(game.state=="death" and game.survival.hidden_kind=="","A vent cannot prevent a demon capture")
	await fresh();game.arcade.apply_effect("666");demon=game.arcade.enemies.actors[0];var stair=game.map.stairs[0];game.player.position=game.map.world(stair.a);demon.data.floor=stair.b.y;demon.data.pos=game.map.world(stair.b);demon.data.repath=0;demon.attack_cd=999;demon.sync()
	for i in range(100):
		demon.update(.1)
		if demon.data.floor==game.floor_index:break
	check(demon.data.floor==game.floor_index,"The cursed demon follows the player across a real inter-floor stair connection")
	await fresh("teio");game.arcade.apply_effect("777");game.caught(game.monsters[0]);check(game.skills.fallen and game.player.crouched,"The jackpot's only knockdown can lower Teio's otherwise non-crouching capsule")
	game.skills.set_recovering(true);game.skills.update(1.01);check(not game.skills.fallen and not game.player.crouched and game.player.capsule.height>1.5,"Teio returns to her normal standing capsule after one second of jackpot recovery")
	game.state="menu";game.arcade.enemies.clear();game.arcade.projectiles.clear();game.erase_run();game.queue_free();await frames(12);print("ARCADE FLOW COMPLETE: ",failures.size()," failures");quit(0 if failures.is_empty() else 1)
