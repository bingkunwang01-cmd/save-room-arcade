extends SceneTree
var game
var failures: Array=[]
func _initialize() -> void:call_deferred("run")
func check(ok: bool,message: String) -> void:
	print(("PASS " if ok else "FAIL ")+message)
	if not ok:failures.append(message)
func frames(n: int) -> void:
	for i in range(n):await physics_frame
func fresh(character: String="boundary") -> void:
	game.selected_character=character;game.start_new();game.state="play";game.world.visible=true;game.ui.show_hud();game.player.rotation.y=0;game.player.pitch=0;game.player.camera.rotation=Vector3.ZERO;game.immunity=999
	await frames(3)
func touch(index: int,p: Vector2,pressed: bool) -> void:
	var e := InputEventScreenTouch.new();e.index=index;e.position=p;e.pressed=pressed;root.push_input(e,true)
func mouse(p: Vector2,pressed: bool,device: int=-1) -> void:
	var e := InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.position=p;e.pressed=pressed;e.device=device;root.push_input(e,true)
func aim(at: Vector3) -> void:
	game.player.look_at(Vector3(at.x,game.player.position.y,at.z),Vector3.UP)
	var delta=at-game.player.camera.global_position;game.player.pitch=atan2(delta.y,Vector2(delta.x,delta.z).length());game.player.camera.rotation.x=game.player.pitch
func save_continue() -> void:
	game.test_mode=false;game.save_run();game.test_mode=true;game.continue_run();await frames(3)
func seed_for_roll(success: bool) -> int:
	var r := RandomNumberGenerator.new()
	for seed_value in range(1000):
		r.seed=seed_value
		if (r.randf()<.2)==success:return seed_value
	return 0
