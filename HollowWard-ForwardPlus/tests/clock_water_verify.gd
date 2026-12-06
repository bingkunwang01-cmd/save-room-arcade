extends SceneTree
var game
var failures: Array=[]
func _initialize() -> void:call_deferred("run")
func check(ok: bool,message: String) -> void:
	print(("PASS " if ok else "FAIL ")+message)
	if not ok:failures.append(message)
func frames(count: int,modules: bool=false) -> void:
	for i in range(count):
		await physics_frame
		if modules:game.clock_skill.update(1.0/60);game.survival.update(1.0/60);game.hazards.update(1.0/60)
func fresh(character: String="boundary") -> void:
	game.selected_character=character;game.start_new();game.state="play";game.world.visible=true;game.ui.show_hud();game.player.rotation.y=0;game.player.pitch=0;game.player.camera.rotation=Vector3.ZERO;game.immunity=999
	await frames(3)
func local_path(start: Vector3i,depth: int) -> Array:
	var queue: Array=[start];var parent={start:start};var distances={start:0};var index=0;var goal=start
	while index<queue.size():
		var current: Vector3i=queue[index];index+=1;goal=current
		if distances[current]>=depth:break
		for n in game.map.graph.get_point_connections(game.map.id(current)):
			var next: Vector3i=game.map.key(n)
			if next.y!=start.y or game.map.graph.is_point_disabled(n) or parent.has(next):continue
			parent[next]=current;distances[next]=distances[current]+1;queue.append(next)
	var path: Array=[goal]
	while path.back()!=start:path.append(parent[path.back()])
	path.reverse();return path
