extends RefCounted

const ATLAS_COLUMNS := 13
const ATLAS_ROWS := 5
const SECRET_ATLAS := "res://assets/art/decks/secret.png"
const SECRET_FOIL := preload("res://shaders/secret_card_foil.gdshader")

# Light tones from the card backs for use on dark nameplates.
const DECK_ACCENTS := {
	"standard":Color("#c9d6da"),
	"red":Color("#ef9a88"),
	"orange":Color("#f8ae63"),
	"yellow":Color("#f6d16b"),
	"green":Color("#a9d1a1"),
	"blue":Color("#83aff4"),
	"indigo":Color("#aba7f2"),
	"violet":Color("#d7a1e6"),
	"black":Color("#bcb9b2"),
	"white":Color("#f2f0ff"),
	"secret":Color("#e6b1a0"),
}

var cache := {}
var joker_deck := ""
var joker_face: Texture2D
static var secret_finish: ShaderMaterial

func tile(deck: String, column: int, row: int) -> AtlasTexture:
	var key := "%s/%d/%d" % [deck, column, row]
	var region: AtlasTexture = cache[key].get_ref() if cache.has(key) else null
	if region == null:
		region = AtlasTexture.new()
		region.atlas = load("res://assets/art/decks/%s.png" % deck)
		var tile_size := region.atlas.get_size()/Vector2(ATLAS_COLUMNS,ATLAS_ROWS)
		region.region = Rect2(Vector2(column,row)*tile_size,tile_size)
		region.filter_clip = true
		cache[key] = weakref(region)
	return region

func face(deck: String, item: Dictionary) -> Texture2D:
	if item.has("joker"):
		if joker_deck != deck:
			joker_face = load("res://assets/jokers/%s.webp" % deck)
			joker_deck = deck
		return joker_face
	if item.has("cards"):
		return tile(deck, 0, 4)
	return tile(deck, item.rank - 1, CassinoRules.SUITS.find(item.suit))

func back(deck: String) -> AtlasTexture:
	return tile(deck, 1, 4)

static func apply_back_finish(view: TextureRect, motion: bool) -> void:
	var tile := view.texture as AtlasTexture
	if motion and tile and tile.atlas.resource_path == SECRET_ATLAS and tile.region.position == tile.region.size*Vector2(1,4):
		if secret_finish == null:
			secret_finish = ShaderMaterial.new()
			secret_finish.shader = SECRET_FOIL
		view.material = secret_finish
	elif secret_finish and view.material == secret_finish:
		view.material = null

static func deck_accent(deck: String, fallback: Color) -> Color:
	return DECK_ACCENTS.get(deck,fallback)

static func match_deck(game) -> String:
	return "classic" if game.is_classic() and not game.state.has("custom_pack") else game.state.color

static func match_back_prize(game) -> String:
	if game.Festivals.is_fixture(game): return game.state.house.festival.id
	if game.is_classic(): return ""
	var prize: String = game.profile.get("festival_card_back","")
	return prize if game.profile.get("festival_legendaries",{}).has(prize) else ""

func equipped_back(game, deck: String, prize: String) -> Texture2D:
	if not prize.is_empty():
		var artwork: Texture2D = game.Festivals.artwork(prize,"legendary")
		if artwork: return artwork
	return back(deck)
