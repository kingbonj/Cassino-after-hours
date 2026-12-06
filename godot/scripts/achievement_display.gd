extends CanvasLayer

const HUD = preload("res://scripts/brass_hud.gd")
const CardArt = preload("res://scripts/playing_card_art.gd")
const FishingGear = preload("res://scripts/fishing_gear.gd")
const BADGES = preload("res://assets/art/achievement_badges.png")
const RECORD_BADGES = preload("res://assets/art/standard_record_badges.png")
const RECORD_IDS = preload("res://scripts/achievements.gd").TABLE_RECORDS
const FONT = preload("res://assets/art/CassinoPixel.ttf")
const CAREER_BADGES := {
	"career/stone_sober":"drink/live-wire",
	"career/dry":"drink/regular",
	"career/connoisseur":"drink/monthly-host",
	"career/festival_goer":"drink/tourist",
	"career/festival_veteran":"tournament",
	"career/vampire":"third_key",
	"career/tide_champion":"Daybreak",
}
# Each row follows the matching row in the illustrated enamel badge sheet.
const IDS = [
	"tournament","first_puzzle","all_puzzles","all_loot","orange_card","cast",
	"egg","robes","Daybreak","Drowned","publish","sign",
	"leave","witness","guest_circle","private_all","perspectives","drink/ten-captures",
	"drink/three-sweeps","drink/monthly-host","drink/court-five","drink/high-silver","drink/builder","drink/live-wire",
	"drink/regular","drink/house-beater","drink/tourist","drink/night-legend","origin/returning","origin/traveller",
	"origin/searching","origin/pianist","origin/printer","origin/nurse","origin/diver","origin/tailor",
	"origin/actuary","origin/bookie","origin/archivist","origin/fitter","deck/red","deck/orange",
	"deck/yellow","deck/green","deck/blue","deck/indigo","deck/violet","deck/black",
	"deck/white","deck/secret","district/0","district/1","district/2","district/3",
	"district/4","district/5","district/6","annex/boiler","annex/lock-in","annex/carriage",
	"annex/salon","annex/penthouse","guest/tesla","guest/lovecraft","guest/jeanette","guest/therese","moby","third_key"
] + RECORD_IDS

static var plaque_material: ShaderMaterial

signal banner_layout_changed

var pending: Array[Array] = []
var popup: PanelContainer
var timing: Tween
var deferred := false
var motion := true
var dismissing := false
const BANNER_RECT := Rect2(-267,64,251,58)

static func icon(id: String, extent: int) -> TextureRect:
	var activity := id.begins_with("festival/") and id.ends_with("/activity")
	var badge_id := "first_puzzle" if activity else "deck/white" if id == "unmodified_circuit" else id
	badge_id = CAREER_BADGES.get(id,badge_id)
	var index := IDS.find(badge_id)
	var festival := id.begins_with("festival/") and not activity
	var art: Texture2D = preload("res://scripts/ladder.gd").trophy_art(id.get_slice("/",1)) if id.begins_with("ladder/") else null
	if id == "deck/standard": art = CardArt.new().back("standard")
	if id.begins_with("fishing_set/"):
		var rod_id := "fishing/"+id.get_slice("/",1)
		var tier := FishingGear.SETS.find_custom(func(offer): return offer.rod_id == rod_id)
		if tier >= 0: art = FishingGear.artwork(tier,true)
	assert(index >= 0 or festival or art,id)
	var badge := AtlasTexture.new()
	var record := RECORD_IDS.find(id)
	if festival:
		var events = preload("res://scripts/festivals.gd")
		badge.atlas = events.artwork(id.get_slice("/",1),"legendary" if id.ends_with("/winner") else "attire")
		badge.region = Rect2(Vector2.ZERO,badge.atlas.get_size())
	elif record >= 0:
		badge.atlas = RECORD_BADGES
		badge.region = Rect2(record % 2 * 256, floori(record / 2.0) * 256,256,256)
	elif badge_id == "third_key":
		badge.atlas = preload("res://assets/art/asylum_badge.png")
		badge.region = Rect2(Vector2.ZERO,badge.atlas.get_size())
	elif not art:
		badge.atlas = BADGES
		badge.region = Rect2(index % 6 * 128, floori(index / 6.0) * 128,128,128)
	badge.filter_clip = true
	var image := TextureRect.new()
	image.texture = art if art else badge
	if not art and badge.atlas == BADGES and id != "moby":
		if not plaque_material:
			plaque_material = ShaderMaterial.new()
			plaque_material.shader = preload("res://shaders/enamel_plaque.gdshader")
		image.material = plaque_material
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.custom_minimum_size = Vector2.ONE * extent
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return image

