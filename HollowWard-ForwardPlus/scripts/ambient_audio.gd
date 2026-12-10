extends Node
## Original floor-specific beds and distance-attenuated environmental one-shots.
var game
var floor_index=0
var rng := RandomNumberGenerator.new()
var delay=15.0
var bed: AudioStreamPlayer
var emitters: Array=[]
var pool: Array=[]
var theme_name=""

func _init(target) -> void:game=target

func loop_stream(name: String):
	if not ResourceLoader.exists("res://assets/%s.wav"%name):return null
	var stream=load("res://assets/%s.wav"%name);stream.loop_mode=AudioStreamWAV.LOOP_FORWARD;stream.loop_end=int(stream.get_length()*stream.mix_rate);return stream

func build_floor(f: int) -> void:
	for node in get_children():
		node.stop();node.stream=null;remove_child(node);node.queue_free()
	emitters.clear();pool.clear();bed=null;floor_index=f;theme_name=["fluorescent_ward","surgical_ventilation","warehouse_wind"][f];rng.seed=5150+f;delay=rng.randf_range(11,20)
	if not game.audio_enabled:return
	bed=AudioStreamPlayer.new();bed.stream=loop_stream(theme_name);bed.volume_db=-29;add_child(bed);bed.play()
	var cells: Array=game.map.grids[f].keys()
	for i in range(4):
		var cell: Vector2i=cells[(i*139+53)%cells.size()]
		var audio := AudioStreamPlayer3D.new();audio.stream=loop_stream(["drip_loop","vent_rattle","wood_creak_loop"][f]);audio.volume_db=-26;audio.unit_size=3.5;audio.max_distance=23;audio.pitch_scale=.91+float(i)*.07;audio.position=game.map.world(Vector3i(cell.x,f,cell.y))+Vector3.UP*2.6;add_child(audio);audio.play(i*.7);emitters.append(audio)
	for i in range(3):
		var audio := AudioStreamPlayer3D.new();audio.unit_size=4.0;audio.max_distance=35;add_child(audio);pool.append(audio)

func _process(dt: float) -> void:
	var running: bool=game.state=="play"
	for audio in get_children():audio.stream_paused=not running
	if not running or not game.audio_enabled:return
	if bed:bed.volume_db=-33 if game.director.alarm_left>0 else -29
	delay-=dt
	if delay>0:return
	delay=rng.randf_range(13,26)
	var candidates: Array=[]
	for cell in game.map.grids[floor_index]:
		var p: Vector3=game.map.world(Vector3i(cell.x,floor_index,cell.y));var distance=p.distance_to(game.player.position)
		if distance>10 and distance<27:candidates.append(p)
	if candidates.is_empty():return
	var point: Vector3=candidates[rng.randi_range(0,candidates.size()-1)]+Vector3.UP*1.6
	var choices=[["water_drop","distant_door"],["instrument_rattle","pipe_knock"],["crate_creak","pipe_knock"]][floor_index]
	for audio in pool:
		if audio.playing:continue
		audio.position=point;audio.pitch_scale=rng.randf_range(.88,1.12);audio.volume_db=-18
		var ray := PhysicsRayQueryParameters3D.create(point,game.player.camera.global_position,1,[game.player.get_rid()])
		if not game.player.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():audio.volume_db-=8
		audio.stream=load("res://assets/%s.wav"%choices[rng.randi_range(0,choices.size()-1)]);audio.play();break

func _exit_tree() -> void:
	for audio in get_children():audio.stop();audio.stream=null
