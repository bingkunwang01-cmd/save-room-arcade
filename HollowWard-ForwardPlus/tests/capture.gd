extends SceneTree
var game
var out: String
func _initialize() -> void:
	call_deferred("run")

func snap(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name+".png"))
	print("CAPTURED ",name)

func run() -> void:
	out=OS.get_cmdline_user_args()[0]
	game=load("res://scripts/game.gd").new();root.add_child(game)
	await create_timer(0.4).timeout
	game.test_mode=true
	game.ui.show_touch_controls=true
	await snap("01-menu")
	game.state="select";game.ui.show_select();await snap("02-characters")
	game.start_new();game.intro_time=2.8;await snap("03-opening")
	game.state="play";game.world.visible=true;game.player.rotation.y=0;game.ui.show_hud();game.immunity=12
	await create_timer(0.3).timeout
	await snap("04-boundary-gameplay")
	game.selected_character="sayaka";await snap("05-sayaka-gameplay")
	game.language="zh";game.previous_screen="pause";game.state="settings";game.ui.show_settings();await snap("06-chinese-settings")
	game.state="play";game.ui.show_hud();game.revealed=60
	game.monsters[0].floor=0;game.monsters[0].pos=game.player.position+Vector3(0,0,-7);game.monsters[0].heading=Vector3.BACK;game.frozen=10
	game.update_monsters(0.01);await snap("07-pursuer")
	game.lives=2;await snap("08-health-after-capture")
	game.queue_free();await create_timer(0.15).timeout;quit()
