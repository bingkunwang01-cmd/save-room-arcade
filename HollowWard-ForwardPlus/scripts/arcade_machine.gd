extends RefCounted
const COLORS=[Color("f2ac38"),Color("b56bdb"),Color("df4352"),Color("6cb9a6"),Color("dacd99")]
var game
var root: Node3D
var sign: Label3D
var reels: Array=[]
var surfaces: Array=[]
var cabinet_glows: Array=[]
var hall_glows: Array=[]
var lever: Node3D
var jack: Sprite3D
var lights
var visual_time=0.0
func _init(g) -> void:game=g
func glow(color: Color) -> StandardMaterial3D:
	var material=StandardMaterial3D.new();material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;material.albedo_color=color;material.emission_enabled=true;material.emission=color;material.emission_energy_multiplier=.8;return material
func prepare() -> void:
	if not surfaces.is_empty():return
	for i in range(4):
		var surface=game.world.make_surface(Vector2((i%2)*.5,(i/2)*.5),Color.WHITE,3);surface.set_shader_parameter("atlas",load("res://assets/arcade_cabinet_materials_v014.png"));surface.set_shader_parameter("has_atlas",true);surfaces.append(surface)
	for color in COLORS:cabinet_glows.append(glow(color));hall_glows.append(glow(color))
func build() -> void:
	root=null;reels=[];lever=null;jack=null;lights=null
	if not game.arcade.enabled or game.floor_index!=0:return
	prepare();root=Node3D.new();root.name="ArcadeMachine";root.position=game.map.world(game.map.entry)+Vector3(1.18,0,-1.5);root.rotation.y=PI*.5;game.world.add_child(root)
	preload("res://scripts/arcade_cabinet.gd").new(self).build()
	lights=preload("res://scripts/arcade_lights.gd").new(self);lights.build();refresh()
	game.world.interactables.append({"kind":"arcade","id":"arcade_machine","pos":root.position+Vector3(-.48,1.1,0)})
func update(dt: float) -> void:
	if game.state in ["play","intro","mode","arcade_machine"]:visual_time+=dt
	if not is_instance_valid(root):return
	var spinning=not game.arcade.pending.is_empty();var dead=game.arcade.broken() or game.arcade.cursed
	for i in range(5):
		var pulse=.28+.72*(.5+.5*sin(visual_time*(8 if spinning else 2.2)+i*1.25))
		cabinet_glows[i].albedo_color=COLORS[i]*(.12 if dead else pulse);cabinet_glows[i].emission_energy_multiplier=0 if dead else pulse
		var hall_pulse=.35+.65*(.5+.5*sin(visual_time*2.2+i*1.4));hall_glows[i].albedo_color=COLORS[i]*hall_pulse;hall_glows[i].emission_energy_multiplier=hall_pulse
	for surface in surfaces:surface.set_shader_parameter("brightness",game.world.brightness_value);surface.set_shader_parameter("alarm_amount",game.world.alarm_amount)
	for i in range(reels.size()):
		if dead:reels[i].frame=18;continue
		if spinning:reels[i].frame=int(game.arcade.result(game.arcade.pending)[2]) if game.arcade.spin_left<=[.8,.4,.08][i] else (int((2.6-game.arcade.spin_left)*18)+i*7)%19
		elif not game.arcade.last_result.is_empty():reels[i].frame=int(game.arcade.result(game.arcade.last_result)[2])
	if is_instance_valid(lever):lever.rotation.z=-sin(clampf((2.6-game.arcade.spin_left)/.65,0,1)*PI)*.65 if spinning else 0
	if is_instance_valid(jack):jack.frame=1 if spinning else 0;jack.position.y=.29+(sin(visual_time*7)*.04 if spinning else 0)
func refresh() -> void:
	if not is_instance_valid(root):return
	if is_instance_valid(sign):sign.text="OUT OF ORDER" if game.arcade.broken() else ("CURSED" if game.arcade.cursed else "LUCK %d/3"%game.arcade.wins)
	update(0)
