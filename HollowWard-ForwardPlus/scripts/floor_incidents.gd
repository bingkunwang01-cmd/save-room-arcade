extends RefCounted
var game
var rng := RandomNumberGenerator.new()
var gas_roll=60.0
var quake_roll=60.0
var gas_left=0.0
var quake_left=0.0
var gas_cells: Dictionary={}
var closed_edges: Array=[]
var exposure=0.0
var in_gas=false
var gas_roll_count=0
var quake_roll_count=0
var visuals
func _init(target) -> void:
	game=target;rng.randomize();visuals=preload("res://scripts/incident_visuals.gd").new(game)
func reset() -> void:
	end_quake();visuals.clear();gas_roll=60;quake_roll=60;gas_left=0;gas_cells.clear();exposure=0;in_gas=false;gas_roll_count=0;quake_roll_count=0;apply_view()
func reset_exposure() -> void:exposure=0;in_gas=false;apply_view()
func update(dt: float) -> void:
	if game.state!="play":return
	var gas_was_active=gas_left>0;var quake_was_active=quake_left>0
	gas_left=maxf(0,gas_left-dt);quake_left=maxf(0,quake_left-dt)
	if gas_was_active and gas_left<=0:gas_cells.clear();build_floor()
	if quake_was_active and quake_left<=0:end_quake();build_floor()
	gas_roll-=dt;quake_roll-=dt
	while gas_roll<=0:
		gas_roll+=60;gas_roll_count+=1
		if rng.randf()<.2 and gas_left<=0:activate_gas()
	while quake_roll<=0:
		quake_roll+=60;quake_roll_count+=1
		if rng.randf()<.2 and quake_left<=0:activate_quake()
	var p: Vector3=game.survival.hide_return if game.survival.hidden_kind=="cabinet" else game.player.position
	var cell: Vector3i=game.map.nearest(p,0) if game.floor_index==0 else Vector3i.ZERO
	in_gas=game.floor_index==0 and gas_left>0 and gas_cells.has(game.map.id(cell))
	if in_gas:exposure=minf(10,exposure+dt)
	else:exposure=maxf(0,exposure-dt*.65)
	apply_view()
	if exposure>=10:
		reset_exposure();game.environment_death("gas");return
	visuals.update_shake(quake_left,game.floor_index)
func apply_view() -> void:
	if game.ui and is_instance_valid(game.ui.vignette):
		game.ui.vignette.material.set_shader_parameter("poison_blindness",exposure/10)
		game.ui.vignette.material.set_shader_parameter("gas_haze",.11 if in_gas else 0.0)
func activate_gas(seed_cell: Vector3i=Vector3i(-1,0,-1)) -> void:
	gas_cells.clear()
	var candidates: Array=[]
	for c in game.map.grids[0]:
		var cell=Vector3i(c.x,0,c.y)
		if game.map.world(cell).distance_to(game.map.world(game.map.entry))>14:candidates.append(cell)
	if candidates.is_empty():return
	var start: Vector3i=seed_cell if seed_cell.x>=0 else candidates[rng.randi_range(0,candidates.size()-1)]
	var queue: Array=[start];var seen={game.map.id(start):true};var index=0;var target=roundi(game.map.grids[0].size()*.2)
	# Flood through adjacent rooms rather than covering disconnected rectangular fragments.
	while index<queue.size() and gas_cells.size()<target:
		var c: Vector3i=queue[index];index+=1
		var protected=game.map.world(c).distance_to(game.map.world(game.map.entry))<6
		for s in game.map.stairs:
			if s.a.y==0 and game.map.world(c).distance_to(game.map.world(s.a))<4:protected=true
		if not protected:gas_cells[game.map.id(c)]=true
		for n in game.map.graph.get_point_connections(game.map.id(c)):
			var next: Vector3i=game.map.key(n)
			if next.y!=0 or seen.has(n):continue
			seen[n]=true;queue.append(next)
	gas_left=45;build_floor()
	if game.floor_index==0:game.sound("gas_leak",-9);game.notify(game.text("TOXIC GAS · LEAVE THE GREEN ZONE · 45s","毒气泄漏 · 立即离开绿色区域 · 持续45秒"))
func edge_safe(a: int,b: int) -> bool:
	var p=(game.map.world(game.map.key(a))+game.map.world(game.map.key(b)))*.5
	if game.floor_index==2 and p.distance_to(game.player.position)<5:return false
	for m in game.monsters:
		if m.floor==2 and m.pos.distance_to(p)<2:return false
	for s in game.map.stairs:
		if s.b.y==2 and p.distance_to(game.map.world(s.b))<8:return false
	for item in game.map.vaults:
		if p.distance_to(item.pos)<5:return false
	for board in game.map.barriers:
		if board.cell.y==2 and p.distance_to(game.map.world(board.cell))<5:return false
	for cabinet in game.map.cabinets:
		if cabinet.floor==2 and p.distance_to(cabinet.pos)<4:return false
	for vent in game.map.vents:
		if vent.floor!=2:continue
		for mouth in vent.mouths:
			if p.distance_to(game.map.world(Vector3i(mouth.outer.x,2,mouth.outer.y)))<4:return false
	for edge in closed_edges:
		var q=(game.map.world(game.map.key(edge.a))+game.map.world(game.map.key(edge.b)))*.5
		if p.distance_to(q)<9:return false
	return true
