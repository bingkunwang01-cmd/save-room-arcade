extends SceneTree
var game
var failures: Array=[]
func _initialize() -> void:call_deferred("run")
func check(ok: bool,message: String) -> void:
	print(("PASS " if ok else "FAIL ")+message)
	if not ok:failures.append(message)
func frames(count: int) -> void:
	for i in range(count):await physics_frame
func blocked_by_interior(p: Vector3) -> bool:
	var query := PhysicsShapeQueryParameters3D.new();var capsule := CapsuleShape3D.new();capsule.radius=.32;capsule.height=1.7
	query.shape=capsule;query.transform=Transform3D(Basis.IDENTITY,p+Vector3.UP*.96);query.exclude=[game.player.get_rid()];query.collision_mask=1
	for hit in game.player.get_world_3d().direct_space_state.intersect_shape(query,16):
		if hit.collider.name=="InteriorCollision":return true
	return false
func run() -> void:
	game=load("res://scripts/game.gd").new();root.add_child(game);await process_frame
	game.test_mode=true;game.start_new();game.state="play";game.immunity=999;game.set_process(false);game.set_physics_process(false);game.save_path="user://interiors-verification.json"
	for f in range(3):
		var start=Time.get_ticks_msec();game.change_floor(f,game.map.world(Vector3i(17,f,17)));await frames(2)
		print("FLOOR ",f+1," objects=",game.world.interior_placements.size()," build_ms=",Time.get_ticks_msec()-start)
		check(game.world.interior_placements.size()>=60,"Floor %d has furnished rooms and corridors"%(f+1))
		check(game.world.interior_stats.get("department_sign",0)>=5,"Floor %d has mounted department signs"%(f+1))
		check(game.world.interior_materials.size()==3,"Floor %d static fittings use three shared mesh batches"%(f+1))
		var collisions=0;var samples=0
		for cell in game.map.grids[f]:
			var p=game.map.world(Vector3i(cell.x,f,cell.y))
			if blocked_by_interior(p):collisions+=1
			samples+=1
			for d in [Vector2i.RIGHT,Vector2i.DOWN]:
				if game.map.grids[f].has(cell+d):
					for fraction in [.25,.5,.75]:
						if blocked_by_interior(p+Vector3(d.x,0,d.y)*game.map.TILE*fraction):collisions+=1
						samples+=1
		check(collisions==0,"Floor %d: %d real capsule samples leave all maze center routes clear"%[f+1,samples])
		var accessible=true
		for cabinet in game.map.cabinets:
			if cabinet.floor==f and blocked_by_interior(cabinet.front):accessible=false
		for vent in game.map.vents:
			if vent.floor!=f:continue
			for mouth in vent.mouths:
				if blocked_by_interior(game.map.world(Vector3i(mouth.outer.x,f,mouth.outer.y))):accessible=false
		check(accessible,"Floor %d: lockers and duct entrances remain accessible"%(f+1))
		game.world.set_brightness(1.4)
		var brightness=true
		for material in game.world.interior_materials:
			if not is_equal_approx(material.get_shader_parameter("brightness"),1.4):brightness=false
		check(brightness,"Floor %d brightness applies to new interior materials"%(f+1))
	game.change_floor(0,game.map.world(game.map.entry));await frames(3)
	var desk=null
	for item in game.world.interior_placements:
		if item.kind=="reception":desk=item;break
	var p: Vector3=desk.pos
	game.player.position=p+Vector3(0,.08,-2.2);game.player.velocity=Vector3.ZERO;game.player.rotation.y=0;game.player.move_stick=Vector2(0,1);game.set_physics_process(true);await frames(60);game.set_physics_process(false);game.player.move_stick=Vector2.ZERO
	check(game.player.position.z<p.z-.65 and game.player.position.z>p.z-1.1,"Actual moving capsule stops at the nurse desk without penetration")
	game.player.position=p+Vector3.UP*.08;game.collected=[1,2,3];game.lives=2;game.survival.reserve=4;game.test_mode=false;game.save_run();game.test_mode=true;game.continue_run();await frames(2)
	check(not blocked_by_interior(game.player.position) and game.player.position.distance_to(p)>.5,"An old save underneath new furniture resumes at a clear nearby maze point")
	check(game.collected==[1,2,3] and game.lives==2 and game.survival.reserve==4,"Furniture relocation preserves collected books, lives and ammunition")
	game.erase_run();game.queue_free();await create_timer(.1).timeout
	print("INTERIORS VERIFICATION COMPLETE: ",failures.size()," failures");quit(0 if failures.is_empty() else 1)
