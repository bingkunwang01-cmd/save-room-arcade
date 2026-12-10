extends SceneTree
var game
var out: String
func _initialize() -> void:AudioServer.set_bus_mute(0,true);call_deferred("run")
func snap(name: String) -> void:
	if game.state=="play":game.ui.update_hud_controls()
	game.ui.queue_redraw();await process_frame;await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name+".png"));print("CAPTURED ",name)
func aim(at: Vector3) -> void:
	game.player.look_at(Vector3(at.x,game.player.position.y,at.z),Vector3.UP)
	var delta=at-game.player.camera.global_position;game.player.camera.rotation.x=atan2(delta.y,Vector2(delta.x,delta.z).length())
func frame_item(kind: String,name: String) -> void:
	for item in game.world.interior_placements:
		if item.kind!=kind:continue
		var wanted: Vector3=item.pos+Basis(Vector3.UP,item.yaw)*Vector3(-1.7,0,-4.3)
		game.player.position=game.map.world(game.map.nearest(wanted,game.floor_index))+Vector3.UP*.08;game.player.camera.position.y=1.6;aim(item.pos+Vector3.UP*1.1)
		await snap(name);return
func run() -> void:
	out=OS.get_cmdline_user_args()[0];game=load("res://scripts/game.gd").new();root.add_child(game);await create_timer(.3).timeout
	game.test_mode=true;game.set_process(false);game.set_physics_process(false);game.environmental_audio.set_process(false);game.ui.show_touch_controls=true
	game.state="select";game.selected_character="teio";game.ui.show_select();await snap("01-three-characters")
	game.start_new();game.state="play";game.world.visible=true;game.player.rotation.y=0;game.player.camera.rotation=Vector3.ZERO;game.ui.show_hud();game.immunity=12;await snap("02-teio-ready")
	game.survival.fire();game.survival.update(.04);await snap("03-teio-fire");game.survival.update(.4);game.survival.reload_weapon();game.survival.update(.7);await snap("04-teio-reload");game.survival.update(1)
	game.survival.action="kick";game.survival.action_time=.3;await snap("04b-teio-kick");game.survival.action="idle"
	game.player.position=game.map.world(game.map.entry)+Vector3(0,.08,-1.2);game.player.camera.position.y=1.6;aim(game.map.world(game.map.entry)+Vector3(0,1.35,1.6));game.state="intro";game.intro_time=2.2;game.ui.clear_panels();await snap("05-paired-entrance-closed")
	for i in range(2):game.world.doors[i].rotation.y=(-1 if i==0 else 1)*.9
	await snap("06-paired-entrance-open")
	game.state="play";game.selected_character="boundary";game.apply_character();game.survival.equipped=false;game.ui.show_hud()
	game.change_floor(2,game.map.world(Vector3i(17,2,17)));game.transition=0;await frame_item("crate_stack","07-box-warehouse")
	game.change_floor(1,game.map.world(Vector3i(17,1,17)));game.transition=0;await frame_item("surgery","08-surgical-floor")
	game.director.activate_alarm();await frame_item("surgery","09-red-alert");game.director.alarm_left=0;game.world.set_alarm(0);game.director.warning_music.stop();game.notice_timer=0
	var door=game.map.room_doors[0];var direction=(game.map.world(door.b)-game.map.world(door.a)).normalized()
	game.player.position=game.map.world(door.b)+direction*1.1+Vector3.UP*.08;aim(door.pos+Vector3.UP*1.35);await snap("10-new-room-door")
	game.director.open_door(door.id);game.world.animate_room_doors(1);await snap("11-room-door-open")
	game.player.position=door.pos-direction*1.2+Vector3.UP*.08;aim(game.map.side_rooms[0].center+Vector3.UP*1.25);await snap("12-records-office")
	var clown=game.monsters[4];clown.floor=1;clown.pos=game.map.world(door.a);clown.route=PackedInt64Array();clown.repath=999;game.player.position=game.map.world(door.b)+direction*1.5+Vector3.UP*.08;aim(clown.pos+Vector3.UP*1.2);clown.heading=(game.player.position-clown.pos).normalized();game.update_monsters(0);await snap("13-clown-in-room")
	game.change_floor(0,game.map.world(game.map.entry));game.transition=0
	var vent=game.map.vents[0];var c: Vector2i=vent.cells[1];var next: Vector2i=vent.cells[2]
	game.player.set_crouched(true);game.player.camera.position.y=.68;game.player.position=game.map.world(Vector3i(c.x,0,c.y))+Vector3.UP*.08;game.survival.hidden_kind="vent";game.survival.hidden_id=vent.id
	clown.floor=0;clown.pos=game.map.world(Vector3i(next.x,0,next.y));clown.route=PackedInt64Array();clown.repath=999;clown.heading=(game.player.position-clown.pos).normalized();aim(clown.pos+Vector3.UP*.43);game.update_monsters(0);await snap("14-clown-in-vent")
	game.survival.hidden_kind="";game.player.set_crouched(false);game.player.camera.position.y=1.6
	var room=game.map.rooms[0][0];var center=game.map.world(Vector3i(room.cell.x,0,room.cell.y));game.player.position=center+Vector3(0,.08,6);aim(center+Vector3.UP*1.3);clown.floor=2
	for i in range(4):
		var m=game.monsters[i];m.floor=0;m.pos=center+Vector3((i-1.5)*2.1,0,0);m.route=PackedInt64Array();m.repath=999;m.heading=(game.player.position-m.pos).normalized()
	game.update_monsters(0);await snap("15-four-monster-forms")
	game.queue_free();await create_timer(.2).timeout;quit()
