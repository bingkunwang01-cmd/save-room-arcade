extends Node
const THEMES=["admissions","surgery","warehouse"]
var game
var players: Array=[]
var feet: Array=[]
var samples: Array=[]
var rng := RandomNumberGenerator.new()
var active=0
var floor_index=-1
var blend=1.0
var gains=[0.0,0.0]
var previous_distance=0.0
var stride_distance=0.0
var total_steps=0
var last_samples=[-1,-1,-1]
var sample_history: Array=[]
var music_theme=""
func _init(target) -> void:game=target;rng.randomize()
func _ready() -> void:
	var bus=AudioServer.get_bus_index("HollowFootsteps")
	if bus<0:
		AudioServer.add_bus();bus=AudioServer.bus_count-1;AudioServer.set_bus_name(bus,"HollowFootsteps");AudioServer.set_bus_send(bus,"Master")
		var room := AudioEffectReverb.new();room.room_size=.32;room.damping=.7;room.wet=.14;room.dry=.9;AudioServer.add_bus_effect(bus,room)
	for i in range(2):
		var p := AudioStreamPlayer.new();add_child(p);p.volume_db=-70;players.append(p)
	for i in range(4):
		var p := AudioStreamPlayer.new();p.bus="HollowFootsteps";add_child(p);feet.append(p)
	for surface in ["concrete","carpet","wood"]:
		var bank: Array=[]
		for i in range(5):
			var path="res://assets/foley/footstep_%s_%03d.ogg"%[surface,i]
			if ResourceLoader.exists(path):bank.append(load(path))
		samples.append(bank)
func reset() -> void:
	for p in players:p.stop();p.stream=null
	floor_index=-1;music_theme="";blend=1;gains=[0.0,0.0];previous_distance=game.player.foot_distance;stride_distance=0;total_steps=0;sample_history=[]
func set_floor(f: int,seek: float=0) -> void:
	if f==0 and not game.arcade.enabled:
		for p in players:p.stop();p.stream=null;p.volume_db=-80
		floor_index=0;music_theme="";blend=1;gains=[0.0,0.0];return
	var desired="arcade_%d"%f if game.arcade.enabled else THEMES[f]
	if floor_index==f and music_theme==desired and players[active].stream:return
	active=1-active;floor_index=f;blend=0;gains[active]=0
	music_theme=desired
	var stream=load("res://assets/bgm_arcade_carnival.ogg" if game.arcade.enabled else "res://assets/bgm_%s.ogg"%THEMES[f]);stream.loop=true
	players[active].stop();players[active].stream=stream
	players[active].pitch_scale=[1.0,.96,.90][f] if game.arcade.enabled else 1.0
	if game.audio_enabled:players[active].play(maxf(0,seek))
func _process(dt: float) -> void:
	var running=game.state in ["play","intro"] or (game.arcade.enabled and game.state=="arcade_machine")
	for p in players:p.stream_paused=not running
	if not running:previous_distance=game.player.foot_distance;return
	if floor_index!=game.floor_index:set_floor(game.floor_index)
	if floor_index!=0 or game.arcade.enabled:
		blend=minf(1,blend+dt/1.5);gains[active]=blend;gains[1-active]=1-blend
	var duck=.42 if game.director.alarm_left>0 else (.65 if game.threat>.7 else 1.0)
	if game.world.party_furnishings and game.world.party_furnishings.music_distance()<9:duck*=.35
	for i in range(2):players[i].volume_db=linear_to_db(maxf(.0001,gains[i]*game.music_volume*.42*duck))
	if blend>=1:players[1-active].stop()
	var distance=maxf(0,game.player.foot_distance-previous_distance);previous_distance=game.player.foot_distance
	if game.state!="play" or game.skills.fallen or game.survival.hidden_kind=="cabinet":return
	stride_distance+=distance
	var stride=1.2 if game.player.crouched or game.hound.attached else (2.1 if game.skills.sprint_left>0 else 1.85)
	while stride_distance>=stride:
		stride_distance-=stride;play_step()
func play_step() -> void:
	var f: int=1 if game.world.party_theme else game.floor_index
	if game.world.stair_elevation(game.player.position,game.floor_index)>.025:f=0
	if samples[f].is_empty():return
	var index=rng.randi_range(0,samples[f].size()-1)
	if index==last_samples[f]:index=(index+1)%samples[f].size()
	last_samples[f]=index;total_steps+=1;sample_history.append(index)
	if sample_history.size()>16:sample_history.pop_front()
	var p: AudioStreamPlayer=feet[total_steps%feet.size()];p.stream=samples[f][index];p.pitch_scale=rng.randf_range(.96,1.04)*(1.04 if game.skills.sprint_left>0 else 1.0);p.volume_db=(-18 if game.player.crouched else -10)+rng.randf_range(-1.1,.7)
	if game.audio_enabled:p.play()
	if game.hazards.wet:game.sound_new("water_step",-24,0.05)
func serialize() -> Dictionary:return {"floor":floor_index,"position":players[active].get_playback_position() if players[active].playing else 0.0}
func restore(data: Dictionary) -> void:
	reset();set_floor(game.floor_index,maxf(0,float(data.get("position",0))))
func _exit_tree() -> void:
	for p in players+feet:
		if is_instance_valid(p):p.stop();p.stream=null
