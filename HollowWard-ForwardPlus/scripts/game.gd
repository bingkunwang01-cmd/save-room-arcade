extends Node
const WardMap = preload("res://scripts/ward_map.gd")
const WardWorld = preload("res://scripts/ward_world.gd")
const Player = preload("res://scripts/player.gd")
const Interface = preload("res://scripts/interface.gd")
const Survival = preload("res://scripts/survival.gd")
const Director = preload("res://scripts/director.gd")
const SAVE_PATH = "user://run.json"
var save_path: String = SAVE_PATH
var map
var world
var player
var ui
var state = "menu"
var previous_screen = "menu"
var selected_character = "boundary"
var language = "en"
var sensitivity = 0.003
var brightness = 1.12
var volume = 0.7
var music_volume=0.65
var quality = 1
var aa = 0
var rt = 1
var headlamp = 1
var floor_index = 0
var lives = 3
var touch_layout := {}
var collected: Array = []
var frozen = 0.0
var revealed = 0.0
var elapsed = 0.0
var immunity = 12.0
var monsters: Array = []
var knowledge = 0.0
var last_known := Vector3i.ZERO
var last_direction := Vector2i.ZERO
var previous_cell := Vector3i.ZERO
var intro_time = 0.0
var transition = 0.0
var stair_cooldown = 0.0
var sword
var autosave = 0.0
var foot_timer = 0.0
var threat = 0.0
var notice = ""
var notice_timer = 0.0
var deaths = 0
var ambience: AudioStreamPlayer
var heartbeat: AudioStreamPlayer
var audio_pool: Array = []
var death_time = 0.0
var test_mode = false
var audio_enabled = DisplayServer.get_name()!="headless"
var survival
var director
var environmental_audio
var caught_texture: Texture2D
var clock_skill
var hazards
var enemy_motion
var vault_system
var threats
var incidents
var hound
var death_cause="caught"
var skills
var game_audio
var secret_room
var sorcerer
var additions
var worm
var arcade
var selected_mode="classic"
var party
# Audio fork: recorded replacement banks (assets/new/) kept alongside the original synth sounds.
const SFX_BANKS = {"water_step":7,"kick":4,"wood_break":2,"shot":1,"reload":1,"cloth_rustle":1,"step":1,"shell":2}
var sfx_banks: Dictionary = {}
var sfx_players: Array = []

func _ready() -> void:
	get_tree().auto_accept_quit=false
	load_settings()
	map=WardMap.new()
	world=WardWorld.new(map);add_child(world)
	player=Player.new();add_child(player)
	player.position=map.world(map.entry)
	survival=Survival.new(self);world.survival=survival
	director=Director.new(self)
	clock_skill=preload("res://scripts/clock_skill.gd").new(self)
	hazards=preload("res://scripts/floor_hazards.gd").new(self)
	enemy_motion=preload("res://scripts/enemy_motion.gd").new(self)
	vault_system=preload("res://scripts/vault_system.gd").new(self)
	threats=preload("res://scripts/threat_rules.gd").new(self)
	incidents=preload("res://scripts/floor_incidents.gd").new(self)
	skills=preload("res://scripts/character_skills.gd").new(self)
	secret_room=preload("res://scripts/secret_room.gd").new(self)
	sorcerer=preload("res://scripts/sorcerer.gd").new(self)
	additions=preload("res://scripts/ward_additions.gd").new(self)
	arcade=preload("res://scripts/arcade_mode.gd").new(self)
	worm=preload("res://scripts/worm.gd").new(self);add_child(worm)
	hound=preload("res://scripts/hound.gd").new(self);add_child(hound)
	game_audio=preload("res://scripts/game_audio.gd").new(self);add_child(game_audio)
	environmental_audio=preload("res://scripts/ambient_audio.gd").new(self);add_child(environmental_audio)
	arcade.setup()
	sword=preload("res://scripts/sayaka_sword.gd").new(self);add_child(sword)
	party=preload("res://scripts/party_event.gd").new(self);add_child(party)
	var canvas := CanvasLayer.new();add_child(canvas)
	ui=Interface.new();ui.game=self;canvas.add_child(ui)
	set_world_active(false)
	setup_audio()
	load_sfx_banks()
	ui.show_menu()
	if OS.get_cmdline_user_args().has("--smoke"):
		test_mode=true;start_new();intro_time=6.3
	if OS.get_cmdline_user_args().has("--capture"):
		test_mode=true;start_new();intro_time=6.3

func setup_audio() -> void:
	ambience=AudioStreamPlayer.new();add_child(ambience)
	if audio_enabled and ResourceLoader.exists("res://assets/ambience.wav"):
		var stream=load("res://assets/ambience.wav");stream.loop_mode=AudioStreamWAV.LOOP_FORWARD;stream.loop_end=int(stream.get_length()*stream.mix_rate);ambience.stream=stream;ambience.volume_db=-32;ambience.play()
	heartbeat=AudioStreamPlayer.new();add_child(heartbeat)
	# Audio fork: prefer the four-beat recorded loop, fall back to the original two-second synth heartbeat.
	var heart_path="res://assets/new/heartbeat_loop.wav"
	if not ResourceLoader.exists(heart_path):heart_path="res://assets/heartbeat.wav"
	if audio_enabled and ResourceLoader.exists(heart_path):
		var stream=load(heart_path);stream.loop_mode=AudioStreamWAV.LOOP_FORWARD;stream.loop_end=int(stream.get_length()*stream.mix_rate);heartbeat.stream=stream;heartbeat.play()
	for i in range(6):
		var p := AudioStreamPlayer.new();add_child(p);audio_pool.append(p)
	apply_settings()

