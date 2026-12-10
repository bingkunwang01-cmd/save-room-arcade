extends SceneTree
var failures := 0
func check(ok: bool, title: String):
	print(("PASS " if ok else "FAIL ")+title)
	if not ok: failures+=1
func _initialize(): call_deferred("run")
func run():
	var g=load("res://scripts/game.gd").new()
	root.add_child(g)
	await process_frame
	g.test_mode=true
	g.set_process(false)
	g.set_physics_process(false)
	g.selected_mode="arcade"
	g.start_new()
	g.state="play"
	g.ui.show_hud()
	var prizes=g.arcade.balloons
	prizes.tick(119)
	check(prizes.records.is_empty(),"No early spawn")
	prizes.tick(1)
	prizes.tick(120)
	prizes.tick(120)
	check(prizes.records.size()==2 and prizes.bodies.size()==2,"Two minute spawn and global limit")
	var saved=g.arcade.serialize()
	g.arcade.restore_begin(saved)
	g.arcade.restore_end(saved)
	check(prizes.records.size()==2 and prizes.bodies.size()==2,"Saved balloons restored")
	var id=prizes.bodies.keys()[0]
	var pos=prizes.bodies[id].position
	check(prizes.shot(pos-Vector3.RIGHT,Vector3.RIGHT,2) and not prizes.pop(id),"A shot consumes one balloon once")
	for effect in range(4):
		prizes.tick(120)
		for seed_value in range(1000):
			g.arcade.rng.seed=seed_value
			if g.arcade.rng.randi_range(0,3)==effect:
				g.arcade.rng.seed=seed_value
				break
		var before=g.collected.size()
		prizes.pop(prizes.bodies.keys()[0])
		check([prizes.haste==60,g.arcade.grape_left==180,g.collected.size()==before+20,g.frozen==30][effect],"Reward %d"%effect)
	g.ui.deck.editor()
	check(g.ui.deck.handles.size()==8,"Layout editor includes joystick and seven action slots")
	g.ui.show_hud()
	check(g.ui.fire_button.size==Vector2(86,86),"Round fire control geometry")
	g.arcade.reset("classic")
	g.arcade.update(240)
	check(prizes.records.is_empty(),"Classic mode excludes prize balloons")
	quit(failures)

