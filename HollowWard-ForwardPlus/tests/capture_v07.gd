extends SceneTree
var game
var out: String
func _initialize() -> void:AudioServer.set_bus_mute(0,true);call_deferred("run")
func snap(name: String) -> void:
	if game.state=="play":game.ui.update_hud_controls()
	game.ui.queue_redraw();await process_frame;await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name+".png"));print("CAPTURED ",name)
func aim(at: Vector3) -> void:
	game.player.look_at(Vector3(at.x,game.player.position.y,at.z),Vector3.UP)
	var delta: Vector3=at-game.player.camera.global_position;game.player.pitch=atan2(delta.y,Vector2(delta.x,delta.z).length());game.player.camera.rotation.x=game.player.pitch
func run() -> void:
	out=OS.get_cmdline_user_args()[0];game=load("res://scripts/game.gd").new();root.add_child(game);await create_timer(.2).timeout
	game.test_mode=true;game.set_process(false);game.set_physics_process(false);game.environmental_audio.set_process(false);game.language="en";game.ui.show_touch_controls=true
	game.selected_character="boundary";game.start_new();game.state="play";game.world.visible=true;game.ui.show_hud();game.immunity=0
	for m in game.monsters:m.floor=1
	game.enemy_motion.sync_all()
	game.change_floor(2,game.map.vaults[0].pos);game.transition=0
	var item=game.map.vaults[0];game.player.position=item.pos-item.axis*2.1+Vector3.UP*.08;aim(item.pos+Vector3.UP*.8);game.notice_timer=0;await snap("01-third-floor-vault-boxes")
	game.survival.interact();game.vault_system.physics_step(.1);await snap("02-boundary-reaching")
	game.vault_system.physics_step(.4);await snap("03-boundary-vault-over")
	game.vault_system.physics_step(.45);await snap("04-boundary-release")
	game.vault_system.cancel()
	for character in ["sayaka","teio"]:
		game.selected_character=character;game.apply_character();game.lives=game.max_lives();game.player.position=item.pos-item.axis*2.1+Vector3.UP*.08;aim(item.pos+Vector3.UP*.8);game.survival.action="idle";game.survival.interact();game.vault_system.physics_step(.36);await snap("05-"+character+"-vault");game.vault_system.cancel()
	item=game.map.vaults[1];game.player.position=item.pos-item.axis*2.3+Vector3.UP*.08;aim(item.pos+Vector3.UP*.8);await snap("06-third-floor-barricade")
	game.selected_character="teio";game.apply_character();game.survival.start_action("kick",.68);game.survival.action_time=.34;await snap("07-teio-corrected-kick")
	game.survival.action="idle";game.selected_character="boundary";game.apply_character();game.lives=3;game.change_floor(0,game.map.world(game.map.entry));game.transition=0;game.immunity=0;game.player.rotation.y=0;game.player.camera.rotation=Vector3.ZERO;game.notice_timer=0;await snap("08-before-halfway-lighting")
	game.collected=range(75);game.threats.check_threshold();game.threats.update(2.2);game.frozen=0;game.notice_timer=0
	for i in range(5,8):
		game.monsters[i].floor=0;game.monsters[i].pos=game.map.world(game.map.entry)+Vector3(0,0,-5.5-float(i-5)*3.8);game.monsters[i].wait=20
	game.enemy_motion.sync_all();game.update_monsters(0);await snap("09-three-watched-shadows")
	game.language="zh";game.ui.show_hud();game.notice_timer=0;await snap("10-chinese-shadow-hud")
	game.collected=[];game.threats.darkness=0;game.threats.apply_lighting();game.language="en";game.ui.show_hud()
	for m in game.monsters:m.floor=1
	var red=game.monsters[1];red.floor=0;red.pos=game.map.world(game.map.entry)+Vector3.FORWARD*5;red.heading=Vector3.BACK;red.sprint_used=false;red.sprint_left=0;game.enemy_motion.sync_all();game.update_monsters(0);await snap("11-red-first-sight-charge")
	game.state="menu";game.world.visible=false;game.ui.show_menu();await snap("12-v07-main-menu")
	game.queue_free();await create_timer(.2).timeout;quit()
