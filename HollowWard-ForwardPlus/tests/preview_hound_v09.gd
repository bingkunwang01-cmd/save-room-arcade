extends SceneTree
var game
func _initialize() -> void:AudioServer.set_bus_mute(0,true);call_deferred("run")
func run() -> void:
	var folder=OS.get_cmdline_user_args()[0];game=load("res://scripts/game.gd").new();root.add_child(game);await create_timer(.2).timeout
	game.test_mode=true;game.set_process(false);game.set_physics_process(false);game.environmental_audio.set_process(false);game.game_audio.set_process(false);game.language="en";game.ui.show_touch_controls=true
	game.selected_character="boundary";game.start_new();game.state="play";game.world.visible=true;game.ui.show_hud();game.immunity=0
	game.change_floor(1,game.map.world(Vector3i(33,1,3)));game.transition=0;game.player.rotation.y=PI;game.player.camera.rotation=Vector3.ZERO;game.hound.position=game.player.position+Vector3.BACK*.7
	game.hound.bite();game.notice_timer=0
	for frame in range(172):
		var dt=.05;game.elapsed+=dt
		if frame==12:game.hound.set_pushing(true)
		game.skills.update(dt);game.survival.update(dt);game.hound.update(dt);game.ui.update_hud_controls();game.ui.queue_redraw();await process_frame;await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(folder.path_join("%04d.png"%frame))
	game.queue_free();await create_timer(.3).timeout;print("PREVIEW 172 engine-rendered frames");quit()
