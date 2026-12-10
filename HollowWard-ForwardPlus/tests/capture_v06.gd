extends SceneTree
var game
var out: String
func _initialize() -> void:AudioServer.set_bus_mute(0,true);call_deferred("run")
func snap(name: String) -> void:
	if game.state=="play":game.ui.update_hud_controls()
	game.ui.queue_redraw();await process_frame;await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name+".png"));print("CAPTURED ",name)
func advance(seconds: float) -> void:
	for i in range(ceili(seconds*60)):
		await physics_frame;game.clock_skill.update(1.0/60);game.survival.update(1.0/60);game.hazards.update(1.0/60);game.update_monsters(1.0/60)
func aim(at: Vector3) -> void:
	game.player.look_at(Vector3(at.x,game.player.position.y,at.z),Vector3.UP)
	var delta=at-game.player.camera.global_position;game.player.camera.rotation.x=atan2(delta.y,Vector2(delta.x,delta.z).length())
func run() -> void:
	out=OS.get_cmdline_user_args()[0];game=load("res://scripts/game.gd").new();root.add_child(game);await create_timer(.2).timeout
	game.test_mode=true;game.set_process(false);game.set_physics_process(false);game.environmental_audio.set_process(false);game.language="en";game.ui.show_touch_controls=true
	game.selected_character="boundary";game.state="select";game.ui.show_select();await snap("01-boundary-skill-selection")
	game.start_new();game.state="play";game.world.visible=true;game.player.rotation.y=0;game.player.camera.rotation=Vector3.ZERO;game.ui.show_hud();game.immunity=12
	game.clock_skill.throw_clock();await advance(.1);await snap("02-clock-retrieve")
	await advance(.22);await snap("03-clock-held")
	await advance(.25);await snap("04-clock-windup")
	await advance(.23);await snap("05-clock-release")
	await advance(.3);await snap("06-clock-follow-through")
	await advance(.3);await snap("07-clock-hand-return")
	await advance(1.2)
	var p: Vector3=game.clock_skill.body.position
	game.player.position=game.map.world(game.map.nearest(p+Vector3.BACK*3.0,0))+Vector3.UP*.08;aim(p+Vector3.UP*.2);await snap("08-clock-landed-ringing")
	game.clock_skill.reset();game.survival.action="idle";game.survival.equipped=false;game.notice_timer=0
	game.change_floor(1,game.map.world(Vector3i(17,1,17)));game.transition=0
	var puddle=game.map.puddles[0];var cell=game.map.cell_at(puddle.pos,1);var direction=Vector3.BACK
	for d in game.map.DIRS:
		var next=Vector3i(cell.x+d.x,1,cell.z+d.y)
		if game.map.graph.has_point(game.map.id(next)) and not game.map.graph.is_point_disabled(game.map.id(next)) and game.map.graph.are_points_connected(game.map.id(cell),game.map.id(next)) and game.map.door_between(cell,next)==null:direction=Vector3(d.x,0,d.y);break
	game.player.position=puddle.pos+direction*3.0+Vector3.UP*.08;aim(puddle.pos+Vector3.UP*.03);game.hazards.update(0);await snap("09-second-floor-puddle")
	game.player.position=puddle.pos+Vector3.UP*.08;aim(puddle.pos-direction*3.5+Vector3.UP*.25);game.hazards.update(.01);await snap("10-water-slowdown")
	game.change_floor(1,game.map.world(Vector3i(33,1,33)));game.stair_cooldown=0;game.check_stairs_and_exit();game.transition=0;game.player.camera.rotation=Vector3.ZERO;game.notice_timer=0;await snap("11-third-floor-repaired-landing")
	game.selected_character="boundary";game.survival.equipped=false
	game.language="zh";game.ui.show_hud();await snap("12-chinese-skill-hud")
	print("CLOWN AUDIO ",game.monsters[4].audio.stream.resource_path if game.monsters[4].audio.stream else "MISSING")
	game.queue_free();await create_timer(.2).timeout;quit()