func enqueue(id: String, title: String) -> void:
	pending.append([id,title])
	if not is_instance_valid(popup): show_next()

func place_banner(available: bool) -> void:
	if deferred == not available: return
	deferred = not available
	if is_instance_valid(popup):
		popup.visible = available
		if timing:
			if available: timing.play()
			else: timing.pause()
		banner_layout_changed.emit()
	elif available:
		show_next()

func screen_bounds() -> Rect2:
	var right := get_viewport().get_visible_rect().end.x
	return Rect2(BANNER_RECT.position+Vector2(right,-12),BANNER_RECT.size+Vector2(0,12))

func layout_popup() -> void:
	popup.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	popup.offset_left = BANNER_RECT.position.x
	popup.offset_right = BANNER_RECT.end.x
	slide(0)
	banner_layout_changed.emit()

func slide(offset: float) -> void:
	popup.offset_top = BANNER_RECT.position.y + offset
	popup.offset_bottom = BANNER_RECT.end.y + offset

func reset() -> void:
	pending.clear()
	if timing: timing.kill()
	remove_popup()

func remove_popup() -> void:
	if is_instance_valid(popup):
		remove_child(popup)
		popup.queue_free()
	popup = null
	dismissing = false
	banner_layout_changed.emit()

func dismiss() -> void:
	if not is_instance_valid(popup) or dismissing: return
	dismissing = true
	if timing: timing.kill()
	timing = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_ignore_time_scale(true)
	if motion:
		timing.set_parallel(true)
		timing.tween_property(popup,"modulate:a",0.0,.18)
		timing.tween_method(slide,popup.offset_top-BANNER_RECT.position.y,-12.0,.18)
	timing.chain().tween_callback(func():
		remove_popup()
		show_next())

func show_next() -> void:
	if deferred or pending.is_empty(): return
	var entry: Array = pending.pop_front()
	popup = PanelContainer.new()
	popup.name = "AchievementPopup"
	popup.mouse_filter = Control.MOUSE_FILTER_STOP
	popup.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	popup.accessibility_name = "Achievement unlocked · " + str(entry[1])
	popup.tooltip_text = popup.accessibility_name+"\nDismiss achievement"
	popup.clip_contents = true
	popup.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			popup.accept_event()
			dismiss()
		elif event is InputEventScreenTouch and not event.pressed:
			popup.accept_event()
			dismiss())
	popup.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	popup.add_theme_stylebox_override("panel",HUD.inset(HUD.WALNUT,HUD.BRASS,Vector2(8,6)))
	add_child(popup)
	var body := Control.new()
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.clip_contents = true
	popup.add_child(body)
	var badge := icon(entry[0],36)
	badge.position = Vector2(2,5)
	badge.size = Vector2(36,36)
	body.add_child(badge)
	HUD.rule(body,Rect2(45,5,1,36))
	var label := Label.new()
	label.text = entry[1]
	label.position = Vector2(54,1)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font",FONT)
	label.add_theme_font_size_override("font_size",16)
	label.add_theme_color_override("font_color",HUD.PAPER)
	body.add_child(label)
	HUD.constrain_label(label,Vector2(179,44),true)
	HUD.fit_label(label,13)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	popup.resized.connect(func(): banner_layout_changed.emit())
	layout_popup()
	timing = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_ignore_time_scale(true)
	if motion:
		popup.modulate.a = 0.0
		slide(-12)
		timing.tween_property(popup,"modulate:a",1.0,.20)
		timing.parallel().tween_method(slide,-12.0,0.0,.20)
	timing.tween_interval(3.6)
	timing.tween_callback(dismiss)
