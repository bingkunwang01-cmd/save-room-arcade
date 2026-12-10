extends Node3D
const GUARD_DRAW=.35
const GUARD_END=3.35
const GUARD_LENGTH=3.7
const THROW_LENGTH=1.2
const RELEASE_TIME=.65
var game
var throw_cooldown=0.0
var guard_cooldown=0.0
var phase=""
var phase_time=0.0
var released=false
var flash=0.0
var stuns: Dictionary={}
var effects: Dictionary={}
var projectile: Node3D
var projectile_pos=Vector3.ZERO
var projectile_velocity=Vector3.ZERO
var projectile_floor=0
var projectile_age=0.0
var draw_sheet: Texture2D
var guard_sheet: Texture2D
func _init(g) -> void:game=g
func _ready() -> void:
	draw_sheet=load("res://assets/sword_throw_sayaka_forward_v014.png");guard_sheet=load("res://assets/guard_sayaka_aligned_v015.png")
func reset() -> void:
	throw_cooldown=0;guard_cooldown=0;phase="";phase_time=0;released=false;flash=0;stuns.clear();remove_projectile();sync_effects()
func available(kind: String="") -> bool:
	if game.selected_character!="sayaka" or not game.skills.available():return false
	if kind=="throw":return throw_cooldown<=0
	if kind=="guard":return guard_cooldown<=0
	return throw_cooldown<=0 or guard_cooldown<=0
func cast(kind: String) -> bool:
	if kind not in ["throw","guard"] or not available(kind):return false
	if kind=="throw":
		throw_cooldown=game.arcade.skill_cd(10)
		game.notify(game.text("SWORD THROW · CD 10s","掷剑出击 · 冷却 10 秒"))
	else:
		guard_cooldown=game.arcade.skill_cd(30)
		game.notify(game.text("SWORD PARRY · GUARD 3s / CD 30s","持剑格挡 · 持续 3 秒 / 冷却 30 秒"))
	phase=kind;phase_time=0;released=false
	game.survival.start_action("sword_"+kind,THROW_LENGTH if kind=="throw" else GUARD_LENGTH)
	game.sound("sword_draw",-13);game.save_run();return true
func guarding() -> bool:return game.state=="play" and game.selected_character=="sayaka" and phase=="guard" and phase_time>=GUARD_DRAW and phase_time<GUARD_END and not game.skills.fallen
func is_stunned(role: int) -> bool:return float(stuns.get(role,0))>0
func cancel_action() -> void:
	phase="";phase_time=0;released=false;remove_projectile()
	if game.survival.action in ["sword_throw","sword_guard"]:game.survival.action="idle"
func targets() -> Array:
	var result: Array=game.arcade.all_targets()
	if not game.arcade.cursed:
		result.append({"kind":"hound","role":30,"floor":1,"pos":game.hound.position,"sprite":game.hound.sprite})
	return result
func target_by_role(role: int):
	for target in targets():
		if target.role==role:return target
	return null
func target_center(target: Dictionary) -> Vector3:
	if target.kind=="hound":return game.hound.position+Vector3.UP*(.57+game.world.stair_elevation(game.hound.position,1))
	return target.sprite.global_position
func hit(target: Dictionary) -> void:
	if target.floor!=game.floor_index or is_stunned(target.role):return
	if target.kind=="hound":
		if game.hound.attached:game.hound.release("sword")
		var direction: Vector3=(game.hound.position-game.player.position).normalized();direction.y=0
		game.hound.sync();game.hound.body.move_and_collide(direction*3.2,false,.01)
		game.hound.position+=Vector3(game.hound.body.position.x,0,game.hound.body.position.z);game.hound.body.position=Vector3(0,.025,0);game.hound.route=PackedInt64Array();game.hound.repath=0;game.hound.sync()
	else:
		if target.kind=="worm":
			var worm=game.worm if target.role==20 else game.arcade.extra_worm
			# Settle an interrupted wall crossing on a validated floor cell first.
			if not worm.hops.is_empty():target.pos=worm.hops.back();worm.hops=[];worm.cooldown=15
			worm.route=PackedInt64Array();worm.repath=0
		game.skills.push_monster(target,3.2)
	stuns[target.role]=6.0;flash=.28;game.sound("sword_parry",-10)
	game.notify(game.text("SWORD HIT · STUNNED FOR 6s","剑击命中 · 怪物眩晕6秒"));sync_effects();game.save_run()
