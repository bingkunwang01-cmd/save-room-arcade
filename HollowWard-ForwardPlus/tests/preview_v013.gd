extends SceneTree
var game
var folder: String
var count=0
func _initialize() -> void:AudioServer.set_bus_mute(0,true);call_deferred("run")
func frames(n: int=3) -> void:
	for i in range(n):await physics_frame
func fresh() -> void:
	game.selected_mode="arcade";game.selected_character="boundary";game.start_new();game.state="play";game.world.visible=true;game.ui.show_hud();game.immunity=999;game.player.rotation.y=0;game.player.pitch=0;game.player.camera.rotation=Vector3.ZERO;game.transition=0;game.notice_timer=0
	for m in game.monsters:m.floor=2
	game.enemy_motion.sync_all();await frames()
func record(seconds: float) -> void:
	for i in range(ceili(seconds*20)):
		game._process(.05);game.ui.queue_redraw();await process_frame;await RenderingServer.frame_post_draw;root.get_texture().get_image().save_png(folder.path_join("%04d.png"%count));count+=1
func choose_seed(outcome: String) -> void:
	for value in range(1,20000):
		var random=RandomNumberGenerator.new();random.seed=value
		if game.arcade.outcome_for(random.randi_range(0,9999))==outcome:game.arcade.rng.seed=value;return
func face(p: Vector3) -> void:
	game.player.look_at(Vector3(p.x,game.player.position.y,p.z),Vector3.UP);game.player.camera.look_at(p,Vector3.UP);game.player.pitch=game.player.camera.rotation.x
func run() -> void:
	folder=OS.get_cmdline_user_args()[0];game=load("res://scripts/game.gd").new();root.add_child(game);await frames();game.test_mode=true;game.set_process(false);game.set_physics_process(false);game.game_audio.set_process(false);game.environmental_audio.set_process(false);game.ui.show_touch_controls=true;game.language="en"
	await fresh();game.ui.show_machine();choose_seed("strawberry");game.arcade.spin();await record(3.1);choose_seed("empty");game.arcade.spin();await record(3.1)
	await fresh();game.arcade.apply_effect("bomb");await frames();var bomber=game.arcade.enemies.actors[0];bomber.data.pos=game.player.position+Vector3.FORWARD*12;bomber.data.floor=0;bomber.data.wait=9;bomber.sync();game.arcade.projectiles.throw_bomb(game.player.position+Vector3(2,2,-5),game.player.position+Vector3.FORWARD*5.5,0);face(game.player.position+Vector3.FORWARD*5.2+Vector3.UP*.1);game.notice_timer=0;await record(6.1)
	await fresh();game.arcade.apply_effect("666");var demon=game.arcade.enemies.actors[0];demon.data.pos=game.player.position+Vector3.FORWARD*10;demon.data.floor=0;demon.sync();face(demon.data.pos+Vector3.UP*1.2);game.notice_timer=0;await record(3)
	game.state="menu";game.arcade.enemies.clear();game.arcade.projectiles.clear();game.queue_free();await frames(12);print("PREVIEW ",count," actual engine frames");quit()