func _exit_tree() -> void:
	if clock_skill:clock_skill.remove_body()
	for p in audio_pool + sfx_players:
		if is_instance_valid(p):p.stop();p.stream=null
	for p in [ambience,heartbeat]:
		if is_instance_valid(p):p.stop();p.stream=null
	if director and is_instance_valid(director.warning_music):director.warning_music.stop();director.warning_music.stream=null
	for m in monsters:
		if is_instance_valid(m.audio):m.audio.stop();m.audio.stream=null

func sound(name: String,db: float=0.0) -> void:
	if not audio_enabled:return
	if not ResourceLoader.exists("res://assets/%s.wav"%name):return
	for p in audio_pool:
		if not p.playing:p.stream=load("res://assets/%s.wav"%name);p.volume_db=db;p.play();return

func load_sfx_banks() -> void:
	for group in SFX_BANKS:
		var count: int=SFX_BANKS[group]
		var bank: Array=[]
		for i in range(count):
			var path := "res://assets/new/%s.wav"%group if count==1 else "res://assets/new/%s_%d.wav"%[group,i+1]
			if ResourceLoader.exists(path):bank.append(load(path))
		if not bank.is_empty():sfx_banks[group]=bank
	for i in range(4):
		var p := AudioStreamPlayer.new();add_child(p);sfx_players.append(p)

func sound_new(group: String,db: float=0.0,pitch_jitter: float=0.0) -> void:
	if not audio_enabled or not sfx_banks.has(group):return
	var bank: Array=sfx_banks[group]
	var stream=bank[randi()%bank.size()]
	for p in sfx_players:
		if not p.playing:
			p.stream=stream;p.volume_db=db;p.pitch_scale=1.0+randf_range(-pitch_jitter,pitch_jitter);p.play();return

func text(en: String,zh: String) -> String:
	return zh if language=="zh" else en

func _notification(what: int) -> void:
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		if state in ["play","pause","settings","arcade_machine","arcade_map"] and monsters.size()>0:save_run()
		get_tree().quit()
	if what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		if state=="play" and not test_mode:pause_run()
	if what==NOTIFICATION_WM_GO_BACK_REQUEST:
		if state=="play":pause_run()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_ESCAPE:
			if state=="play":pause_run()
			elif state=="pause":resume_run()
			elif state=="settings":ui.close_settings()
			elif state=="select":state="menu";ui.show_menu()
			elif state=="keypad":ui.close_keypad()
			elif state in ["arcade_machine","arcade_map"]:ui.close_arcade()
			elif state=="mode":menu()
	if state!="play":return
	if event is InputEventKey and arcade.enabled:
		if event.physical_keycode==KEY_Z:arcade.break_held=event.pressed;return
		if event.physical_keycode==KEY_X:arcade.bandage_held=event.pressed;return
		if event.physical_keycode==KEY_K and event.pressed and not event.echo:arcade.tap_fire();return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode==KEY_F:survival.fire()
		elif event.physical_keycode==KEY_R:survival.reload_weapon()
		elif event.physical_keycode==KEY_Q:survival.toggle_weapon()
		elif event.physical_keycode==KEY_C:survival.toggle_crouch()
		elif event.physical_keycode==KEY_E:survival.interact()
		elif event.physical_keycode==KEY_L:
			headlamp=1-headlamp
			if world:world.set_headlamp(headlamp==1)
			if player and is_instance_valid(player.headlamp):player.headlamp.visible=(headlamp==1)
			save_settings()
			sound("ui_latch",-10)
			notify(text("HEADLAMP ON","头灯已开启") if headlamp==1 else text("HEADLAMP OFF","头灯已关闭"))
		elif event.physical_keycode==KEY_G:clock_skill.throw_clock()
		elif event.physical_keycode==KEY_SPACE:
			if hazards and hazards.can_stand_up():
				hazards.begin_stand_up()
			elif not (hazards and hazards.is_slipping()) and not survival.is_hidden() and not skills.fallen and not party.tripped and not vault_system.active and not arcade.rooted and not hound.attached:
				player.jump()
		elif event.physical_keycode==KEY_SHIFT:skills.run_skill()
		elif event.physical_keycode==KEY_T:skills.rewind_position()
		elif event.physical_keycode==KEY_B:skills.guard()
		elif event.physical_keycode==KEY_V:sorcerer.blink()
		elif event.physical_keycode==KEY_H:sword.cast("throw")
		elif event.physical_keycode==KEY_J:sword.cast("guard")
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		if not OS.has_feature("mobile"):
			if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:survival.fire()
			else:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:player.look(event.relative,sensitivity)

