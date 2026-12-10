extends Node3D
var game
var items: Array=[]
func _init(g) -> void:game=g
func clear() -> void:
	for item in items.duplicate():destroy(item)
	items=[]
func material(color: Color,alpha: bool=false) -> StandardMaterial3D:
	var m=StandardMaterial3D.new();m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;m.albedo_color=color;m.emission_enabled=true;m.emission=color;m.emission_energy_multiplier=.3
	if alpha:m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	return m
func sphere(root: Node3D,radius: float,m: Material) -> MeshInstance3D:
	var mesh=MeshInstance3D.new();var s=SphereMesh.new();s.radius=radius;s.height=radius*2;s.radial_segments=12;s.rings=6;mesh.mesh=s;mesh.material_override=m;root.add_child(mesh);return mesh
func fireball(p: Vector3,direction: Vector3,f: int) -> void:
	var root=Node3D.new();add_child(root);root.position=p;sphere(root,.23,material(Color("ff7a25")));sphere(root,.12,material(Color("ffe49d")))
	items.append({"kind":"fire","floor":f,"pos":p,"velocity":direction*8,"age":0.0,"node":root});game.sound("fire_launch",-20)
func throw_bomb(start: Vector3,target: Vector3,f: int) -> void:
	var root=Node3D.new();add_child(root);root.position=start;sphere(root,.32,material(Color("343a31")))
	var fuse=MeshInstance3D.new();var fuse_mesh=CylinderMesh.new();fuse_mesh.top_radius=.025;fuse_mesh.bottom_radius=.025;fuse_mesh.height=.22;fuse.mesh=fuse_mesh;fuse.position=Vector3(0,.36,0);fuse.material_override=material(Color("efa94d"));root.add_child(fuse)
	var ring=MeshInstance3D.new();var shape=TorusMesh.new();shape.inner_radius=4.7;shape.outer_radius=4.8;shape.rings=32;shape.ring_segments=6;ring.mesh=shape;var ink=material(Color(.2,.9,.25,.85),true);ring.material_override=ink;add_child(ring)
	var fill=MeshInstance3D.new();var circle=CylinderMesh.new();circle.top_radius=4.7;circle.bottom_radius=4.7;circle.height=.015;circle.radial_segments=40;fill.mesh=circle;var fill_mat=material(Color(.1,.8,.2,.12),true);fill.material_override=fill_mat;add_child(fill)
	var landing=Vector3(target.x,.33,target.z)
	items.append({"kind":"bomb","floor":f,"pos":start,"start":start,"end":landing,"age":0.0,"node":root,"ring":ring,"fill":fill,"material":ink,"fill_material":fill_mat});game.sound("bomb_throw",-14)
	sync_visual(items.back())
func sync_visual(item: Dictionary) -> void:
	var active: bool=item.floor==game.floor_index
	item.node.visible=active;item.node.position=item.pos
	if item.kind!="bomb":return
	var progress=clampf((item.age-1)/5,0,1)
	var color=Color("43db65").lerp(Color("e8ca40"),progress*2) if progress<.5 else Color("e8ca40").lerp(Color("f13632"),(progress-.5)*2)
	item.ring.position=Vector3(item.end.x,.06,item.end.z);item.fill.position=Vector3(item.end.x,.025,item.end.z)
	item.ring.visible=active and item.age>=1;item.fill.visible=active and item.age>=1
	item.material.albedo_color=Color(color,.9);item.material.emission=color;item.fill_material.albedo_color=Color(color,.12)
func destroy(item: Dictionary) -> void:
	for key in ["node","ring","fill"]:
		if item.has(key) and is_instance_valid(item[key]):item[key].queue_free()
	items.erase(item)
func update(dt: float) -> void:
	if game.state!="play":
		for item in items:sync_visual(item)
		return
	for item in items.duplicate():
		item.age+=dt;var active: bool=item.floor==game.floor_index;item.node.visible=active
		if item.kind=="fire":
			var old: Vector3=item.pos;var next: Vector3=old+item.velocity*dt;item.pos=next;item.node.position=next
			if active:
				var q=PhysicsRayQueryParameters3D.create(old,next,1,[game.player.get_rid()])
				if not game.player.get_world_3d().direct_space_state.intersect_ray(q).is_empty():destroy(item);continue
				var center: Vector3=game.player.position+Vector3.UP*(.5 if game.player.crouched else 1)
				var delta=next-old;var closest=old+delta*clampf((center-old).dot(delta)/maxf(.0001,delta.length_squared()),0,1)
				if closest.distance_to(center)<.62:game.arcade.status_hit("fire");destroy(item);continue
			if item.age>=6:destroy(item)
		else:
			var flight=clampf(item.age,0,1);item.pos=item.start.lerp(item.end,flight)+Vector3.UP*sin(flight*PI)*.65;item.node.position=item.pos
			sync_visual(item)
			if item.age>=6:
				if active:
					game.sound("arcade_explosion",-4)
					if Vector2(game.player.position.x-item.end.x,game.player.position.z-item.end.z).length()<4.8:game.environment_death("bomb")
				destroy(item)
func serialize() -> Array:
	var result: Array=[]
	for item in items:
		var record={"kind":item.kind,"floor":item.floor,"age":item.age,"pos":[item.pos.x,item.pos.y,item.pos.z]}
		for key in ["velocity","start","end"]:
			if item.has(key):record[key]=[item[key].x,item[key].y,item[key].z]
		result.append(record)
	return result
func restore(records: Array) -> void:
	clear()
	for record in records.slice(0,40):
		var p=record.get("pos",[]);var f=clampi(int(record.get("floor",0)),0,2)
		if p.size()!=3:continue
		if record.get("kind","")=="bomb":
			var a=record.get("start",[]);var b=record.get("end",[])
			if a.size()!=3 or b.size()!=3:continue
			throw_bomb(Vector3(float(a[0]),float(a[1]),float(a[2])),Vector3(float(b[0]),float(b[1]),float(b[2])),f)
		else:
			var v=record.get("velocity",[])
			if v.size()!=3:continue
			fireball(Vector3(float(p[0]),float(p[1]),float(p[2])),Vector3(float(v[0]),float(v[1]),float(v[2])).normalized(),f)
		items.back().age=clampf(float(record.get("age",0)),0,5.999);items.back().pos=Vector3(float(p[0]),float(p[1]),float(p[2]))
		sync_visual(items.back())
