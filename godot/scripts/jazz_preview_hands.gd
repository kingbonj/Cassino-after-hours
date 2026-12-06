extends RefCounted

const Receipt = preload("res://scripts/score_receipt.gd")
const Meter = preload("res://scripts/capture_meter.gd")

# Prepared receipts exercise production presentation at its normal and brisk speeds.
# The stress cases choose the contract subtotal explicitly; they are not saved matches.
const CASES := {
	"Ordinary scoring": ["pair",20,1.0,false,false],
	"Slow accumulation": ["plain",40,1.0,false,false],
	"Rapid scoring": ["plain",40,1.0,true,false],
	"Large individual contribution": ["pair",145,1.0,false,false],
	"Sudden multiplier increase": ["prizes",90,4.5,false,false],
	"Prolonged snare crescendo": ["builds",370,2.0,false,false],
	"Single meter completion": ["single",50,1.0,false,false],
	"Successive meter completions": ["builds",205,1.3,false,false],
	"Rapid threshold crossings": ["builds",680,2.0,true,false],
	"Extraordinary jackpot": ["builds",780,8.0,true,true],
	"Unexpected termination": ["builds",205,2.0,false,false]
}

static func card(id: String) -> Dictionary:
	return {"id":id,"suit":id.substr(0,1),"rank":int(id.substr(1))}

static func build(ids: Array) -> Dictionary:
	var cards: Array = []
	for id in ids: cards.append(card(id))
	return {"cards":cards,"rank":10}

static func receipt(index: int) -> Dictionary:
	var preset: Array = CASES.values()[index]
	var played := card("♥10")
	var taken := []
	var sweep := false
	match preset[0]:
		"pair": taken = [card("♣10")]
		"plain": taken = [card("♣2"),card("♥3"),card("♣5")]
		"single": taken = [card("♣2"),card("♥3"),card("♣5"),card("♣10")]
		"prizes":
			taken = [card("♦10"),card("♠2"),card("♣8")]
			sweep = true
		"builds":
			taken = [build(["♠1","♦9"]),build(["♠2","♣8"]),card("♦10"),card("♣10")]
			sweep = true
	var subtotal: int = preset[1]
	var mult: float = preset[2]
	var quote := {"base":roundi(subtotal/mult),"subtotal":subtotal,"meter_factor":1.0,
		"mult":mult,"points":subtotal,"triggers":[],"peak_intensity":minf(1,subtotal/470.0),
		"occult_bonus":preset[4],"audio_goal":200}
	var result := Receipt.from_move({"type":"capture","card":played,"items":taken},quote,"Player",sweep,"classic")
	result.meter_factor = Meter.factor(result.meter_laps)
	result.points = roundi(subtotal*result.meter_factor)
	return result