func run() -> void:
	game=load("res://scripts/game.gd").new();root.add_child(game);await process_frame;game.test_mode=true;game.set_process(false);game.set_physics_process(false);game.save_path="user://clock-water-verification.json"
	await fresh()
	for link in game.map.stairs:
		if link.b.y!=2:continue
		var connected=game.map.local_component(Vector2i(link.b.x,link.b.z),2)
		check(connected.size()>700,"Third-floor landing %s connects to the main floor without taking another staircase"%str(link.b))
		game.change_floor(1,game.map.world(link.a));game.stair_cooldown=0;game.check_stairs_and_exit();await frames(3)
		check(game.floor_index==2,"Actual stair trigger reaches floor three from %s"%str(link.a))
		var route=local_path(link.b,4);var reached=0
		game.player.rotation.y=0;game.set_physics_process(true)
		for c in route.slice(1):
			var destination: Vector3=game.map.world(c)
			for i in range(100):
				var delta: Vector3=destination-game.player.position;delta.y=0
				if delta.length()<.15:reached+=1;break
				game.player.move_stick=Vector2(delta.x,delta.z).normalized();await physics_frame
		game.set_physics_process(false);game.player.move_stick=Vector2.ZERO
		check(reached==route.size()-1 and game.player.position.distance_to(game.map.world(link.b))>7,"Real player walks out of that landing through four floor-three passages")
	await fresh("sayaka");check(not game.clock_skill.throw_clock(),"Sayaka cannot use Boundary's exclusive clock")
	await fresh("teio");check(not game.clock_skill.throw_clock(),"Teio cannot use Boundary's exclusive clock")
	await fresh()
	var skill=game.clock_skill
	check(skill.throw_clock() and game.survival.action=="clock" and skill.cooldown==60,"Boundary starts a full clock draw with a sixty-second cooldown")
	check(not game.survival.fire() and not skill.throw_clock(),"Throw animation prevents gunfire and duplicate clock use")
	game.survival.update(.3);check(not skill.released and not is_instance_valid(skill.body),"Retrieval phase finishes before the physical clock is released")
	game.survival.update(.6);check(skill.phase=="airborne" and skill.body is RigidBody3D,"Release creates an actual continuous-collision rigid body")
	var release_position: Vector3=skill.body.position
	game.state="pause";skill.update(0);var paused_position: Vector3=skill.body.position;var cooldown=skill.cooldown;await frames(20)
	check(skill.body.position.distance_to(paused_position)<.001 and skill.cooldown==cooldown,"Pause freezes the airborne clock and its cooldown")
	game.state="play";skill.update(0)
	check(skill.body.linear_velocity.length()>5,"Resuming the airborne clock preserves its forward throwing velocity")
	await frames(135,true)
	print("CLOCK FLIGHT release=",release_position," landed=",skill.body.position)
	check(skill.is_active() and skill.ringing_left>18 and skill.ringing_left<=20,"Real ground contact and landing bounce start twenty seconds of ringing")
	check(skill.body.position.distance_to(release_position)>2 and skill.body.position.y<.5,"Thrown clock travels forward and physically settles near the floor")
	check(game.survival.loaded and game.survival.reserve==1,"Using the clock does not consume gun ammunition")
	for m in game.monsters:m.flee=0;m.repath=0
	game.update_monsters(.01)
	check(game.monsters.all(func(m):return m.state=="lured" and game.choose_target(m,game.director.enemy_cell(m))==skill.target_cell(m)),"All five pursuers on every floor choose the ringing clock instead of the player")
	var positions=game.monsters.map(func(m):return m.pos);game.frozen=10;game.update_monsters(.2)
	check(range(5).all(func(i):return game.monsters[i].pos==positions[i]),"Blue-book freeze takes priority over the clock distraction")
	game.frozen=0;game.monsters[0].flee=3;game.update_monsters(.1)
	check(game.monsters[0].state=="flee","A shot creature retains its twenty-second retreat priority")
	game.monsters[0].flee=0
	game.change_floor(1,game.map.world(Vector3i(17,1,17)));await frames(2)
	check(skill.is_active() and skill.floor_index==0 and not skill.body.visible,"Clock keeps attracting across floors after the player takes the stairs")
	skill.ringing_left=12.5;skill.cooldown=39;game.hazards.slow_left=.9;game.survival.reserve=4
	game.test_mode=false;game.save_run();game.test_mode=true;game.continue_run();await frames(2)
	check(skill.is_active() and skill.ringing_left==12.5 and skill.cooldown==39 and skill.floor_index==0,"Save restores the active clock, its floor, duration and cooldown")
	check(is_equal_approx(game.hazards.slow_left,.9) and game.player.surface_multiplier==.65 and game.survival.reserve==4,"Save preserves water slowdown and ammunition together")
	skill.update(12.4);check(skill.is_active(),"Distraction remains active immediately before twenty seconds expire")
	skill.update(.2);check(not skill.is_active() and game.monsters.all(func(m):return m.repath==0),"Distraction ends on time and all pursuers replan")
	await fresh()
	skill.throw_clock();game.survival.update(.3);game.test_mode=false;game.save_run();game.test_mode=true;game.continue_run();await frames(2)
	check(game.survival.action=="clock" and is_equal_approx(game.survival.action_time,.3),"Continuing during retrieval restores the correct animation phase")
	game.survival.update(.6);var body_id=skill.body.get_instance_id();game.survival.update(.5)
	check(skill.released and skill.body.get_instance_id()==body_id,"Resumed animation releases exactly one physical clock")
	game.change_floor(1,game.map.world(Vector3i(17,1,17)));skill.update(.4)
	check(skill.is_active() and skill.floor_index==0 and not skill.body.visible,"Changing floors during flight safely lands the clock on its original floor")
	await fresh();game.player.rotation.y=PI;skill.throw_clock();game.survival.update(.9);await frames(135,true)
	check(skill.is_active() and skill.body.position.z<game.map.world(game.map.entry).z+1.5,"A clock thrown at the closed entrance collides with the doors and lands on the player's side")
	await fresh();game.change_floor(1,game.map.world(Vector3i(17,1,17)));await frames(2)
	check(game.map.puddles.size()==24 and game.world.get_node_or_null("SurgicalPuddles")!=null,"Second floor renders twenty-four water patches in one instanced mesh")
	var puddle=game.map.puddles[0];game.player.position=puddle.pos+Vector3.UP*.08;game.player.velocity=Vector3.ZERO;game.hazards.update(.01)
	check(game.hazards.wet and game.player.surface_multiplier==.65,"Stepping into the visible puddle applies a thirty-five-percent slowdown")
	var cell=game.map.cell_at(puddle.pos,1);var direction=Vector2i.ZERO
	for d in game.map.DIRS:
		var next=Vector3i(cell.x+d.x,1,cell.z+d.y)
		if game.map.graph.has_point(game.map.id(next)) and not game.map.graph.is_point_disabled(game.map.id(next)) and game.map.graph.are_points_connected(game.map.id(cell),game.map.id(next)):direction=d;break
	game.player.rotation.y=0;game.player.move_stick=Vector2(direction.x,direction.y);var start: Vector3=game.player.position;game.set_physics_process(true);await frames(60,true);game.set_physics_process(false);game.player.move_stick=Vector2.ZERO
	var distance=Vector2(game.player.position.x-start.x,game.player.position.z-start.z).length()
	check(distance>2.4 and distance<3.2,"Actual movement through water is about 2.86 metres per second")
	game.player.position=game.map.world(game.map.stairs[0].b)+Vector3.UP*.08;game.hazards.update(.1)
	check(not game.hazards.wet and game.player.surface_multiplier==.65,"Slowdown lingers briefly after leaving the puddle")
	game.hazards.update(1.6);check(game.player.surface_multiplier==1 and game.hazards.slow_left==0,"Normal movement speed returns after the short recovery")
	game.change_floor(2,game.map.world(Vector3i(3,2,10)));await frames(2)
	check(game.world.get_node_or_null("SurgicalPuddles")==null and game.player.surface_multiplier==1,"Water rendering and slowing do not leak onto the other floors")
	var clown=game.monsters[4];clown.floor=2;clown.pos=game.player.position+Vector3(2,0,0);clown.repath=999;clown.route=PackedInt64Array();clown.flee=0;game.update_monsters(0);var near_db: float=clown.audio.volume_db
	clown.pos=game.player.position+Vector3(28,0,0);game.update_monsters(0)
	check(near_db>clown.audio.volume_db+18,"Clown laughter becomes substantially louder as it approaches")
	var laugh=load("res://assets/clown_laugh.wav");check(laugh!=null and laugh.get_length()>=8,"A dedicated original clown-laughter sound is included")
	await fresh()
	var left := InputEventScreenTouch.new();left.index=0;left.position=Vector2(150,590);left.pressed=true;root.push_input(left,true)
	var move := InputEventScreenDrag.new();move.index=0;move.position=Vector2(150,515);move.relative=Vector2(0,-75);root.push_input(move,true)
	var button := InputEventScreenTouch.new();button.index=1;button.position=Vector2(1170,425);button.pressed=true;root.push_input(button,true);await frames(1)
	check(game.survival.action=="clock" and game.player.move_stick.length()>.9,"A second touch can trigger the clock while the first finger keeps moving")
	check(game.ui.clock_sheet!=null,"Boundary's complete six-pose clock hand animation is loaded")
	game.erase_run();game.queue_free();await create_timer(.15).timeout
	print("CLOCK WATER VERIFICATION COMPLETE: ",failures.size()," failures");quit(0 if failures.is_empty() else 1)
