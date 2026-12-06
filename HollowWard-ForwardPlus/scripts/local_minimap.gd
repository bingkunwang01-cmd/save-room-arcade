extends Control
const SCALE=10.5
var game
var ink: Control
func _ready() -> void:
	clip_contents=true;mouse_filter=MOUSE_FILTER_IGNORE;size=Vector2(168,168)
	ink=Control.new();ink.mouse_filter=MOUSE_FILTER_IGNORE;add_child(ink);ink.draw.connect(draw_local)
func project(p: Vector3) -> Vector2:
	return size*.5+Vector2(p.x-game.player.position.x,p.z-game.player.position.z)/game.map.TILE*SCALE
func on_map(p: Vector3) -> bool:return Rect2(Vector2.ZERO,size).has_point(project(p))
func marker(p: Vector3,color: Color,radius: float=2) -> void:
	ink.draw_circle(project(p),radius,color)
func refresh() -> void:
	visible=game.state in ["play","pause"] or (game.state=="settings" and game.previous_screen=="pause")
	if visible:ink.queue_redraw()
func draw_local() -> void:
	ink.draw_rect(Rect2(Vector2.ZERO,size),Color("0a1410"))
	var f: int=game.floor_index
	for cell in game.map.grids[f]:
		var p=project(game.map.world(Vector3i(cell.x,f,cell.y)))
		ink.draw_rect(Rect2(p-Vector2.ONE*SCALE*.5,Vector2.ONE*SCALE),Color("3b4c40"))
	for cell in game.map.vent_cells[f]:
		var p=project(game.map.world(Vector3i(cell.x,f,cell.y)))
		ink.draw_rect(Rect2(p-Vector2.ONE*SCALE*.5,Vector2.ONE*SCALE),Color("435869"))
	if f==0 and game.incidents.gas_left>0:
		for id_value in game.incidents.gas_cells:
			var p=project(game.map.world(game.map.key(id_value)))
			ink.draw_rect(Rect2(p-Vector2.ONE*SCALE*.48,Vector2.ONE*SCALE*.96),Color(.36,.53,.08,.6))
	for book in game.map.books:
		if book.cell.y==f and not game.collected.has(book.id):marker(game.map.world(book.cell),Color("5faadc") if book.kind=="blue" else (Color("e96462") if book.kind=="red" else Color("baa372")))
	for link in game.map.stairs:
		var c: Vector3i=link.a if link.a.y==f else link.b
		if c.y==f:marker(game.map.world(c),Color("91c8ba"),3.5)
	for ammo in game.map.ammo:
		if game.selected_character!="hai" and ammo.cell.y==f and not game.survival.ammo_taken.has(ammo.id):marker(game.map.world(ammo.cell),Color("d3a15e"),2.7)
	for cabinet in game.map.cabinets:
		if cabinet.floor==f:marker(cabinet.pos,Color("c1c9bd"),2.5)
	for board in game.map.barriers:
		if board.cell.y==f and not game.survival.broken.has(board.id):marker(game.map.world(board.cell),Color("9c6646"),3)
	for item in game.map.vaults:
		if item.floor==f:marker(item.pos,Color("aa8250"),3)
	if f==1:
		for puddle in game.map.puddles:marker(puddle.pos,Color("3b7183"),2.5)
	for room in game.map.side_rooms:
		if room.floor!=f:continue
		for cell in room.cells:
			for d in game.map.DIRS:
				if not game.map.partition_between(Vector3i(cell.x,f,cell.y),Vector3i(cell.x+d.x,f,cell.y+d.y)):continue
				var center=project(game.map.world(Vector3i(cell.x,f,cell.y)))+Vector2(d.x,d.y)*SCALE*.5;var side=Vector2(-d.y,d.x)*SCALE*.5
				ink.draw_line(center-side,center+side,Color("0d1712"),2)
	for door in game.map.room_doors:
		if door.a.y==f:marker(door.pos,Color("8db9b0") if game.director.door_open(door.id) else Color("d29e72"),3)
	if f==2:
		for edge in game.incidents.closed_edges:
			var a=project(game.map.world(game.map.key(edge.a)));var b=project(game.map.world(game.map.key(edge.b)));var center=(a+b)*.5;var side=(b-a).normalized().orthogonal()*SCALE*.48
			ink.draw_line(center-side,center+side,Color("e47a55"),3)
	if f==0:marker(game.map.world(game.map.entry),Color("b3e7ad"),4)
	if f==2:
		for part in game.worm.parts:marker(part.global_position,Color("d68dce"),2.2)
	if f==0 and game.secret_room.opened and not game.secret_room.taken:marker(game.map.secret.book,Color("e5d58d"),3)
	if game.clock_skill.is_active() and game.clock_skill.floor_index==f:marker(game.clock_skill.body.position,Color("e7bc61"),3.5)
	if game.arcade.extra_worm.active and f==1:
		for part in game.arcade.extra_worm.parts:marker(part.global_position,Color("d68dce"),2.2)
	if game.arcade.reveal_all():
		for m in game.arcade.all_targets():
			if m.floor==f:marker(m.pos,Color("e3806c"),3)
		if f==1:marker(game.hound.position,Color("d7a474"),3)
	if game.revealed>0:
		for m in game.monsters:
			if m.floor==f:marker(m.pos,Color("f16656"),3)
		if f==1:marker(game.hound.position,Color("cf9b72"),3)
	if game.skills.reveal_left>0:
		var target=game.skills.reveal_target()
		if target!=null and target.floor==f:marker(target.pos,Color("79dbe7"),4)
	var pp=size*.5;var forward=Vector2(-sin(game.player.rotation.y),-cos(game.player.rotation.y))
	ink.draw_colored_polygon(PackedVector2Array([pp+forward*6,pp+forward.rotated(2.4)*5,pp+forward.rotated(-2.4)*5]),Color("e5eed3"))
