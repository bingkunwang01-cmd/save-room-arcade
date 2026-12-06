extends SceneTree
var game
var out=""
var video_folder=""
var frame_index=0
func _initialize() -> void:call_deferred("run")
func frames(n: int=4) -> void:
	for i in range(n):await process_frame
func snap(name: String) -> void:
	if game.state=="pause":game.state="play";game.ui.show_hud()
	game.ui.update_hud_controls();game.ui.queue_redraw();await frames();await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name+".png"));print("CAPTURED ",name)
func fresh(mode: String="arcade") -> void:
	game.selected_character="sayaka";game.selected_mode=mode;game.start_new();game.state="play";game.world.visible=true;game.ui.show_hud();game.immunity=999;game.player.rotation.y=0;game.player.pitch=0;game.player.camera.rotation=Vector3.ZERO;game.transition=0;game.notice_timer=0
	for m in game.monsters:m.floor=2;m.wait=999;m.repath=999
	game.enemy_motion.sync_all();game.update_monsters(0);await frames()
func face(p: Vector3) -> void:
	game.player.camera.look_at(p,Vector3.UP);game.player.pitch=game.player.camera.rotation.x
func touch(b: Button,pressed: bool) -> void:
	var e=InputEventScreenTouch.new();e.index=6;e.position=b.get_global_rect().get_center();e.pressed=pressed;root.push_input(e,true)
func record(seconds: float,follow=null,down: bool=false,recover: bool=false) -> void:
	for i in range(ceili(seconds*20)):
		# Desktop focus changes during screenshot review must not turn the scripted reel into a pause-menu recording.
		if game.state=="pause":game.state="play";game.ui.show_hud()
		if recover:game.party.set_recovering(true)
		game._process(.05)
		if down:game.party.physics_down(.05)
		if follow!=null:face(follow.data.sprite.global_position)
		game.notice_timer=0;game.ui.queue_redraw();await process_frame;await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(video_folder.path_join("%04d.png"%frame_index));frame_index+=1
func clown_stage():
	var m=game.monsters[4];m.floor=0;m.pos=game.player.position+Vector3.FORWARD*5;m.heading=Vector3.BACK;m.wait=999;m.repath=999;game.party.start_event();game.update_monsters(0);face(m.sprite.global_position);await frames();return m
func boss():
	game.arcade.apply_effect("bomb");await frames()
	var b=game.arcade.enemies.actors.filter(func(a):return a.data.kind=="bomber")[0]
	b.data.floor=0;b.data.repath=0;b.data.wait=0;b.throw_cd=999
	for cell in game.map.grids[0]:
		if cell.x<7 or cell.x>29 or cell.y<10 or cell.y>29:continue
		var p: Vector3=game.map.world(Vector3i(cell.x,0,cell.y));var clear=true
		for i in range(29):
			if not game.enemy_motion.clear_point(b.data,p+Vector3.FORWARD*i*.5):clear=false;break
		if clear:b.data.pos=p;break
	b.sync();game.player.position=b.data.pos+Vector3.FORWARD*12+Vector3.UP*.08
	for m in game.monsters:m.floor=2;m.wait=999;m.repath=999
	game.enemy_motion.sync_all();game.update_monsters(0);face(b.data.sprite.global_position);game.notice_timer=0;await frames();return b
func run() -> void:
	out=OS.get_cmdline_user_args()[0];video_folder=OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size()>1 else ""
	game=load("res://scripts/game.gd").new();game.audio_enabled=false;root.add_child(game);await frames();game.test_mode=true;game.set_process(false);game.set_physics_process(false);game.game_audio.set_process(false);game.environmental_audio.set_process(false);game.ui.show_touch_controls=true;game.language="en"
	await fresh("classic");game.sword.cast("guard");var previous=0.0
	for i in range(6):
		var t=[.08,.23,.5,.6,3.45,3.62][i];game.sword.update(t-previous);previous=t
		if i==3:game.sword.flash=.2
		await snap("%02d-aligned-guard-pose-%d"%[i+1,i+1])
	await fresh()
	for i in range(5):
		var painting: Node3D=game.world.party_decor.paintings[i];game.player.position=painting.position+painting.basis.z*2.1;game.player.position.y=.08;face(painting.position);await snap("%02d-party-painting-%d"%[7+i,i+1])
	game.player.position=game.map.world(game.map.entry)+Vector3(0,.08,-.2);game.player.camera.rotation=Vector3(-.55,0,0);game.player.pitch=-.55;await snap("12-first-floor-party-carpet")
	await fresh();var clown=await clown_stage();await snap("13-revel-clown-walk")
	game.party.box_clock=.2;game.update_monsters(0);await snap("14-clown-prepares-box")
	game.party.throw_box();game.party.boxes[0].update(.25);game.update_monsters(0);await snap("15-clown-throws-box")
	game.party.boxes[0].update(.6);face(game.party.boxes[0].pos);await snap("16-landed-wandering-jack-in-box")
	game.party.clear_boxes();var box=game.party.create_box(0,game.player.position+Vector3(.2,.3,0),game.player.position+Vector3(.2,.3,0));box.flying=false;box.sync();game.party.update(.35);game.party.physics_down(.016);game.language="zh";await snap("17-box-trip-chinese-get-up")
	game.ui.update_hud_controls();game.party.set_recovering(true);game.party.update(2.5);game.party.physics_down(.016);await snap("18-hold-to-get-up-progress");game.party.set_recovering(false)
	await fresh();var b=await boss();var motion=b.bomber_motion;game.player.position=b.data.pos+Vector3.FORWARD*6+Vector3.UP*.08;face(b.data.sprite.global_position)
	for i in range(4):
		motion.walk_time=i/6.0;motion.sync();await snap("%02d-bomber-walk-%d"%[19+i,i+1])
	motion.cooldown=0;b.update(0)
	for i in range(3):
		motion.remaining=3-i;motion.sync();await snap("%02d-bomber-windup-%d"%[23+i,i+1])
	motion.phase="dash";motion.remaining=3.8;motion.sync();await snap("26-bomber-dash-animation");motion.blocked=true;motion.sync();await snap("27-bomber-collision-recoil")
	game.language="en"
	if not video_folder.is_empty():
		await fresh();game.player.camera.rotation=Vector3(-.45,0,0);game.player.pitch=-.45;await record(1.5)
		for i in range(5):
			var painting: Node3D=game.world.party_decor.paintings[i];game.player.position=painting.position+painting.basis.z*2.1;game.player.position.y=.08;face(painting.position);await record(.5)
		await fresh("classic");game.sword.cast("guard");await record(3.8)
		await fresh();clown=await clown_stage();game.party.box_clock=.5;await record(2)
		game.party.clear_boxes();game.party.trip();await record(.5,null,true);game.party.set_recovering(true);await record(3.1,null,true,true);game.party.set_recovering(false)
		await fresh();b=await boss();await record(1.2,b);b.bomber_motion.cooldown=0;b.update(0);await record(2.8,b);game.player.position+=Vector3.RIGHT*4.5;await record(4.4,b)
	game.state="menu";game.queue_free();await frames(12);print("CAPTURE COMPLETE · VIDEO FRAMES ",frame_index);quit()
