extends Control

const Rules = preload("res://scripts/rules.gd")
const DeckArt = preload("res://scripts/playing_card_art.gd")
const CARD_SIZE := Vector2(39,54)
const STOCK := Vector2(658,273)
const SEATS := [Vector2(267,183),Vector2(565,183)]
const PILES := [Vector2(236,304),Vector2(658,335)]

# The house deal has its own stock and RNG. It never reads or writes a campaign hand.
var random := RandomNumberGenerator.new()
var actors: Array = []
var deck: Array[Dictionary] = []
var hands: Array = [[],[]]
var felt: Array = []
var captures := [0,0]
var turn := 0
var packet := 0
var moves_played := 0
var opening_move_number := 0

var face: Callable
var back: Texture2D
var moving_cards := true
var clock := Timer.new()
var animation: Tween
var pieces := Control.new()

func start(card_face: Callable, card_back: Texture2D, motion: bool, patrons: Array) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	face = card_face
	back = card_back
	moving_cards = motion
	add_child(pieces)
	pieces.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(clock)
	clock.one_shot = true
	clock.timeout.connect(next_play)
	random.randomize()
	var first: String = patrons.pop_at(random.randi_range(0,patrons.size()-1))
	actors = [first,patrons[random.randi_range(0,patrons.size()-1)]]
	start_deal()

func suspend(paused: bool) -> void:
	clock.paused = paused
	if animation and animation.is_valid():
		if paused: animation.pause()
		else: animation.play()

func set_motion(enabled: bool) -> void:
	if moving_cards == enabled: return
	moving_cards = enabled
	for card: TextureRect in pieces.get_children():
		DeckArt.apply_back_finish(card,enabled)
	if not enabled and animation and animation.is_valid():
		animation.kill()
		redraw()
		wait_for_play()

func start_deal() -> void:
	deck.clear()
	for suit in Rules.SUITS:
		for rank in range(1,14):
			deck.append({"id":suit+str(rank),"suit":suit,"rank":rank})
	for index in range(deck.size()-1,0,-1):
		var pick := random.randi_range(0,index)
		var card := deck[index]
		deck[index] = deck[pick]
		deck[pick] = card
	hands = [[],[]]
	felt.clear()
	captures = [0,0]
	turn = random.randi_range(0,1)
	packet = 0
	opening_move_number = moves_played
	deal_packet()

func deal_packet() -> void:
	var opening := packet == 0
	packet += 1
	for index in 4:
		for seat in 2:
			hands[seat].append(deck.pop_back())
		if opening: felt.append(deck.pop_back())
	redraw()
	if moving_cards:
		animation = create_tween().set_parallel(true)
		var order := 0
		for card in pieces.get_children():
			if not card.has_meta("incoming"): continue
			var destination: Vector2 = card.position
			card.position = STOCK
			animation.tween_property(card,"position",destination,.24).set_delay(order*.055).set_trans(Tween.TRANS_SINE)
			order += 1
		animation.finished.connect(wait_for_play)
	else:
		wait_for_play()

func wait_for_play() -> void:
	clock.start(random.randf_range(1.25,2.45))

func next_play() -> void:
	if hands[0].is_empty() and hands[1].is_empty():
		if deck.is_empty(): start_deal()
		else: deal_packet()
		return
	var hand: Array = hands[turn]
	var choice := choose_play(hand)
	var card: Dictionary = choice[0]
	var taken: Array = choice[1]
	var origin := hand_position(turn,hand.find(card))
	hand.erase(card)
	moves_played += 1
	var taking_from: Array[Vector2] = []
	if taken.is_empty(): felt.append(card)
	else:
		for item in taken: taking_from.append(felt_position(felt.find(item)))
		for item in taken: felt.erase(item)
		captures[turn] += taken.size()+1
	redraw()
	if moving_cards:
		var destination: Vector2 = felt_position(felt.find(card)) if taken.is_empty() else PILES[turn]
		var played := image(face.call(card),origin)
		animation = create_tween()
		if taken.is_empty():
			pieces.get_node("LastTrail").hide()
			animation.tween_property(played,"position",destination,.34).set_trans(Tween.TRANS_SINE)
		else:
			animation.tween_property(played,"position",Vector2(445,253),.34).set_trans(Tween.TRANS_SINE)
			animation.tween_interval(.12)
			animation.tween_property(played,"position",destination,.31).set_trans(Tween.TRANS_SINE)
			for index in taken.size():
				var captured := image(face.call(taken[index]),taking_from[index])
				animation.parallel().tween_property(captured,"position",destination,.31).set_delay(.055*(index+1)).set_trans(Tween.TRANS_SINE)
		animation.finished.connect(func():
			redraw()
			wait_for_play())
	else:
		wait_for_play()
	turn = 1-turn

# Quick legal captures keep the house table moving without running campaign AI.
func choose_play(hand: Array) -> Array:
	for card: Dictionary in hand:
		for i in felt.size():
			var first: Dictionary = felt[i]
			for j in range(i+1,felt.size()):
				var second: Dictionary = felt[j]
				if first.rank + second.rank == card.rank and Rules.capture(card,[first,second]):
					return [card,[first,second]]
			if Rules.capture(card,[first]): return [card,[first]]
	return [hand[random.randi_range(0,hand.size()-1)],[]]

func hand_position(seat: int, index: int) -> Vector2:
	return SEATS[seat] + Vector2(index*22,0)

func felt_position(index: int) -> Vector2:
	var row := floori(index/9.0)
	var count := mini(9,felt.size()-row*9)
	var last_row := maxi(1,floori((felt.size()-1)/9.0))
	var row_step := minf(55.0,96.0/last_row)
	var left := 460-CARD_SIZE.x*.5-(count-1)*21
	return Vector2(left+(index%9)*42,248+row*row_step)

func redraw() -> void:
	for child in pieces.get_children():
		pieces.remove_child(child)
		child.queue_free()
	if not deck.is_empty():
		image(back,STOCK+Vector2(3,-3))
		image(back,STOCK)
	for seat in 2:
		for index in hands[seat].size():
			image(back,hand_position(seat,index)).set_meta("incoming",true)
		if captures[seat]>0:
			image(back,PILES[seat]+Vector2(3,-3))
			image(back,PILES[seat])
	for index in felt.size():
		var card := image(face.call(felt[index]),felt_position(index))
		if index == felt.size()-1: card.name = "LastTrail"
		if packet == 1 and moves_played == opening_move_number: card.set_meta("incoming",true)

func image(texture: Texture2D, point: Vector2) -> TextureRect:
	var node := TextureRect.new()
	node.texture = texture
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.position = point
	node.size = CARD_SIZE
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pieces.add_child(node)
	DeckArt.apply_back_finish(node,moving_cards)
	return node