func _process(dt: float) -> void:
	if state=="play" and world:world.update_lights(dt,player.position,floor_index)
	if state=="menu":ui.entrance_phase=fposmod(ui.entrance_phase+dt/6.0,1.0)
	if world and world.party_furnishings:world.party_furnishings.update(self,dt)
	if party:party.update(dt)
	if sword:sword.update(dt)
	if arcade:arcade.update(dt)
	if director:director.update(dt)
	if clock_skill:clock_skill.update(dt)
	if hazards:hazards.update(dt)
	if threats:threats.update(dt)
	if incidents:incidents.update(dt)
	if hound:hound.update(dt)
	if skills:skills.update(dt)
	if secret_room:secret_room.update(dt)
	if sorcerer:sorcerer.update(dt)
	if additions:additions.update()
	if worm:worm.update(dt)
	notice_timer=maxf(0,notice_timer-dt)
	transition=maxf(0,transition-dt)
	if state=="intro":
		intro_time+=dt
		if intro_time>1.6:
			set_world_active(true)
			var t=clampf((intro_time-2.0)/1.45,0,1)
			var opening=t*(1.0-smoothstep(4.1,5.6,intro_time))
			for i in range(world.doors.size()):world.doors[i].rotation.y=(-1 if i==0 else 1)*opening*1.35
			player.rotation.y=lerp(PI,TAU,smoothstep(0.0,1.0,clampf((intro_time-4.2)/1.7,0,1)))
			player.position.z=map.world(map.entry).z-0.7*t
		if intro_time>=6.2:
			state="play";player.rotation.y=0;ui.show_hud();capture_mouse();save_run()
	if state=="death":
		death_time+=dt
		if death_time>2.1:
			if lives<=0:
				state="lost";erase_run();ui.show_result(false)
			else:respawn()
	if state=="play":
		elapsed+=dt;autosave+=dt;stair_cooldown=maxf(0,stair_cooldown-dt);immunity=maxf(0,immunity-dt)
		frozen=maxf(0,frozen-dt);revealed=maxf(0,revealed-dt);knowledge=maxf(0,knowledge-dt)
		world.animate_books(elapsed)
		survival.update(dt)
		update_books()
		update_monsters(dt)
		if state=="play":check_stairs_and_exit()
		if autosave>12:save_run();autosave=0
		heartbeat.volume_db=linear_to_db(maxf(0.001,threat*0.35))
	else:
		heartbeat.volume_db=-70
		for m in monsters:m.audio.volume_db=-70
	if state=="play":ui.update_hud_controls()
	ui.queue_redraw()

func _physics_process(dt: float) -> void:
	if state=="play" and survival.hidden_kind!="cabinet":
		if party.tripped:party.physics_down(dt)
		elif skills.fallen:skills.physics_down(dt)
		elif hazards and hazards.is_slipping():hazards.physics_step(dt)
		elif vault_system.active:vault_system.physics_step(dt)
		else:player.movement_locked=survival.action=="kick" or (survival.action=="rewind" and survival.action_time<.35);player.step(dt)

func capture_mouse() -> void:
	if not OS.has_feature("mobile") and not test_mode:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func start_new() -> void:
	party.reset()
	sword.reset()
	vault_system.cancel();enemy_motion.disable_all()
	incidents.reset();hound.reset();death_cause="caught"
	skills.reset();game_audio.reset();secret_room.reset();sorcerer.reset();worm.reset();enemy_motion.point_cache.clear()
	arcade.reset(selected_mode);world.party_theme=arcade.enabled;worm.reset()
	apply_character();lives=max_lives();collected=[];frozen=0;revealed=0;elapsed=0;deaths=0;floor_index=0;immunity=15;knowledge=0;threat=0;caught_texture=null
	player.position=map.world(map.entry)+Vector3.UP*0.08;player.velocity=Vector3.ZERO;player.walking=false;player.rotation=Vector3(0,PI,0);player.pitch=0;player.camera.rotation.x=0
	survival.reset()
	director.reset()
	clock_skill.reset();hazards.reset()
	threats.reset()
	world.floor_lights_on=[false,false,false]
	world.build_floor(0,range(150) if arcade.cursed else collected);world.set_brightness(brightness);secret_room.build();additions.build()
	director.apply_floor();environmental_audio.build_floor(0);hazards.build_floor(0)
	make_monsters();arcade.build_floor()
	survival.enforce_loadout()
	skills.record_position();game_audio.set_floor(0)
	threats.apply_lighting()
	incidents.build_floor()
	state="intro";intro_time=0;set_world_active(false);ui.clear_panels();sound("door",-4)
	previous_cell=map.entry;stair_cooldown=8

func base_lives() -> int:return 1 if selected_character=="hai" else (2 if selected_character in ["teio","sorcerer"] else 3)

func max_lives() -> int:
	return base_lives()+(0 if arcade and arcade.cursed else ((1 if secret_room and secret_room.taken else 0)+(arcade.bonus_lives if arcade else 0)))

func apply_character() -> void:
	if selected_character not in ["boundary","sayaka","teio","hai","sorcerer"]:selected_character="boundary"
	player.walk_speed=5.28 if selected_character=="teio" else 4.4
	player.standing_eye=1.42 if selected_character=="sorcerer" else 1.6;player.standing_height=1.52 if selected_character=="sorcerer" else 1.7;player.set_crouched(player.crouched)
	player.can_crouch=selected_character!="teio"
	if selected_character=="teio":player.set_crouched(false)

