extends RefCounted

const CLIPS := {
	"deal": preload("res://assets/audio/foley/card-fan-1.ogg"),
	"play": preload("res://assets/audio/foley/card-place-1.ogg"),
	"build": preload("res://assets/audio/foley/card-shuffle.ogg"),
	"capture": preload("res://assets/audio/foley/card-slide-3.ogg"),
}

static func play(player: AudioStreamPlayer, kind: String) -> void:
	player.stream = CLIPS[kind]
	player.play()