func run() -> void:
	game=load("res://scripts/game.gd").new();root.add_child(game);await process_frame;game.test_mode=true;game.set_process(false);game.set_physics_process(false);game.save_path="user://incidents-input-verification.json"
	await fresh()
	var p: Vector2=game.ui.crouch_button.get_global_rect().get_center()
	touch(4,p,true);mouse(p,true);await frames(2)
	check(game.player.crouched,"Touch followed by emulated mouse press crouches exactly once")
	touch(4,p,false);mouse(p,false);await frames(3)
	check(game.player.crouched,"Releasing touch and its emulated mouse leaves crouch toggled on")
	touch(4,p,true);touch(4,p,true);await frames(2);touch(4,p,false);mouse(p,false)
	check(not game.player.crouched,"Duplicate down notifications still produce only one stand-up toggle")
	game.ui.last_touch_usec=-1000000;mouse(p,true,0);mouse(p,false,0);await frames(2)
	check(game.player.crouched,"A real desktop mouse click uses the same single-toggle control path")
	game.player.set_crouched(false)
	game.ui.touch_only=true;game.ui.last_touch_usec=-1000000;mouse(p,true,0);touch(7,p,true);mouse(p,false,0);touch(7,p,false);await frames(2)
	check(game.player.crouched,"Mobile touch remains a single toggle even if a device-zero mouse event arrives first")
	game.ui.touch_only=false;game.player.set_crouched(false)
	var cab=game.map.cabinets[0];game.player.position=Vector3(cab.front.x,.08,cab.front.z);aim(cab.pos+Vector3.UP);game.ui.update_hud_controls();p=game.ui.interact_button.get_global_rect().get_center()
	touch(6,p,true);mouse(p,true);await frames(2);touch(6,p,false);mouse(p,false);await frames(3)
	check(game.survival.hidden_kind=="cabinet","Entering a locker remains latched after touch and mouse release")
	touch(6,p,true);mouse(p,true);await frames(2);touch(6,p,false);mouse(p,false);await frames(2)
	check(game.survival.hidden_kind=="","A second separate tap exits the locker exactly once")
	var minimap=game.ui.local_map;var center=minimap.size*.5
	check(minimap.project(game.player.position).distance_to(center)<.001 and minimap.clip_contents,"Local minimap centres the player and clips all map drawing")
	var near=game.player.position+Vector3.RIGHT*game.map.TILE*2;var far=game.player.position+Vector3.RIGHT*game.map.TILE*20
	check(minimap.on_map(near) and not minimap.on_map(far),"Local map shows nearby passages without exposing the whole floor")
	var old=game.player.position;game.player.position+=Vector3.RIGHT*game.map.TILE
	check(minimap.project(game.player.position).distance_to(center)<.001 and minimap.project(old).x<center.x-10,"Map scrolls continuously while the player stays at its centre")
	await fresh();var event=game.incidents
	event.rng.seed=seed_for_roll(false);event.update(59)
	check(event.gas_roll_count==0 and event.quake_roll_count==0 and event.gas_left==0,"No floor-event chance roll occurs before the first full minute")
	event.rng.seed=seed_for_roll(false);event.update(1)
	check(event.gas_roll_count==1 and event.quake_roll_count==1 and event.gas_left==0,"The one-minute gas roll can fail its twenty-percent chance")
	event.gas_roll=.01;event.quake_roll=60;event.rng.seed=seed_for_roll(true);event.update(.01)
	check(event.gas_left==45 and event.gas_roll_count==2,"A successful minute roll starts gas for exactly forty-five seconds")
	var ratio=float(event.gas_cells.size())/game.map.grids[0].size()
	check(ratio>.19 and ratio<.21,"Gas covers approximately one fifth of first-floor walkable area")
	check(event.gas_cells.keys().all(func(n):return game.map.key(n).y==0),"Toxic gas cells exist only on the first floor")
	var gas_point: Vector3=game.map.world(game.map.key(event.gas_cells.keys()[0]));game.player.position=gas_point+Vector3.UP*.08;var lives=game.lives;event.update(4)
	check(is_equal_approx(event.exposure,4) and event.in_gas and game.lives==lives,"Entering gas gradually drains a life segment without instant life loss")
	check(game.ui.vignette.material.get_shader_parameter("poison_blindness")>.39,"Toxic exposure progressively obscures the first-person view")
	game.player.position=game.map.world(game.map.entry)+Vector3.UP*.08;event.update(2)
	check(event.exposure>0 and event.exposure<4 and not event.in_gas and game.lives==lives,"Leaving within ten seconds avoids death and starts gradual recovery")
	event.update(8);check(event.exposure==0 and game.lives==lives,"Clean air fully restores the toxin health segment and vision")
	game.player.position=gas_point+Vector3.UP*.08;event.update(9.9)
	check(game.state=="play" and event.exposure>9.8,"Just under ten seconds of exposure is survivable")
	event.update(.11)
	check(game.state=="death" and game.lives==lives-1 and game.death_cause=="gas","Ten seconds of exposure causes one environmental death")
	await fresh();event=game.incidents;event.activate_gas();game.player.position=game.map.world(game.map.key(event.gas_cells.keys()[0]))+Vector3.UP*.08;event.update(3);var left=event.gas_left;var dose=event.exposure
	game.state="pause";event.update(25);check(event.gas_left==left and event.exposure==dose,"Pause freezes gas duration, exposure and minute-roll timers")
	game.state="play";await save_continue();event=game.incidents
	check(event.gas_left==left and event.exposure==dose and not event.gas_cells.is_empty(),"Save and continue preserve the gas region, remaining duration and exposure")
	game.change_floor(1,game.map.world(Vector3i(17,1,17)));event.update(1)
	check(not event.in_gas and event.exposure<dose,"Gas does not spread to floor two and clean-air recovery continues upstairs")
	game.player.position=game.map.world(game.map.entry);event.update(45)
	check(event.gas_left==0 and event.gas_cells.is_empty(),"Expired gas removes its hazard cells and visual region")
	await fresh();event=game.incidents;event.quake_roll=.01;event.rng.seed=seed_for_roll(false);event.update(.01)
	check(event.quake_roll_count==1 and event.quake_left==0,"The independent one-minute earthquake chance can fail")
	event.quake_roll=.01;event.rng.seed=seed_for_roll(true);event.update(.01);game.change_floor(2,game.map.world(Vector3i(33,2,33)));await frames(3)
	check(event.quake_left==30 and event.closed_edges.size()==3,"Third-floor quake starts a thirty-second event with three damaged passages")
	check(event.closed_edges.all(func(e):return not game.map.graph.are_points_connected(e.a,e.b) and not game.map.clown_graph.are_points_connected(e.a,e.b)),"Earthquake blockages change both ordinary and clown navigation")
	check(event.closed_edges.all(func(e):return event.same_floor_route(e.a,e.b)),"Every damaged passage has a valid alternate route on the same floor")
	var blocked=true
	for edge in event.closed_edges:
		var a=game.map.world(game.map.key(edge.a));var b=game.map.world(game.map.key(edge.b));var axis=(b-a).normalized();game.player.position=(a+b)*.5-axis*1.2+Vector3.UP*.08;game.player.velocity=Vector3.ZERO;await frames(1)
		var hit=game.player.move_and_collide(axis*2.4)
		if hit==null or hit.get_collider().name!="QuakeCollision":blocked=false
	check(blocked,"Real player capsule is stopped by both fissures and rubble piles")
	var edges=event.closed_edges.duplicate(true);event.update(1)
	check(absf(game.player.camera.h_offset)>0 or absf(game.player.camera.v_offset)>0,"A quake produces actual camera shake on the third floor")
	await save_continue();event=game.incidents
	check(event.quake_left==29 and event.closed_edges.size()==edges.size(),"Saving and continuing reconstruct quake duration, blocked edges and collision meshes")
	game.change_floor(0,game.map.world(game.map.entry));event.update(.1)
	check(game.player.camera.h_offset==0 and game.player.camera.v_offset==0,"Changing floors removes quake shake from unaffected floors")
	event.update(30)
	check(event.closed_edges.is_empty() and edges.all(func(e):return game.map.graph.are_points_connected(e.a,e.b) and game.map.clown_graph.are_points_connected(e.a,e.b)),"Quake expiry restores every damaged route for both pathfinders")
	# The hound wanders locally and cannot leave its dedicated floor.
	await fresh();var dog=game.hound;var before: Vector3=dog.position
	for i in range(100):dog.update(.1)
	check(dog.cooldown==0 and not dog.attached and game.map.cell_at(dog.position,1).y==1 and Array(dog.route).all(func(n):return game.map.key(n).y==1),"Passive hound patrol routes stay entirely on the second floor")
	check(game.player.restraint_multiplier==1 and game.lives==3,"Hound has no attack damage or influence from another floor")
	var safe: Vector3=game.map.world(game.map.nearest(game.map.world(Vector3i(33,1,3)),1));game.change_floor(1,safe);dog.position=safe+Vector3.FORWARD*.7;dog.route=PackedInt64Array();dog.repath=10;dog.index=0;var hp=game.lives;dog.update(0)
	check(dog.attached and game.lives==hp and game.player.restraint_multiplier<.2,"Contact attaches the hound with severe slowing and no health damage")
	for m in game.monsters:m.floor=0
	game.enemy_motion.sync_all();game.player.rotation.y=0;var slow_start: Vector3=game.player.position;game.player.move_stick=Vector2(0,-1);game.set_physics_process(true)
	for i in range(60):
		await physics_frame;dog.update(1.0/60)
	game.set_physics_process(false);game.player.move_stick=Vector2.ZERO
	var moved=game.player.position.distance_to(slow_start)
	check(moved>.3 and moved<.8 and game.lives==hp,"Attached grip slows actual player movement to a crawl without dealing damage")
	game.ui.update_hud_controls();p=game.ui.push_button.get_global_rect().get_center();touch(8,p,true);mouse(p,true);dog.update(2)
	check(dog.attached and is_equal_approx(dog.push_progress,2) and game.survival.action=="push","Holding the actual PUSH touch button advances the generated struggle animation")
	touch(8,p,false);mouse(p,false);dog.update(1)
	check(dog.attached and dog.push_progress==2 and not dog.pressing,"Releasing PUSH stops progress without freeing the hound early")
	await save_continue();dog=game.hound
	check(dog.attached and dog.push_progress==2 and game.player.restraint_multiplier<.2 and not dog.pressing,"Hound attachment and earned struggle progress survive saving without a stuck held button")
	game.ui.update_hud_controls();p=game.ui.push_button.get_global_rect().get_center();touch(9,p,true);dog.update(3.99)
	check(dog.attached,"Less than six seconds of accumulated pushing cannot release the grip")
	dog.update(.02);touch(9,p,false)
	check(not dog.attached and dog.cooldown==30 and game.player.restraint_multiplier==1 and game.lives==hp,"Six seconds of pushing releases the dog and starts a thirty-second retreat")
	var retreat_start: Vector3=dog.position
	for i in range(90):
		await physics_frame;dog.update(1.0/60)
	check(dog.position.distance_to(retreat_start)>3 and dog.cooldown>28,"Released hound physically runs away quickly while its cooldown counts down")
	dog.cooldown=30
	dog.position=game.player.position;dog.update(1)
	check(not dog.attached and not dog.bite() and dog.cooldown==29,"A retreating hound cannot immediately bite again")
	dog.update(29.1);dog.position=game.player.position;dog.update(0)
	check(dog.attached,"Hound can restrain again after the cooldown has fully elapsed")
	game.survival.equipped=true;game.survival.loaded=true;game.survival.action="idle";var reserve=game.survival.reserve
	check(game.survival.fire() and not dog.attached and dog.cooldown==30 and not game.survival.loaded and game.survival.reserve==reserve,"Firing at an attached hound spends one loaded round and immediately releases it")
	dog.cooldown=0;dog.position=game.player.position;game.survival.action="idle";dog.bite();game.change_floor(0,game.map.world(game.map.entry))
	check(not dog.attached and game.player.restraint_multiplier==1 and not dog.visible,"Leaving floor two releases the grip and does not bring the dog upstairs or downstairs")
	check(["boundary","sayaka","teio"].all(func(c):return game.ui.push_sheets.has(c)),"All three characters load their own six-frame push animations")
	game.change_floor(1,game.map.world(Vector3i(33,1,3)));dog.cooldown=0;game.clock_skill.create_body(game.player.position+Vector3.FORWARD*4,Vector3.ZERO);game.clock_skill.floor_index=1;game.clock_skill.start_ringing();dog.update(.01)
	check(dog.lured and game.map.key(dog.goal).y==1 and Array(dog.route).all(func(n):return game.map.key(n).y==1),"A same-floor alarm clock attracts the hound without violating its floor restriction")
	game.erase_run();game.menu();p=Vector2(261,419);mouse(p,true);mouse(p,false);await frames(2)
	check(game.state=="mode","Menu buttons still accept the native emulated-mouse path used by mobile touch")
	game.erase_run();game.queue_free();await create_timer(.15).timeout
	print("INCIDENT / INPUT VERIFICATION COMPLETE: ",failures.size()," failures");quit(0 if failures.is_empty() else 1)
