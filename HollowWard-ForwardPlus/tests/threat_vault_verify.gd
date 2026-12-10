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
	game.selected_character=character;game.start_new();game.state="play";game.world.visible=true;game.ui.show_hud();game.player.rotation.y=0;game.player.pitch=0;game.player.camera.rotation=Vector3.ZERO;game.immunity=999
	await frames(3)
func park_others(keep=null) -> void:
	for m in game.monsters:
		if m==keep:continue
		m.floor=(game.floor_index+1)%3
	game.enemy_motion.sync_all()
func save_and_continue() -> void:
	game.test_mode=false;game.save_run();game.test_mode=true;game.continue_run()
	await frames(3)
func run() -> void:
	game=load("res://scripts/game.gd").new();root.add_child(game);await process_frame;game.test_mode=true;game.set_process(false);game.set_physics_process(false);game.save_path="user://threat-vault-verification.json"
	await fresh()
	check(game.monsters.size()==5 and not game.threats.awakened,"Only the original five pursuers exist before collecting half the books")
	check(game.monsters.all(func(m):return m.body is CharacterBody3D) and game.player.collision_mask==7,"All pursuers have actual physical capsules and the player collides with them")
	var red=game.monsters[1];park_others(red);red.floor=0;red.pos=game.map.world(game.map.entry)+Vector3.FORWARD*8;red.heading=Vector3.BACK;red.repath=0
	game.enemy_motion.sync_all();await frames(2)
	check(game.threats.red_sees_player(red),"Red creature has a real unobstructed first sight of the player")
	game.threats.update_charge(red,0)
	check(red.sprint_used and red.sprint_left==3 and game.director.enemy_speed(red)>4.75,"First sight starts a three-second sprint faster than every character")
	game.threats.update_charge(red,1.2);var charge=red.sprint_left;game.frozen=10;game.threats.update_charge(red,4)
	check(is_equal_approx(red.sprint_left,charge),"Blue-book freeze pauses the remaining sprint")
	game.frozen=0;await save_and_continue();red=game.monsters[1]
	check(red.sprint_used and is_equal_approx(red.sprint_left,charge),"Saving and continuing preserve the first-sight flag and remaining sprint")
	game.threats.update_charge(red,3);game.threats.update_charge(red,0)
	check(red.sprint_left==0 and game.director.enemy_speed(red)<game.player.walk_speed,"Red creature returns to normal speed and does not trigger a second sprint")
	# A closed room door counts as a real obstruction to first sight.
	var door=game.map.room_doors[0];game.change_floor(1,game.map.world(door.a));await frames(3)
	red.floor=1;red.pos=game.map.world(door.b);red.heading=(game.map.world(door.a)-red.pos).normalized();red.sprint_used=false;red.sprint_left=0
	game.threats.update_charge(red,0)
	check(not red.sprint_used,"A closed door prevents the initial sight and sprint")
	game.director.open_door(door.id);game.director.update(1);await frames(2);game.threats.update_charge(red,0)
	check(red.sprint_left==3,"Opening the door permits first sight and the sprint")
	# Real enemy motion must stop at walls and the enlarged body must stop the player.
	await fresh();var orb=game.monsters[0];park_others(orb);orb.floor=0;orb.pos=game.map.world(game.map.entry)+Vector3.FORWARD*7
	game.enemy_motion.sync_all();await frames(2)
	var wall_cell=game.map.entry
	for cell in game.map.grids[0]:
		if game.map.grids[0].has(cell+Vector2i.UP) and game.map.grids[0].has(cell+Vector2i.DOWN) and not game.map.grids[0].has(cell+Vector2i.LEFT) and not game.map.grids[0].has(cell+Vector2i.RIGHT):wall_cell=Vector3i(cell.x,0,cell.y);break
	orb.pos=game.map.world(wall_cell);game.enemy_motion.sync_all();await frames(2)
	var before: Vector3=orb.pos;game.enemy_motion.advance(orb,before+Vector3.RIGHT*7,2,wall_cell)
	check(orb.pos.x-before.x<1.05,"Enlarged monster capsule physically stops against the corridor wall")
	orb.pos=game.map.world(game.map.entry)+Vector3.FORWARD*4;game.enemy_motion.sync_all();game.player.rotation.y=0;game.player.move_stick=Vector2(0,-1);game.set_physics_process(true);await frames(90);game.set_physics_process(false);game.player.move_stick=Vector2.ZERO
	check(game.player.position.z>orb.pos.z+.9,"Player movement cannot pass through the actual monster body")
	# Wall hugging no longer avoids capture in a one-tile corridor.
	orb.pos=game.map.world(game.map.entry)+Vector3.FORWARD*4;game.player.position=orb.pos+Vector3(1.43,.08,.2);game.enemy_motion.sync_all();await frames(2);game.immunity=0;game.frozen=0
	game.update_monsters(0)
	check(game.state=="death" and game.lives==2,"Hugging the wall alongside an orb no longer bypasses its contact range")
	await fresh();orb=game.monsters[0];park_others(orb)
	# Two points separated by a solid wall must never register as contact.
	orb.pos=game.map.world(game.map.entry)+Vector3.FORWARD*4+Vector3.RIGHT*1.35;game.player.position=orb.pos+Vector3(1,.08,0);game.immunity=0;game.enemy_motion.sync_all();await frames(2)
	check(not game.director.can_attack(orb),"Widened attack reach still cannot deal damage through a solid wall")
	await fresh();orb=game.monsters[0];park_others(orb);orb.repath=0
	var route=game.map.path(game.director.enemy_cell(orb),game.map.entry)
	for i in range(1600):game.update_monsters(.1)
	check(route.size()>20 and orb.pos.distance_to(game.player.position)<1.7,"Enlarged orb autonomously follows a long maze route and its turns without getting stuck")
	# Every generated vault is a physical obstruction in both directions.
	await fresh();game.change_floor(2,game.map.vaults[0].pos);park_others();await frames(3)
	check(game.map.vaults.size()==8 and game.world.vault_nodes.size()==8,"Third floor contains eight new solid boxes and barricades")
	var all_blocked=true;var all_vaulted=true;var raised=false
	for item in game.map.vaults:
		for side in [-1,1]:
			game.player.position=item.pos+item.axis*float(side)*2.1+Vector3.UP*.08;game.player.velocity=Vector3.ZERO;game.survival.action="idle";aim(item.pos+Vector3.UP*.8);await frames(1)
			var hit=game.player.move_and_collide(-item.axis*float(side)*4.2)
			if hit==null or (game.player.position-item.pos).dot(item.axis)*side<.7:all_blocked=false
			game.ui.update_hud_controls()
			if game.ui.interact_button.text!="VAULT" or not game.survival.interact():all_vaulted=false;continue
			for i in range(70):
				game.vault_system.physics_step(1.0/60)
				if game.player.position.y>1:raised=true
			if game.vault_system.active or (game.player.position-item.pos).dot(item.axis)*side> -2.2:all_vaulted=false
	check(all_blocked,"Walking fails at all eight obstacles from both sides")
	check(all_vaulted and raised,"Actual interact action vaults all eight obstacles both ways with a raised camera trajectory")
	var item=game.map.vaults[0];game.player.position=item.pos-item.axis*2.1+Vector3.UP*.08;aim(item.pos+Vector3.UP*.8);game.survival.interact();game.vault_system.physics_step(.45)
	var mid: Vector3=game.player.position;var phase=game.vault_system.elapsed;game.state="pause";await frames(10)
	check(game.player.position.distance_to(mid)<.001 and game.vault_system.elapsed==phase,"Pause freezes a vault in midair")
	await save_and_continue()
	check(game.vault_system.active and is_equal_approx(game.vault_system.elapsed,phase) and game.player.position.distance_to(mid)<.03,"Continue reconstructs the exact midair vault and its hand-animation phase")
	game.set_physics_process(true);await frames(75);game.set_physics_process(false)
	check(not game.vault_system.active and (game.player.position-item.pos).dot(item.axis)>2.1,"Restored vault completes on the intended opposite side")
	for character in ["sayaka","teio"]:
		game.selected_character=character;game.apply_character();game.player.position=item.pos-item.axis*2.1+Vector3.UP*.08;game.survival.action="idle";aim(item.pos+Vector3.UP*.8)
		check(game.survival.interact() and game.ui.vault_sheets.has(character),character+" can start vaulting with the correct generated hand atlas")
		for i in range(70):game.vault_system.physics_step(1.0/60)
		check((game.player.position-item.pos).dot(item.axis)>2.1 and (character!="teio" or not game.player.crouched),character+" completes vaulting while retaining character movement traits")
	# Monsters traverse vaults automatically with a visual height adjustment.
	game.player.position=game.map.world(game.map.entry);orb=game.monsters[0];orb.floor=2;orb.pos=item.pos-item.axis*2;game.enemy_motion.sync_all();await frames(2)
	for i in range(120):game.enemy_motion.advance(orb,item.pos+item.axis*2,1.0/60,item.cell)
	check((orb.pos-item.pos).dot(item.axis)>1.9 and game.vault_system.enemy_elevation(item.pos,2)>.9,"Monster crosses the obstruction automatically and its sprite rises over the box")
	check(game.ui.kick_sheets.teio.resource_path.ends_with("kick_teio_v07.png"),"Teio uses the corrected outgoing-kick perspective asset")
	# Halfway escalation and visibility-dependent movement.
	await fresh();park_others()
	for b in game.map.books.slice(0,74):game.collect_book(b)
	check(game.monsters.size()==5 and not game.threats.awakened,"Seventy-four collected books do not awaken the shadows")
	game.collect_book(game.map.books[74]);game.threats.update(2.2);game.frozen=0
	check(game.monsters.size()==8 and game.monsters.filter(func(m):return m.kind=="shadow").size()==3,"The seventy-fifth book spawns exactly three extra shadow creatures")
	var shade=game.monsters[5];park_others(shade);shade.floor=0;shade.pos=game.map.world(game.map.entry)+Vector3.FORWARD*5;shade.repath=0;shade.wait=0;game.enemy_motion.sync_all();aim(shade.pos+Vector3.UP*1.3);await frames(2)
	check(game.threats.is_observed(shade),"A shadow within the actual camera and unobstructed line of sight is observed")
	before=shade.pos;game.update_monsters(.5)
	check(shade.pos==before and shade.state=="observed" and not game.director.can_attack(shade),"A watched shadow remains motionless and cannot attack")
	game.survival.equipped=true;game.survival.loaded=true;game.survival.action="idle";game.survival.fire()
	check(shade.flee==20,"Aimed gunfire hits a visible shadow and grants a twenty-second retreat")
	game.update_monsters(.1);check(shade.pos==before,"Observation still holds a shot shadow stationary until the player looks away")
	shade.flee=0
	game.player.rotation.y+=PI;await frames(1);game.update_monsters(.2)
	check(not shade.observed and shade.pos.distance_to(before)>.1,"Looking away allows the shadow to pursue the player")
	game.player.rotation.y-=PI;shade.pos=game.map.world(game.map.entry)+Vector3.FORWARD*4+Vector3.RIGHT*3.6;aim(shade.pos+Vector3.UP*1.3);game.enemy_motion.sync_all();await frames(2)
	check(not game.threats.is_observed(shade),"A wall blocks observation even when a shadow projects onto the screen")
	check(game.scene_brightness()<game.brightness*.8 and game.ui.vignette.material.get_shader_parameter("amount")>1,"After half the books the scene is darker and the vignette is stronger")
	game.ui.show_hud();game.revealed=60;game.ui.queue_redraw()
	for i in range(5,8):game.monsters[i].flee=float(i);game.monsters[i].pos=game.map.world(game.map.nearest(game.monsters[i].pos,game.monsters[i].floor))+Vector3(.23,0,.11)
	var saved_pos: Vector3=game.monsters[5].pos;await save_and_continue()
	check(game.collected.size()==75 and game.monsters.size()==8 and game.threats.awakened and game.threats.darkness==1,"Continuation preserves the halfway phase, all three shadows and darkness")
	check(game.monsters[5].pos.distance_to(saved_pos)<.001 and game.monsters[5].flee==5,"Shadow positions and gun-retreat timers survive saving without snapping to cell centres")
	game.change_floor(1,game.map.world(Vector3i(17,1,17)));await frames(2)
	check(game.monsters.size()==8 and game.scene_brightness()<game.brightness*.8,"Changing floors preserves all eight pursuers and the darkened phase")
	game.frozen=10;var positions=game.monsters.map(func(m):return m.pos);game.update_monsters(.3)
	check(range(8).all(func(i):return game.monsters[i].pos==positions[i]),"Blue books freeze all eight pursuers including the shadows")
	game.frozen=0;game.selected_character="boundary";game.apply_character();game.survival.action="idle";game.change_floor(0,game.map.world(game.map.entry));game.player.rotation.y=0;game.player.camera.rotation=Vector3.ZERO;game.clock_skill.throw_clock();game.survival.update(.8)
	for i in range(170):
		await physics_frame;game.clock_skill.update(1.0/60);game.survival.update(1.0/60)
	check(game.clock_skill.is_active() and game.monsters.all(func(m):return game.clock_skill.target_cell(m)!=Vector3i.ZERO),"The ringing clock can lure all eight pursuers across floors")
	# Legacy 75-book saves gain the new phase without resetting their original progress.
	var legacy=game.read_run();legacy.erase("threats");legacy.erase("vault");legacy.monsters=legacy.monsters.slice(0,5)
	var file=FileAccess.open(game.save_path,FileAccess.WRITE);file.store_string(JSON.stringify(legacy));file.close();game.continue_run();await frames(2)
	check(game.collected.size()==75 and game.monsters.size()==8 and game.lives==3,"An older halfway save keeps progress and gains exactly three shadows")
	game.erase_run();game.queue_free();await create_timer(.15).timeout
	print("THREAT / VAULT VERIFICATION COMPLETE: ",failures.size()," failures");quit(0 if failures.is_empty() else 1)
