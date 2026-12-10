extends SceneTree
var game
var failures: Array=[]
func _initialize() -> void:call_deferred("run")
func check(ok: bool,label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:failures.append(label)
func frames(n: int=3) -> void:
	for i in range(n):await physics_frame
func fresh(mode: String) -> void:
	game.selected_mode=mode;game.start_new();game.state="play";game.immunity=999;game.set_process(false);game.set_physics_process(false);game.ui.show_hud()
	for m in game.monsters:m.floor=2;m.wait=999
	game.enemy_motion.sync_all();await frames()
func table_blocks(p: Vector3) -> bool:
	var query=PhysicsShapeQueryParameters3D.new();var capsule=CapsuleShape3D.new();capsule.radius=.78;capsule.height=2
	query.shape=capsule;query.transform=Transform3D(Basis.IDENTITY,p+Vector3.UP*1.04);query.collision_mask=1;query.exclude=[game.player.get_rid()]
	for hit in game.player.get_world_3d().direct_space_state.intersect_shape(query,32):
		if hit.collider.name=="PartyTableCollision":return true
	return false
func run() -> void:
	game=load("res://scripts/game.gd").new();game.audio_enabled=false;root.add_child(game);await process_frame;game.test_mode=true;game.set_process(false);game.set_physics_process(false);game.game_audio.set_process(false);game.environmental_audio.set_process(false);game.save_path="user://party-furnishings-verification.json"
	var originals=DirAccess.get_files_at("res://assets");var dimensions_ok=true;var lossless=true;var image_count=0
	for filename in originals:
		if not filename.ends_with(".png"):continue
		var original=FileAccess.open("res://assets/"+filename,FileAccess.READ);original.big_endian=true;original.seek(16);var original_size=Vector2(original.get_32(),original.get_32());var texture=load("res://assets/"+filename)
		if texture.get_size()!=original_size:print("BAD SIZE ",filename);dimensions_ok=false
		var settings=FileAccess.get_file_as_string("res://assets/"+filename+".import")
		if not settings.contains("compress/mode=0") or not settings.contains("process/size_limit=0"):lossless=false
		image_count+=1
	check(dimensions_ok and image_count>=74,"All original PNG dimensions are preserved by Godot, including fixed-pixel UI atlas regions")
	check(lossless,"Every PNG uses lossless import with no texture size limit")
	check(game.ui.font.base_font.resource_path=="res://assets/font.ttf" and FileAccess.get_file_as_bytes("res://assets/font.ttf").size()>17000000,"The real UI uses the full original font rather than the limited subset")
	check(game.ui.font.get_supported_chars().length()>10000,"The restored font retains its full Chinese character repertoire")
	check(game.ui.button_art.get_size()==Vector2(2132,587) and game.ui.health_art.get_size()==Vector2(2128,369),"Button and health frames crop their exact original source regions")
	await fresh("classic");check(game.world.party_furnishings.tables.is_empty() and game.world.party_furnishings.balloons.is_empty() and game.world.party_decor.carpet_tiles==0,"Classic mode has no party furnishings or party carpet")
	await fresh("arcade")
	for f in range(3):
		game.change_floor(f,game.map.world(Vector3i(17,f,17)));await frames();var props=game.world.party_furnishings
		var expected=0
		for cell in game.map.grids[f]:
			if game.map.stair_at(Vector3i(cell.x,f,cell.y))==null:expected+=1
		check(game.world.party_decor.carpet_tiles==expected,"Floor %d: every normal floor cell receives party carpet, keeping stair landings intact"%(f+1))
		check(props.tables.size()==6 and props.cakes.size()==6,"Floor %d contains six physical party tables and six tiered birthday cakes"%(f+1))
		check(props.music_boxes.size()==2 and props.balloons.size()==8,"Floor %d contains two mechanical music boxes and eight drifting balloons"%(f+1))
		var blocked=0;var samples=0
		for cell in game.map.grids[f]:
			var p=game.map.world(Vector3i(cell.x,f,cell.y))
			if table_blocks(p):blocked+=1
			samples+=1
			for d in [Vector2i.RIGHT,Vector2i.DOWN]:
				if not game.map.grids[f].has(cell+d):continue
				for t in [.25,.5,.75]:
					if table_blocks(p+Vector3(d.x,0,d.y)*game.map.TILE*t):blocked+=1
					samples+=1
		check(blocked==0,"Floor %d: %d real large-monster capsule samples leave all center routes clear"%[f+1,samples])
		var accessible=true
		for cabinet in game.map.cabinets:
			if cabinet.floor==f and table_blocks(cabinet.front):accessible=false
		check(accessible,"Floor %d keeps all cabinet approaches free of party tables"%(f+1))
		var positions=props.balloons.map(func(b):return b.node.position);var before_time=game.elapsed;game.elapsed+=3;props.update(game,3)
		check(props.balloons.any(func(b):return b.node.position.distance_to(positions[props.balloons.find(b)])>.03),"Floor %d balloons actually drift horizontally with a gentle vertical bob"%(f+1))
		for box in props.music_boxes:box.audio.play()
		await frames(3)
		var now=props.balloons.map(func(b):return b.node.position);game.state="pause";props.update(game,5)
		await frames(2)
		check(props.balloons.all(func(b):return b.node.position==now[props.balloons.find(b)]) and props.music_boxes.all(func(b):return b.audio.stream_paused),"Floor %d pauses balloon motion and both music boxes"%(f+1))
		game.state="play";game.music_volume=0;props.update(game,0)
		check(props.music_boxes.all(func(b):return not b.audio.stream_paused and b.audio.volume_db<=-79),"Floor %d music-box chimes respect the music-volume setting"%(f+1));game.music_volume=.6
		check(props.music_boxes.all(func(b):return is_equal_approx(b.audio.stream.get_length(),24) and b.audio.stream.loop_mode==AudioStreamWAV.LOOP_FORWARD),"Floor %d music boxes play a real original 24-second looping chime recording"%(f+1))
		game.game_audio.play_step();check(game.game_audio.feet[game.game_audio.total_steps%game.game_audio.feet.size()].stream.resource_path.contains("footstep_carpet"),"Floor %d uses softer carpet footsteps on the party carpet"%(f+1))
		check(props.balloons.all(func(b):return b.node.find_children("*","CollisionObject3D",true,false).is_empty()),"Floor %d decorative balloons cannot block or attack players"%(f+1))
		var lit=true;game.world.set_brightness(1.4);game.world.set_alarm(.7)
		for material in props.materials:
			if not is_equal_approx(material.get_shader_parameter("brightness"),1.4) or not is_equal_approx(material.get_shader_parameter("alarm_amount"),.7):lit=false
		check(lit,"Floor %d party props obey brightness and red-alarm lighting"%(f+1));game.world.set_alarm(0);game.world.set_brightness(game.brightness);game.elapsed=before_time
	game.change_floor(0,game.map.world(game.map.entry));await frames();var props=game.world.party_furnishings;var table=props.tables[0]
	game.player.position=table.to_global(Vector3(0,.08,-2));game.player.rotation.y=table.rotation.y;game.player.velocity=Vector3.ZERO;game.player.move_stick=Vector2(0,1);game.set_physics_process(true);await frames(60);game.set_physics_process(false);game.player.move_stick=Vector2.ZERO
	check(table.to_local(game.player.position).z<-.69 and table.to_local(game.player.position).z>-1.1,"The actual moving player capsule stops at the party table without penetrating it")
	game.player.position=table.position+Vector3.UP*.08;game.collected=[1,2,3];game.lives=2;game.party.until_event=77;game.test_mode=false;game.save_run();game.test_mode=true;game.continue_run();await frames()
	check(not table_blocks(game.player.position) and game.collected==[1,2,3] and game.lives==2 and is_equal_approx(game.party.until_event,77),"Continuing from beneath new furniture moves the player to safety while keeping books, lives and the party timer")
	props=game.world.party_furnishings;var old_audio=props.music_boxes[0].audio;game.change_floor(1,game.map.world(Vector3i(17,1,17)));await frames()
	check(not is_instance_valid(old_audio) and game.world.party_furnishings.music_boxes.size()==2,"Floor changes remove old music emitters instead of layering extra music boxes")
	game.arcade.apply_effect("bomb");await frames();check(game.world.party_furnishings.tables.size()==6 and game.world.party_furnishings.balloons.size()==8,"Bomb-demolished interiors retain party furniture and balloons")
	game.state="menu";game.erase_run();game.queue_free();await frames(12);print("PARTY FURNISHINGS COMPLETE: ",failures.size()," failures");quit(0 if failures.is_empty() else 1)
