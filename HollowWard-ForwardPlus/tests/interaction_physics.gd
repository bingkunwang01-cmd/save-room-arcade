extends SceneTree
var game
var failures: Array=[]
func check(ok: bool,label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:failures.append(label)
func _initialize() -> void:call_deferred("run")
func frames(n: int) -> void:
	for i in range(n):await physics_frame
func fresh() -> void:
	game.start_new();game.state="play";game.ui.show_hud();game.player.rotation.y=0;game.immunity=999;await frames(3)
func run() -> void:
	game=load("res://scripts/game.gd").new();root.add_child(game);await process_frame;game.test_mode=true;game.set_process(false)
	await fresh()
	var board=null
	for b in game.map.barriers:
		if b.cell.y==0:board=b;break
	var axis=Vector3.RIGHT if board.along_x else Vector3.BACK
	var center: Vector3=game.map.world(board.cell)
	game.player.position=center-axis*game.map.TILE+Vector3.UP*0.08;game.player.velocity=Vector3.ZERO;game.player.rotation.y=atan2(-axis.x,-axis.z);game.player.move_stick=Vector2(0,-1)
	await frames(65)
	check(game.player.position.distance_to(center)>0.4 and (game.player.position-center).dot(axis)<0,"Unbroken boards physically stop the character")
	check(game.survival.interact() and game.survival.action=="kick","Nearby board interaction starts a kick animation")
	game.survival.update(0.3);await frames(3);game.survival.update(0.4);await frames(65)
	check((game.player.position-center).dot(axis)>1.8,"After kick impact the physical passage becomes traversable")
	await fresh()
	var mouth=null
	for vent in game.map.vents:
		if vent.floor!=0:continue
		for m in vent.mouths:
			if not game.map.graph.is_point_disabled(game.map.id(Vector3i(m.outer.x,0,m.outer.y))):mouth=m;break
		if mouth!=null:break
	var direction: Vector2i=mouth.inner-mouth.outer
	game.player.position=game.map.world(Vector3i(mouth.outer.x,0,mouth.outer.y))+Vector3.UP*0.08;game.player.velocity=Vector3.ZERO;game.player.rotation.y=0;game.player.move_stick=Vector2(direction.x,direction.y)
	await frames(70)
	var cell: Vector3i=game.map.cell_at(game.player.position,0)
	check(not game.map.vent_cells[0].has(Vector2i(cell.x,cell.z)),"Standing character cannot pass under the duct ceiling")
	game.survival.toggle_crouch();await frames(45);game.survival.update(0.01)
	cell=game.map.cell_at(game.player.position,0)
	check(game.player.crouched and game.map.vent_cells[0].has(Vector2i(cell.x,cell.z)),"Crouched capsule physically enters the ventilation passage")
	check(game.survival.hidden_kind=="vent" and game.player.camera.position.y<0.9,"Entering a duct lowers the view and suppresses targeting")
	game.survival.toggle_crouch();check(game.player.crouched,"Standing up is blocked while underneath the low ceiling")
	game.player.move_stick=-Vector2(direction.x,direction.y);await frames(90);game.survival.update(0.01)
	check(not game.survival.is_hidden() and game.survival.search_suppression>0,"Crawling back out restores normal space with lost-trail grace")
	game.survival.toggle_crouch();check(not game.player.crouched,"Player can stand up after leaving the duct")
	await fresh()
	var left := InputEventScreenTouch.new();left.index=0;left.position=Vector2(150,590);left.pressed=true;root.push_input(left,true)
	var move := InputEventScreenDrag.new();move.index=0;move.position=Vector2(150,515);move.relative=Vector2(0,-75);root.push_input(move,true)
	var fire := InputEventScreenTouch.new();fire.index=1;fire.position=Vector2(1170,500);fire.pressed=true;root.push_input(fire,true)
	await frames(1)
	check(not game.survival.loaded and game.player.move_stick.length()>0.9,"Second finger can fire while the first finger keeps moving")
	game.queue_free();await create_timer(0.1).timeout
	print("INTERACTION PHYSICS COMPLETE: ",failures.size()," failures");quit(0 if failures.is_empty() else 1)