func make_monsters(saved: Array=[]) -> void:
	for m in monsters:
		if is_instance_valid(m.sprite):m.sprite.queue_free()
		if is_instance_valid(m.audio):m.audio.queue_free()
		if m.has("body") and is_instance_valid(m.body):m.body.collision_layer=0;m.body.collision_mask=0;m.body.queue_free()
	monsters.clear()
	var spawns=[Vector3i(3,0,10),Vector3i(33,1,3),Vector3i(3,1,26),Vector3i(33,2,10),Vector3i(4,1,29)]
	for i in range(5):
		var spawn: Vector3i=spawns[i]
		spawn=map.nearest(map.world(spawn),spawn.y)
		var sprite := Sprite3D.new();sprite.texture=load("res://assets/monster.png");sprite.hframes=2;sprite.vframes=2;sprite.pixel_size=0.0038;sprite.billboard=BaseMaterial3D.BILLBOARD_ENABLED;sprite.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST;sprite.shaded=false;sprite.alpha_cut=SpriteBase3D.ALPHA_CUT_DISCARD;world.add_child(sprite)
		if i==4 and ResourceLoader.exists("res://assets/clown.png"):
			sprite.texture=load("res://assets/clown.png");sprite.pixel_size=2.7/(sprite.texture.get_height()/2.0)
		elif i>0 and i<4 and ResourceLoader.exists("res://assets/monster_forms.png"):
			sprite.texture=load("res://assets/monster_forms.png");sprite.hframes=3;sprite.vframes=4;sprite.pixel_size=2.4/(sprite.texture.get_height()/4.0)
		var audio := AudioStreamPlayer3D.new();audio.max_distance=26;audio.unit_size=4;audio.attenuation_model=AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		if audio_enabled and ResourceLoader.exists("res://assets/monster.wav"):
			var s=load("res://assets/monster.wav");s.loop_mode=AudioStreamWAV.LOOP_FORWARD;s.loop_end=int(s.get_length()*s.mix_rate);audio.stream=s
		if i==4 and audio_enabled and ResourceLoader.exists("res://assets/clown_laugh.wav"):
			var stream=load("res://assets/clown_laugh.wav");stream.loop_mode=AudioStreamWAV.LOOP_FORWARD;stream.loop_end=int(stream.get_length()*stream.mix_rate);audio.stream=stream;audio.max_distance=36;audio.unit_size=6
		audio.pitch_scale=[1.0,.83,1.13,.7,1.0][i]
		world.add_child(audio)
		var m={"floor":spawn.y,"pos":map.world(spawn),"route":PackedInt64Array(),"index":1,"repath":float(i)*0.3,"wait":0.0,"sprite":sprite,"audio":audio,"heading":Vector3.FORWARD,"role":i,"patrol":0,"flee":0.0,"state":"hunt"}
		m.kind="clown" if i==4 else "orb";m.form=i
		m.sprint_used=false;m.sprint_left=0.0;m.observed=false
		if i<saved.size():
			var s=saved[i]
			m.floor=clampi(int(s.get("floor",spawn.y)),0,2)
			m.flee=clampf(float(s.get("flee",0)),0,20)
			m.sprint_used=bool(s.get("sprint_used",false));m.sprint_left=clampf(float(s.get("sprint_left",0)),0,3)
			var p=s.get("pos",[])
			if p.size()==3:m.pos=Vector3(float(p[0]),0,float(p[2]))
			var valid_cell=map.cell_at(m.pos,m.floor)
			if not map.grids[m.floor].has(Vector2i(valid_cell.x,valid_cell.z)) and not (i==4 and map.vent_cells[m.floor].has(Vector2i(valid_cell.x,valid_cell.z))):m.pos=map.world(map.nearest(m.pos,m.floor))
		monsters.append(m)
		enemy_motion.attach(m)
		audio.play()

