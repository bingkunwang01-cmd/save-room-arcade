extends SceneTree
var failures=0
func _initialize() -> void:call_deferred("run")
func check(ok: bool,label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:failures+=1
func run() -> void:
	var path=OS.get_cmdline_user_args()[0];var old=load(path).new();var current=load("res://scripts/ward_map.gd").new()
	for property in ["books","ammo","barriers","cabinets","vents","stairs","puddles","vaults","room_doors"]:check(old.get(property)==current.get(property),"v0.10 %s identities and positions are unchanged"%property)
	for f in range(3):
		var cells=current.grids[f].duplicate()
		if f==0:
			for c in current.secret.cells:cells.erase(c)
		check(cells==old.grids[f],"Original floor %d geometry is preserved outside the annex"%(f+1))
	var game=load("res://scripts/game.gd").new();root.add_child(game);await process_frame;game.test_mode=true;game.set_process(false);game.set_physics_process(false);game.game_audio.set_process(false);game.save_path="user://v010-compat-verification.json"
	var p=old.world(old.entry)
	var data={"version":1,"map_revision":old.REVISION,"character":"teio","floor":0,"pos":[p.x,0,p.z],"yaw":0,"pitch":0,"lives":2,"collected":[2,51,100],"frozen":0,"revealed":0,"elapsed":321,"deaths":0,"monsters":[],"skills":{"sprint_left":2,"sprint_cd":57,"sprint_phase":1.5},"survival":{"broken":[0],"ammo_taken":[0,3],"loaded":false,"reserve":2}}
	var file=FileAccess.open(game.save_path,FileAccess.WRITE);file.store_string(JSON.stringify(data));file.close();game.continue_run()
	check(game.selected_character=="teio" and game.lives==2 and game.collected==[2,51,100] and game.elapsed==321,"A v0.10-format save keeps character, lives, time and book progress")
	check(game.survival.broken==[0] and game.survival.ammo_taken==[0,3] and game.skills.sprint_left==2 and is_equal_approx(game.skills.sprint_phase,1.5),"Old weapon, obstacle and ongoing skill progress are preserved")
	check(not game.secret_room.opened and not game.secret_room.taken and game.worm.data.floor==2 and game.sorcerer.cooldown==0,"Missing new fields receive safe defaults without resetting the existing run")
	game.state="menu";game.queue_free();await create_timer(.2).timeout;print("SAVE COMPATIBILITY COMPLETE: ",failures," failures");quit(failures)