func intercept(target=null) -> bool:
	if target==null or not guarding():return false
	hit(target);return true
func update(dt: float) -> void:
	if game.state!="play":sync_visuals();return
	var flight_dt=dt
	throw_cooldown=maxf(0,throw_cooldown-dt);guard_cooldown=maxf(0,guard_cooldown-dt);flash=maxf(0,flash-dt)
	for role in stuns.keys():
		stuns[role]=maxf(0,float(stuns[role])-dt)
		if stuns[role]<=0:stuns.erase(role)
	if not phase.is_empty():
		if game.selected_character!="sayaka" or game.survival.action!="sword_"+phase:phase=""
		else:
			phase_time+=dt;game.survival.action_time=phase_time
			if phase=="throw" and phase_time>=RELEASE_TIME and not released:released=true;launch();flight_dt=minf(dt,phase_time-RELEASE_TIME);game.save_run()
			if phase_time>=(THROW_LENGTH if phase=="throw" else GUARD_LENGTH):phase="";game.survival.action="idle"
	update_projectile(flight_dt);sync_visuals()
func metal(color: Color) -> StandardMaterial3D:
	var material=StandardMaterial3D.new();material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;material.albedo_color=color;return material
func sword_model() -> Node3D:
	var root=Node3D.new();var blade=SurfaceTool.new();blade.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tip=Vector3(0,0,-1.25);var base=Vector3(0,0,-.03)
	for side in [-1,1]:
		var material_color=Color("d2e4ec") if side==1 else Color("6989a0")
		blade.set_color(material_color)
		for point in [base+Vector3(side*.055,0,0),tip,base+Vector3(0,.025,0)]:blade.add_vertex(point)
	blade.generate_normals();var mesh=MeshInstance3D.new();mesh.mesh=blade.commit();var shader=metal(Color.WHITE);shader.vertex_color_use_as_albedo=true;shader.cull_mode=BaseMaterial3D.CULL_DISABLED;mesh.material_override=shader;root.add_child(mesh)
	game.world.local_box(root,Vector3(0,0,.02),Vector3(.28,.055,.06),metal(Color("b6a46a")))
	game.world.local_box(root,Vector3(0,0,.18),Vector3(.065,.065,.28),metal(Color("253b60")))
	game.world.local_box(root,Vector3(0,0,.34),Vector3(.09,.075,.07),metal(Color("c6b475")))
	return root
func launch() -> void:
	remove_projectile();projectile=sword_model();add_child(projectile)
	var direction: Vector3=-game.player.camera.global_basis.z
	var camera: Vector3=game.player.camera.global_position
	projectile_pos=camera+direction*.5;projectile_velocity=direction*18;projectile_floor=game.floor_index;projectile_age=0
	var ray=PhysicsRayQueryParameters3D.create(camera,projectile_pos,5,[game.player.get_rid()])
	if not game.player.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():remove_projectile()
	game.sound("sword_throw",-12)
func remove_projectile() -> void:
	if is_instance_valid(projectile):projectile.queue_free()
	projectile=null
func update_projectile(dt: float) -> void:
	if not is_instance_valid(projectile):return
	var old=projectile_pos;var next=old+projectile_velocity*dt;projectile_age+=dt
	if projectile_floor==game.floor_index:
		var ray=PhysicsRayQueryParameters3D.create(old,next,5,[game.player.get_rid()]);var wall=game.player.get_world_3d().direct_space_state.intersect_ray(ray)
		var limit: float=old.distance_to(wall.position) if not wall.is_empty() else old.distance_to(next)
		var hit_target=null;var best=limit+.001;var direction=projectile_velocity.normalized()
		for target in targets():
			if target.floor!=projectile_floor:continue
			var center=target_center(target);var along=clampf((center-old).dot(direction),0,limit)
			if center.distance_to(old+direction*along)<(.65 if target.kind=="hound" else .8) and along<best:hit_target=target;best=along
		if hit_target!=null:hit(hit_target);remove_projectile();return
		if not wall.is_empty():game.sound("sword_wall",-17);remove_projectile();return
	projectile_pos=next
	if projectile_age>=2:remove_projectile()
