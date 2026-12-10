extends SceneTree
func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var game=load("res://scripts/game.gd").new();root.add_child(game);await process_frame
	game.test_mode=true;game.start_new();game.state="play";game.immunity=999;game.set_process(false);game.player.rotation.y=0;game.player.position.y=0.1
	await physics_frame;await physics_frame
	var start=game.player.position
	game.player.move_stick=Vector2(0,-1)
	for i in range(120):await physics_frame
	print("PROBE start=",start," end=",game.player.position," moved=",start.distance_to(game.player.position)," floor=",game.player.is_on_floor()," collision_count=",game.player.get_slide_collision_count())
	for i in range(game.player.get_slide_collision_count()):
		var hit=game.player.get_slide_collision(i);print("HIT ",hit.get_normal()," ",hit.get_position())
	game.queue_free();await create_timer(0.1).timeout;quit()
