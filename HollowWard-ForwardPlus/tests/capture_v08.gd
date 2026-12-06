extends SceneTree
var game
var out: String
func _initialize() -> void:AudioServer.set_bus_mute(0,true);call_deferred("run")
func snap(name: String) -> void:
	game.ui.update_hud_controls();game.ui.queue_redraw();await process_frame;await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name+".png"));print("CAPTURED ",name)
func aim(at: Vector3) -> void:
	game.player.look_at(Vector3(at.x,game.player.position.y,at.z),Vector3.UP)
	var delta=at-game.player.camera.global_position;game.player.pitch=atan2(delta.y,Vector2(delta.x,delta.z).length());game.player.camera.rotation.x=game.player.pitch
func run() -> void:
	out=OS.get_cmdline_user_args()[0];game=load("res://scripts/game.gd").new();root.add_child(game);await create_timer(.2).timeout
	game.test_mode=true;game.set_process(false);game.set_physics_process(false);game.environmental_audio.set_process(false);game.language="en";game.ui.show_touch_controls=true
	game.start_new();game.state="play";game.world.visible=true;game.ui.show_hud();game.immunity=999;game.player.rotation.y=0;game.player.camera.rotation=Vector3.ZERO;game.update_monsters(0);game.hound.update(0);game.notice_timer=0;await snap("01-local-centred-minimap")
	game.player.position+=Vector3.FORWARD*7.2;await snap("02-minimap-following-movement")
	game.incidents.activate_gas(game.map.nearest(game.player.position,0));game.incidents.update(.5);game.notice_timer=0;await snap("03-gas-region")
	game.incidents.update(7.8);await snap("04-toxic-vision-loss")
	game.player.position=game.map.world(game.map.entry)+Vector3.UP*.08;game.incidents.update(5);await snap("05-clean-air-recovery")
	game.incidents.reset();game.change_floor(2,game.map.world(Vector3i(33,2,33)));game.incidents.activate_quake();game.transition=0
	for edge in game.incidents.closed_edges:
		var a=game.map.world(game.map.key(edge.a));var b=game.map.world(game.map.key(edge.b));game.player.position=a+Vector3.UP*.08;aim((a+b)*.5+Vector3.UP*.35);game.incidents.visuals.update_shake(29,2);game.notice_timer=0;await snap("06-quake-"+edge.kind)
	game.incidents.reset();game.change_floor(1,game.map.world(Vector3i(33,1,3)));game.transition=0;game.player.rotation.y=PI;game.player.pitch=0;game.player.camera.rotation=Vector3.ZERO;game.hound.position=game.player.position+Vector3.BACK*4;game.hound.update(0);game.update_monsters(0);game.notice_timer=0;await snap("07-passive-hound")
	game.hound.position=game.player.position+Vector3.BACK*.7;game.hound.bite();game.hound.update(0);game.notice_timer=0;await snap("08-hound-grip")
	for character in ["boundary","sayaka","teio"]:
		game.selected_character=character;game.apply_character();game.lives=game.max_lives();game.hound.push_progress=0;game.hound.set_pushing(true);game.hound.update(3.2);await snap("09-"+character+"-push")
	game.language="zh";game.ui.show_hud();game.hound.set_pushing(true);game.hound.update(.4);await snap("10-chinese-push-controls")
	game.hound.release();game.incidents.reset();game.state="menu";game.world.visible=false;game.ui.show_menu();await snap("11-v08-menu")
	game.queue_free();await create_timer(.2).timeout;quit()