func update_monsters(dt: float) -> void:
	if arcade.cursed:arcade.hide_originals();return
	var pc: Vector3i=map.nearest(player.position,floor_index)
	if pc!=previous_cell:
		last_direction=Vector2i(clampi(pc.x-previous_cell.x,-1,1),clampi(pc.z-previous_cell.z,-1,1));previous_cell=pc
	if not survival.is_hidden() and survival.search_suppression<=0:
		knowledge=2;last_known=pc
	else:knowledge=0
	var nearest_distance=1000.0
	for m in monsters:
		enemy_motion.sync(m)
		m.flee=maxf(0,m.flee-dt)
		threats.update_charge(m,dt);arcade.update_charge(m,dt)
		m.observed=m.kind=="shadow" and threats.is_observed(m)
		m.state="flee" if m.flee>0 else ("lured" if clock_skill.is_active() else ("hunt" if (director.clown_tracking() if m.kind=="clown" else knowledge>0) else "search"))
		if m.observed:m.state="observed"
		elif m.sprint_left>0 and m.flee<=0:m.state="charge"
		if frozen<=0 and not m.observed and not sword.is_stunned(m.role):
			m.repath-=dt;m.wait=maxf(0,m.wait-dt)
			if m.repath<=0:
				var mc: Vector3i=director.enemy_cell(m)
				var goal=choose_target(m,mc)
				# Modest route penalties spread monsters across alternate corridors.
				for other in monsters:
					if other==m:continue
					var oc: Vector3i=map.nearest(other.pos,other.floor)
					map.graph.set_point_weight_scale(map.id(oc),2.7)
				m.route=map.clown_graph.get_id_path(map.id(mc),map.id(goal)) if m.kind=="clown" else map.path(mc,goal);m.index=enemy_motion.start_index(m.route,m.pos,m);m.repath=0.45 if m.state!="hunt" else 0.8+float(m.role)*0.12
				for other in monsters:
					var oc: Vector3i=map.nearest(other.pos,other.floor);map.graph.set_point_weight_scale(map.id(oc),1.0)
			if m.wait<=0 and m.index<m.route.size():
				var next: Vector3i=map.key(m.route[m.index])
				if not director.passage_ready(m,next):pass
				elif next.y!=m.floor:
					m.floor=next.y;m.pos=map.world(next);m.index+=1;m.wait=2.8;enemy_motion.sync(m)
				else:
					var dest: Vector3=enemy_motion.waypoint(m,next)
					var dir: Vector3=dest-m.pos
					if dir.length()<0.18:m.index+=1
					else:enemy_motion.advance(m,dest,dt,next)
		var active: bool=m.floor==floor_index
		m.sprite.visible=active;m.audio.volume_db=-5 if active and frozen<=0 else -70
		if m.kind=="clown" and active and frozen<=0:m.audio.volume_db=director.clown_laugh_gain(m.pos.distance_to(player.position))
		var crawling: bool=m.kind=="clown" and (m.body.crawling if active else director.in_duct(m))
		m.sprite.scale=Vector3(.88,.42 if crawling else 1,1) if m.kind=="clown" else Vector3.ONE
		var stair_height=world.stair_elevation(m.pos,m.floor)
		m.sprite.position=m.pos+Vector3(0,stair_height+(.43 if crawling else (1.18 if m.kind=="clown" else 1.3+sin(elapsed*3+m.role)*.08)),0);m.audio.position=m.pos+Vector3.UP*(stair_height+(.43 if crawling else 1))
		var elevation=vault_system.enemy_elevation(m.pos,m.floor);m.sprite.position.y+=elevation;m.audio.position.y+=elevation
		m.sprite.modulate=Color("77c5ff") if frozen>0 else (Color("c4dfef") if sword.is_stunned(m.role) else Color.WHITE)
		var front: float=m.heading.dot((player.position-m.pos).normalized())
		var pose=3 if front<-.45 else (2 if front<.25 else int(elapsed*5)%2)
		if m.kind=="clown":pose=2 if crawling else (3 if front<-.45 else int(elapsed*5)%2)
		if arcade.black and m.kind=="orb":m.sprite.frame=0
		else:m.sprite.frame=m.role-5 if m.kind=="shadow" else (pose*3+(m.form-1) if m.kind!="clown" and m.form>0 and m.sprite.hframes==3 else pose)
		if m.kind=="clown":party.pose_clown(m,pose,crawling)
		m.sprite.flip_h=m.heading.cross(player.position-m.pos).y<0 and pose==2 and m.kind!="clown"
		if active:
			var distance: float=m.pos.distance_to(player.position)
			nearest_distance=minf(nearest_distance,distance)
			if distance<enemy_motion.attack_reach(m) and immunity<=0 and frozen<=0 and m.flee<=0 and not skills.stagger.has(m.role) and director.can_attack(m):caught(m);return
	threat=clampf(1.0-nearest_distance/21.0,0,1) if frozen<=0 and survival.hidden_kind!="cabinet" else 0

func choose_target(m: Dictionary,mc: Vector3i) -> Vector3i:
	if m.flee<=0 and clock_skill.is_active() and not (arcade.black and m.kind=="orb"):return clock_skill.target_cell(m)
	if arcade.eyes and m.flee<=0:return map.nearest(player.position,floor_index)
	if m.flee<=0 and m.sprint_left>0 and not survival.is_hidden():return map.nearest(player.position,floor_index)
	if m.get("kind","")=="clown":return director.clown_target(m,mc)
	if m.flee>0 or survival.is_hidden() or survival.search_suppression>0:
		var origin: Vector3i=map.nearest(player.position,floor_index) if m.flee>0 else survival.lost_origin
		var distances: Dictionary=map.distances_from(origin)
		var best=-1;var target: Vector3i=mc
		for n in map.graph.get_point_connections(map.id(mc)):
			if map.graph.is_point_disabled(n):continue
			var distance: int=int(distances.get(n,0))
			if distance>best:best=distance;target=map.key(n)
		return target
	if m.kind=="shadow" and knowledge>0:return last_known
	if knowledge>0:
		var target: Vector3i=last_known
		if m.role==1 or m.role==2:
			var offset: int=4 if m.role==1 else 8
			target=map.nearest(map.world(last_known)+Vector3(last_direction.x*map.TILE*offset,0,last_direction.y*map.TILE*offset),last_known.y)
		if m.role==3:
			var junctions: Array=map.junctions[last_known.y]
			var best=INF
			for j in junctions:
				var d: float=map.world(j).distance_to(map.world(last_known))
				if d<best:best=d;target=j
		return map.nearest(map.world(target),target.y)
	var patrol: Array=[]
	for b in map.books:
		if not collected.has(b.id):patrol.append(b.cell)
	if patrol.is_empty():return map.entry
	m.patrol=(int(elapsed/16.0)*11+m.role*37)%patrol.size()
	return patrol[m.patrol]

func pickup_radius() -> float:return 3.1 if selected_character=="sorcerer" else 1.85

func pickup_visible(p: Vector3) -> bool:
	var q=PhysicsRayQueryParameters3D.create(player.position+Vector3.UP*.75,p+Vector3.UP*.75,1,[player.get_rid()])
	return player.get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func update_books() -> void:
	if arcade.cursed:return
	for b in map.books:
		if b.cell.y!=floor_index or collected.has(b.id):continue
		if player.position.distance_squared_to(map.world(b.cell))<pow(pickup_radius(),2) and (selected_character!="sorcerer" or pickup_visible(map.world(b.cell))):collect_book(b)

