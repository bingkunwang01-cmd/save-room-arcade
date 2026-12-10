extends SceneTree
var game
var out: String
func _initialize() -> void:AudioServer.set_bus_mute(0,true);call_deferred("run")
func frames(n: int=3) -> void:
	for i in range(n):await physics_frame
func snap(name: String) -> void:
	game.ui.update_hud_controls();game.ui.queue_redraw();await process_frame;await RenderingServer.frame_post_draw;root.get_texture().get_image().save_png(out.path_join(name+".png"));print("CAPTURED ",name)
func fresh(character: String="boundary",mode: String="arcade") -> void:
	game.selected_mode=mode;game.selected_character=character;game.start_new();game.state="play";game.world.visible=true;game.ui.show_hud();game.immunity=999;game.player.rotation.y=0;game.player.camera.rotation=Vector3.ZERO;game.player.pitch=0;game.notice_timer=0;game.transition=0
	for m in game.monsters:m.floor=2
	game.enemy_motion.sync_all();await frames()
func face(p: Vector3) -> void:
	game.player.look_at(Vector3(p.x,game.player.position.y,p.z),Vector3.UP);game.player.camera.look_at(p,Vector3.UP);game.player.pitch=game.player.camera.rotation.x
func run() -> void:
	out=OS.get_cmdline_user_args()[0];game=load("res://scripts/game.gd").new();root.add_child(game);await frames();game.test_mode=true;game.set_process(false);game.set_physics_process(false);game.game_audio.set_process(false);game.environmental_audio.set_process(false);game.language="en";game.ui.show_touch_controls=true
	game.ui.show_modes();await snap("01-mode-selection");game.state="select";game.ui.show_select();await snap("02-character-frames")
	await fresh("sorcerer","classic");await snap("03-minimap-and-joystick")
	await fresh();var machine: Vector3=game.arcade.machine.root.position;game.player.position=game.map.world(game.map.entry)+Vector3(-.35,.08,-2.7);face(machine+Vector3.UP*1.15);await frames();await snap("04-entrance-machine")
	game.ui.show_machine();await snap("05-machine-and-odds");game.arcade.pending="empty";game.arcade.finish_spin();await snap("06-empty-result")
	game.arcade.pending="777";game.arcade.finish_spin();await snap("07-jackpot-result");game.ui.close_arcade()
	game.arcade.apply_effect("knife");game.arcade.apply_effect("worm");game.arcade.apply_effect("grape");game.ui.arcade_view.map_screen();await snap("08-three-floor-enemy-map")
	await fresh();game.arcade.apply_effect("knife");var bear=game.arcade.enemies.actors[0];bear.data.floor=0;bear.data.pos=game.player.position+Vector3.FORWARD*3.5;bear.sync();face(bear.data.pos+Vector3.UP*.9);await snap("09-knife-bear")
	game.arcade.status_hit("bleed");await snap("10-bleeding-self-help")
	await fresh("sorcerer");var tentacle=game.arcade.enemies.spawn("tentacle",0,game.player.position+Vector3.FORWARD*1.1);tentacle.sync();tentacle.update(0);face(tentacle.data.pos+Vector3.UP*.8);await snap("11-tentacle-restraint")
	await fresh();game.arcade.status_hit("fire");await snap("12-burning-tap-control")
	await fresh();game.arcade.apply_effect("black");var orb=game.monsters[0];orb.floor=0;orb.pos=game.player.position+Vector3.FORWARD*4;orb.wait=999;game.enemy_motion.sync_all();game.update_monsters(0);face(orb.pos+Vector3.UP*1.3);await snap("13-black-red-eyed-pursuer")
	await fresh();game.arcade.moths=true
	for i in range(2):
		var moth=game.arcade.enemies.spawn("moth",0,game.player.position+Vector3.FORWARD*(3+i*1.1)+Vector3.RIGHT*(float(i)-.5));moth.sync()
	await snap("14-moth-swarms")
	await fresh();game.arcade.apply_effect("bomb");await frames();var bomber=game.arcade.enemies.actors[0];bomber.data.floor=0;bomber.data.pos=game.player.position+Vector3.FORWARD*12;bomber.sync();game.notice_timer=0
	game.arcade.projectiles.throw_bomb(game.player.position+Vector3(2,2,-5),game.player.position+Vector3.FORWARD*5.5,0);game.arcade.projectiles.update(1);face(game.player.position+Vector3.FORWARD*5+Vector3.UP*.1);await snap("15-bomb-green-zone")
	game.arcade.projectiles.update(2.5);await snap("16-bomb-yellow-zone");game.arcade.projectiles.update(2.3);await snap("17-bomb-red-zone")
	await fresh();game.arcade.apply_effect("666");var demon=game.arcade.enemies.actors[0];demon.data.pos=game.player.position+Vector3.FORWARD*5;demon.data.floor=0;demon.sync();face(demon.data.pos+Vector3.UP*1.2);game.notice_timer=0;await snap("18-curse-demon-no-books")
	await fresh("sorcerer");game.arcade.apply_effect("777");game.caught(game.monsters[0]);game.skills.physics_down(.3);await snap("19-jackpot-one-second-recovery")
	await fresh();game.language="zh";game.ui.show_machine();await snap("20-chinese-machine")
	game.state="menu";game.arcade.enemies.clear();game.arcade.projectiles.clear();game.queue_free();await frames(12);quit()
