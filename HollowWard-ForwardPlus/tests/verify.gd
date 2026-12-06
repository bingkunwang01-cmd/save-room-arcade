extends SceneTree
var failures: Array=[]
func check(condition: bool,name: String) -> void:
	if condition:print("PASS ",name)
	else:failures.append(name);push_error(name)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var M=load("res://scripts/ward_map.gd").new()
	check(M.books.size()==150,"Exactly 150 books")
	var kinds={"normal":0,"blue":0,"red":0}
	var floor_counts=[0,0,0]
	for b in M.books:
		kinds[b.kind]+=1;floor_counts[b.cell.y]+=1
		check(M.path(M.entry,b.cell).size()>0,"Book %d reachable across floors"%b.id)
	check(kinds.normal==147 and kinds.blue==2 and kinds.red==1,"147 ordinary + 2 freeze + 1 reveal")
	check(floor_counts==[50,50,50],"50 books on each floor")
	check(M.path(Vector3i(3,0,3),Vector3i(3,2,10)).size()>3,"Cross-floor route connects distinct stair flights")
	var landings: Array=[]
	for link in M.stairs:
		check(not landings.has(link.a) and not landings.has(link.b),"Each stair landing has an unambiguous destination")
		landings.append(link.a);landings.append(link.b)
	var G=load("res://scripts/game.gd").new();root.add_child(G);await process_frame
	G.test_mode=true;G.save_path="user://verification-run.json";G.start_new();G.state="play";G.immunity=999
	check(G.monsters.size()==5,"Four orbs and one independent clown")
	G.player.position=G.map.world(Vector3i(3,0,3));G.stair_cooldown=0;G.check_stairs_and_exit()
	check(G.floor_index==1,"Player can climb from first to second floor")
	G.player.position=G.map.world(Vector3i(3,1,10));G.stair_cooldown=0;G.check_stairs_and_exit()
	check(G.floor_index==2,"Player can climb from second to third floor")
	G.player.position=G.map.world(Vector3i(3,2,10));G.stair_cooldown=0;G.check_stairs_and_exit()
	check(G.floor_index==1,"Player can return downstairs")
	G.floor_index=0;G.player.position=G.map.world(G.map.entry)
	for b in G.map.books:
		if b.kind=="blue":G.collect_book(b);check(G.frozen==10,"Blue book freezes for 10 seconds");break
	for b in G.map.books:
		if b.kind=="red":G.collect_book(b);check(G.revealed==60,"Red book reveals for 60 seconds");break
	G.state="pause";G._process(2.0)
	check(G.frozen==10 and G.revealed==60,"Pause preserves effect timers")
	G.state="play";G._process(1.0)
	check(is_equal_approx(G.frozen,9) and is_equal_approx(G.revealed,59),"Effects count down during play")
	G.selected_character="sayaka";G.lives=2;G.test_mode=false;G.save_run();G.test_mode=true
	var data=G.read_run()
	check(data!=null and data.character=="sayaka" and data.lives==2 and data.collected.size()==2,"Save includes character, lives, collected books")
	G.test_mode=false;G.save_run();G.test_mode=true
	var corrupt=FileAccess.open(G.save_path,FileAccess.WRITE);corrupt.store_string("broken");corrupt.close()
	check(G.read_run()!=null,"Corrupt primary save recovers backup")
	G.continue_run();G.test_mode=true
	check(G.selected_character=="sayaka" and G.lives==2 and G.collected.size()==2,"Continue restores complete run")
	var legacy=G.read_run();legacy.erase("map_revision");legacy.floor=2;legacy.pos=[64.8,0,118.8]
	var old_file=FileAccess.open(G.save_path,FileAccess.WRITE);old_file.store_string(JSON.stringify(legacy));old_file.close()
	G.continue_run()
	check(G.floor_index==0 and G.player.position.distance_to(G.map.world(G.map.entry))<1.0 and G.lives==2 and G.collected.size()==2,"Old-layout save migrates to the new entrance and keeps progress")
	G.frozen=0;G.knowledge=999;G.last_known=Vector3i(3,2,10);G.floor_index=2;G.player.position=G.map.world(G.last_known)
	var monster=G.monsters[0];monster.floor=0;monster.pos=G.map.world(Vector3i(3,0,3));monster.repath=0;G.immunity=999
	var pursuit_steps: int=ceili(G.map.path(Vector3i(3,0,3),G.last_known).size()*G.map.TILE/4.13/0.25)+160
	for i in range(pursuit_steps):G.update_monsters(0.25)
	check(monster.floor==2,"Pursuer follows player across two floors")
	G.state="play";G.collected.clear()
	for b in G.map.books:G.collect_book(b)
	check(G.collected.size()==150,"All 150 distinct books collect exactly once")
	G.floor_index=0;G.player.position=G.map.world(G.map.entry);G.check_stairs_and_exit()
	check(G.state=="won","Victory requires all books and original entrance")
	G.start_new();G.state="play";G.test_mode=true;G.caught()
	check(G.lives==2 and G.state=="death","Capture consumes one life and triggers encounter")
	G.respawn();check(G.floor_index==0 and G.immunity>0 and G.lives==2,"Respawn returns to entrance with protection")
	var touch := InputEventScreenTouch.new();touch.index=0;touch.position=Vector2(160,590);touch.pressed=true;G.ui._input(touch)
	var drag := InputEventScreenDrag.new();drag.index=0;drag.position=Vector2(210,550);G.ui._input(drag)
	check(G.player.move_stick.length()>0.5,"Touch joystick produces bounded movement")
	touch.index=1;touch.position=Vector2(1000,480);G.ui._input(touch)
	var yaw=G.player.rotation.y;drag.index=1;drag.relative=Vector2(35,0);G.ui._input(drag)
	check(not is_equal_approx(yaw,G.player.rotation.y) and G.player.move_stick.length()>0.5,"Second finger turns while first finger moves")
	touch.index=0;touch.pressed=false;G.ui._input(touch)
	check(G.player.move_stick==Vector2.ZERO,"Releasing joystick stops movement")
	var book=G.map.books[0];G.floor_index=book.cell.y;G.player.position=G.map.world(book.cell);G.update_books()
	check(G.collected.has(book.id),"Approaching a book automatically collects it")
	G.lives=1;G.state="play";G.caught();G.death_time=3;G._process(0.01)
	check(G.state=="lost","Third capture ends the run")
	G.erase_run()
	print("VERIFICATION COMPLETE: ",failures.size()," failures")
	G.queue_free();M=null;await create_timer(0.15).timeout;call_deferred("finish")

func finish() -> void:
	quit(0 if failures.is_empty() else 1)
