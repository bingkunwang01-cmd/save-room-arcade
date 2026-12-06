extends SceneTree
var game
var out=""
var video_folder=""
var frame_index=0
var models: Array=[]
func _initialize() -> void:call_deferred("run")
func frames(n: int=4) -> void:
	for i in range(n):await process_frame
func snap(name: String) -> void:
	game.ui.update_hud_controls();game.ui.queue_redraw();await frames();await RenderingServer.frame_post_draw;root.get_texture().get_image().save_png(out.path_join(name+".png"));print("CAPTURED ",name)
func fresh(mode: String="classic") -> void:
	models=[];game.selected_character="sayaka";game.selected_mode=mode;game.start_new();game.state="play";game.world.visible=true;game.ui.show_hud();game.immunity=999;game.player.rotation.y=0;game.player.pitch=0;game.player.camera.rotation=Vector3.ZERO;game.transition=0;game.notice_timer=0
	for m in game.monsters:m.floor=2
	game.enemy_motion.sync_all();await frames()
func face(p: Vector3) -> void:game.player.camera.look_at(p,Vector3.UP);game.player.pitch=game.player.camera.rotation.x
func touch(b: Button) -> void:
	var point=b.get_global_rect().get_center()
	for pressed in [true,false]:
		var e=InputEventScreenTouch.new();e.index=6;e.position=point;e.pressed=pressed;root.push_input(e,true)
func model(kind: String,offset: Vector3=Vector3(0,.95,-1.25)) -> Node3D:
	var node=game.world.pickups.make(kind);game.world.add_child(node);node.position=game.player.position+offset;node.rotation=Vector3(.38,.35,-.08);models.append(node);return node
func place_enemy(distance: float=7):
	var m=game.monsters[0];m.floor=0;m.pos=game.player.position+Vector3.FORWARD*distance;m.pos.y=0;m.wait=0;m.repath=0;game.update_monsters(0);return m
func record(seconds: float,walk: bool=false) -> void:
	for i in range(ceili(seconds*20)):
		game._process(.05)
		if walk:game.player.step(.05)
		for node in models:
			if is_instance_valid(node):node.rotation.y+=.018
		game.ui.queue_redraw();await process_frame;await RenderingServer.frame_post_draw;root.get_texture().get_image().save_png(video_folder.path_join("%04d.png"%frame_index));frame_index+=1
func run() -> void:
	out=OS.get_cmdline_user_args()[0];video_folder=OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size()>1 else ""
	game=load("res://scripts/game.gd").new();game.audio_enabled=false;root.add_child(game);await frames();game.test_mode=true;game.set_process(false);game.set_physics_process(false);game.game_audio.set_process(false);game.environmental_audio.set_process(false);game.ui.show_touch_controls=true;game.language="en"
	for i in range(4):
		await fresh();var kind=["normal","blue","red","gold"][i];var book=model(kind);face(book.position);await snap("%02d-book-%s"%[i+1,kind])
	for pair in [[0,0],[1,0],[1,2],[2,0]]:
		await fresh();game.change_floor(pair[0],game.map.world(Vector3i(17,pair[0],17)));game.transition=0;game.notice_timer=0;await frames();var stair: Node3D=game.world.stairs_model.landings[pair[1]].root;game.player.position=stair.to_global(Vector3(0,.08,3.6));game.player.rotation.y=stair.rotation.y;face(stair.to_global(Vector3(0,1,-.3)));await snap("%02d-stair-F%d-%s"%[5+[[0,0],[1,0],[1,2],[2,0]].find(pair),pair[0]+1,"up" if game.world.stairs_model.landings[pair[1]].up else "down"])
	await fresh();var enemy=place_enemy();face(enemy.sprite.global_position);touch(game.ui.sword_throw_button);var previous=0.0
	for i in range(6):
		var t=[.08,.23,.4,.57,.73,1.03][i];game.sword.update(t-previous);previous=t;game.update_monsters(0);await snap("%02d-sword-throw-pose-%d"%[9+i,i+1])
	await fresh();enemy=place_enemy(1.2);touch(game.ui.sword_guard_button);game.sword.update(.5);await snap("15-sword-held-guard");game.caught(enemy);game.update_monsters(0);game.sword.sync_visuals();await snap("16-parry-knockback-and-stun")
	game.sword.update(3.05);await snap("17-lowering-sword")
	game.language="zh";game.ui.show_hud();await snap("18-chinese-sword-hud");game.ui.show_select();await snap("19-character-sword-description")
	game.language="en"
	game.ui.show_modes();await snap("20-decorated-mode-selection");game.language="zh";game.ui.show_modes();await snap("21-chinese-decorated-modes")
	await fresh("arcade");game.ui.show_machine();await snap("22-carnival-prize-panels");game.arcade.spin();game.arcade.update(.35);game.arcade.update(.35);await snap("23-carnival-spinning-lights");game.arcade.update(2.1);await snap("24-carnival-prize-result");game.ui.close_arcade()
	game.player.position=game.map.world(game.map.entry)+Vector3(-.4,.08,-3);game.player.rotation.y=0;face(game.arcade.machine.root.position+Vector3.UP*1.25);game.notice_timer=0;await snap("25-carnival-machine-model")
	game.player.position=game.map.world(game.map.entry)+Vector3(0,.08,.2);game.player.rotation.y=0;face(game.player.position+Vector3(0,2.5,-8));await snap("26-first-floor-festoon-lights")
	game.language="en"
	if not video_folder.is_empty():
		await fresh()
		for i in range(4):model(["normal","blue","red","gold"][i],Vector3(-.9+i*.6,1.0,-1.75))
		face(game.player.position+Vector3(0,1,-1.75));await record(4)
		await fresh();game.change_floor(0,game.map.world(Vector3i(3,0,3)));game.transition=0;game.notice_timer=0;await frames();var stair: Node3D=game.world.stairs_model.landings[0].root;game.player.position=stair.to_global(Vector3(0,.08,3.4));game.player.rotation.y=stair.rotation.y;face(stair.to_global(Vector3(0,1,-.3)));game.player.move_stick=Vector2(0,-.22);await record(3,true);game.player.move_stick=Vector2.ZERO
		await fresh();enemy=place_enemy();face(enemy.sprite.global_position);touch(game.ui.sword_throw_button);await record(4)
		await fresh();enemy=place_enemy();face(enemy.sprite.global_position);game.immunity=0;touch(game.ui.sword_guard_button);await record(4)
		await fresh("arcade");game.player.position=game.map.world(game.map.entry)+Vector3(-.4,.08,-3);face(game.arcade.machine.root.position+Vector3.UP*1.25);await record(3)
		game.ui.show_machine();game.arcade.spin();await record(4)
	game.state="menu";game.queue_free();await frames(12);print("CAPTURE COMPLETE · VIDEO FRAMES ",frame_index);quit()
