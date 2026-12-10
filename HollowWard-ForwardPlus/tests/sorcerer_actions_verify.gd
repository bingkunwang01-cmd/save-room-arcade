extends SceneTree
var game
var failures: Array=[]
func _initialize() -> void:call_deferred("run")
func check(ok: bool,label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:failures.append(label)
func frames(n: int=3) -> void:
	for i in range(n):await physics_frame
func aim(p: Vector3) -> void:
	game.player.look_at(Vector3(p.x,game.player.position.y,p.z),Vector3.UP);game.player.camera.look_at(p,Vector3.UP);game.player.pitch=game.player.camera.rotation.x
func touch(b: Button,pressed: bool) -> void:
	var e=InputEventScreenTouch.new();e.index=8;e.position=b.get_global_rect().get_center();e.pressed=pressed;root.push_input(e,true)
func fresh() -> void:
	game.selected_character="sorcerer";game.start_new();game.state="play";game.world.visible=true;game.ui.show_hud();game.immunity=999;game.player.rotation.y=0;game.player.camera.rotation=Vector3.ZERO;game.player.pitch=0
	for m in game.monsters:m.floor=2
	game.enemy_motion.sync_all();await frames()
func run() -> void:
	game=load("res://scripts/game.gd").new();root.add_child(game);await process_frame;game.test_mode=true;game.set_process(false);game.set_physics_process(false);game.game_audio.set_process(false)
	await fresh()
	for pair in [[game.ui.kick_sheets,"kick_sorcerer.png"],[game.ui.vault_sheets,"vault_sorcerer.png"],[game.ui.grip_sheets,"hound_grip_sorcerer.png"],[game.ui.push_sheets,"push_sorcerer.png"]]:
		check(pair[0].has("sorcerer") and pair[0].sorcerer.resource_path.ends_with(pair[1]) and pair[0].sorcerer!=pair[0].boundary,"Sorcerer uses its own "+pair[1]+" rather than Boundary's atlas")
	var board=game.map.barriers.filter(func(b):return b.cell.y==0)[0];var axis=Vector3.RIGHT if board.along_x else Vector3.BACK;var center: Vector3=game.map.world(board.cell)
	game.player.position=center-axis*1.8+Vector3.UP*.08;aim(center+Vector3.UP*1.1);await frames();game.ui.update_hud_controls()
	check(game.ui.interact_button.visible and game.ui.interact_button.text=="KICK BOARDS","Sorcerer sees the real board interaction from its shorter viewpoint")
	var ammo=game.survival.reserve;touch(game.ui.interact_button,true);touch(game.ui.interact_button,false)
	check(game.survival.action=="kick" and game.survival.kick_target==board.id,"A real touch press starts Sorcerer's kick")
	game.survival.update(.2);check(not game.survival.broken.has(board.id),"Board remains solid during the kick's preparation")
	game.survival.update(.1);check(game.survival.broken.has(board.id) and not game.world.feature_nodes.has("board_%d"%board.id),"Extended kick applies its actual impact and removes the board collision")
	game.survival.update(.39);check(game.survival.action=="idle" and game.survival.reserve==ammo,"Kick retracts and returns to idle without spending ammunition")
	game.change_floor(2,game.map.vaults[0].pos);game.worm.data.pos=game.map.world(Vector3i(3,2,10));await frames()
	var item=game.map.vaults[0];game.player.position=item.pos-item.axis*2.1+Vector3.UP*.08;game.player.velocity=Vector3.ZERO;aim(item.pos+Vector3.UP*.8);await frames();game.ui.update_hud_controls();touch(game.ui.interact_button,true);touch(game.ui.interact_button,false)
	check(game.vault_system.active and game.survival.action=="vault" and is_equal_approx(game.player.camera.position.y,1.42),"Touching VAULT starts Sorcerer's own hand action at its correct eye height")
	var elevated=false
	for i in range(70):
		game.vault_system.physics_step(1.0/60)
		if game.player.position.y>1:elevated=true
	check(elevated and not game.vault_system.active and (game.player.position-item.pos).dot(item.axis)>2.1,"Sorcerer's actual capsule clears the obstacle and lands on the opposite side")
	check(is_equal_approx(game.player.camera.position.y,1.42) and is_equal_approx(game.player.capsule.height,1.52),"Vault landing preserves Sorcerer's shorter camera and body")
	game.change_floor(1,game.map.world(Vector3i(33,1,3)));game.survival.action="idle";game.hound.position=game.player.position+Vector3.FORWARD*.7;await frames()
	var life=game.lives;check(game.hound.bite(),"Hound can start Sorcerer's distinct robe-sleeve grab")
	game.hound.update(.4);var pose=game.ui.hound_pose("sorcerer")
	check(pose.sheet==game.ui.grip_sheets.sorcerer and not game.hound.sprite.visible,"The dedicated grab atlas replaces the world dog without duplicate sprites")
	game.ui.update_hud_controls();touch(game.ui.push_button,true);game.hound.update(2.2);pose=game.ui.hound_pose("sorcerer")
	check(game.hound.attached and game.hound.push_progress>2 and pose.sheet==game.ui.push_sheets.sorcerer,"Holding PUSH displays the dedicated contacted pushing sequence")
	touch(game.ui.push_button,false);game.hound.update(.5);var earned=game.hound.push_progress;check(is_equal_approx(earned,2.2) and game.hound.attached,"Releasing PUSH pauses progress without detaching the hound")
	touch(game.ui.push_button,true);game.hound.update(3.9);touch(game.ui.push_button,false);pose=game.ui.hound_pose("sorcerer")
	check(not game.hound.attached and game.hound.release_left>0 and pose.sheet==game.ui.grip_sheets.sorcerer and pose.frame==4,"Six held seconds release the sleeve and start Sorcerer's own recoil frames")
	game.hound.update(.36);pose=game.ui.hound_pose("sorcerer");check(pose.frame==5 and not game.hound.sprite.visible,"The final recoil frame keeps the world sprite hidden until the foreground ends")
	game.hound.update(.35);game.hound.sync();game.survival.update(.8)
	check(game.hound.sprite.visible and game.hound.release_left==0 and game.hound.cooldown>29 and game.lives==life,"Completed push returns to the retreating world hound without damage")
	game.survival.action="idle";game.survival.loaded=true;game.survival.equipped=true;check(game.survival.fire(),"Sorcerer's existing firing animation remains available after interaction")
	game.survival.update(.4);check(game.survival.reload_weapon(),"Sorcerer can reload after firing")
	game.survival.update(1.7);game.survival.toggle_weapon();game.survival.update(.6);check(not game.survival.equipped,"Sorcerer's stowing animation finishes with the gun put away")
	game.survival.toggle_weapon();game.survival.update(.6);check(game.survival.equipped,"Sorcerer's drawing animation restores the weapon")
	game.state="menu";game.queue_free();await frames(12);print("SORCERER ACTIONS COMPLETE: ",failures.size()," failures");quit(0 if failures.is_empty() else 1)