func same_floor_route(a: int,b: int) -> bool:
	var seen={a:true};var queue: Array=[a];var index=0
	while index<queue.size():
		var current: int=queue[index];index+=1
		for n in game.map.graph.get_point_connections(current):
			if n==b:return true
			if game.map.key(n).y!=2 or seen.has(n) or game.map.graph.is_point_disabled(n):continue
			seen[n]=true;queue.append(n)
	return false
func activate_quake() -> void:
	end_quake()
	var candidates: Array=[]
	for cell in game.map.grids[2]:
		var a: int=game.map.id(Vector3i(cell.x,2,cell.y))
		if game.map.graph.is_point_disabled(a):continue
		for b in game.map.graph.get_point_connections(a):
			if b>a and game.map.key(b).y==2 and not game.map.graph.is_point_disabled(b):candidates.append([a,b])
	for i in range(candidates.size()-1,0,-1):
		var j=rng.randi_range(0,i);var item=candidates[i];candidates[i]=candidates[j];candidates[j]=item
	for pair in candidates:
		var a: int=pair[0];var b: int=pair[1]
		if not edge_safe(a,b):continue
		game.map.graph.disconnect_points(a,b)
		if not same_floor_route(a,b):game.map.graph.connect_points(a,b);continue
		var clown_edge=game.map.clown_graph.are_points_connected(a,b)
		if clown_edge:game.map.clown_graph.disconnect_points(a,b)
		closed_edges.append({"a":a,"b":b,"clown":clown_edge,"kind":"crack" if closed_edges.size()%2==0 else "rubble"})
		if closed_edges.size()==3:break
	quake_left=30;repath();build_floor()
	if game.floor_index==2:game.sound("earthquake",-8);game.notify(game.text("EARTHQUAKE · PASSAGES BLOCKED · FIND A DETOUR · 30s","地震 · 部分通路受阻 · 寻找绕行路线 · 持续30秒"))
func repath() -> void:
	for m in game.monsters:m.repath=0;m.route=PackedInt64Array()
func end_quake() -> void:
	for edge in closed_edges:
		if not game.map.graph.are_points_connected(edge.a,edge.b):game.map.graph.connect_points(edge.a,edge.b)
		if edge.clown and not game.map.clown_graph.are_points_connected(edge.a,edge.b):game.map.clown_graph.connect_points(edge.a,edge.b)
	closed_edges.clear();quake_left=0;repath();visuals.clear();visuals.update_shake(0,game.floor_index)
func build_floor() -> void:visuals.build(self)
func before_floor_change() -> void:visuals.clear();visuals.update_shake(0,-1)
func serialize() -> Dictionary:
	return {"gas_roll":gas_roll,"quake_roll":quake_roll,"gas_left":gas_left,"quake_left":quake_left,"gas_cells":gas_cells.keys(),"edges":closed_edges,"exposure":exposure,"gas_roll_count":gas_roll_count,"quake_roll_count":quake_roll_count,"rng_state":str(rng.state)}
func restore(data: Dictionary) -> void:
	reset();gas_roll=clampf(float(data.get("gas_roll",60)),.001,60);quake_roll=clampf(float(data.get("quake_roll",60)),.001,60);gas_left=clampf(float(data.get("gas_left",0)),0,45);exposure=clampf(float(data.get("exposure",0)),0,9.999)
	gas_roll_count=int(data.get("gas_roll_count",0));quake_roll_count=int(data.get("quake_roll_count",0))
	if data.has("rng_state"):rng.state=int(str(data.rng_state))
	if gas_left>0:
		for n in data.get("gas_cells",[]):
			var id_value=int(n)
			if game.map.graph.has_point(id_value) and game.map.key(id_value).y==0:gas_cells[id_value]=true
	quake_left=clampf(float(data.get("quake_left",0)),0,30)
	if quake_left>0:
		for e in data.get("edges",[]):
			var a=int(e.get("a",-1));var b=int(e.get("b",-1))
			if not game.map.graph.has_point(a) or not game.map.graph.has_point(b) or game.map.key(a).y!=2 or game.map.key(b).y!=2 or not game.map.graph.are_points_connected(a,b):continue
			game.map.graph.disconnect_points(a,b)
			if not same_floor_route(a,b):game.map.graph.connect_points(a,b);continue
			var clown_edge=game.map.clown_graph.are_points_connected(a,b)
			if clown_edge:game.map.clown_graph.disconnect_points(a,b)
			closed_edges.append({"a":a,"b":b,"clown":clown_edge,"kind":"rubble" if e.get("kind","")=="rubble" else "crack"})
	build_floor();apply_view();repath()