func sync_visuals() -> void:
	if is_instance_valid(projectile):
		projectile.visible=projectile_floor==game.floor_index and game.state in ["play","pause","arcade_machine","arcade_map","settings"]
		projectile.position=projectile_pos;projectile.look_at(projectile_pos+projectile_velocity,Vector3.UP);projectile.rotate_object_local(Vector3.FORWARD,projectile_age*8)
	sync_effects()
func sync_effects() -> void:
	for role in effects.keys():
		if not stuns.has(role) or target_by_role(role)==null:
			effects[role].queue_free();effects.erase(role)
	for role in stuns:
		var target=target_by_role(role)
		if target==null:continue
		if not effects.has(role):
			var root=Node3D.new();add_child(root)
			for i in range(3):
				var star=MeshInstance3D.new();var shape=PrismMesh.new();shape.size=Vector3(.1,.15,.035);star.mesh=shape;star.material_override=metal(Color("b7e7f6"));root.add_child(star)
			effects[role]=root
		var fx=effects[role];fx.visible=target.floor==game.floor_index and game.state=="play"
		fx.position=target_center(target)+Vector3.UP*(.8 if target.kind!="hound" else .4)
		for i in range(3):
			var angle=game.elapsed*3.2+i*TAU/3;fx.get_child(i).position=Vector3(cos(angle)*.32,sin(angle*2)*.055,sin(angle)*.32);fx.get_child(i).rotation.y=-game.player.rotation.y
func frame() -> int:
	if phase=="throw":
		for i in range(5):
			if phase_time<[.16,.33,.5,.65,.92][i]:return i
		return 5
	if phase_time<.14:return 0
	if phase_time<GUARD_DRAW:return 1
	if phase_time<GUARD_END:return 3 if flash>0 else 2
	return 4 if phase_time<3.52 else 5
func serialize() -> Dictionary:
	var state={"throw_cooldown":throw_cooldown,"guard_cooldown":guard_cooldown,"phase":phase,"phase_time":phase_time,"released":released,"stuns":stuns}
	if is_instance_valid(projectile):state.projectile={"pos":[projectile_pos.x,projectile_pos.y,projectile_pos.z],"velocity":[projectile_velocity.x,projectile_velocity.y,projectile_velocity.z],"floor":projectile_floor,"age":projectile_age}
	return state
func restore(state: Dictionary) -> void:
	reset()
	var legacy_cd=float(state.get("cooldown",0))
	throw_cooldown=clampf(float(state.get("throw_cooldown",legacy_cd)),0,10)
	guard_cooldown=clampf(float(state.get("guard_cooldown",legacy_cd)),0,30)
	for key in state.get("stuns",{}):
		var role=int(key)
		if target_by_role(role)!=null:stuns[role]=clampf(float(state.stuns[key]),0,6)
	if game.selected_character=="sayaka" and not game.skills.fallen and not game.survival.is_hidden() and state.get("phase","") in ["throw","guard"]:
		phase=state.phase;phase_time=clampf(float(state.get("phase_time",0)),0,(THROW_LENGTH if phase=="throw" else GUARD_LENGTH)-.001);released=bool(state.get("released",false));game.survival.start_action("sword_"+phase,THROW_LENGTH if phase=="throw" else GUARD_LENGTH);game.survival.action_time=phase_time
	var shot=state.get("projectile",{});var p=shot.get("pos",[]);var v=shot.get("velocity",[])
	if game.selected_character=="sayaka" and p.size()==3 and v.size()==3:
		projectile=sword_model();add_child(projectile);projectile_pos=Vector3(float(p[0]),float(p[1]),float(p[2]));projectile_velocity=Vector3(float(v[0]),float(v[1]),float(v[2])).normalized()*18;projectile_floor=clampi(int(shot.get("floor",0)),0,2);projectile_age=clampf(float(shot.get("age",0)),0,1.999)
	sync_visuals()
