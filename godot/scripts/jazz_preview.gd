extends Node

const Director = preload("res://scripts/score_director.gd")
const Burst = preload("res://scripts/score_burst.gd")
const Hands = preload("res://scripts/jazz_preview_hands.gd")

var orchestra: Director
var burst: Burst
var players := {}
var elapsed := 0.0

func _ready() -> void:
	set_process(false)

func play_preset(index: int) -> void:
	stop()
	orchestra = Director.new()
	orchestra.jazz_preset = clampi(index,0,7)
	orchestra.rng.seed = 8041
	orchestra.seek_output = play_take
	burst = Burst.new()
	burst.orchestra = orchestra
	burst.setup(Hands.receipt(7),false,func(_cue,_energy,_ordinal=0): pass,
		func(_tier): pass,GeneratedArt.new())
	elapsed = 0
	set_process(true)

func _process(delta: float) -> void:
	orchestra.perform(burst.timeline,elapsed,AudioServer.get_output_latency())
	elapsed += delta
	if elapsed > burst.timeline.finish + 2.0:
		stop()

func stop() -> void:
	set_process(false)
	if is_instance_valid(burst):
		burst.free()
		burst = null
	orchestra = null
	for player: AudioStreamPlayer in players.values():
		player.stop()

func _exit_tree() -> void:
	stop()

func play_take(stream: AudioStreamWAV, gain: float, pitch: float, bus: String, offset: float) -> void:
	var player: AudioStreamPlayer = players.get(bus)
	if player == null:
		player = AudioStreamPlayer.new()
		var mixer := AudioStreamPolyphonic.new()
		mixer.polyphony = Director.ACOUSTIC_LIMITS[bus]
		player.stream = mixer
		player.bus = bus
		add_child(player)
		players[bus] = player
	if not player.playing: player.play()
	var playback := player.get_stream_playback() as AudioStreamPlaybackPolyphonic
	playback.play_stream(stream,offset,gain,pitch,AudioServer.PLAYBACK_TYPE_STREAM,bus)
