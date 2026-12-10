extends SceneTree
var game
var folder: String
var frames_folder: String
var number=0
func _initialize() -> void:AudioServer.set_bus_mute(0,true);call_deferred("run")
func render(label: String="") -> void:
	game.ui.update_hud_controls();game.ui.queue_redraw();await process_frame;await RenderingServer.frame_post_draw
	var image=root.get_texture().get_image()
	image.save_png(frames_folder.path_join("%04d.png"%number));number+=1
	if not label.is_empty():image.save_png(folder.path_join(label+".png"));print("CAPTURED ",label)
func advance(dt: float) -> void:
	game.elapsed+=dt;game.skills.update(dt);game.survival.update(dt);game.hound.update(dt)
func fresh(character: String) -> void:
	game.selected_character=character;game.start_new();game.state="play";game.world.visible=true;game.ui.show_hud();game.immunity=99;game.player.rotation.y=0;game.player.pitch=0;game.player.camera.rotation=Vector3.ZERO;game.notice_timer=0
	for m in game.monsters:m.floor=2
	game.enemy_motion.sync_all();game.update_monsters(0);game.hound.update(0);await process_frame
func run() -> void:
	folder=OS.get_cmdline_user_args()[0];frames_folder=OS.get_cmdline_user_args()[1]
	game=load("res://scripts/game.gd").new();root.add_child(game);await create_timer(.2).timeout
	game.test_mode=true;game.set_process(false);game.set_physics_process(false);game.game_audio.set_process(false);game.environmental_audio.set_process(false);game.language="en";game.ui.show_touch_controls=true
	await fresh("hai");game.skills.guard()
	for frame in range(126):
		advance(1.0/24);await render("01-boxing-high-guard" if frame==36 else "")
	await fresh("teio");game.skills.run_skill();game.player.walking=true
	for frame in range(126):
		advance(1.0/24);await render("02-calm-running-arms" if frame==36 else "")
	await fresh("hai");var orb=game.monsters[0];orb.floor=0
	for cell in game.map.grids[0]:
		var p: Vector3=game.map.world(Vector3i(cell.x,0,cell.y));var head=p+Vector3.UP*1.3
		if p.distance_to(game.player.position)<6 or p.distance_to(game.player.position)>20 or game.player.camera.is_position_behind(head):continue
		var screen=game.player.camera.unproject_position(head)
		if not Rect2(340,200,460,260).has_point(screen):continue
		if not game.threats.point_observed(head):orb.pos=p;break
	game.enemy_motion.sync_all();game.update_monsters(0);game.skills.reveal_role=orb.role;game.skills.reveal_left=2
	for frame in range(60):
		advance(1.0/24);await render("03-faint-unframed-xray" if frame==12 else "")
	game.state="menu";game.world.visible=false;game.ui.show_menu();await render("04-v010-menu")
	game.queue_free();await create_timer(.3).timeout;print("PREVIEW ",number," engine-rendered frames");quit()
