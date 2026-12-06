extends SceneTree
var game
var failures: Array=[]
func _initialize() -> void:call_deferred("run")
func check(ok: bool,label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:failures.append(label)
func frames(n: int=3) -> void:
	for i in range(n):await physics_frame
func fresh(character: String="sorcerer") -> void:
	game.selected_character=character;game.start_new();game.state="play";game.world.visible=true;game.ui.show_hud();game.player.rotation.y=0;game.player.pitch=0;game.player.camera.rotation=Vector3.ZERO;game.immunity=999
	for m in game.monsters:m.floor=1
	game.enemy_motion.sync_all();await frames()
func save_continue() -> void:
	game.test_mode=false;game.save_run();game.test_mode=true;game.continue_run();await frames()
func touch(button: Button) -> void:
	for pressed in [true,false]:
		var e=InputEventScreenTouch.new();e.index=9;e.position=button.get_global_rect().get_center();e.pressed=pressed;root.push_input(e,true)
func run() -> void:
	game=load("res://scripts/game.gd").new();root.add_child(game);await process_frame;game.test_mode=true;game.set_process(false);game.set_physics_process(false);game.game_audio.set_process(false);game.save_path="user://additions-verification.json"
	await fresh()
	check(game.lives==2 and game.max_lives()==2 and game.player.can_crouch,"Sorcerer starts with two lives and can crouch")
	check(game.player.standing_eye==1.42 and game.player.capsule.height<1.6,"Sorcerer has an actual shorter viewpoint and collision capsule")
	var origin: Vector3=game.player.position;touch(game.ui.blink_button)
	check(game.player.position.distance_to(origin)>10.5 and game.player.position.distance_to(origin)<=10.81 and game.sorcerer.cooldown==10,"Real touch button blinks approximately three map cells and starts a ten-second cooldown")
	check(game.sorcerer.clear_at(game.player.position) and not game.sorcerer.blink(),"Blink lands clear of geometry and cannot bypass its cooldown")
	game.state="pause";game.sorcerer.update(20);check(game.sorcerer.cooldown==10,"Pause freezes blink cooldown")
	game.state="play";game.sorcerer.update(3);await save_continue();check(game.sorcerer.cooldown==7 and game.selected_character=="sorcerer","Continuation preserves the new character and remaining cooldown")
	game.sorcerer.update(7);check(game.sorcerer.cooldown==0,"Blink recharges after ten active seconds")
	await fresh();var fixture={}
	for b in game.map.books:
		if b.cell.y!=0:continue
		for d in game.map.DIRS:
			var p: Vector3=game.map.world(b.cell)+Vector3(d.x,0,d.y)*2.6+Vector3.UP*.08
			if game.sorcerer.clear_at(p):
				game.player.position=p
				if game.pickup_visible(game.map.world(b.cell)):fixture={"book":b,"pos":p};break
		if not fixture.is_empty():break
	check(not fixture.is_empty(),"A real open corridor supports a 2.6 metre pickup fixture")
	game.selected_character="boundary";game.update_books();check(not game.collected.has(fixture.book.id),"Ordinary character cannot collect the fixture book from 2.6 metres")
	game.selected_character="sorcerer";game.update_books();check(game.collected.has(fixture.book.id),"Sorcerer automatically collects the same visible book from 2.6 metres")
	await fresh();var archive=game.map.secret
	check(game.map.books.size()==150 and not game.secret_room.opened,"Archive reward is independent of the original 150 books")
	check(game.map.path(game.map.entry,archive.center).is_empty() and game.map.clown_graph.get_id_path(game.map.id(archive.outer),game.map.id(archive.inner)).is_empty(),"Both pursuit graphs exclude the locked archive")
	check(not game.secret_room.enter_code("123456") and not game.secret_room.opened,"Wrong code cannot unlock the archive")
	game.player.position=game.map.world(archive.outer)+Vector3.UP*.08;game.sorcerer.blink()
	check(game.player.position.z>archive.door.z and not game.sorcerer.clear_at(game.map.world(archive.center)),"Blink cannot enter or bypass the locked archive")
	game.ui.show_keypad()
	for digit in "666999":game.ui.keypad_digit(digit)
	game.ui.submit_keypad();game.secret_room.update(2);await frames()
	check(game.secret_room.opened and game.state=="play" and game.map.path(game.map.entry,archive.center).size()>0,"Entering 666999 through the keypad opens the physical annex and navigation")
	game.player.position=archive.book+Vector3(.9,.08,0);var count=game.collected.size();game.secret_room.update(.1)
	check(game.secret_room.taken and game.lives==3 and game.max_lives()==3 and game.collected.size()==count,"Picking up the archive book adds exactly one life and one life slot without changing book count")
	game.secret_room.update(2);check(game.lives==3,"Archive life book cannot be collected twice")
	game.lives=2;await save_continue();check(game.secret_room.taken and game.secret_room.opened and game.max_lives()==3 and game.lives==2,"Archive state and earned life capacity persist without refilling spent lives")
	var saved_position: Vector3=game.player.position;await save_continue();check(game.player.position.distance_to(saved_position)<.1,"A save inside the new annex restores at the same interior position")
	game.change_floor(1,game.map.world(Vector3i(3,1,10)));await frames()
	check(game.additions.lamps.size()>=20,"Second floor includes many suspended lamps")
	game.additions.update();var rotation: Vector3=game.additions.lamps[0].node.rotation;game.elapsed+=1;game.additions.update();check(rotation.distance_to(game.additions.lamps[0].node.rotation)>.02,"Suspended lamps swing continuously in the real scene")
	game.change_floor(0,game.map.world(game.map.entry));await frames();check(int(game.world.interior_stats.get("iron_rack",0))>0,"First floor contains physical iron storage racks")
	for floor_index in range(3):
		game.change_floor(floor_index,game.map.world(Vector3i(3,floor_index,10)));await frames()
		var m=game.monsters[0];m.floor=floor_index;game.enemy_motion.sync(m)
		for cabinet in game.map.cabinets:
			if cabinet.floor!=floor_index:continue
			var c: Vector3i=game.map.nearest(cabinet.pos,floor_index);var target: Vector3=game.enemy_motion.waypoint(m,c)
			var start_cell: Vector3i=game.map.nearest(cabinet.pos+Vector3(0,0,4),floor_index)
			m.pos=game.enemy_motion.waypoint(m,start_cell);m.detour=[];m.stuck_time=0;game.enemy_motion.sync(m)
			for step_index in range(240):
				if m.pos.distance_to(target)<.18:break
				game.enemy_motion.advance(m,target,1.0/30,c)
				if step_index%20==0:await frames(1)
			check(m.pos.distance_to(target)<.25 and game.enemy_motion.clear_point(m,m.pos),"Full-size pursuer navigates around %s without penetrating its cabinet"%cabinet.id)
		# Keep the normal pursuit/repath loop active while rounding the first cabinet.
		var cabinet=game.map.cabinets.filter(func(cab):return cab.floor==floor_index)[0]
		var end_cell: Vector3i=game.map.nearest(cabinet.pos+Vector3(-5,0,0),floor_index)
		game.player.position=game.enemy_motion.waypoint(m,end_cell)+Vector3.UP*.08
		var start_cell: Vector3i=game.map.nearest(cabinet.pos+Vector3(0,0,4),floor_index)
		m.pos=game.enemy_motion.waypoint(m,start_cell);m.detour=[];m.repath=0;m.flee=0;m.wait=0;game.enemy_motion.sync(m)
		for other in game.monsters:
			if other!=m:other.floor=(floor_index+1)%3
		for step_index in range(600):
			if m.pos.distance_to(game.player.position)<1.8:break
			game.update_monsters(.05)
			if step_index%30==0:await frames(1)
		check(m.pos.distance_to(game.player.position)<1.8,"Repeated pursuit replanning still rounds cabinet on floor %d"%(floor_index+1))
	game.change_floor(2,game.map.world(Vector3i(3,2,10)));await frames();game.worm.reset()
	check(game.worm.parts.size()==9 and game.worm.data.floor==2,"Third-floor worm has a head, seven articulated segments and a tail")
	var chain_cell=Vector3i.ZERO
	for cell in game.map.grids[2]:
		var c=Vector3i(cell.x,2,cell.y)
		for first in game.worm.candidate_hops(c):
			if game.worm.candidate_hops(first).any(func(second):return second!=c):chain_cell=c;break
		if chain_cell!=Vector3i.ZERO:break
	game.worm.data.pos=game.map.world(chain_cell);game.worm.trail=[];check(game.worm.begin_hops() and game.worm.hops.size()==2,"Worm plans exactly two valid consecutive wall crossings")
	game.worm.update(.6);check(game.worm.data.pos.y>3,"Worm physically climbs above the wall during its hop animation")
	var progress=game.worm.hop_time;game.frozen=10;game.worm.update(2);check(game.worm.hop_time==progress,"Blue-book freeze also pauses a mid-climb worm")
	game.frozen=0;game.worm.update(.7);game.worm.update(1.3)
	check(game.worm.hops.is_empty() and game.worm.completed_hops==2 and game.worm.cooldown==15,"Two wall crossings complete before a fifteen-second wall-crossing cooldown")
	check(not game.worm.begin_hops(),"Worm cannot immediately repeat its double wall crossing")
	var cd=game.worm.cooldown;game.state="pause";game.worm.update(10);check(game.worm.cooldown==cd,"Pausing preserves worm cooldown")
	game.state="play";await save_continue();check(game.worm.cooldown==cd and game.worm.data.floor==2,"Worm position and wall cooldown survive saving and continuation")
	check(Array(game.worm.nav.get_point_ids()).all(func(n):return game.map.key(n).y==2),"Worm navigation contains no stairs to another floor")
	game.change_floor(1,game.map.world(Vector3i(3,1,10)));var old: Vector3=game.worm.data.pos;game.worm.update(5)
	check(not game.worm.visible and game.worm.data.pos==old and game.worm.data.floor==2,"Worm stays on floor three when the player leaves")
	game.change_floor(2,game.map.world(Vector3i(3,2,10)));game.worm.shot();check(game.worm.data.flee==20,"A gunshot drives the worm away for twenty seconds")
	var lane=Vector3i.ZERO
	game.worm.data.flee=0
	for cell in game.map.grids[2]:
		var c=Vector3i(cell.x,2,cell.y);var next=c+Vector3i.RIGHT
		if game.map.grids[2].has(Vector2i(next.x,next.z)) and game.worm.landing_clear(game.map.world(c)) and game.worm.landing_clear(game.map.world(next)) and not game.map.graph.is_point_disabled(game.map.id(next)):lane=c;break
	game.worm.data.pos=game.map.world(lane);game.worm.route=PackedInt64Array();game.worm.repath=0;game.worm.cooldown=15;game.worm.trail=[];game.player.position=game.map.world(lane+Vector3i.RIGHT)+Vector3.UP*.08;game.worm.draw_parts();await frames()
	var before: Vector3=game.worm.data.pos;game.worm.crawl(.5)
	check(game.worm.data.pos.distance_to(before)>.65 and game.worm.data.pos.distance_to(before)<=.91,"Worm's normal crawl physically moves slowly at 1.8 metres per second")
	game.director.alarm_left=60;check(game.director.enemy_speed(game.worm.data)==game.player.walk_speed,"Red alarm also accelerates the new worm to the player's normal speed");game.director.alarm_left=0
	for m in game.monsters:m.floor=0
	game.enemy_motion.sync_all();game.worm.draw_parts();game.player.camera.look_at(game.worm.parts[0].global_position,Vector3.UP);game.survival.action="idle";game.survival.loaded=true;game.survival.equipped=true;await frames()
	check(game.survival.fire() and game.worm.data.flee==20,"The actual single-shot firearm can hit the worm and trigger retreat")
	await fresh("hai");game.change_floor(2,game.map.world(lane+Vector3i.RIGHT));await frames();game.immunity=0;game.worm.cooldown=15;game.worm.hops=[];game.worm.data.flee=0;game.worm.data.wait=0;game.worm.data.pos=game.player.position+Vector3.LEFT;game.skills.guard();game.worm.update(0)
	check(not game.skills.fallen and game.lives==1 and game.state=="play","Hai's boxing guard protects against the new worm's real contact attack")
	for m in game.monsters:m.floor=0
	game.skills.reveal_one();check(game.skills.reveal_role==20 and game.skills.reveal_target()==game.worm.data,"Hai's passive can select the nearby worm for faint x-ray revelation")
	game.skills.block_left=0;game.worm.data.wait=0;game.skills.stagger.clear();game.worm.data.pos=game.player.position+Vector3.LEFT;game.worm.update(0)
	check(game.skills.fallen and game.lives==1,"Unguarded worm contact uses Hai's knockback and recovery rules")
	game.state="menu";game.game_audio.reset();game.queue_free();await frames(12);print("ADDITIONS VERIFICATION COMPLETE: ",failures.size()," failures");quit(0 if failures.is_empty() else 1)
