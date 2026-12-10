extends SceneTree
var game
var output: String
var frames_dir: String
var number=0
func _initialize() -> void:AudioServer.set_bus_mute(0,true);call_deferred("run")
func frames(n: int=3) -> void:
	for i in range(n):await physics_frame
func face(p: Vector3) -> void:
	game.player.look_at(Vector3(p.x,game.player.position.y,p.z),Vector3.UP);game.player.camera.look_at(p,Vector3.UP);game.player.pitch=game.player.camera.rotation.x
func record(seconds: float,label: String="",at: float=.1) -> void:
	for i in range(ceili(seconds*20)):
		var dt=.05;game.elapsed+=dt;game.skills.update(dt);game.sorcerer.update(dt);game.survival.update(dt);game.hound.update(dt)
		if game.vault_system.active:game.vault_system.physics_step(dt)
		game.ui.update_hud_controls();game.ui.queue_redraw();await process_frame;await RenderingServer.frame_post_draw
		var picture=root.get_texture().get_image();picture.save_png(frames_dir.path_join("%04d.png"%number));number+=1
		if not label.is_empty() and i==floori(at*20):picture.save_png(output.path_join(label+".png"));print("CAPTURED ",label)
func fresh() -> void:
	game.selected_character="sorcerer";game.start_new();game.state="play";game.world.visible=true;game.ui.show_hud();game.immunity=999;game.player.rotation.y=0;game.player.camera.rotation=Vector3.ZERO;game.player.pitch=0;game.notice_timer=0
	for m in game.monsters:m.floor=2
	game.enemy_motion.sync_all();await frames()
func run() -> void:
	output=OS.get_cmdline_user_args()[0];frames_dir=OS.get_cmdline_user_args()[1]
	game=load("res://scripts/game.gd").new();root.add_child(game);await frames();game.test_mode=true;game.set_process(false);game.set_physics_process(false);game.game_audio.set_process(false);game.environmental_audio.set_process(false);game.language="en";game.ui.show_touch_controls=true
	await fresh();await record(.4);game.survival.fire();await record(.45,"01-fire",0)
	game.survival.reload_weapon();await record(1.8,"02-reload",.7);game.survival.toggle_weapon();await record(.65,"03-stow",.35);game.survival.toggle_weapon();await record(.65,"04-draw",.2)
	game.sorcerer.blink();await record(.6,"05-blink",.2)
	await fresh();var board=game.map.barriers.filter(func(b):return b.cell.y==0)[0];var axis=Vector3.RIGHT if board.along_x else Vector3.BACK;var p: Vector3=game.map.world(board.cell)
	game.player.position=p-axis*1.8+Vector3.UP*.08;face(p+Vector3.UP*1.1);await frames();await record(.3)
	print("KICK INTERACTION ",game.survival.interact());await record(.2,"06-kick-prepare",.05);await record(.23,"07-kick-impact",.1);await record(.65,"08-kick-retract",.05)
	game.change_floor(2,game.map.vaults[0].pos);game.worm.data.pos=game.map.world(Vector3i(3,2,10));game.transition=0;game.notice_timer=0;await frames();var item=game.map.vaults[0]
	for m in game.monsters:m.floor=0
	game.enemy_motion.sync_all();game.player.position=item.pos-item.axis*2.1+Vector3.UP*.08;game.player.velocity=Vector3.ZERO;face(item.pos+Vector3.UP*.8);await frames();await record(.3)
	print("VAULT INTERACTION ",game.survival.interact());await record(.4,"09-vault-hands-brace",.2);await record(1.1,"10-vault-landing",.4)
	game.change_floor(1,game.map.world(Vector3i(33,1,3)));game.transition=0;game.notice_timer=0;game.player.rotation.y=PI;game.player.pitch=0;game.player.camera.rotation=Vector3.ZERO;game.survival.action="idle";await frames()
	game.hound.position=game.player.position+Vector3.BACK*.7;game.hound.bite();game.notice_timer=0;await record(.65,"11-hound-robe-grip",.35)
	game.hound.set_pushing(true);await record(3,"12-push-contact",2.1);await record(3.15,"13-push-off",2.4);await record(.8,"14-hound-release",.1)
	game.state="menu";game.game_audio.reset();game.queue_free();await frames(12);print("PREVIEW ",number," engine-rendered frames");quit()
