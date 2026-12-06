extends SceneTree
var game
var out=""
var video_folder=""
var frame_index=0
func _initialize() -> void:call_deferred("run")
func frames(n: int=4) -> void:
	for i in range(n):await process_frame
func snap(name: String) -> void:
	if game.state=="play":game.ui.update_hud_controls()
	game.ui.queue_redraw();await frames();await RenderingServer.frame_post_draw;root.get_texture().get_image().save_png(out.path_join(name+".png"));print("CAPTURED ",name)
func face(p: Vector3) -> void:game.player.camera.look_at(p,Vector3.UP);game.player.pitch=game.player.camera.rotation.x
func fresh(mode: String="arcade") -> void:
	game.selected_character="sayaka";game.selected_mode=mode;game.start_new();game.state="play";game.world.visible=true;game.ui.show_hud();game.immunity=999;game.player.rotation.y=0;game.player.pitch=0;game.player.camera.rotation=Vector3.ZERO;game.transition=0;game.notice_timer=0
	for m in game.monsters:m.floor=2;m.wait=999;m.repath=999
	game.enemy_motion.sync_all();game.update_monsters(0);await frames()
func table_view(index: int=0) -> void:
	var table: Node3D=game.world.party_furnishings.tables[index];game.player.position=table.to_global(Vector3(.15,.08,-2.4));face(table.position+Vector3.UP*1.15)
func music_view() -> void:
	var table: Node3D=game.world.party_furnishings.tables[0];var box: Node3D=game.world.party_furnishings.music_boxes[0].node;game.player.position=table.to_global(Vector3(.45,.08,-1.05));face(box.global_position+Vector3.UP*.25)
func cake_view() -> void:
	var table: Node3D=game.world.party_furnishings.tables[0];var cake: Node3D=game.world.party_furnishings.cakes[0];game.player.position=table.to_global(Vector3(-.35,.08,-1.1));face(cake.global_position+Vector3.UP*.25)
func balloon_view() -> void:
	var item: Dictionary=game.world.party_furnishings.balloons[0];game.player.position=item.origin.lerp(item.target,.15)+Vector3.UP*.08;face(item.node.position)
func record(seconds: float,track_balloon: bool=false) -> void:
	for i in range(ceili(seconds*20)):
		game._process(.05)
		if track_balloon:face(game.world.party_furnishings.balloons[0].node.position)
		game.notice_timer=0;game.ui.queue_redraw();await process_frame;await RenderingServer.frame_post_draw;root.get_texture().get_image().save_png(video_folder.path_join("%04d.png"%frame_index));frame_index+=1
func run() -> void:
	out=OS.get_cmdline_user_args()[0];video_folder=OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size()>1 else ""
	game=load("res://scripts/game.gd").new();game.audio_enabled=false;root.add_child(game);await frames();game.test_mode=true;game.set_process(false);game.set_physics_process(false);game.game_audio.set_process(false);game.environmental_audio.set_process(false);game.ui.show_touch_controls=true
	game.language="en";game.ui.show_modes();await snap("01-restored-english-mode-dialog");game.language="zh";game.ui.show_modes();await snap("02-restored-chinese-mode-dialog");game.ui.show_select();await snap("03-restored-character-frames-and-font");game.state="settings";game.ui.show_settings();await snap("04-full-font-chinese-settings")
	await fresh();game.language="zh";game.ui.show_machine();await snap("05-restored-chinese-prize-panels")
	# Select a repeatable real empty-prize RNG seed so screenshots do not acquire random curses or bonuses.
	for seed_value in range(5000):
		game.arcade.rng.seed=seed_value
		if game.arcade.outcome_for(game.arcade.rng.randi_range(0,9999))=="empty":game.arcade.rng.seed=seed_value;break
	game.arcade.spin();game.arcade.update(.7);await snap("06-restored-spinning-lights-and-frames");game.arcade.update(2);game.ui.close_arcade();game.notice_timer=0;await snap("07-full-party-carpet-at-entrance")
	game.language="en";game.ui.show_hud()
	for f in range(3):
		game.change_floor(f,game.map.world(Vector3i(17,f,17)));game.world.visible=true;game.transition=0;game.notice_timer=0;await frames();table_view();await snap("%02d-floor-%d-party-table-and-cake"%[8+f*3,f+1]);cake_view();await snap("%02d-floor-%d-tiered-cake"%[9+f*3,f+1]);music_view();await snap("%02d-floor-%d-mechanical-music-box"%[10+f*3,f+1])
	await fresh();balloon_view();await snap("17-wandering-party-balloon");game.elapsed+=8;game.world.party_furnishings.update(game,8);face(game.world.party_furnishings.balloons[0].node.position);await snap("18-balloon-drift-eight-seconds-later")
	await fresh("classic");game.language="zh";game.ui.show_hud();game.sword.cast("guard");game.sword.update(.5);await snap("19-full-size-sword-guard-and-chinese-hud");game.ui.show_pause();await snap("20-restored-pause-dialog")
	if not video_folder.is_empty():
		game.language="zh";game.ui.show_modes();await record(2)
		await fresh();game.ui.show_machine();await record(2);game.ui.close_arcade()
		table_view();await record(2);cake_view();await record(2);music_view();await record(3);balloon_view();await record(4,true)
		game.change_floor(1,game.map.world(Vector3i(17,1,17)));game.transition=0;game.notice_timer=0;table_view();await record(2)
		game.change_floor(2,game.map.world(Vector3i(17,2,17)));game.transition=0;game.notice_timer=0;table_view();await record(2)
	game.state="menu";game.queue_free();await frames(12);print("CAPTURE COMPLETE · VIDEO FRAMES ",frame_index);quit()