func collect_book(b: Dictionary) -> void:
	if collected.has(b.id):return
	collected.append(b.id);arcade.on_book()
	threats.check_threshold()
	if world.book_nodes.has(b.id):world.book_nodes[b.id].queue_free();world.book_nodes.erase(b.id)
	sound("book",-9)
	if b.kind=="blue":frozen=maxf(10,frozen);notify(text("BLUE BOOK · ALL PURSUERS FROZEN FOR 10s","蓝书 · 所有怪物冻结 10 秒"));sound("freeze",-4)
	elif b.kind=="red":revealed=60;notify(text("RED BOOK · PURSUERS REVEALED FOR 60s","红书 · 怪物位置显示 60 秒"));sound("reveal",-4)
	if collected.size()==150:notify(text("ALL BOOKS RECOVERED. RETURN TO THE ENTRANCE.","书本已全部收集。返回最初的入口！"));sound("reveal")
	if not test_mode:save_run()

func check_stairs_and_exit() -> void:
	if arcade.cursed:
		# Stairs still work; only the escape condition is disabled.
		pass
	if stair_cooldown<=0:
		for s in map.stairs:
			var c: Vector3i=s.a if s.a.y==floor_index else s.b
			if c.y!=floor_index:continue
			if player.position.distance_to(map.world(c))<1.0:
				var dest=map.stair_at(c)
				var exit_direction: Vector3=map.landing_exit(dest)
				sound("stair_pass",-9)
				change_floor(dest.y,map.world(dest)+exit_direction*1.35);player.rotation.y=atan2(-exit_direction.x,-exit_direction.z);return
	if not arcade.cursed and floor_index==0 and player.position.distance_to(map.world(map.entry))<1.4:
		if collected.size()==150:state="won";erase_run();Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;ui.show_result(true);sound("reveal")
		elif elapsed>15 and notice_timer<=0:notify(text("The exit is sealed. Recover all 150 books.","出口被封住了。先收集全部 150 本书。"))

func change_floor(f: int,p: Vector3) -> void:
	if hazards:hazards.cancel_slip(false)
	hound.before_floor_change();incidents.before_floor_change()
	vault_system.cancel();enemy_motion.disable_all()
	clock_skill.before_floor_change()
	# Floor roots are rebuilt while the shared graph keeps all four pursuers alive.
	for m in monsters:
		world.remove_child(m.sprite);world.remove_child(m.audio)
	floor_index=f;enemy_motion.point_cache.clear();world.build_floor(f,range(150) if arcade.cursed else collected);secret_room.build();additions.build();worm.draw_parts()
	director.apply_floor();environmental_audio.build_floor(f);hazards.build_floor(f);clock_skill.sync_floor_if_present()
	for m in monsters:world.add_child(m.sprite);world.add_child(m.audio);m.audio.play()
	player.position=Vector3(p.x,.08+world.stair_elevation(p,f),p.z);player.velocity=Vector3.ZERO;stair_cooldown=4.0;transition=0.75;immunity=maxf(immunity,2.0)
	threats.apply_lighting();enemy_motion.sync_all()
	incidents.build_floor();hound.sync()
	game_audio.set_floor(f);survival.enforce_loadout();arcade.build_floor()
	knowledge=maxf(knowledge,5);last_known=map.nearest(p,f)
	notify(text("FLOOR %d"%(f+1),"第 %d 层"%(f+1)));save_run()

func rebuild_floor() -> void:
	var invulnerable=immunity;var stair_time=stair_cooldown;var knowledge_before=knowledge;var notice_before=notice;var notice_left=notice_timer
	var loading=test_mode;test_mode=true;change_floor(floor_index,player.position);test_mode=loading;immunity=invulnerable;stair_cooldown=stair_time;knowledge=knowledge_before;notice=notice_before;notice_timer=notice_left;transition=0

func caught(attacker=null) -> void:
	if state!="play":return
	if attacker!=null and sword.is_stunned(attacker.role):return
	var demon: bool=attacker!=null and attacker.kind=="demon"
	if not demon and (survival.hidden_kind=="cabinet" or (survival.hidden_kind=="vent" and (attacker==null or attacker.kind!="clown"))):return
	if sword.intercept(attacker):return
	if arcade.absorbs(attacker):return
	if skills.intercept_hit(attacker):party.cancel_trip(false);return
	if attacker!=null:
		var atlas := AtlasTexture.new();var sprite: Sprite3D=attacker.sprite;atlas.atlas=sprite.texture;var cell=Vector2(sprite.texture.get_size())/Vector2(sprite.hframes,sprite.vframes);atlas.region=Rect2(Vector2(sprite.frame%sprite.hframes,sprite.frame/sprite.hframes)*cell,cell);caught_texture=atlas
	party.cancel_trip(false);if hazards:hazards.cancel_slip(false)
	sword.cancel_action();vault_system.cancel();survival.action="idle"
	death_cause="caught";hound.release("death");incidents.reset_exposure()
	skills.cancel_sprint()
	if not arcade.jackpot:lives-=1
	arcade.after_death();deaths+=1;state="death";death_time=0;player.move_stick=Vector2.ZERO;Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;sound("scream",-1)
	if lives<=0:erase_run()

