extends SceneTree
var game
var out: String
func _initialize() -> void:call_deferred("run")
func snap(name: String) -> void:
	game.ui.update_hud_controls();game.ui.queue_redraw();await process_frame;await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name+".png"));print("CAPTURED ",name)
func aim(at: Vector3) -> void:
	game.player.look_at(Vector3(at.x,game.player.position.y,at.z),Vector3.UP)
	var delta=at-game.player.camera.global_position
	game.player.camera.rotation.x=atan2(delta.y,Vector2(delta.x,delta.z).length())
func frame_item(kind: String,name: String) -> void:
	for item in game.world.interior_placements:
		if item.kind!=kind:continue
		var wanted: Vector3=item.pos+Basis(Vector3.UP,item.yaw)*Vector3(-1.7,0,-4.3)
		var position=game.map.world(game.map.nearest(wanted,game.floor_index))
		game.player.position=position+Vector3.UP*.08;game.player.camera.position.y=1.6
		aim(item.pos+Vector3.UP*1.15)
		await snap(name);return
	print("MISSING CAPTURE KIND ",kind)
func run() -> void:
	out=OS.get_cmdline_user_args()[0];game=load("res://scripts/game.gd").new();root.add_child(game);await create_timer(.3).timeout
	game.test_mode=true;game.set_process(false);game.set_physics_process(false);game.ui.show_touch_controls=true
	game.start_new();game.state="play";game.world.visible=true;game.survival.equipped=false;game.ui.show_hud();game.immunity=12
	for f in range(3):
		game.change_floor(f,game.map.world(Vector3i(17,f,17)));game.transition=0
		print("INTERIOR F",f+1," ",game.world.interior_stats," / objects ",game.world.interior_placements.size())
		match f:
			0:
				await frame_item("reception","01-nurse-station")
				await frame_item("bed","02-patient-ward")
				await frame_item("bench","03-waiting-area")
			1:
				await frame_item("surgery","04-operating-room")
				await frame_item("medicine","05-medicine-cupboard")
			2:
				await frame_item("isolation_bed","06-isolation-ward")
				await frame_item("supplies","07-abandoned-supplies")
	game.queue_free();await create_timer(.2).timeout;quit()
