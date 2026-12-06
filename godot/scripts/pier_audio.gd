extends AudioStreamPlayer

var bell := AudioStreamPlayer.new()
var notified := false

func _ready() -> void:
	stream = preload("res://assets/audio/foley/pier_wash.ogg")
	bell.stream = preload("res://assets/audio/foley/pier_bite.wav")
	add_child(bell)
	owl.stream = preload("res://assets/audio/foley/pier_owl.wav")
	add_child(owl)
	interval.one_shot=true
	add_child(interval)
	interval.timeout.connect(hoot)

func mix(settings: FrontSettings) -> void:
	volume_db = settings.effects_db() - 16
	bell.volume_db = settings.effects_db() - 4
	if settings.values.effects_muted or settings.values.effects == 0:
		stop()
		bell.stop()
	elif not playing:
		play()
	update_owl()

func bite() -> void:
	if notified: return
	notified = true
	if playing: bell.play()

func _exit_tree() -> void:
	stop()
	bell.stop()

var owl := AudioStreamPlayer.new()
var interval := Timer.new()
var dusk_rng := RandomNumberGenerator.new()
var moonlit := false

func night(enabled: bool) -> void:
	moonlit = enabled
	update_owl()

func update_owl() -> void:
	owl.volume_db = volume_db - 2
	if not moonlit or not playing:
		interval.stop()
		owl.stop()
	elif interval.is_stopped():
		interval.start(dusk_rng.randf_range(23,57))

func hoot() -> void:
	if moonlit and playing:
		owl.play()
		interval.start(dusk_rng.randf_range(30,78))
