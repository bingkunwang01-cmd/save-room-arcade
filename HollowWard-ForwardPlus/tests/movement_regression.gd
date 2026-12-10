extends SceneTree
var game
var failures: Array=[]

func check(ok: bool,label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:failures.append(label)

func _initialize() -> void:
	call_deferred("run")

func frames(count: int) -> void:
	for i in range(count):await physics_frame

func touch(index: int,position: Vector2,pressed: bool) -> void:
	var event := InputEventScreenTouch.new();event.index=index;event.position=position;event.pressed=pressed;root.push_input(event,true)

func drag(index: int,position: Vector2,relative: Vector2) -> void:
	var event := InputEventScreenDrag.new();event.index=index;event.position=position;event.relative=relative;root.push_input(event,true)

func place(p: Vector3) -> void:
	game.player.move_stick=Vector2.ZERO;game.player.position=Vector3(p.x,0.08,p.z);game.player.velocity=Vector3.ZERO;game.player.rotation.y=0
	await frames(8)

func run() -> void:
	game=load("res://scripts/game.gd").new();root.add_child(game);await process_frame
	game.test_mode=true;game.start_new();game.state="play";game.ui.show_hud();game.immunity=999;game.set_process(false)
	await place(game.map.world(game.map.entry))
	var start: Vector3=game.player.position
	touch(0,Vector2(150,590),true);drag(0,Vector2(150,515),Vector2(0,-75))
	await frames(60)
	check(game.player.position.z<start.z-3.8,"Engine touch events move the body forward over 3.8m in one second")
	check(game.player.is_on_floor() and game.player.position.y> -0.02,"Player stays supported by solid floor while walking")
	var yaw=game.player.rotation.y
	touch(1,Vector2(1000,470),true);drag(1,Vector2(1035,470),Vector2(35,0));await frames(1)
	check(absf(game.player.rotation.y-yaw)>0.05 and game.player.move_stick.length()>0.9,"Two injected pointers move and turn simultaneously")
	if OS.get_cmdline_user_args().has("--touch-only"):
		game.queue_free();await create_timer(0.1).timeout;quit();return
	touch(0,Vector2(150,515),false);touch(1,Vector2(1035,470),false)
	await frames(2);var stopped: Vector3=game.player.position;await frames(30)
	check(Vector2(game.player.position.x-stopped.x,game.player.position.z-stopped.z).length()<0.02,"Releasing the finger stops physical displacement")
	game.selected_character="sayaka";await place(game.map.world(game.map.entry));start=game.player.position;game.player.move_stick=Vector2(0,-1);await frames(45)
	check(game.player.position.distance_to(start)>2.8,"Sayaka uses the same functioning movement body")
	# A blocked neighbor must stop movement instead of allowing wall penetration.
	var wall_cell := Vector2i.ZERO
	for c in game.map.grids[0]:
		if game.map.grids[0].has(c+Vector2i.RIGHT):continue
		# The bare-wall fixture must not include the new wall-side furniture.
		var p: Vector3=game.map.world(Vector3i(c.x,0,c.y))
		var approach := AABB(p+Vector3(.25,.1,-.4),Vector3(1.6,1.7,.8))
		var furnished=false
		for bounds in game.world.interior_obstacles:
			if approach.intersects(bounds):furnished=true;break
		if not furnished:wall_cell=c;break
	await place(game.map.world(Vector3i(wall_cell.x,0,wall_cell.y)));start=game.player.position
	game.player.move_stick=Vector2.RIGHT;await frames(75)
	var delta: float=game.player.position.x-start.x
	check(delta>0.8 and delta<1.65 and game.player.is_on_floor(),"Solid wall stops the capsule at the correct distance")
	# Walk a real, turning path under physics, rather than asserting input values.
	var origin := Vector2i(game.map.entry.x,game.map.entry.z)
	var queue: Array=[origin];var parents: Dictionary={origin:origin};var last=origin
	while not queue.is_empty():
		var c: Vector2i=queue.pop_front();last=c
		for d in game.map.DIRS:
			var next: Vector2i=c+d
			if game.map.grids[0].has(next) and not parents.has(next) and not game.map.graph.is_point_disabled(game.map.id(Vector3i(next.x,0,next.y))):parents[next]=c;queue.append(next)
	var route: Array=[]
	while last!=origin:route.append(last);last=parents[last]
	route.append(origin);route.reverse();route=route.slice(0,mini(24,route.size()))
	await place(game.map.world(game.map.entry))
	var reached=0;var turns=0;var previous_direction := Vector2i.ZERO
	for i in range(1,route.size()):
		var direction: Vector2i=route[i]-route[i-1]
		if i>1 and direction!=previous_direction:turns+=1
		previous_direction=direction
		var destination: Vector3=game.map.world(Vector3i(route[i].x,0,route[i].y))
		for frame in range(90):
			var offset: Vector3=destination-game.player.position;offset.y=0
			if offset.length()<0.13:reached+=1;break
			game.player.move_stick=Vector2(offset.x,offset.z).normalized();await physics_frame
		if reached<i:break
	game.player.move_stick=Vector2.ZERO
	check(reached==route.size()-1 and turns>=2,"Real body navigates %d maze cells and %d turns without sticking"%[reached,turns])
	check(absf(game.player.position.y)<0.04,"No floor sinking after the full turning route")
	for floor in [1,2,0]:
		game.change_floor(floor,game.map.world(Vector3i(3,floor,10)))
		await frames(45)
		check(game.player.is_on_floor() and game.player.position.y> -0.02,"Floor %d transition preserves physical grounding"%(floor+1))
	game.queue_free();await create_timer(0.15).timeout
	print("MOVEMENT REGRESSION COMPLETE: ",failures.size()," failures")
	quit(0 if failures.is_empty() else 1)
