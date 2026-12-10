extends SceneTree
var game
var folder: String
func _initialize() -> void:AudioServer.set_bus_mute(0,true);call_deferred("run")
func frames(n: int=3) -> void:
	for i in range(n):await physics_frame
func snap(name: String) -> void:
	game.ui.update_hud_controls();game.ui.queue_redraw();await process_frame;await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder.path_join(name+".png"));print("CAPTURED ",name)
func face(p: Vector3) -> void:
	game.player.look_at(Vector3(p.x,game.player.position.y,p.z),Vector3.UP);game.player.pitch=0;game.player.camera.rotation.x=0
func fresh() -> void:
	game.selected_character="sorcerer";game.start_new();game.state="play";game.world.visible=true;game.ui.show_hud();game.immunity=30;game.player.rotation.y=0;game.player.pitch=0;game.player.camera.rotation=Vector3.ZERO
	for m in game.monsters:m.floor=1
	game.enemy_motion.sync_all();await frames()
func run() -> void:
	folder=OS.get_cmdline_user_args()[0];game=load("res://scripts/game.gd").new();root.add_child(game);await frames()
	game.test_mode=true;game.set_process(false);game.set_physics_process(false);game.game_audio.set_process(false);game.environmental_audio.set_process(false);game.ui.show_touch_controls=true;game.language="en";game.selected_character="sorcerer";game.state="select";game.ui.show_select();await snap("01-five-characters")
	await fresh();game.notice_timer=0;game.sorcerer.blink();game.survival.action_time=.2;await snap("02-sorcerer-blink")
	game.survival.action="idle";game.sorcerer.flash=0;var s=game.map.secret;game.player.position=game.map.world(s.outer)+Vector3(0,.08,1);face(s.door);await frames();await snap("03-secret-archive-entrance")
	game.ui.show_keypad();await snap("04-code-keypad");game.secret_room.enter_code("666999");game.ui.close_keypad();game.secret_room.update(2);game.player.position=game.map.world(s.center)+Vector3(0,.08,4);face(s.book);game.notice_timer=0;await frames();await snap("05-life-book-room")
	game.player.position=s.book+Vector3(.9,.08,0);game.secret_room.update(.1);await snap("06-extra-life-collected")
	var rack=game.world.interior_placements.filter(func(i):return i.kind=="iron_rack")[0];game.player.position=game.world.safe_interior_position(rack.pos+Vector3(-3,.08,1),0);face(rack.pos);game.notice_timer=0;await frames();await snap("07-first-floor-iron-rack")
	game.change_floor(1,game.map.world(Vector3i(3,1,10)));await frames();var lamp=game.additions.lamps[0].node;game.player.position=game.world.safe_interior_position(Vector3(lamp.position.x,.08,lamp.position.z+2.3),1);face(lamp.position);game.player.camera.rotation.x=.5;game.elapsed=2;game.additions.update();game.transition=0;game.notice_timer=0;await snap("08-second-floor-swinging-lamp")
	game.change_floor(2,game.map.world(Vector3i(3,2,10)));await frames();game.worm.reset();var cell=Vector3i.ZERO
	for c in game.map.grids[2]:
		var p: Vector3=game.map.world(Vector3i(c.x,2,c.y))
		if game.worm.landing_clear(p) and game.map.grids[2].has(c+Vector2i(0,1)) and game.map.grids[2].has(c+Vector2i(0,2)):cell=Vector3i(c.x,2,c.y);break
	var room=game.map.rooms[2][0];var center=game.map.world(Vector3i(room.cell.x,2,room.cell.y))
	game.worm.data.pos=center+Vector3(-2,0,-2);game.worm.cooldown=15;game.worm.trail=[];game.worm.draw_parts();game.player.position=game.world.safe_interior_position(center+Vector3(3,.08,4),2);face(game.worm.data.pos+Vector3(0,0,2));game.player.camera.rotation.x=.1;game.notice_timer=0;game.transition=0;game.survival.equipped=false;await snap("09-segmented-worm-and-minimap")
	game.language="zh";game.state="select";game.world.visible=false;game.ui.show_select();await snap("10-chinese-selection")
	game.state="menu";game.game_audio.reset();game.queue_free();await frames(12);quit()
