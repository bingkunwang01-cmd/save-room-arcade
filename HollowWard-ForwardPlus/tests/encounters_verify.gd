extends SceneTree
var game
var failures: Array=[]
func _initialize() -> void:call_deferred("run")
func check(ok: bool,message: String) -> void:
	print(("PASS " if ok else "FAIL ")+message)
	if not ok:failures.append(message)
func frames(n: int) -> void:
	for i in range(n):await physics_frame
func aim(at: Vector3) -> void:
	game.player.look_at(Vector3(at.x,game.player.position.y,at.z),Vector3.UP)
	var delta: Vector3=at-game.player.camera.global_position
	game.player.pitch=atan2(delta.y,Vector2(delta.x,delta.z).length());game.player.camera.rotation.x=game.player.pitch
func fresh(character: String="boundary") -> void:
	game.selected_character=character;game.start_new();game.state="play";game.world.visible=true;game.ui.show_hud();game.player.rotation.y=0;game.immunity=999
	await frames(2)
func simulate(dt: float) -> void:
	game.director.update(dt);game.update_monsters(dt)
func run() -> void:
	game=load("res://scripts/game.gd").new();root.add_child(game);await process_frame;game.test_mode=true;game.set_process(false);game.set_physics_process(false);game.save_path="user://encounters-verification.json"
	await fresh("teio")
	check(game.lives==2 and game.max_lives()==2 and game.player.walk_speed>4.4,"Teio starts with two lives and a faster walk speed")
	game.survival.toggle_crouch();game.player.set_crouched(true)
	check(not game.player.crouched and not game.player.can_crouch and game.player.capsule.height>1.6,"Teio cannot crouch through actions or capsule changes")
	game.player.move_stick=Vector2(0,-1);var start: Vector3=game.player.position;game.set_physics_process(true);await frames(60);game.set_physics_process(false);game.player.move_stick=Vector2.ZERO
	check(start.z-game.player.position.z>4.5,"Actual Teio movement exceeds 4.5 metres in one second")
	game.caught();check(game.lives==1,"First capture consumes one of Teio's two lives")
	game.respawn();game.caught();check(game.lives==0,"Second Teio capture consumes the final life")
	await fresh()
	check(game.monsters.size()==5 and game.monsters[4].kind=="clown","Four normal creatures and a separate fifth clown spawn")
	var counts: Array=[]
	for f in range(3):
		game.change_floor(f,game.map.world(Vector3i(17,f,17)));await frames(2)
		counts.append(game.world.interior_stats.duplicate())
	check(counts[0].get("bed",0)>0 and counts[0].get("surgery",0)==0,"Admissions retains beds and reception furniture")
	check(counts[1].get("surgery",0)>0 and counts[1].get("bed",0)==0,"Surgery uses operating equipment instead of ward beds")
	check(counts[2].get("crate_stack",0)>0 and counts[2].get("shelf",0)>0 and counts[2].get("bed",0)==0 and counts[2].get("isolation_bed",0)==0,"Third floor has stacked boxes and shelves with no beds")
	check(game.map.side_rooms.size()==3 and game.map.room_doors.size()==3,"Three enclosed rooms with independent doors are added on floor two")
	var boundaries=true
	for room in game.map.side_rooms:
		var exits=0
		for c in room.cells:
			for n in game.map.graph.get_point_connections(game.map.id(Vector3i(c.x,1,c.y))):
				var cell=game.map.key(n)
				if not room.cells.has(Vector2i(cell.x,cell.z)):exits+=1
		if exits!=1:boundaries=false
	check(boundaries,"Each new room has one traversable doorway and sealed other walls")
	check(game.map.books.size()==150 and [55,63,89].all(func(n):return game.map.side_rooms.any(func(r):return r.cells.has(Vector2i(game.map.books[n].cell.x,game.map.books[n].cell.z)))),"Exactly 150 books remain, including one ordinary book in each new room")
	game.change_floor(1,game.map.world(game.map.room_doors[0].b));game.transition=0;await frames(3)
	var door=game.map.room_doors[0];var outer: Vector3=game.map.world(door.b);var inner: Vector3=game.map.world(door.a)
	game.player.position=outer+Vector3.UP*.08;game.player.velocity=Vector3.ZERO;aim(door.pos+Vector3.UP*1.2);game.player.move_stick=Vector2(0,-1);game.set_physics_process(true);await frames(65);game.set_physics_process(false);game.player.move_stick=Vector2.ZERO
	check((game.player.position-door.pos).dot((outer-inner).normalized())>.25,"Closed room door physically stops a moving character")
	var context=game.survival.interaction()
	check(context!=null and context.kind=="door" and game.survival.interact(),"Nearby room door is usable through the actual interact action")
	game.director.update(.7);await frames(2)
	game.player.move_stick=Vector2(0,-1);game.set_physics_process(true);await frames(65);game.set_physics_process(false);game.player.move_stick=Vector2.ZERO
	check((game.player.position-door.pos).dot((outer-inner).normalized())<-.7,"Opened doorway allows actual standing movement into the room")
	game.player.position=door.pos+Vector3.UP*.08
	check(not game.director.toggle_door(door.id) and game.director.door_open(door.id),"Door cannot close on a player standing in its threshold")
	game.player.position=inner+Vector3.UP*.08;game.director.toggle_door(door.id);game.director.update(.7);await frames(2)
	var orb=game.monsters[0];orb.floor=1;orb.pos=outer;orb.route=PackedInt64Array([game.map.id(door.b),game.map.id(door.a)]);orb.index=1
	check(not game.director.passage_ready(orb,door.a) and not game.director.door_open(door.id),"Ordinary creatures cannot open a closed room door")
	var clown=game.monsters[4];clown.floor=1;clown.pos=outer;clown.wait=0;clown.repath=0;game.immunity=999
	var axis=(outer-inner).normalized();clown.pos=door.pos+axis*.45;game.player.position=door.pos-axis*.45+Vector3.UP*.08
	check(not game.director.can_attack(clown),"A closed physical door blocks a nearby clown from attacking through it")
	clown.pos=outer;game.player.position=inner+Vector3.UP*.08
	for i in range(110):simulate(.1)
	var clown_cell=game.map.cell_at(clown.pos,1)
	check(game.director.door_open(door.id) and game.map.side_rooms[0].cells.has(Vector2i(clown_cell.x,clown_cell.z)),"The clown's actual pursuit opens the door and enters the occupied room")
	await fresh()
	var vent=game.map.vents[0];var c: Vector2i=vent.cells[1];var mouth=vent.mouths[0]
	game.player.set_crouched(true);game.player.position=game.map.world(Vector3i(c.x,0,c.y))+Vector3.UP*.08;game.survival.hidden_kind="vent";game.survival.hidden_id=vent.id;game.survival.lost_origin=Vector3i(mouth.outer.x,0,mouth.outer.y);game.survival.search_suppression=8
	clown=game.monsters[4];clown.floor=0;clown.pos=game.map.world(Vector3i(mouth.outer.x,0,mouth.outer.y));clown.repath=0;clown.wait=0
	var goal=game.choose_target(clown,game.director.enemy_cell(clown))
	var path=game.map.clown_graph.get_id_path(game.map.id(game.director.enemy_cell(clown)),game.map.id(goal))
	check(path.size()>1 and path.has(game.map.id(Vector3i(c.x,0,c.y))),"Clown pursuit route includes the player's actual duct cell")
	for i in range(80):simulate(.1)
	check(game.director.in_duct(clown) and clown.pos.distance_to(game.player.position)<1.0 and clown.sprite.scale.y<.5,"Clown physically advances through the duct route and changes to its crawl pose")
	check(game.director.can_attack(clown) and not game.director.can_attack(game.monsters[0]),"Vent hiding protects from normal creatures but not a nearby clown")
	game.survival.hidden_kind="cabinet";game.survival.search_suppression=8;game.director.update(.1)
	check(not game.director.clown_tracking() and not game.director.can_attack(clown),"Lockers still break clown tracking and prevent damage")
	await fresh()
	clown=game.monsters[4]
	check(game.director.enemy_speed(clown)<game.player.walk_speed,"Clown is slower than the normal player outside the alarm")
	game.immunity=0;game.director.next_alarm=0;game.director.update(.1)
	check(is_equal_approx(game.director.alarm_left,60) and game.world.alarm_amount==1,"Random alarm trigger starts a sixty-second red scene")
	check(game.monsters.all(func(m):return is_equal_approx(game.director.enemy_speed(m),game.player.walk_speed)),"All five pursuers match the selected player's normal speed during red alert")
	game.state="pause";game.director.update(20)
	check(is_equal_approx(game.director.alarm_left,60),"Pausing preserves the remaining alarm time")
	game.state="play";var positions=game.monsters.map(func(m):return m.pos);game.frozen=10;game.update_monsters(.3)
	check(range(5).all(func(i):return game.monsters[i].pos==positions[i]),"Blue-book freeze still stops every pursuer during red alert")
	game.frozen=0;game.director.update(60.1)
	check(game.director.alarm_left==0 and game.world.alarm_amount==0 and is_equal_approx(game.director.enemy_speed(clown),4.0) and game.director.next_alarm>=180,"Alarm clears tint, speed and music state after one minute")
	game.selected_character="teio";game.apply_character();game.director.activate_alarm()
	check(game.monsters.all(func(m):return is_equal_approx(game.director.enemy_speed(m),4.75)),"Red alert adapts to Teio's faster movement speed")
	game.director.alarm_left=42;game.director.opened_doors=[door.id];game.lives=2;game.survival.reserve=4
	clown.floor=0;clown.pos=game.map.world(Vector3i(c.x,0,c.y));clown.flee=9
	game.test_mode=false;game.save_run();game.test_mode=true;game.continue_run();await frames(2)
	check(game.monsters.size()==5 and game.director.alarm_left==42 and game.director.door_open(door.id) and game.survival.reserve==4,"Save restores the fifth pursuer, alert time, door state and ammunition")
	check(game.director.in_duct(game.monsters[4]) and game.monsters[4].flee==9,"Saved clown location inside a vent and retreat timer survive continuation")
	game.selected_character="boundary";await fresh()
	check(game.world.doors.size()==2,"Entrance has exactly two independently hinged leaves")
	if ResourceLoader.exists("res://assets/entrance_doors.png"):
		var textures: Array=[]
		for pivot in game.world.doors:
			for child in pivot.get_children():
				if child is MeshInstance3D and child.mesh is QuadMesh:textures.append(child.material_override.get_shader_parameter("tile_offset"))
		check(textures.size()==2 and textures[0]!=textures[1],"Entrance leaves use different matching left and right artwork")
	var valid_audio=true
	for name in ["fluorescent_ward","surgical_ventilation","warehouse_wind","drip_loop","vent_rattle","wood_creak_loop","water_drop","distant_door","instrument_rattle","pipe_knock","crate_creak","clown_voice","warning_music","alarm_start","room_door"]:
		var stream=load("res://assets/%s.wav"%name)
		if stream==null or stream.get_length()<=.5:valid_audio=false
	check(valid_audio,"All fifteen original environmental and encounter audio assets load with valid durations")
	game.erase_run();game.queue_free();await create_timer(.15).timeout
	print("ENCOUNTERS VERIFICATION COMPLETE: ",failures.size()," failures");quit(0 if failures.is_empty() else 1)