func environment_death(reason: String) -> void:
	if state!="play":return
	if arcade.absorbs():incidents.reset_exposure();return
	party.cancel_trip(false);if hazards:hazards.cancel_slip(false)
	sword.cancel_action();vault_system.cancel();hound.release("death");survival.action="idle";death_cause=reason;caught_texture=null
	if not arcade.jackpot:lives-=1
	arcade.after_death();deaths+=1;state="death";death_time=0;player.move_stick=Vector2.ZERO;Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;sound("gas_cough",-6)
	if lives<=0:erase_run()

func respawn() -> void:
	survival.exit_hiding(true);survival.action="idle";skills.fallen=false;skills.recovery=0;if hazards:hazards.cancel_slip(false)
	player.set_crouched(false)
	change_floor(0,map.world(map.entry)+Vector3(0,0,-1.5));immunity=12;knowledge=0
	for m in monsters:
		if m.floor==0 and m.pos.distance_to(player.position)<25:m.pos=map.world(Vector3i(3,0,3));m.route=PackedInt64Array();m.repath=0
	state="play";ui.show_hud();capture_mouse();notify(text("%d LIVES REMAIN · BOOKS KEPT"%lives,"剩余 %d 条命 · 已保留收集进度"%lives));save_run()

func pause_run() -> void:
	state="pause";player.move_stick=Vector2.ZERO;Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;save_run();ui.show_pause()

func resume_run() -> void:
	state="play";ui.show_hud();capture_mouse()

func set_world_active(active: bool) -> void:
	if world: world.visible = active
	if player: player.visible = active
	if get_viewport(): get_viewport().disable_3d = not active

func menu() -> void:
	if state in ["pause","play"]:save_run()
	state="menu";set_world_active(false);Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;ui.show_menu()

func notify(message: String) -> void:
	notice=message;notice_timer=5.0

func save_run() -> void:
	if test_mode or lives<=0 or monsters.size()<5:return
	var ms: Array=[]
	for m in monsters:ms.append({"floor":m.floor,"pos":[m.pos.x,0,m.pos.z],"flee":m.flee,"sprint_used":m.sprint_used,"sprint_left":m.sprint_left})
	var data={"version":1,"map_revision":WardMap.REVISION,"character":selected_character,"floor":floor_index,"pos":[player.position.x,0,player.position.z],"yaw":player.rotation.y,"pitch":player.pitch,"lives":lives,"collected":collected,"frozen":frozen,"revealed":revealed,"elapsed":elapsed,"deaths":deaths,"monsters":ms}
	data.survival=survival.serialize()
	data.director=director.serialize()
	data.clock=clock_skill.serialize();data.hazards=hazards.serialize()
	data.threats=threats.serialize();data.vault=vault_system.serialize()
	data.incidents=incidents.serialize();data.hound=hound.serialize()
	data.skills=skills.serialize();data.music=game_audio.serialize()
	data.arcade=arcade.serialize()
	data.sword=sword.serialize()
	data.party=party.serialize()
	data.secret=secret_room.serialize();data.sorcerer=sorcerer.serialize();data.worm=worm.serialize();data.floor_lights=world.floor_lights_on
	var file=FileAccess.open(save_path+".tmp",FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data));file.close()
		if FileAccess.file_exists(save_path):DirAccess.copy_absolute(save_path,save_path+".bak")
		DirAccess.rename_absolute(save_path+".tmp",save_path)

func read_run():
	for path in [save_path,save_path+".bak"]:
		if not FileAccess.file_exists(path):continue
		var parser := JSON.new()
		if parser.parse(FileAccess.get_file_as_string(path))!=OK:continue
		var d=parser.data
		if d is Dictionary and d.get("version",0)==1 and int(d.get("lives",0))>0 and d.get("pos",[]).size()==3:return d
	return null

