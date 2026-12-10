extends SceneTree
var game
var out: String
func _initialize() -> void:call_deferred("run")
func snap(name: String) -> void:
	if game.state=="play":game.ui.update_hud_controls()
	game.ui.queue_redraw();await process_frame;await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name+".png"));print("CAPTURED ",name)
func aim(at: Vector3) -> void:
	game.player.look_at(Vector3(at.x,game.player.global_position.y,at.z),Vector3.UP)
	var offset: Vector3=at-game.player.camera.global_position;game.player.camera.rotation=Vector3(atan2(offset.y,Vector2(offset.x,offset.z).length()),0,0)
func run() -> void:
	out=OS.get_cmdline_user_args()[0];game=load("res://scripts/game.gd").new();root.add_child(game);await create_timer(.3).timeout
	game.test_mode=true;game.set_process(false);game.set_physics_process(false);game.ui.show_touch_controls=true
	await snap("01-menu")
	game.start_new();game.state="play";game.world.visible=true;game.player.rotation.y=0;game.player.camera.rotation=Vector3.ZERO;game.ui.show_hud();game.immunity=12
	await snap("02-boundary-ready")
	game.survival.fire();game.survival.update(.04);await snap("03-firing")
	game.survival.update(.4);game.survival.reload_weapon();game.survival.update(.2);await snap("04-reload-open")
	game.survival.update(.6);await snap("05-reload-cartridge")
	game.survival.update(.9)
	game.survival.action="stow";game.survival.action_time=.45;await snap("06-stow")
	game.survival.action="kick";game.survival.action_time=.3;await snap("07-boundary-kick")
	game.selected_character="sayaka";game.survival.action="idle";await snap("08-sayaka-ready")
	game.survival.action="kick";game.survival.action_time=.3;await snap("09-sayaka-kick")
	game.survival.action="idle"
	for floor in range(3):
		var r=game.map.rooms[floor][0];var p=game.map.world(Vector3i(r.cell.x,floor,r.cell.y))+Vector3(0,0,2.7)
		game.change_floor(floor,p);game.transition=0;game.player.rotation.y=0;game.player.camera.rotation=Vector3.ZERO
		await snap("10-floor-%d"%(floor+1))
	game.change_floor(0,game.map.world(game.map.entry));game.transition=0
	var cabinet=null
	for item in game.world.interactables:
		if item.kind=="cabinet":cabinet=item;break
	game.player.position=cabinet.pos+Vector3(-1.5,-cabinet.pos.y+.08,0);aim(cabinet.pos);await process_frame;await physics_frame
	await snap("11-locker-outside")
	game.survival.interact();await snap("12-locker-hiding")
	game.survival.exit_hiding();game.player.set_crouched(true);game.player.camera.position.y=.68
	var vent=game.map.vents[0];var cell: Vector2i=vent.cells[1];var next: Vector2i=vent.cells[2]
	game.player.position=game.map.world(Vector3i(cell.x,0,cell.y))+Vector3.UP*.08;game.player.rotation.y=atan2(-float(next.x-cell.x),-float(next.y-cell.y));game.player.camera.rotation=Vector3.ZERO
	game.survival.hidden_kind="vent";game.survival.equipped=false
	await snap("13-vent-crawling")
	game.survival.hidden_kind="";game.player.set_crouched(false);game.player.camera.position.y=1.6;game.survival.equipped=true
	var board=game.map.barriers[0];var axis=Vector3.RIGHT if board.along_x else Vector3.BACK
	game.player.position=game.map.world(board.cell)-axis*1.6+Vector3.UP*.08;game.player.rotation.y=atan2(-axis.x,-axis.z);game.player.camera.rotation=Vector3.ZERO
	await snap("14-boards")
	game.queue_free();await create_timer(.2).timeout;quit()
