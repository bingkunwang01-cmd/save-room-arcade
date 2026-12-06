extends SceneTree
var game
var failures: Array=[]
func check(ok: bool,label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:failures.append(label)
func _initialize() -> void:call_deferred("run")
func aim(at: Vector3) -> void:
	game.player.look_at(Vector3(at.x,game.player.global_position.y,at.z),Vector3.UP)
	var delta: Vector3=at-game.player.camera.global_position
	game.player.pitch=atan2(delta.y,Vector2(delta.x,delta.z).length());game.player.camera.rotation=Vector3(game.player.pitch,0,0)
func run() -> void:
	game=load("res://scripts/game.gd").new();root.add_child(game);await process_frame
	game.test_mode=true;game.start_new();game.state="play";game.immunity=999;game.set_process(false);game.set_physics_process(false);game.save_path="user://survival-verification.json"
	await physics_frame;await physics_frame
	var s=game.survival
	check(s.loaded and s.reserve==1,"Starting total is two rounds: one chambered, one spare")
	var counts=[0,0,0]
	for item in game.map.ammo:counts[item.cell.y]+=1
	check(counts==[3,3,3],"Exactly three ammunition pickups on each floor")
	check(game.map.barriers.size()==9 and game.map.cabinets.size()==12,"Three board barriers and four lockers on each floor")
	var vent_counts=[0,0,0]
	for vent in game.map.vents:vent_counts[vent.floor]+=1
	check(vent_counts==[3,3,3],"Three crawlable duct routes on every floor")
	var protected=true
	for floor in range(3):
		for cell in game.map.vent_cells[floor]:
			if game.map.graph.has_point(game.map.id(Vector3i(cell.x,floor,cell.y))):protected=false
	check(protected,"Pursuit graph excludes all ventilation-only cells")
	game.player.rotation.y=0;game.player.camera.rotation.x=0.6
	check(s.fire() and not s.loaded and s.reserve==1,"Firing consumes only the chambered cartridge")
	s.update(0.5);check(not s.fire() and s.reserve==1,"Empty chamber cannot fire a second shot")
	check(s.reload_weapon(),"Manual single-round reload starts")
	s.update(1.7);check(s.loaded and s.reserve==0,"Reload transfers exactly one spare round into chamber")
	check(not s.reload_weapon(),"Loaded chamber cannot duplicate ammunition")
	s.toggle_weapon();s.update(0.6);check(not s.equipped and not s.fire(),"Stowed weapon cannot fire")
	s.toggle_weapon();s.update(0.6);check(s.equipped,"Draw animation restores equipped weapon")
	var monster=game.monsters[0];monster.floor=0;monster.pos=game.map.world(game.map.entry)+Vector3(0,0,-7.2);monster.flee=0;monster.repath=0
	game.player.position=game.map.world(game.map.entry)+Vector3.UP*0.08;aim(monster.pos+Vector3.UP*1.3)
	check(s.fire() and is_equal_approx(monster.flee,20),"A clear aimed shot makes the struck monster flee for 20 seconds")
	var old_pos: Vector3=monster.pos
	for i in range(40):game.update_monsters(0.1)
	check(monster.state=="flee" and monster.pos.distance_to(old_pos)>1,"Frightened monster physically retreats along the maze")
	game.update_monsters(16.1);check(monster.flee==0 and monster.state=="hunt","Pursuit resumes when the 20-second retreat expires")
	# A wall between two corridors must stop the ray before the target.
	var wall_test=null
	for p in game.map.grids[0]:
		if not game.map.grids[0].has(p+Vector2i.UP) and game.map.grids[0].has(p+Vector2i.UP*2):wall_test=p;break
	game.player.position=game.map.world(Vector3i(wall_test.x,0,wall_test.y))+Vector3.UP*0.08
	monster.pos=game.map.world(Vector3i(wall_test.x,0,wall_test.y-2));monster.flee=0;s.loaded=true;s.action="idle";aim(monster.pos+Vector3.UP*1.3)
	await physics_frame;s.fire();check(monster.flee==0,"Shot cannot frighten a monster through a solid wall")
	s.update(0.5);game.knowledge=0;s.search_suppression=0;game.update_monsters(0.1)
	check(game.last_known==game.map.nearest(game.player.position,0),"Pursuers automatically acquire player location without line of sight")
	var cabinet=null
	for item in game.world.interactables:
		if item.kind=="cabinet":cabinet=item;break
	game.player.position=cabinet.pos+Vector3(-1.4,-cabinet.pos.y+0.08,0);aim(cabinet.pos);await physics_frame
	check(s.interact() and s.hidden_kind=="cabinet","Facing a nearby locker allows entering it")
	var lives=game.lives;game.caught();check(game.lives==lives,"Hidden player cannot be captured")
	game.update_monsters(0.1);check(game.knowledge==0 and game.monsters.all(func(m):return m.state!="hunt"),"All five monsters lose tracking while player hides in a locker")
	var watcher=game.monsters[0];watcher.floor=0;watcher.pos=game.map.world(game.map.nearest(s.hide_return,0));watcher.repath=0;watcher.wait=0;watcher.flee=0
	var distances: Dictionary=game.map.distances_from(game.map.nearest(game.player.position,0))
	var start_distance: int=distances.get(game.map.id(game.map.nearest(watcher.pos,0)),0)
	for i in range(25):game.update_monsters(0.1)
	check(int(distances.get(game.map.id(game.map.nearest(watcher.pos,0)),0))>start_distance,"A nearby pursuer moves away from the occupied hiding place")
	check(not s.fire(),"Player cannot shoot while concealed")
	s.exit_hiding();check(s.hidden_kind=="" and is_equal_approx(s.search_suppression,8),"Leaving hiding grants eight seconds of lost tracking")
	s.search_suppression=0;game.update_monsters(0.1);check(game.knowledge>0,"Automatic lock returns after lost-trail grace")
	var board=game.map.barriers[0]
	s.break_barrier(board.id)
	check(s.broken.has(board.id) and not game.map.graph.is_point_disabled(game.map.id(board.cell)),"Broken boards immediately reopen the AI navigation route")
	var item=game.map.ammo[0];game.player.position=game.map.world(item.cell)+Vector3.UP*0.08
	var before=s.reserve;s.update(0.01);s.update(0.01)
	check(s.ammo_taken.has(item.id) and s.reserve==before+1,"A cartridge pickup grants one round only once")
	s.loaded=false;s.reserve=4;monster.flee=13;game.player.set_crouched(true);game.test_mode=false;game.save_run();game.test_mode=true
	game.continue_run();game.test_mode=true
	check(not s.loaded and s.reserve==4 and s.broken.has(board.id) and s.ammo_taken.has(item.id) and game.player.crouched,"Save restores weapon, ammo, broken boards, pickups and crouch")
	check(is_equal_approx(game.monsters[0].flee,13),"Save preserves remaining monster retreat time")
	var vent=game.map.vents[0];var p: Vector2i=vent.cells[1]
	game.player.position=game.map.world(Vector3i(p.x,0,p.y))+Vector3.UP*.08;s.hidden_kind="vent";s.hidden_id=vent.id;game.player.set_crouched(true)
	game.test_mode=false;game.save_run();game.test_mode=true;game.continue_run();game.test_mode=true
	var saved_cell: Vector3i=game.map.cell_at(game.player.position,0)
	check(s.hidden_kind=="vent" and game.map.vent_cells[0].has(Vector2i(saved_cell.x,saved_cell.z)),"Continuing a save inside a duct preserves the hidden position")
	s.exit_hiding(true);game.player.set_crouched(false)
	for candidate in game.world.interactables:
		if candidate.kind=="cabinet":cabinet=candidate;break
	game.player.position=cabinet.pos+Vector3(-1.4,-cabinet.pos.y+0.08,0);aim(cabinet.pos);await physics_frame;s.interact()
	game.test_mode=false;game.save_run();game.test_mode=true;game.continue_run();game.test_mode=true
	check(s.hidden_kind=="cabinet" and game.player.collision_mask==0,"Continuing a locker save restores concealed state safely")
	game.erase_run();game.queue_free();await create_timer(0.1).timeout
	print("SURVIVAL VERIFICATION COMPLETE: ",failures.size()," failures");quit(0 if failures.is_empty() else 1)