func continue_run() -> void:
	var data=read_run()
	if data==null:return
	vault_system.cancel();enemy_motion.disable_all();threats.reset()
	incidents.reset();hound.reset();death_cause="caught"
	skills.reset()
	party.reset();arcade.restore_begin(data.get("arcade",{}));selected_mode="arcade" if arcade.enabled else "classic";world.party_theme=arcade.enabled
	secret_room.restore(data.get("secret",{}));enemy_motion.point_cache.clear()
	selected_character=data.get("character","boundary");apply_character();floor_index=clampi(int(data.floor),0,2);lives=clampi(int(data.lives),1,max_lives())
	var old_layout: bool=int(data.get("map_revision",1))!=WardMap.REVISION
	if old_layout:
		floor_index=0;data.pos=[map.world(map.entry).x,0,map.world(map.entry).z-0.7];data.yaw=0;data.monsters=[]
	survival.restore({} if old_layout else data.get("survival",{}))
	director.restore({} if old_layout else data.get("director",{}))
	collected=[]
	for n in data.get("collected",[]):
		var num=int(n)
		if num>=0 and num<150 and not collected.has(num):collected.append(num)
	frozen=clampf(float(data.get("frozen",0)),0,30);revealed=clampf(float(data.get("revealed",0)),0,60);elapsed=maxf(0,float(data.get("elapsed",0)));deaths=int(data.get("deaths",0))
	var fl=data.get("floor_lights",[false,false,false])
	if fl is Array and fl.size()==3:world.floor_lights_on=[bool(fl[0]),bool(fl[1]),bool(fl[2])]
	else:world.floor_lights_on=[false,false,false]
	world.build_floor(floor_index,range(150) if arcade.cursed else collected);world.set_brightness(brightness);secret_room.build();additions.build();make_monsters(data.get("monsters",[]))
	director.apply_floor();environmental_audio.build_floor(floor_index)
	player.position=Vector3(float(data.pos[0]),0.08,float(data.pos[2]));player.velocity=Vector3.ZERO;player.walking=false;player.rotation.y=float(data.get("yaw",0));player.pitch=clampf(float(data.get("pitch",0)),-0.65,0.65);player.camera.rotation.x=player.pitch
	var c: Vector3i=map.cell_at(player.position,floor_index)
	var valid_duct: bool=player.crouched and map.vent_cells[floor_index].has(Vector2i(c.x,c.z))
	if not map.graph.has_point(map.id(c)) and not valid_duct:player.position=map.world(map.nearest(player.position,floor_index))+Vector3.UP*0.08
	if survival.hidden_kind=="":player.position=world.safe_interior_position(player.position,floor_index)
	if survival.hidden_kind=="cabinet":player.collision_mask=0;world.set_cabinet_hidden(survival.hidden_id,true)
	else:player.position.y=.08+world.stair_elevation(player.position,floor_index)
	clock_skill.restore({} if old_layout else data.get("clock",{}));hazards.build_floor(floor_index);hazards.restore({} if old_layout else data.get("hazards",{}))
	threats.restore(data.get("threats",{}),data.get("monsters",[]));vault_system.restore({} if old_layout else data.get("vault",{}))
	if not vault_system.active and survival.hidden_kind=="":player.position=vault_system.safe_resume(player.position)
	enemy_motion.sync_all();threats.apply_lighting()
	incidents.restore({} if old_layout else data.get("incidents",{}));hound.restore({} if old_layout else data.get("hound",{}))
	sorcerer.restore(data.get("sorcerer",{}));worm.restore(data.get("worm",{}))
	skills.restore({} if old_layout else data.get("skills",{}));game_audio.restore(data.get("music",{}));survival.enforce_loadout()
	arcade.restore_end(data.get("arcade",{}))
	sword.restore(data.get("sword",{}))
	party.restore(data.get("party",{}))
	set_world_active(true);immunity=0 if arcade.cursed else (12 if old_layout else 3);stair_cooldown=5;state="play";ui.show_hud();capture_mouse();notify(text("NEW MAZE · BOOKS & LIVES KEPT","新迷宫 · 已保留书本和生命") if old_layout else text("RUN RESTORED","已恢复游戏进度"))

func erase_run() -> void:
	for path in [save_path,save_path+".bak",save_path+".tmp"]:
		if FileAccess.file_exists(path):DirAccess.remove_absolute(path)

func load_settings() -> void:
	if not FileAccess.file_exists("user://settings.json"):return
	var s=JSON.parse_string(FileAccess.get_file_as_string("user://settings.json"))
	if not s is Dictionary:return
	language="zh" if s.get("language","en")=="zh" else "en";volume=clampf(float(s.get("volume",0.7)),0,1);sensitivity=clampf(float(s.get("sensitivity",0.003)),0.001,0.008);brightness=clampf(float(s.get("brightness",1.12)),0.7,1.65);quality=clampi(int(s.get("quality",1)),0,3)
	if s.get("touch_layout") is Dictionary:touch_layout=s.touch_layout
	music_volume=clampf(float(s.get("music_volume",.65)),0,1)
	aa=clampi(int(s.get("aa",0)),0,1)
	rt=clampi(int(s.get("rt",1)),0,1)
	headlamp=clampi(int(s.get("headlamp",1)),0,1)

func apply_settings() -> void:
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(volume,0.0001)))
	if world and world.wall_material:
		if threats:threats.apply_lighting()
		else:world.set_brightness(brightness)
	Engine.max_fps=[30,60,60,120][clampi(quality,0,3)]
	apply_anti_aliasing()
	if world:
		world.set_rt(rt==1)
		world.set_headlamp(headlamp==1)
	if player and is_instance_valid(player.headlamp):
		player.headlamp.visible=(headlamp==1)
		player.headlamp.shadow_enabled=(rt==1)
		player.headlamp.light_energy=2.6*clampf(brightness/1.12,0.65,1.45)

# 3D render scale: the quality presets pick the base resolution, anti-aliasing
# adds 1.5x supersampling (rendered above window size, then downscaled).
func render_scale() -> float:
	if aa==1:return 1.5
	return [0.55,0.75,1.0,1.0][clampi(quality,0,3)]

func apply_anti_aliasing() -> void:
	get_viewport().scaling_3d_scale=render_scale()
	# Supersampling only smooths the 3D view; the first-person weapon and hands are
	# 2D sprites upscaled from the sheet, so switch their filtering together with it.
	if ui and is_instance_valid(ui):ui.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR if aa==1 else CanvasItem.TEXTURE_FILTER_NEAREST

func scene_brightness() -> float:
	return brightness*lerpf(1.0,.76,threats.darkness if threats else 0.0)

func save_settings() -> void:
	var file=FileAccess.open("user://settings.json",FileAccess.WRITE)
	if file:file.store_string(JSON.stringify({"touch_layout":touch_layout,"language":language,"volume":volume,"music_volume":music_volume,"sensitivity":sensitivity,"brightness":brightness,"quality":quality,"aa":aa,"rt":rt,"headlamp":headlamp}));file.close()
	apply_settings()
