extends SceneTree
var game
var out: String
func _initialize() -> void:AudioServer.set_bus_mute(0,true);call_deferred("run")
func snap(name: String) -> void:
	game.ui.update_hud_controls();game.ui.queue_redraw();await process_frame;await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name+".png"));print("CAPTURED ",name)
func advance(seconds: float) -> void:
	for i in range(ceili(seconds*60)):
		await physics_frame;var dt=1.0/60;game.elapsed+=dt;game.skills.update(dt);game.survival.update(dt);game.hound.update(dt);game.game_audio._process(dt)
		if game.skills.fallen:game.skills.physics_down(dt)
func fresh(character: String) -> void:
	game.selected_character=character;game.start_new();game.state="play";game.world.visible=true;game.ui.show_hud();game.immunity=12;game.player.rotation.y=0;game.player.camera.rotation=Vector3.ZERO;game.notice_timer=0
	for m in game.monsters:m.floor=2
	game.enemy_motion.sync_all();game.update_monsters(0);game.hound.update(0);await process_frame
func run() -> void:
	out=OS.get_cmdline_user_args()[0];game=load("res://scripts/game.gd").new();root.add_child(game);await create_timer(.2).timeout
	game.test_mode=true;game.set_process(false);game.set_physics_process(false);game.environmental_audio.set_process(false);game.game_audio.set_process(false);game.language="en";game.ui.show_touch_controls=true
	game.selected_character="hai";game.state="select";game.ui.show_select();await snap("01-four-character-selection")
	await fresh("hai");await snap("02-hai-unarmed")
	game.skills.guard();await advance(.2);await snap("03-hai-guard");await advance(.4);await snap("04-hai-braced-guard")
	await fresh("teio");game.skills.run_skill();game.player.move_stick=Vector2(0,-1);game.set_physics_process(true);await advance(.6);await snap("05-teio-running");await advance(.28);await snap("06-teio-running-alternate");game.set_physics_process(false);game.player.move_stick=Vector2.ZERO
	await fresh("hai");var orb=game.monsters[0];orb.floor=0;orb.pos=game.player.position+Vector3.FORWARD*1.25;game.enemy_motion.sync_all();await physics_frame;game.caught(orb);await advance(.35);game.update_monsters(0);game.notice_timer=0;await snap("07-hai-counter-and-fall")
	game.skills.set_recovering(true);await advance(3);await snap("08-hai-getting-up");await advance(3.1);await snap("09-hai-standing-again")
	await fresh("hai");await advance(10.2);game.player.position+=Vector3.FORWARD*4;await advance(.5);game.skills.rewind_position();await advance(.12);await snap("10-hai-rewind");await advance(.3);await snap("11-hai-rewind-return")
	await fresh("hai");orb=game.monsters[0];orb.floor=0
	for cell in game.map.grids[0]:
		var p: Vector3=game.map.world(Vector3i(cell.x,0,cell.y));var head=p+Vector3.UP*1.3
		if p.distance_to(game.player.position)<6 or p.distance_to(game.player.position)>20 or game.player.camera.is_position_behind(head):continue
		var screen=game.player.camera.unproject_position(head)
		if not Rect2(240,210,650,320).has_point(screen):continue
		if not game.threats.point_observed(head):orb.pos=p;break
	game.enemy_motion.sync_all();game.update_monsters(0);game.skills.walking_time=11.9;game.player.walking=true;game.skills.update(.12);game.player.walking=false;await advance(.35);await snap("12-hai-clap-xray")
	for character in ["boundary","sayaka","teio","hai"]:
		await fresh(character);game.change_floor(1,game.map.world(Vector3i(33,1,3)));game.transition=0;game.player.rotation.y=PI;game.player.camera.rotation=Vector3.ZERO;game.hound.position=game.player.position+Vector3.BACK*.7;game.hound.bite();await advance(.1);game.notice_timer=0
		if character=="boundary":await snap("13-hound-lunge")
		await advance(.35);await snap("14-"+character+"-hound-sleeve-grip");game.hound.set_pushing(true);await advance(2.2);await snap("15-"+character+"-hound-push")
		if character=="boundary":
			await advance(3.9);await snap("16-hound-release");await advance(.36);await snap("17-hound-recoil")
	game.hound.release("floor");game.skills.reset();game.state="settings";game.previous_screen="pause";game.ui.show_settings();await snap("18-independent-bgm-volume")
	game.state="menu";game.world.visible=false;game.hound.visible=false;game.ui.show_menu();await snap("19-v09-main-menu")
	game.queue_free();await create_timer(.3).timeout;quit()
