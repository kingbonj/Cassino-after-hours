class_name CassinoCampaign
extends RefCounted

const Ladder = preload("res://scripts/ladder.gd")
const Players = preload("res://scripts/player_profiles.gd")
const QuestRewards = preload("res://scripts/quest_rewards.gd")
const Festivals = preload("res://scripts/festivals.gd")
signal quest_reward_ready
signal achievement_earned(id: String, title: String)
var saved_achievements: Dictionary = {}

const TableReactions = preload("res://scripts/table_reactions.gd")
const Relationships = preload("res://scripts/harbour_relationships.gd")
const Household = preload("res://scripts/household.gd")
const Town = preload("res://scripts/harbour_visits.gd")
const Asylum = preload("res://scripts/asylum.gd")
const Evenings = preload("res://scripts/variant_evenings.gd")
const Tide = preload("res://scripts/tide_clock.gd")
const Circuit = preload("res://scripts/circuit_inquiry.gd")
const Company = preload("res://scripts/apartment_company.gd")
const DeckTrait = preload("res://scripts/campaign_deck_traits.gd")
const Requests = preload("res://scripts/conversation_requests.gd")
const Narrative = preload("res://scripts/campaign_story.gd")
const Ninth = preload("res://scripts/ninth_seat.gd")
const CellarLife = preload("res://scripts/cellar_life.gd")

const Strategy = preload("res://scripts/cassino_strategy.gd")
const Rules = preload("res://scripts/rules.gd")
const Collectibles = preload("res://scripts/collectibles.gd")
const Opponent = preload("res://scripts/opponent.gd")
const SAVE = "user://campaign.save"
const LEVELS = 12
const NightMail = preload("res://scripts/night_mail.gd")
const BlueNote = preload("res://scripts/blue_note.gd")
const Evening = preload("res://scripts/boiler_evening.gd")
const TableEncounters = preload("res://scripts/table_encounters.gd")
const Personas = preload("res://scripts/personas.gd")
const Backstories = preload("res://scripts/backstories.gd")
const Stories = preload("res://scripts/venue_stories.gd")
const Variety = preload("res://scripts/campaign_variation.gd")
const Memory = preload("res://scripts/rival_memory.gd")
const Bosses = preload("res://scripts/boss_decks.gd")
const Visitors = preload("res://scripts/bar_visitors.gd")
const RingsideCase = preload("res://scripts/ringside_investigation.gd")
const LocalInvestigations = preload("res://scripts/local_investigations.gd")
const JournalChoices = preload("res://scripts/journal_quest_state.gd")
const NightRoster = preload("res://scripts/night_roster.gd")
const Social = preload("res://scripts/social_bonds.gd")
const Drinks = preload("res://scripts/drink_service.gd")
const Changes = preload("res://scripts/deck_changes.gd")
const Items = preload("res://scripts/deal_items.gd")
var private_games := preload("res://scripts/private_challenges.gd").new()
var guests := preload("res://scripts/guest_engagements.gd").new()
var honours := preload("res://scripts/achievements.gd").new()
var staff := preload("res://scripts/venue_staff.gd").new()
var drinks := Drinks.new()
var loot := Collectibles.new()
var statements := preload("res://scripts/witness_statements.gd").new()
var visitors := Visitors.new()
var stories := Stories.new()
var encounters := TableEncounters.new()
var backstories := Backstories.new()
var personas := Personas.new()

var content: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/campaign.json"))
var profile: Dictionary = {"active": "red", "colors": {}}
var state: Dictionary = {}
var storage := preload("res://scripts/career_storage.gd").new()
# Ordinary move and dialogue saves still protect a running session from crashes.
# Explicitly discarding that session restores this complete, independent slot image.
var quit_checkpoint := {}
var quit_checkpoint_name := "when you resumed this campaign"
var save_path := SAVE
var account_id := "":
	set(value):
		account_id = value
		honours.account_id = value
var revisit_level := 0
var return_color := ""

static func slot_path(slot: int) -> String:
	if slot == 3: return "user://debug-career.save"
	if slot == 4: return "user://career-3.save" # Previous third-slot career.
	return SAVE if slot == 1 else "user://career-%d.save" % slot

func account_path(filename: String) -> String:
	return Players.path(account_id,filename)

const DRINK_VOUCHER_QUESTS = ["ren", "agnes"]
const ADVICE_CHEST_CHANCE := 0.03
const ADVICE_BAR_CHANCE := 0.10
var advice_rng := RandomNumberGenerator.new()
const DRINK_VOUCHER_CHANCE := 0.04

func _init() -> void:
	# Off-menu recipes must also resolve when a saved order is restored.
	for entry in loot.catalog:
		if entry.kind == "drink":
			drinks.index[entry.id] = Collectibles.recipe(entry)
	for index in range(colors().size()):
		var deck: Dictionary = colors()[index]
		Variety.augment(deck)
		Bosses.add_prizes(deck)
		visitors.add_prints(deck, index)

func load_profile() -> void:
	if has_meta("journal_badge"): remove_meta("journal_badge")
	var stored := storage.read(save_path)
	if not stored.is_empty():
		if stored is Dictionary and stored.get("colors") is Dictionary:
			profile = stored
			if Ladder.active(self):
				Ladder.migrate_route(self)
				Ladder.reserve_asylum_prizes(self)
				Ladder.migrate_keepsakes(self)
				Ladder.restore_drink_history(self)
				Festivals.expire_interrupted(self)
				if not account_id.is_empty() and profile.active == "secret" and not Ladder.unlocked(self,"secret") and Ladder.fixed_deck(self).is_empty():
					profile.active = Ladder.STARTER_DECK
				Ladder.idle(self)
				honours.sync_career_account(self,profile)
				saved_achievements = profile.get("earned_achievements",{}).merged(honours.account_awards(self,honours.career_account()))
				return
			Relationships.reconcile_legacy(self)
			for persona in profile.get("apartments",{}):
				var home: Dictionary = profile.apartments[persona]
				if not home.has("personal_introductions"):
					var met := {}
					for actor in home.get("passages_heard",{}): met[actor] = true
					for id in profile.get("story_connections",{}).get(persona,{}):
						var actor: String = backstories.content.cast.get(id,{}).get("name","")
						if not actor.is_empty(): met[actor] = true
					for actor in home.get("following",{}).get("people",{}): met[actor] = true
					for actor in home.get("service_friends",{}): met[actor] = true
					home.personal_introductions = met
				var trace: Array = home.get("mail",{}).get("tide_trace_2",[])
				if trace.size() == 2 and str(trace[1]).contains("The bearer of the unmarked deck"):
					trace[1] = Tide.TRAILS[2][7]
			# Older quick matches wrote their table name into the career profile.
			if persona_id().is_empty() and profile.get("mode","") in ["classic","tournament"] and not profile.get(profile.mode,{}).has("quick_player"):
				var saved: Dictionary = profile.colors.get(profile.active,{}).get("snapshot",{})
				if not saved.has("visitor_duel") and not saved.get("players",[]).is_empty():
					profile.player_name = saved.players[0].name
			var account := Collectibles.account(profile)
			if account.has("chests"):
				for source in account.chests:
					loot.roll_reward(profile, str(source))
				account.erase("chests")
				account.erase("replay_wins")
				persist_profile()
			import_profile_discoveries()
			honours.collect(self,true)
			saved_achievements = profile.earned_achievements.duplicate()
	if not account_id.is_empty():
		honours.sync_career_account(self,profile)
		saved_achievements.merge(honours.account_awards(self,honours.career_account()))

func match_save_blocked() -> bool:
	if not state.has("result") or state.get("practice",false): return false
	# The archived RPG has its own checkpoints and return routes.
	if not Ladder.active(self) and (not is_classic() or Festivals.is_fixture(self)): return false
	return match_in_progress()

func save() -> Error:
	if match_save_blocked(): return ERR_UNAVAILABLE
	if friendly_match(): return OK
	capture_snapshot()
	if state.is_empty() or state.get("practice",false): return OK
	return persist_profile()

func begin_campaign_session() -> void:
	if Ladder.active(self): return
	if quit_checkpoint.is_empty() and not state.is_empty() and not is_classic() and not state.get("practice",false):
		capture_snapshot()
		remember_quit_checkpoint("when you started this session")

func remember_quit_checkpoint(description: String) -> void:
	quit_checkpoint = profile.duplicate(true)
	quit_checkpoint_name = description

func discard_campaign_progress() -> Error:
	if quit_checkpoint.is_empty(): return ERR_UNAVAILABLE
	# Write a new generation so the last move's incremental save cannot be reapplied.
	return storage.store(save_path,quit_checkpoint,false)

func save_move() -> Error:
	if state.is_empty() or state.get("practice",false) or friendly_match() or match_save_blocked(): return OK
	capture_snapshot()
	return write_profile(true)

static func pending_career_result(snapshot: Dictionary) -> bool:
	return snapshot.has("career_result_page") and not snapshot.get("awaiting_seat",false)

func capture_snapshot() -> void:
	if state.is_empty() or state.get("practice", false) or friendly_match() or match_save_blocked():
		return
	if Festivals.is_fixture(self):
		Festivals.capture(self)
	elif Ladder.fixture_active(self):
		Ladder.book(self).match = state.duplicate(true)
	elif Ladder.active(self):
		return
	elif is_classic():
		profile["tournament" if is_tournament() else "classic"] = state.duplicate(true)
	elif revisit_level > 0:
		progress(state.color).get_or_add("return_visits", {})[str(revisit_level)] = state.duplicate(true)
		if state.has("victory_reward") or is_guest_duel() or pending_career_result(state):
			apartment().reward_visit = {"color": state.color, "level": revisit_level, "home": return_color}
		else:
			apartment().erase("reward_visit")
	else:
		progress(state.color).snapshot = state.duplicate(true)

func persist_profile() -> Error:
	return write_profile(false)

func write_profile(turn: bool) -> Error:
	if match_save_blocked(): return ERR_UNAVAILABLE
	if Ladder.active(self):
		var previous: Dictionary = profile.get("earned_achievements",{}).duplicate()
		honours.collect(self)
		var ladder_error := storage.store(save_path,profile,turn)
		if ladder_error == OK:
			honours.sync_career_account(self,profile)
			announce_achievements()
		else: profile.earned_achievements = previous
		return ladder_error
	var undo_separation := Callable()
	if not turn and not state.is_empty() and not is_classic() and not state.get("practice",false):
		undo_separation = Household.apply_separation(self)
	if has_meta("journal_badge"): remove_meta("journal_badge")
	var old: Dictionary = profile.get("earned_achievements",{}).duplicate()
	honours.collect(self)
	if state.has("victory_reward") and profile.earned_achievements.size() > saved_achievements.size():
		state.victory_reward.achievement = true
		capture_snapshot()
	var error := storage.store(save_path,profile,turn)
	if error != OK:
		if undo_separation.is_valid(): undo_separation.call()
		profile.earned_achievements = old
	else:
		if not state.is_empty() and not is_classic() and not QuestRewards.pending(self).is_empty(): quest_reward_ready.emit()
		if not account_id.is_empty(): honours.sync_career_account(self,profile)
		announce_achievements()
	return error

func save_live_achievements() -> void:
	if account_id.is_empty(): return
	var earned: Dictionary = profile.get("earned_achievements",{})
	if earned.keys().all(func(id): return saved_achievements.has(id)): return
	if honours.sync_earned(self,earned) == OK: announce_achievements()

func announce_achievements() -> void:
	var previous := saved_achievements
	saved_achievements = profile.earned_achievements.duplicate()
	if Ladder.active(self) or not account_id.is_empty(): saved_achievements.merge(honours.account_awards(self,honours.career_account()))
	if not achievement_earned.has_connections(): return
	var entries := honours.catalogue(self)
	for id in saved_achievements:
		if not previous.has(id) and entries.has(id):
			achievement_earned.emit(id,entries[id][0])

func is_classic() -> bool:
	return state.get("mode", "") == "classic"

func is_tournament() -> bool:
	return state.get("tournament", false)

const Series = preload("res://scripts/tournament_series.gd")

func tournament_series() -> Dictionary:
	return state.get("series",{})

func partnerships() -> bool:
	return is_classic() and state.count == 3 and state.get("house", {}).get("partners", false)

func can_resume_custom(mode: String) -> bool:
	var match_save: Dictionary = profile.get(mode,{})
	if match_save.is_empty() or (match_save.get("left_match",false) and not match_save.get("match_forfeit_filed",false)): return false
	return match_save.get("color","red") != "secret" or unlocked("secret")

func unfinished_custom(mode: String) -> bool:
	return can_resume_custom(mode) and profile[mode].get("result","") in ["","cleared"]

func open_classic(count: int, sweep_scoring: bool, restart := false, house := {}, tournament := false, goal := 21, venue_id := "", practice := false) -> void:
	var mode := "tournament" if tournament else "classic"
	profile.mode = mode
	if not practice and can_resume_custom(mode) and not restart:
		state = profile[mode].duplicate(true)
		# Older quick games stopped at a live claim before writing the last deal's tally.
		if state.result == "won" and live_scoring() and state.get("standings", []).is_empty():
			record_live_standings()
			record_match_deal()
		if not state.has("quick_player"):
			state.quick_player = {"player_name":state.players[0].name,"accent":profile.get("accent",0),"registry_portrait":profile.get("registry_portrait",-1)}
		return
	if house.get("draw", false):
		count = 1
	state = {"mode": "classic", "color": "red", "count": clampi(count, 1, 3),
		"sweep_scoring": sweep_scoring, "level": 1, "dealer": clampi(count, 1, 3), "totals": [],
		"house": house.duplicate(), "tournament": tournament, "goal": goal, "venue_id": venue_id}
	state.house.get_or_add("drinks",false)
	if practice: state.practice = true
	state.weather_night = profile.get("apartments",{}).get(persona_id(),{}).get("night",1)
	state.quick_player = house.get("quick_player",{"player_name":"You","accent":0,"registry_portrait":-1}).duplicate()
	var pack: String = house.get("campaign_deck","")
	if unlocked(pack):
		state.color = pack
		var wallet: Dictionary = profile.colors.get(pack,{})
		state.custom_pack = {"jokers":joker_count(pack),"equipped":wallet.get("equipped",{}).duplicate(),"tiers":wallet.get("deck_changes",{}).get("tiers",{}).duplicate()}
	else:
		state.house.erase("campaign_deck")
	var format: String = house.get("tournament_format","")
	if tournament and format in Series.FORMATS:
		if format != "standard": state.house.partners = false
		if format == "knockout":
			state.house.draw = false
			state.count = 3
		var names := [state.quick_player.get("player_name","You")]
		names.append_array(custom_opponent_names(15 if format == "championship" else state.count))
		state.series = Series.begin(format,names,state.count+1,clampi(house.get("league_matches",3),2,9),partnerships())
		open_series_fixture()
		return
	state.totals.resize(2 if partnerships() else state.count + 1)
	state.totals.fill(0)
	start_table()

# Seats persist through a series. Reading the previous deal also preserves older saves.
func custom_roster() -> Array:
	if Festivals.is_fixture(self):
		var event: String = state.house.festival.id
		return state.house.festival_roster.map(func(actor):
			var role := Festivals.entrant(event,actor)
			return custom_opponent(actor) if role.is_empty() else role)
	var series := tournament_series()
	if not series.is_empty():
		var ids: Array = range(series.names.size()) if series.partners else series.table
		return ids.slice(1).map(func(id): return custom_opponent(series.names[id]))
	var seats := []
	for player in state.get("players", []).slice(1):
		seats.append({"name":player.name, "style":player.get("style",""), "tell":player.get("tell","")})
	if not seats.is_empty(): return seats
	if state.get("practice", false): return [{"name":"Mara"}]
	return custom_opponent_names(state.count).map(custom_opponent)

func custom_opponent_names(count: int) -> Array:
	var names := []
	var pool := Ladder.circuit_opponents(self)
	pool.shuffle()
	var human: String = state.quick_player.get("player_name", "You").strip_edges().to_lower()
	var voermans := ["jeanette voerman", "therese voerman"]
	var seated_voerman := human in voermans
	for actor: String in pool:
		var name_key := actor.to_lower()
		var display_key := preload("res://scripts/spoken_text.gd").display_name(actor).to_lower()
		if human in [name_key,display_key] or (name_key in voermans and seated_voerman): continue
		names.append(actor)
		if name_key in voermans: seated_voerman = true
		if names.size() == count: break
	return names

func open_series_fixture() -> void:
	var series := tournament_series()
	state.count = 3 if series.partners else series.table.size()-1
	state.dealer = state.count
	state.level = 1
	state.totals.resize(series.table.size())
	state.totals.fill(0)
	state.erase("deal_scores")
	state.erase("match_forfeit_filed")
	series.erase("fixture_filed")
	series.erase("decider")
	start_table()

func custom_opponent(actor: String) -> Dictionary:
	var level := 1
	for district in content.chapters:
		for rival in district.roster:
			if rival.name == actor:
				return {"name":actor, "style":rival.style, "tell":rival.tell, "skill":Opponent.base_skill(rival)}
		for venue_entry in district.venues:
			var champion: Dictionary = venue_entry.get("champion",district.boss)
			if champion.name == actor:
				return {"name":actor, "style":champion.style, "tell":champion.tell, "skill":champion_move_skill(level)}
			level += 1
	for rival in guests.cast.values() + Town.TABLES.values() + visitors.catalog:
		if rival.name == actor:
			return {"name":actor, "style":rival.trait, "tell":rival.personality}
	return {"name":actor}

func persona_id() -> String:
	return profile.get("persona", "")

func can_edit_registration() -> bool:
	if not persona_id().is_empty() or is_classic() or is_guest_duel() or revisit_level > 0: return false
	if backstories.journal(profile).origin == "": return true
	return registration_finished()

func registration_finished() -> bool:
	var active: Dictionary = profile.colors.get(profile.active,{})
	var run: Dictionary = state if story_available() and state.color == profile.active and revisit_level == 0 else active.get("snapshot",{})
	return run.get("level",0) == LEVELS and run.get("result","") == "won" and (active.get("flood_inquiry",{}).has("12") or active.get("ninth_seat",{}).has("ending"))

func can_switch_player(id: String) -> bool:
	if id == persona_id(): return true
	if profile.get("registration_pending",false): return false
	return profile.get("backstories",{}).get("origin","") == "" or registration_finished()

func register_player(draft: Dictionary, origin: String) -> bool:
	if not can_edit_registration() or not backstories.content.origins.has(origin): return false
	var face := int(draft.registry_portrait)
	var accent := int(draft.accent)
	if face not in range(Backstories.AVATARS.size()) or accent not in range(FrontSettings.ACCENTS.size()): return false
	var entered: String = str(draft.player_name).strip_edges().left(20)
	profile.player_name = entered if entered != "" else "You"
	profile.accent = accent
	# A signed legacy career may have selected a separate value. Preserve it when its portrait is retained.
	if face != int(profile.get("registry_portrait",-1)) or not profile.has("registered_sex"):
		profile.registered_sex = Backstories.avatar_sex(face)
	profile.registry_portrait = face
	backstories.journal(profile).origin = origin
	state.players[0].name = profile.player_name
	attach_rivals()
	return true

func persona_name() -> String:
	var actor := persona_id()
	return profile.get("player_name", "You") if actor.is_empty() else backstories.content.cast[actor].name

func playing_as(actor: String) -> bool:
	return not is_classic() and not persona_id().is_empty() and persona_name() == actor

func start_persona(id: String) -> bool:
	if not personas.eligible(profile, id) or not can_switch_player(id):
		return false
	if id == persona_id():
		open_color(profile.active, false)
		return not state.is_empty()
	var runs: Dictionary = Personas.account(profile).runs
	if not state.is_empty() and not is_classic() and not state.get("practice", false):
		progress(state.color).snapshot = state.duplicate(true)
	storage.invalidate_archive()
	runs[persona_id()] = {"colors": profile.colors, "active": profile.active,
		"guided": profile.get("guided", false), "boss_history": profile.get("boss_history", {})}
	var next: Dictionary = runs.get(id, {"colors": {}, "active": "red", "guided": false, "boss_history": {}})
	runs.erase(id)
	profile.persona = id
	for key in next:
		profile[key] = next[key]
	state = {}
	open_color(profile.active, false)
	return not state.is_empty()

func profile_completion(id: String) -> int:
	return personas.percent(profile, backstories, id)

func refresh_persona_unlock(id: String) -> void:
	if id.is_empty() or not personas.entries.has(id) or profile_completion(id) < 100:
		return
	var unlocked_profiles: Dictionary = Personas.account(profile).unlocked
	if not unlocked_profiles.has(id):
		unlocked_profiles[id] = true
		if state.is_empty() or is_classic(): loot.gift(profile, "signature:" + id) # Importing historical discoveries.
		else: QuestRewards.collectible(self,"signature:"+id,personas.entries[id].get("name",id))

func discover_character_item(id: String, item: String) -> void:
	personas.discover(profile, id, item)
	refresh_persona_unlock(id)

func import_profile_discoveries() -> void:
	for id in profile.get("guest_purses", {}):
		if guests.cast.has(id): private_games.award(self, guests.cast[id].name,false)
	for color_id in profile.colors:
		var collection: Dictionary = profile.colors[color_id]
		var deck := color(color_id)
		for name in collection.get("rivals", {}):
			var record: Dictionary = collection.rivals[name]
			if record.get("results", {}).values().any(func(result): return result.get("won", 0) > 0):
				discover_rival_item(name)
		var visitor_data: Dictionary = collection.get("visitors", {})
		for guest in visitors.catalog:
			if visitor_data.get("items", {}).has(guest.item):
				discover_character_item(guest.id, guest.item)
				if guest.offer == "duel": private_games.award(self, guest.name,false)
			var print_id: String = deck.visitor_prizes[guest.id]
			if collection.get("owned", []).has(print_id):
				personas.note_item(profile, guest.id, deck.variants[print_id].name)
	for known in backstories.journal(profile).cast:
		refresh_persona_unlock(known)

func discover_rival_item(name: String) -> void:
	var id: String = backstories.ids.get(name, "")
	if id.is_empty():
		return
	discover_character_item(id, personas.entries[id].get("keepsake", "A signed tally slip"))

func colors() -> Array:
	return content.decks

func public_colors() -> Array:
	return colors().filter(func(deck): return deck.id not in ["secret",Ladder.STARTER_DECK])

func unlocked_decks() -> Array:
	return Ladder.deck_catalogue(self).filter(func(deck): return unlocked(deck.id))

func can_switch_campaign_deck() -> bool:
	return story_available() and not state.get("practice",false) and not state.has("film_resume")

func switch_campaign_deck(id: String) -> bool:
	if not can_switch_campaign_deck() or state.color == id or not unlocked(id) or save() != OK:
		return false
	var previous_profile := profile.duplicate(true)
	var previous_state := state.duplicate(true)
	var previous_visit := revisit_level
	var previous_return := return_color
	leave_visit()
	open_color(id,true)
	if save() == OK: return true
	profile = previous_profile
	state = previous_state
	revisit_level = previous_visit
	return_color = previous_return
	return false

func campaign_match_record() -> Dictionary:
	var totals := {"wins":0,"losses":0,"draws":0,"forfeits":0}
	for circuit: Dictionary in profile.colors.values():
		for counts: Dictionary in circuit.get("campaign_attempts",{}).values():
			totals.wins += int(counts.get("qualifiers",0))
			for outcome: String in totals:
				totals[outcome] += int(counts.get(outcome,0))
		var other: Dictionary = circuit.get("other_match_results",{})
		for outcome: String in totals:
			totals[outcome] += int(other.get(outcome,0))
	return totals

func record_other_campaign_match(outcome: String, circuit := "") -> void:
	if state.get("practice",false) or state.get("debug",false) or friendly_match(): return
	var counts: Dictionary = progress(circuit if circuit != "" else state.color).get_or_add("other_match_results",{})
	counts[outcome] = int(counts.get(outcome,0)) + 1

func secret_power() -> bool:
	return not Ladder.card_count_title(self) and not friendly_match() and state.get("color","") == "secret" and unlocked("secret") and (not is_classic() or state.has("custom_pack"))

func secret_capture_label() -> String:
	return DeckTrait.TRAITS.secret[0] if Ladder.active(self) or not account_id.is_empty() else "Daybreak"

func color(id: String) -> Dictionary:
	for entry in colors():
		if entry.id == id:
			return entry
	return colors()[0]

func unlocked(id: String) -> bool:
	if Ladder.active(self): return Ladder.unlocked(self,id)
	if not account_id.is_empty(): return Ladder.profile_deck_unlocked(self,id)
	if id == Ladder.STARTER_DECK: return is_classic()
	if id == "secret":
		var tide: Dictionary = apartment().get("tide_clock",{})
		if tide.get("unclaimed_secret",false): return false
		return tide.get("fate","") == "Daybreak" or tide.get("outcomes",{}).get("Daybreak",false) or apartment().mail.has("tide_daybreak")
	var index := colors().find_custom(func(deck): return deck.id == id)
	if index < 0:
		return false
	if index == 0: return true
	var prior: String = colors()[index-1].id
	var previous: Dictionary = profile.colors.get(prior,{})
	if previous.get("cleared",0) != LEVELS: return false
	# A last title earns the decision, not an ending. A prior completed
	# circuit keeps its earned unlock while the player replays it.
	if previous.get("ninth_finished",false) or profile.colors.get(id,{}).has("snapshot"): return true
	var route: Dictionary = itinerary() if not state.is_empty() and not is_classic() and revisit_level == 0 and state.color == prior else previous.get("snapshot",{})
	if route.get("story_revision",0) != Ninth.REVISION or route.get("result","") != "won": return true
	return not Ninth.completed_ending(previous,route).is_empty()

func progress(id: String) -> Dictionary:
	if not profile.colors.has(id):
		profile.colors[id] = {"cleared": 0, "best": 0, "owned": [], "equipped": {}, "credits": 0 if id == "red" and persona_id().is_empty() else 24}
	var collection: Dictionary = profile.colors[id]
	collection.merge({"credits": 24, "standing": 0, "events": {}, "debt": 0, "rivals": {}, "agendas": {}, "bindings": {}, "rebinds": 0, "study": 0})
	var visitor_state: Dictionary = collection.get_or_add("visitors", {})
	visitor_state.merge({"schedule": {}, "meetings": {}, "offers": {}, "bonds": {}, "items": {},
		"drinks": {}, "quests": [], "tip": {}})
	return collection

func open_color(id: String, _sweep_scoring: bool, restart := false) -> void:
	if id == "secret" and profile.active == id and not unlocked(id):
		# Keep the old Secret snapshot intact until its owner earns the reward.
		id = "white" if unlocked("white") else "red"
	if not unlocked(id):
		return
	CellarLife.restore_tea(self)
	revisit_level = 0
	profile.active = id
	profile.mode = "campaign"
	Household.apply_pending_scores(self)
	var collection := progress(id)
	admission_book()
	Changes.ledger(collection,color(id).variants)
	# Honour unused advice earned on earlier versions. These records belong to the colour, outside the frozen deal.
	if collection.visitors.tip.get("ready",false):
		collection.visitors.tip.ready = false
		grant_advice_voucher()
	for event in collection.events.values():
		if event.get("status","") == "tip":
			event.status = "resolved"
			event.outcome = "Your outstanding advice is now a move voucher. Choose Actions to redeem it."
			grant_advice_voucher()
		elif event.get("outcome", "") in ["Your outstanding advice is now a move voucher. Use it from Pause.", "Your outstanding advice is now a move voucher. Choose At the Table to redeem it."]:
			event.outcome = "Your outstanding advice is now a move voucher. Choose Actions to redeem it."
	for record in collection.get("table_encounters",{}).get("tables",{}).values():
		if record.get("event",{}).get("hint",false):
			record.event.erase("hint")
			grant_advice_voucher()
	if collection.has("snapshot") and not restart:
		state = collection.snapshot.duplicate(true)
		state=Asylum.admissible_table(self,state)
		var duel: Dictionary=state.get("visitor_duel",{})
		if duel.get("tide",-1) in [0,1,2] and not duel.has("keeper"):
			duel.keeper=Tide.keeper(self,duel.tide)
			state.players[1].name=duel.keeper
		var public_route := itinerary()
		if public_route.get("story_revision",0) == Ninth.REVISION and (public_route.has("home_departure") or public_route.has("filed_final")) and not Ninth.step_resolved(self,public_route):
			public_route.erase("home_departure")
			public_route.erase("public_leg_filed_night")
			public_route.erase("final_booking")
			public_route.erase("filed_final")
		if state.get("home_departure",false): book_public_final(true)
		Evenings.apply_rules(state)
		state.sweep_scoring = true
		if is_guest_duel():
			state.visitor_duel.paused.sweep_scoring = true
			Evenings.apply_rules(state.visitor_duel.paused)
		if not state.has("varied_route"):
			state.varied_route = true
			state.route_prefix = state.level
		var count := count_at(state.level)
		if not is_guest_duel() and state.result.is_empty() and (state.count != count or (not boss().is_empty() and not state.has("boss_loadout"))):
			state.dealer = count
			start_table()
			state.notice = "This table was redealt with its campaign roster."
		elif not is_guest_duel():
			attach_rivals()
			meet_rivals()
			if state.result.is_empty():
				@warning_ignore("integer_division")
				state.get_or_add("social_turns", (48 - state.deck.size()) / state.players.size() - state.players[0].hand.size())
				prepare_table_encounter()
				if not state.has("rare_guest"):
					guests.schedule(self)
		Ninth.resume_quests(self)
		return
	if restart:
		if not Ninth.completed_ending(collection,collection.get("snapshot",{})).is_empty():
			collection.ninth_finished = true
		if lantern_tracing_filed(): apartment().lantern_tracing = true
		archive_circuit_post(id)
		honours.collect(self)
		collection.erase("title_cut_counts")
		collection.erase("guest_addresses")
		collection.erase("return_visits")
		collection.erase("flood_inquiry")
		collection.erase("ninth_seat")
		if collection.has("circuit_file"):
			collection.circuit_file.erase("copy_read")
			collection.circuit_file.erase("night_copy")
			collection.circuit_file.erase("story_heard")
			collection.circuit_file.erase("setbacks")
			var prior: Array = collection.circuit_file.get_or_add("previous_addresses", [])
			for site in collection.circuit_file.get("guided_addresses", []):
				if site not in prior:
					prior.append(site)
			collection.circuit_file.erase("guided_addresses")
			collection.circuit_file.erase("kitchen_promise")
			for key in ["reckonings","guide_talks","evidence_questions","interview_exhibits","films","hearing_finalist","amended_from","opening_contact"]:
				collection.circuit_file.erase(key)
			if collection.circuit_file.get("audience") == "favour":
				collection.fare_advanced = true
			collection.circuit_file.erase("audience")
			collection.circuit_file.erase("receipt_settlement")
			collection.circuit_file.erase("guarantee")
			collection.circuit_file.erase("vane")
			collection.circuit_file.erase("depositions")
			collection.circuit_file.erase("first_stake")
			collection.circuit_file.erase("nell_qualifier")
			# Completed witness cases carry over with the physical collection.
			var retained := {}
			for actor in collection.circuit_file.get("witness_statements", {}):
				var witness_name: String = statements.witness_name(self, actor)
				if collection.circuit_file.people.has(witness_name):
					retained[witness_name] = collection.circuit_file.people[witness_name]
			for subject in ["Alf", "Rose"]:
				if collection.circuit_file.people.has(subject):
					retained[subject] = collection.circuit_file.people[subject]
			collection.circuit_file.people = retained
			collection.circuit_file.interviews.clear()
			for scene in Circuit.INTERVIEWS:
				collection.circuit_file.evidence.erase(scene[9])
				collection.circuit_file.get("evidence_sources",{}).erase(scene[9])
		for key in ["schedule", "meetings", "offers", "drinks", "tip"]:
			collection.visitors[key].clear()
		JournalChoices.restart_circuit(collection)
		collection.visitors.quests.clear()
		collection.events.clear()
		TableEncounters.account(collection).tables.clear()
	collection.ninth_run = int(collection.get("ninth_run",0)) + 1
	# A lifetime title total alone cannot start a different chapter of a new
	# case. With no paused table, recover the first unread scene from this run.
	var level := 1
	if not restart and not profile.get("debug_career",false):
		var route := {"color":id,"varied_route":true}
		var choices: Dictionary = collection.get("ninth_seat",{}).get("choices",{})
		while level < LEVELS and choices.has(venue_on_route(level,route).id): level += 1
	state = {"color": id, "sweep_scoring": true, "level": level,
		"dealer": 0, "varied_route": true, "story_revision":Ninth.REVISION}
	circuit_person("Len").status = "missing"
	state.dealer = count_at(level)
	start_table()
	if membership_due(venue().id) > 0: state.awaiting_seat = true
	Ninth.resume_quests(self)

# These letters belong to decisions that are cleared when this circuit starts over.
# Witness commissions and private invitations survive a restart with their case files.
func archive_circuit_post(id: String) -> void:
	var home := apartment()
	var keys := ["petition_"+id,"amended_settlement_"+id,"kitchen_names_"+id,"carbon_visit_"+id,"carbon_result_"+id,"dyer_supper_"+id,"dyer_kitchen_"+id,"ninth_len_"+id,"ninth_ending_"+id]
	var dinner := "cellar_supper_"+id
	keys.append_array([dinner,dinner+"_served"])
	for key: String in home.mail.keys():
		if key not in keys and not key.begins_with(dinner+"/") and not (key.begins_with("ninth_") and key.ends_with("_"+id)) and not key.begins_with("statement_"+id+"_") and not key.begins_with("settlement_"+id+"_") and not key.begins_with("public_final_"+id+"_"): continue
		var archived := "previous_%d_%s" % [home.mail.size(),key]
		while home.mail.has(archived): archived += "_"
		var letter: Array = home.mail[key]
		home.mail[archived] = ["Earlier circuit · "+str(letter[0]),letter[1]]
		home.mail.erase(key)
		if home.read.erase(key): home.read[archived] = true

const OUTFITS := ["Work clothes", "Tailored jacket", "Evening suit"]
const Overseas = preload("res://scripts/overseas_circuit.gd")
const Week = preload("res://scripts/harbour_week.gd")
const SailLoft = preload("res://scripts/sail_loft.gd")
const Harbour = preload("res://scripts/harbour_life.gd")
const Following = preload("res://scripts/circuit_following.gd")
const Wardrobe = preload("res://scripts/wardrobe.gd")

static var greetings: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/first_greetings.json"))
const CONTACT_DIALOGUE = preload("res://data/contact_dialogue.json")

func first_words(actor: String) -> String:
	if itinerary().get("story_revision",0) == Ninth.REVISION and Ninth.PATRON_GREETINGS.has(actor):
		return Ninth.PATRON_GREETINGS[actor].first
	return greetings.get(actor,Narrative.FIRST_WORDS.get(backstories.ids.get(actor,""),""))

# Record actual speech, never a portrait, a map sighting or a dealt opponent.
func opening_greeting(actor: String, existing := "", contextual_line := "") -> String:
	if state.is_empty() or state.get("practice",false) or state.get("visitor_duel",{}).get("perspective",-1)>=0: return ""
	var line := first_words(actor) if contextual_line.is_empty() else contextual_line
	if line.is_empty(): return ""
	if is_classic() or friendly_match():
		var opponents: Dictionary = state.get_or_add("opponents_introduced",{})
		if opponents.has(actor): return ""
		opponents[actor] = true
		return line
	if not patron_available(actor,backstories.ids.get(actor,"")) or Social.refuses(self,actor) or Household.distant(self,actor) or Household.resident(self)==actor:
		return ""
	if actor in Relationships.SISTERS and (Asylum.barred(self) or Asylum.partner(self)): return ""
	if actor=="Mara" and circuit_file().get("kitchen_promise","")=="broken": return ""
	var met: Dictionary = apartment().get_or_add("personal_introductions",{})
	if met.has(actor): return ""
	met[actor] = true
	if persist_profile() != OK: met.erase(actor)
	return "" if existing.contains(line) else line

# A return greeting belongs to the speaker and the visit. Reopening a submenu
# or reloading the same evening does not start the visit again.
func contact_greeting(actor: String, site: String, existing := "") -> String:
	if not story_available() or state.get("practice",false): return ""
	if not patron_available(actor,backstories.ids.get(actor,"")) or Social.refuses(self,actor) or Household.distant(self,actor):
		return ""
	var resident_line := ""
	if Household.resident(self) == actor:
		resident_line = Household.away_greeting(self,actor)
		if resident_line.is_empty(): return ""
	if actor in Relationships.SISTERS or (actor == "Mara" and circuit_file().get("kitchen_promise","") == "broken"):
		return ""
	if first_words(actor).is_empty(): return ""
	var home := apartment()
	var introduced: bool = home.get("personal_introductions",{}).has(actor)
	var encounters: Dictionary = home.get_or_add("conversation_visits",{})
	var previous: Dictionary = encounters.get(actor,{})
	if previous.get("night",-1) == home.night: return ""
	var count: int = int(previous.get("count",0))
	encounters[actor] = {"night":home.night,"first_night":previous.get("first_night",home.night),"site":site,"count":count+1,"outfit":home.outfit}
	var first := opening_greeting(actor,existing)
	if not introduced and home.personal_introductions.has(actor): return first
	if persist_profile() != OK:
		if previous.is_empty(): encounters.erase(actor)
		else: encounters[actor] = previous
		return ""
	if not resident_line.is_empty(): return resident_line
	if not introduced: return ""
	var lines: Dictionary = CONTACT_DIALOGUE.data.get(actor,{})
	if Ninth.active(self) and Ninth.PATRON_GREETINGS.has(actor):
		lines = Ninth.PATRON_GREETINGS[actor]
	if actor == "Sylvie Day":
		var raid_night: int = Ninth.record(self).get("raid_night",-100) if Ninth.active(self) else home.get("lantern_raid_night",-100)
		if int(home.night)-raid_night in [1,2] and lines.has("raid"):
			if not Ninth.active(self): return lines.raid
			if sealed_lantern_deck() != "": return "Pearl kept the signed packet. I’ll put your cards back as soon as the scorer’s ready."
			return "I put the chairs back the way they were. Funny how easy it is to remember whose chair was whose."
	if actor == "Roy Mott" and site == "casino" and int(home.outfit) == 2 and previous.get("outfit",-1) != 2 and lines.has("dress"):
		return lines.dress
	if actor == "Mara" and site == "lock-in" and Ninth.mara_withholds_backing(self):
		return "There’s room at the counter if you’re eating. Will can bring you a bowl. Let my staff get on with their work."
	if previous.get("site","") != site: return "Hello again. What brings you here?"
	var standing := "welcome" if relationship_value(actor) >= 8 else "wary" if relationship_value(actor) <= 3 else "return"
	var options: Array = lines.get(standing,lines.get("return",[]))
	if not options.is_empty(): return options[count % options.size()]
	return "Hello again."

func apartment() -> Dictionary:
	var homes: Dictionary = profile.get_or_add("apartments", {})
	return homes.get_or_add(persona_id(), {"night": 1, "outfit": 0, "station": 0, "log": [], "mail": {}, "read": {}, "clue": 0, "personal_introductions":{}})

func tailor_progress() -> int:
	var best := 0
	for run in profile.colors.values():
		best = maxi(best, run.get("cleared", 0))
	return best

func itinerary() -> Dictionary:
	return state.visitor_duel.paused if is_guest_duel() else state

func frontier() -> int:
	var route := itinerary()
	var filed: bool = route.get("home_departure",false)
	if filed and route.get("story_revision",0) == Ninth.REVISION:
		filed = Ninth.step_resolved(self,route)
	return mini(LEVELS,int(route.level)+int(filed))

func reached_public_level(route: Dictionary) -> int:
	if route.get("story_revision",0) == Ninth.REVISION and not profile.get("debug_career",false) and save_path != slot_path(3):
		if revisit_level > 0:
			# Return tables have their own level and save. Discovery follows the
			# public itinerary suspended when this deck's earlier venue was entered.
			var saved: Dictionary = progress(route.color).get("snapshot",{})
			var public_route: Dictionary = saved.get("visitor_duel",{}).get("paused",saved)
			return maxi(route.level,int(public_route.get("level",route.level)))
		return route.level
	return maxi(route.level,progress(route.color).cleared)

func ticket(level: int) -> Dictionary:
	var route := itinerary()
	if level <= maxi(frontier(),reached_public_level(route)):
		return {"color": route.color, "level": level}
	var site: String = venue_at(level).id
	for id in profile.colors:
		if id == route.color: continue
		var collection: Dictionary = profile.colors[id]
		var snapshot: Dictionary = collection.get("snapshot", {"color": id})
		for played in range(1, int(collection.get("cleared", 0)) + 1):
			if venue_on_route(played, snapshot).id == site:
				return {"color": id, "level": played}
	return {}

# A door keeps one register across this character's deck routes.
const ENTRANCE_FEES := [0,4,6,8,10,12,14,15,16,17,18,20]
const DOOR_SPONSORS := {"boiler":"nell","billiards":"kit","lock-in":"agnes",
	"jazz":"june","carriage":"nell","casino":"mara","penthouse":"june","vault":"ren"}

# What the sponsor tells the player, and what the porter says on first entry.
const GUEST_LIST_LINES := {
	"boiler":["I chalked your name beside mine on the stoker’s slate. Show the fellow at the Boiler Room door your clean thumb. He’ll lend you a dirty one.","Nell left room beside her name. Mind the chalk on your sleeve."],
	"billiards":["I straightened three cues for that billiard hall. Told them the third was your entrance money. Go on, see if they roll true.","Kit says the third cue paid for you. Pick a straight one."],
	"lock-in":["When their cellar flooded, I worked the pump till breakfast. The kitchen owes me a supper. I’ve asked them to let you in on it.","Agnes crossed a supper off our bill. Come through the hatch."],
	"jazz":["I still have a dancer’s allowance at the Blue Note. I put your name against the second chair. You needn’t dance unless you want to.","June kept the second chair for you. Watch the band on your way across."],
	"carriage":["I know the conductor from Len’s round. He’s punched your passenger ticket already. Feel the little round hole in the corner.","Round punch, and Nell’s name on the guest list. Step aboard."],
	"casino":["I send supper up to the Palace grille. Tonight your name goes on the delivery sheet alongside mine. Leave the money in your coat.","Mara sent her word up with supper. We’ve kept you a place."],
	"penthouse":["I lent them my piano for the Observatory benefit. They offered me two tickets and I only have the one lap. Take the other.","June’s other ticket. She asked us to seat you away from the draught."],
	"vault":["I set the Counting Room’s guest book myself. First name on the new leaf is yours. If the clerk doubts it, tell him to feel the fresh ink.","Ren’s ink is still wet. Give the page a moment before you sign."]
}

func levy_status() -> String:
	if state.is_empty() or is_classic() or state.get("practice",false): return ""
	var wallet := progress(state.color)
	var target: Dictionary = wallet.get("saving_for_door",{})
	if target.is_empty() or admission_book().has(target.site): return ""
	var sponsor: String = DOOR_SPONSORS.get(target.site,"")
	var terms := "%d short" % maxi(0,int(target.fee)-int(wallet.credits)) if wallet.credits < target.fee else "fare ready"
	if not Ninth.active(self) and sponsor != "" and Company.book(self).friends.has(sponsor) and sponsor_available(sponsor):
		terms = "on guest list"
	return "%s · %d credits · %s" % [target.name,wallet.credits,terms]

func credits_available() -> int:
	return int(Ladder.book(self).credits) if Ladder.active(self) else int(progress(state.color).credits)

func change_credits(delta: int) -> void:
	if Ladder.active(self): Ladder.book(self).credits += delta
	else: progress(state.color).credits += delta

func purchase_balance(cost: int) -> String:
	if Ladder.active(self):
		return "%d credits after purchase · %d to join the next venue" % [credits_available()-cost,Ladder.fee_due(self)]
	var wallet := progress(state.color)
	var remaining: int = wallet.credits - cost
	var message := "%d credits left after ordering" % remaining
	var door: Dictionary = wallet.get("saving_for_door",{})
	if door.is_empty() or admission_book().has(door.site):
		var level := frontier()
		if revisit_level == 0 and level == state.level and wallet.cleared >= level:
			level = mini(LEVELS,level+1)
		var quote := entrance_quote(level)
		if quote.due == 0: return message
		var room := venue_at(level)
		door = {"site":room.id,"name":room.name,"fee":quote.due}
	var sponsor: String = DOOR_SPONSORS.get(door.site,"")
	if not Ninth.active(self) and sponsor != "" and Company.book(self).friends.has(sponsor) and sponsor_available(sponsor): return message
	if remaining < int(door.fee):
		var fee_name := "membership fee" if Ninth.active(self) else "entrance levy"
		message += ". You would be %d short of the %s at %s." % [int(door.fee) - remaining,fee_name,door.name]
	return message

func free_replay_for_levy() -> int:
	var colour: String = itinerary().color
	for level in range(1,frontier()):
		var pass_for := ticket(level)
		if pass_for.is_empty() or pass_for.color != colour or pass_for.level > progress(colour).cleared: continue
		if travel_barrier(level).is_empty() and entrance_quote(level).due == 0: return level
	return 0

func replay_lead(level: int) -> String:
	var pass_for := ticket(level)
	if pass_for.is_empty(): return ""
	var wallet := progress(pass_for.color)
	if pass_for.level > wallet.cleared: return ""
	for job in wallet.visitors.quests:
		if job.level == pass_for.level and not job.done and not job.get("abandoned",false):
			return "%s’s commission: %s" % [visitors.npc(job.id).name,Stories.QUESTS[job.trait]]
	if Ninth.active(self): return ""
	var district := Circuit.district(venue_at(level).id)
	if not wallet.get("circuit_file",{}).get("interviews",{}).has(str(district)):
		return "%s · %s (Actions → Private Rooms → Interviews)" % [Circuit.INTERVIEWS[district][0],Circuit.INTERVIEWS[district][1]]
	return ""

func admission_book() -> Dictionary:
	var home := apartment()
	if not home.has("admissions"):
		var entries := {}
		for deck in profile.colors:
			var wallet: Dictionary = profile.colors[deck]
			var route: Dictionary = wallet.get("snapshot",{"color":deck})
			while route.has("visitor_duel"):
				route = route.visitor_duel.paused
			# Old careers collected the fee on arrival. New careers write the
			# register before they can save an unpaid arrival.
			var reached := maxi(wallet.get("cleared",0),route.get("level",0))
			for level in range(1,mini(LEVELS,reached)+1):
				entries[venue_on_route(level,route).id] = "on the register"
			for site in wallet.get("table_records",{}):
				entries[site] = "on the register"
		home.admissions = entries
	return home.admissions

func entrance_quote(level: int) -> Dictionary:
	var site: String = venue_at(level).id
	var entries := admission_book()
	if uses_venue_memberships():
		var fee := membership_fee(site)
		return {"admitted":entries.has(site) or fee == 0,"levy":fee,"due":0 if entries.has(site) else fee,"sponsor":""}
	var friend: String = DOOR_SPONSORS.get(site,"")
	var sponsor := ""
	if not entries.has(site) and friend != "":
		Company.refresh(self)
		if Company.book(self).friends.has(friend) and sponsor_available(friend):
			sponsor = social_actor(friend)
	return {"admitted":entries.has(site),"levy":ENTRANCE_FEES[level-1],
		"due":0 if entries.has(site) or sponsor != "" else ENTRANCE_FEES[level-1],"sponsor":sponsor}

func uses_venue_memberships() -> bool:
	return not state.is_empty() and Ninth.active(self) and not is_classic() and not state.get("practice",false)

func membership_fee(site: String) -> int:
	for level in range(1,LEVELS+1):
		if venue_on_route(level,{}).id == site: return ENTRANCE_FEES[level-1]
	return 0

func membership_due(site: String) -> int:
	if not uses_venue_memberships() or admission_book().has(site): return 0
	return membership_fee(site)

func membership_seat_notice(site: String) -> String:
	var due := membership_due(site)
	if due == 0: return ""
	return "Pay the %d-credit venue membership through Take Your Seat before playing here." % due

func pay_venue_membership() -> Error:
	if not uses_venue_memberships() or is_guest_duel() or not state.get("awaiting_seat",false):
		return ERR_UNAVAILABLE
	var venue_id: String = venue().id
	var due := membership_due(venue_id)
	if due == 0: return OK
	var wallet := progress(state.color)
	if wallet.credits < due: return ERR_UNAVAILABLE
	var previous := profile.duplicate(true)
	wallet.credits -= due
	admission_book()[venue_id] = "paid"
	if wallet.get("saving_for_door",{}).get("site","") == venue_id:
		wallet.erase("saving_for_door")
	var result := save()
	if result != OK: profile = previous
	return result

func sponsor_available(id: String) -> bool:
	return not (id == "mara" and Ninth.mara_withholds_backing(self)) and Company.present(self,id)

func advance_campaign_venue() -> void:
	if revisit_level != 0 or state.level >= LEVELS: return
	var canonical := Ninth.active(self)
	var level: int = state.level + 1
	if canonical:
		if state.result != "cleared" or frontier() != level or state.has("victory_reward") or state.has("film_resume"): return
		if not travel_barrier(level).is_empty(): return
	elif not final_wait(level).is_empty() or not public_daily_wait(level).is_empty(): return
	var quote := {} if canonical else entrance_quote(level)
	var wallet := progress(state.color)
	if not canonical and wallet.credits < quote.due: return
	var old_state := state.duplicate(true)
	var old_profile := profile.duplicate(true)
	if not canonical and not quote.admitted:
		admission_book()[venue_at(level).id] = quote.sponsor if quote.sponsor != "" else "paid"
		wallet.credits -= quote.due
	Requests.close_venue(self)
	state.erase("home_departure")
	state.erase("public_leg_filed_night")
	state.erase("final_booking")
	state.level = level
	state.dealer = (state.dealer + 1) % state.players.size()
	start_table()
	if canonical: state.awaiting_seat = true
	if not canonical and quote.sponsor != "":
		state.entry_greeting = GUEST_LIST_LINES[venue().id][1]
	if not canonical and not quote.admitted: wallet.erase("saving_for_door")
	if save() != OK:
		state = old_state
		profile = old_profile

const LANTERN_OLD_LOG := "Paper Lantern · The intruders asked for a blue counterfoil. Pearl sealed our deal. Rest at home, then return to the Lantern."
const LANTERN_LOG := "Paper Lantern · The intruders asked for a blue counterfoil. Pearl sealed our deal that night."
const LANTERN_CLOSED := "The Paper Lantern is shuttered. Rest at the apartment before returning to your suspended deal."

func lantern_closed() -> bool:
	var home := apartment()
	var night: int = home.get("lantern_raid_night",-1)
	if Ninth.active(self):
		var fallback := night if state.get("lantern_interrupted",false) else -1
		night = Ninth.record(self).get("raid_night",fallback)
	return night == int(home.night)

func postpone_lantern() -> void:
	if not story_available() or revisit_level != 0 or state.get("practice",false) or not state.result.is_empty():
		return
	if venue().id != "speakeasy" or state.get("social_turns",0) < 3: return
	var home := apartment()
	if Ninth.active(self):
		var plot := Ninth.record(self)
		if plot.has("raid_night") or plot.choices.has("speakeasy") or state.get("lantern_interrupted",false): return
		plot.raid_night = home.night
	elif home.has("lantern_raid_night"): return
	home.lantern_raid_night = home.night
	state.lantern_interrupted = true
	home.log.push_front("Paper Lantern · Raiders searched for the expedition material. Pearl sealed the unfinished match." if Ninth.active(self) else LANTERN_LOG)

# The blue docket follows the apartment. Authentication of the white original
# remains part of each circuit's existing Witness Room case.
const LANTERN_INQUIRY = {
	"speakeasy":["Sylvie Day","Ask about the tram ticket","When I lifted the blotter I found this stuck to the felt. See the six pressed into it? There’s blue gum on this half-fare where it came off the back of their slip. Here, take the ticket. Show it to the conductor at the Night Mail bar."],
	"carriage":["The conductor","Show the half-fare","The round hole is the child's ride. That little 6 in the corner was mine. The relief fund paid the children’s fares. When I counted the stubs, a Palace clerk borrowed them to number his parcels. Here's the matching entry: ‘6. One sealed leaf. Witness Room.’ Take my tracing to Silas at the Counting Room bar."],
	"vault":["Silas Key","Trace parcel six","Silas lays the conductor’s tracing beside the dispatch carbon. ‘My writing. I sent the white original to the Witness Room. Ellis pasted the blue receipt into the door book. A fish pin sewn through its eye, you say? I saw it on the woman who signed for the parcel. She bound Ellis’s books; she fitted that drawer herself. Take away the blue leaf and nobody at the Lantern could trace where the original went.’ He gives you the dispatch number."]
}
const LANTERN_REVISITS = {
	"speakeasy":["Recall Sylvie’s half-fare","‘The corner stuck to the felt. I had to lift it with my nail. You’ve got the ticket now. It was the little six I wanted the conductor to see.’"],
	"carriage":["Recall the conductor’s tracing","‘A fare punch goes through the card. The six in the corner was our parcel number. I copied the line for you exactly as it stood in my parcel book.’"],
	"vault":["Review the dispatch number","Silas turns his carbon towards you. ‘Same number I gave you. See where the nib caught on the six? That mark will still be there when the ink fades.’"]
}
const LANTERN_STAGES = ["speakeasy","carriage","vault"]
const LANTERN_NOTES = [
	"Ask Sylvie about the tram ticket at the Paper Lantern. Open Drinks, then Server.",
	"Sylvie gave you the half-fare from beneath the blotter. Show it to the conductor at the Night Mail bar.",
	"The conductor traced parcel six to the Witness Room. Take his tracing to Silas Key at the Counting Room bar.",
	"Filed · The raiders took Ellis’s blue dispatch receipt to hide the white original’s destination. Silas’s carbon preserves the trail. The private Witness Room holds the original exhibit."
]

func sealed_lantern_deck() -> String:
	if not apartment().has("lantern_raid_night"): return ""
	for id in profile.colors:
		var snapshot: Dictionary = profile.colors[id].get("snapshot",{})
		var route: Dictionary = snapshot.get("visitor_duel",{}).get("paused",snapshot)
		if id == state.color and revisit_level == 0:
			route = itinerary()
		if route.get("lantern_interrupted",false): return id
	return ""

func lantern_return_notice(after_nights := 0) -> String:
	var night: int = apartment().night + after_nights
	for offset in 7:
		if Week.open("speakeasy",night+offset):
			if offset > 0:
				return "Pearl has your hand sealed. The Paper Lantern opens %s." % Week.DAYS[Week.weekday(night+offset)]
			break
	return "Pearl has reopened the Paper Lantern. Return on the World Map to resume the sealed hand."

func lantern_inquiry_note() -> String:
	var home := apartment()
	if Ninth.active(self):
		if not Ninth.raid_known(self): return ""
		if lantern_closed(): return "Rest at the apartment. Return to the Paper Lantern when it opens to finish Pearl’s sealed match."
		if sealed_lantern_deck() == state.color: return lantern_return_notice()
		if Ninth.record(self).choices.has("speakeasy"): return Ninth.Knowledge.lantern_tag_account(self)
		if Ninth.chapter_contact_available(self,"Hester Bloom","speakeasy"):
			return "Finish the Paper Lantern title and ask Hester what the intruders wanted."
		return "Finish the Paper Lantern title and read the incident report on the venue floor."
	if not home.has("lantern_raid_night"): return ""
	var sealed := sealed_lantern_deck()
	if sealed != "" and not lantern_closed() and not Week.open("speakeasy",home.night):
		return lantern_return_notice() + " Your %s deck is on the table." % color(sealed).name
	if sealed != "" and is_guest_duel():
		return "Pearl still has the sealed hand for the %s deck. Your private appointment is on the World Map. Finish it before returning to the Paper Lantern." % color(sealed).name
	if sealed != "" and sealed != state.color:
		var before := "Rest at the apartment. Then select" if lantern_closed() else "Select"
		return "%s the %s deck on the World Map. Pearl kept your sealed hand at its Paper Lantern table." % [before,color(sealed).name]
	if lantern_closed():
		var when := ""
		if not Week.open("speakeasy",home.night+1): when = " " + lantern_return_notice(1)
		return "The till was untouched. Rest, then return to the Paper Lantern when it opens." + when + " Ask Sylvie Day in table service what she picked up."
	var step: int = home.get("lantern_inquiry",0)
	if sealed != "":
		var lead := "Ask Sylvie Day in table service what she picked up." if step == 0 else str(LANTERN_NOTES[step])
		return lantern_return_notice() + " " + lead
	if step == 3 and home.get("lantern_door_receipt",false) and circuit_file().evidence.has("Original Counterfoil"):
		return "Filed · The Witness Room’s Original Counterfoil is the white leaf listed on Silas’s dispatch. The raiders took its blue receipt. Both records now agree."
	if step == 3 and not home.get("lantern_door_receipt",false):
		if not statements.available(self,"ellis"):
			return LANTERN_NOTES[step] + " Keep Silas’s dispatch number until Ellis’s district opens on this circuit."
		return LANTERN_NOTES[step] + " Silas gave you the parcel number. At the apartment desk, open Journal → Threads → The Lantern raid to compare it with Ellis’s door book."
	if step < 3 and not venue_reached(LANTERN_STAGES[step]):
		for level in range(1,LEVELS+1):
			if venue_at(level).id == LANTERN_STAGES[step] and ticket(level).is_empty():
				return LANTERN_NOTES[step] + " Keep this lead until that venue opens on the World Map."
	return LANTERN_NOTES[step] + " " + lantern_door_result() if step == 3 else LANTERN_NOTES[step]

const LANTERN_DOOR_REPLY = "Ellis lifts the pasted edge. Parcel six. The dispatch and the door book carry the same number. He signs across the join so nobody can slip in another Thursday."

func lantern_tracing_filed() -> bool:
	if apartment().get("lantern_tracing",false): return true
	# Older saves kept the tracing only in the originating circuit's conversation.
	for collection: Dictionary in profile.colors.values():
		var discussion: Array = collection.get("circuit_file",{}).get("guide_talks",{}).get("raid",[])
		if discussion.size() == 3 and discussion[2] == 2: return true
	return false

func lantern_door_result() -> String:
	var archive: bool = apartment().get("lantern_door_source","ellis") == "copy"
	var line := "You match parcel six on Silas’s dispatch to the same entry in the signed copy of Ellis’s door book." if archive else LANTERN_DOOR_REPLY
	if lantern_tracing_filed():
		line += " The service-entrance tracing fits a second set of holes behind the pasted leaf. Both doors belong to the same shift."
		if not archive: line += " Ellis files the amended overtime slip for the porter."
	return line

func can_compare_lantern_receipt() -> bool:
	if Ninth.active(self): return false
	var home := apartment()
	return statements.available(self,"ellis") and home.get("lantern_inquiry",0) == 3 and not home.get("lantern_door_receipt",false)

func file_lantern_door_receipt() -> bool:
	if not can_compare_lantern_receipt(): return false
	var home := apartment()
	home.lantern_door_receipt = true
	home.lantern_door_source = "ellis" if statements.can_help(self,"ellis") else "copy"
	if save() == OK: return true
	home.erase("lantern_door_receipt")
	home.erase("lantern_door_source")
	capture_snapshot()
	return false

func lantern_interview_available(site: String) -> bool:
	if not story_available() or Ninth.active(self) or state.get("practice",false) or venue().id != site or not LANTERN_INQUIRY.has(site): return false
	var home := apartment()
	return home.has("lantern_raid_night") and not lantern_closed() and LANTERN_STAGES.find(site) <= int(home.get("lantern_inquiry",0))

func lantern_archive_copy(site: String) -> String:
	match site:
		"speakeasy": return "Pearl has pinned the half-fare behind the counter. Sylvie’s note says she found it under the blotter. The embossed six has blue gum on it. Take it to the Night Mail."
		"carriage": return "The porter leaves the conductor’s parcel book on the rail. The half-fare matches the entry for parcel six. Copy its destination, the Witness Room, for the dispatch clerk at the Counting Room."
		"vault": return "The office register names the white original and gives its destination, the Witness Room. Ellis pasted the blue receipt into his door book. You copy Silas’s parcel number."
	return ""

func file_lantern_interview(site: String) -> bool:
	if not lantern_interview_available(site): return false
	var home := apartment()
	var index := LANTERN_STAGES.find(site)
	if index < int(home.get("lantern_inquiry",0)): return true
	home.lantern_inquiry = index + 1
	if save() == OK: return true
	home.lantern_inquiry = index
	return false

func required_dress(level: int) -> int:
	return 2 if level >= 9 else 1 if level >= 5 else 0

func public_booking_match(level: int) -> String:
	return "Championship match" if level == LEVELS and Ninth.active(self) else "Title match"

func championship_invitation(booking_details: String) -> Array:
	return ["Palace fixture desk · Championship invitation",
		"The scorer has put your name down for the championship in the Host’s Room. Wear evening clothes and pin the silver lapel pin where the porter can see it. Give the scorer your name before the cut.\n\n" + booking_details]

func book_public_final(already_unlocked := false) -> void:
	var level: int = state.level + 1
	if revisit_level != 0 or not Stories.FINAL_INVITES.has(level) or state.has("final_booking"): return
	var room := venue_at(level)
	var home := apartment()
	var night: int = home.night if already_unlocked else home.night + 1
	while not Week.open(room.id, night): night += 1
	var key := "public_final_%s_%d" % [state.color,level]
	state.final_booking = {"level":level,"night":night,"letter":key}
	var booking_details := "%s deck · %s · %s, night %d. Your seat stays booked for any open night after that." % [
		color(state.color).name,room.name,Week.DAYS[Week.weekday(night)],night]
	if level == LEVELS and Ninth.active(self):
		var invitation := championship_invitation(booking_details)
		family_letter(key,invitation[0],invitation[1])
		return
	var host: String = chapter_at(level).boss.name
	var sender := host
	var prose: String = Stories.FINAL_INVITES[level]
	var finalist: String = boss_at(level).name
	if level == LEVELS and Stories.SIGNED_HEARING.has(finalist):
		sender = finalist
		prose = Stories.SIGNED_HEARING[finalist]
	elif backstories.ids.get(host,"__house") == persona_id():
		sender = staff.roster[room.id].bar
		prose = "We’ve chalked up %s to defend the house title while you play the challenger. I’ll keep the door for you." % boss_at(level).name
	family_letter(key, sender + " · " + room.name + " final", prose + "\n\n" + booking_details)

func final_wait(level: int) -> String:
	var booking: Dictionary = itinerary().get("final_booking",{})
	var night: int = apartment().night
	if level == booking.get("level",0) and night < int(booking.night):
		return "%s on %s, night %d. Rest at the apartment before travelling." % [public_booking_match(level),Week.DAYS[Week.weekday(booking.night)],booking.night]
	var route := itinerary()
	if level == int(route.get("level",0)) + 1 and night <= int(route.get("public_leg_filed_night",-1)):
		return "Your next campaign leg starts tomorrow. Rest at the apartment before travelling."
	return ""

func public_daily_wait(level: int) -> String:
	if not story_available() or state.get("practice",false) or apartment().get("last_public_win_night",-1) != apartment().night:
		return ""
	var pass_for := ticket(level)
	if pass_for.is_empty(): return ""
	if Ninth.active(self):
		if revisit_level != 0 or pass_for.color != state.color or level != frontier() or state.get("filed_final",false): return ""
		if level == state.level and state.result in ["won","cleared"]: return ""
		if Ninth.record(self).get("public_titles",{}).has(venue_at(level).id): return ""
	elif pass_for.level <= progress(pass_for.color).cleared: return ""
	return "You’ve won a campaign leg tonight. Rest before taking another public campaign seat."

func fatigued() -> bool:
	return not Ladder.active(self) and not is_classic() and not state.get("practice",false) and Asylum.feed_age(self)>=14

func credit_reward(amount: int) -> int:
	if Ladder.active(self): return amount
	return floori(amount/2.0) if not is_classic() and Asylum.feed_age(self)>=7 else amount

func public_closure(site: String) -> String:
	if site=="speakeasy" and lantern_closed(): return LANTERN_CLOSED
	return Week.closure(site,apartment().night)

func travel_barrier(level: int) -> String:
	if fatigued(): return Asylum.feed_status(self)
	if level < 1 or level > LEVELS:
		return "Outside the circuit."
	if ticket(level).is_empty():
		return "Clear %s first." % venue_at(level-1).name
	var route := itinerary()
	var pass_for := ticket(level)
	if route.get("story_revision",0) == Ninth.REVISION and pass_for.color == route.color and level > int(route.level) and route.get("home_departure",false) and not Ninth.step_resolved(self,route):
		return "Return to %s to finish the chapter." % venue_at(route.level).name
	var waiting := final_wait(level)
	if waiting != "": return waiting
	var daily := public_daily_wait(level)
	if daily != "": return daily
	var closed := public_closure(venue_at(level).id)
	if closed != "": return closed
	if level == 1 and pass_for.color == route.color:
		var opening_wait := NightRoster.kit_opening_wait(self,route,venue_at(level).id)
		if not opening_wait.is_empty(): return opening_wait
	var outfit := required_dress(level)
	if Wardrobe.garment(self)[2] < outfit:
		return "Wear the %s from your wardrobe." % OUTFITS[outfit].to_lower()
	if level == 12 and not apartment().get("pin", false):
		return "Pin the silver lapel pin to your suit in the wardrobe."
	if not uses_venue_memberships():
		var due: int = entrance_quote(level).due
		var cash: int = progress(state.color).credits
		if due > cash:
			return "Entrance levy %d credits. You have %d. Earn %d more by winning at an earlier venue." % [due,cash,due-cash]
	return ""

func can_rematch_title(level: int) -> bool:
	if not story_available() or level < 1 or level > LEVELS: return false
	var pass_for := ticket(level)
	if pass_for.is_empty() or revisit_level != 0 or not travel_barrier(level).is_empty():
		return false
	var route := itinerary()
	var wallet := progress(pass_for.color)
	var site: String = venue_at(level).id
	var visit: Dictionary = wallet.get("return_visits",{}).get(str(pass_for.level),{})
	# A visit for conversation leaves an unplayed table on the floor. A
	# chosen fixture, unfinished hand or result still owns that saved seat.
	if not visit.is_empty():
		if not visit.get("awaiting_seat",false) or visit.get("venue_seated",false) or not visit.get("result","").is_empty(): return false
		if visit.has("title_level") or visit.has("visitor_duel") or visit.has("film_resume") or visit.has("victory_reward") or int(visit.get("social_turns",0)) > 0: return false
	return wallet.get("title_offers",{}).has(site) and (route.level != level or route.get("home_departure",false) or route.get("filed_final",false))

func visit_level(level: int, title_only := false) -> bool:
	if title_only and not can_rematch_title(level): return false
	if not travel_barrier(level).is_empty() or revisit_level != 0:
		return false
	var route := itinerary()
	var pass_for := ticket(level)
	var remote: bool = pass_for.color != route.color
	var filed: bool = route.get("home_departure",false) and (route.get("story_revision",0) != Ninth.REVISION or Ninth.step_resolved(self,route))
	if not title_only and not remote and filed and level == frontier():
		advance()
		return state.level == level
	if not remote and route.level == level and not route.get("filed_final",false) and not filed:
		prepare_return_seat()
		return true
	var collection := progress(pass_for.color)
	level = pass_for.level
	if level > collection.cleared or save() != OK:
		return false
	if remote:
		return_color = route.color
		route = collection.get("snapshot", {"color": pass_for.color})
	revisit_level = level
	var visits: Dictionary = collection.get_or_add("return_visits", {})
	if visits.has(str(level)) and not title_only:
		state = visits[str(level)].duplicate(true)
		state=Asylum.admissible_table(self,state)
		Evenings.apply_rules(state)
		prepare_return_seat()
	else:
		state = {"level": level, "dealer": 0, "color": route.color, "sweep_scoring": true,
			"varied_route": route.get("varied_route", false), "route_prefix": route.get("route_prefix", 0),
			"story_revision":route.get("story_revision",0)}
		if title_only: state.title_level = level
		state.dealer = count_at(level)
		start_table()
		if membership_due(venue().id) > 0: state.awaiting_seat = true
	return true

func prepare_return_seat() -> void:
	# An acknowledged loss belongs on the floor until the player chooses the rematch.
	if state.result != "lost" or state.get("awaiting_seat",false): return
	advance()
	state.return_after_loss = true

func resume_visit_reward() -> void:
	var visit: Dictionary = apartment().get("reward_visit", {})
	if visit.is_empty():
		return
	var snapshot: Dictionary = progress(visit.color).get("return_visits", {}).get(str(visit.level), {})
	if snapshot.has("victory_reward") or snapshot.has("visitor_duel") or pending_career_result(snapshot):
		state = snapshot.duplicate(true)
		state=Asylum.admissible_table(self,state)
		revisit_level = visit.level
		return_color = visit.home
	else:
		apartment().erase("reward_visit")

func leave_visit() -> void:
	if revisit_level > 0:
		revisit_level = 0
		state = progress(state.color if return_color.is_empty() else return_color).snapshot.duplicate(true)
		state=Asylum.admissible_table(self,state)
		Evenings.apply_rules(state)
		return_color = ""

func first_victory_letter() -> Array:
	if Ninth.active(self):
		return ["The scorers · Your first result", "We put your name on the results board this evening. A lad was copying your score onto his cuff before I’d even got the drawing pins in. Keep this slip for your first win. — The scorers’ desk"]
	return [("Bell" if persona_id() == "nell" else "Nell") + " · A spare key", "Slide the key under the mat when you come in. If anybody asks, you spent the evening listening to the wireless. I’ve enclosed a tracing of Len’s tally. Keep it flat."]

func file_victory() -> void:
	if not state.get("result","") in ["cleared","won"]: return
	if Ninth.active(self) and revisit_level == 0:
		if state.has("victory_reward") or state.has("film_resume"): return
		if not Ninth.step_resolved(self,state) or state.get("filed_final",false): return
		if state.get("home_departure",false) and state.has("public_leg_filed_night"): return
	state.erase("career_result_page")
	if story_available():
		Requests.close_venue(self)
		if state.get("new_story_clear",false) and state.result in ["cleared","won"]:
			apartment().last_public_win_night = apartment().night
	var home := apartment()
	var room := venue()
	Tide.observe(self, room.id)
	if not Ninth.active(self): Company.file_stage(self)
	home.public_score = "Night %d · %s · %s deck · %d points" % [home.night, room.name, color(state.color).name, state.score]
	home.log.push_front(home.public_score)
	if not home.mail.has("first"):
		home.mail.first = first_victory_letter()
	if not Ninth.active(self) and Narrative.DECISIONS.has(state.level):
		var ending: String = inquiry().get(str(state.level), "")
		if state.level == LEVELS: ending = circuit_file().get("amended_from",ending)
		var key := "statement_%s_%d" % [state.color, state.level]
		if Narrative.DECISIONS[state.level].has(ending) and not home.mail.has(key):
			home.mail[key] = ["Evening dispatch · " + str(room.name), Narrative.DECISIONS[state.level][ending][1]]
	if not Ninth.active(self) and home.clue == 2 and room.id == "cellar" and revisit_level > 0:
		home.clue = 3
		home.mail.receipt = ["Unsigned · Carbon copy", "You came back. The second tally under the copper kettle is yours. Hold it up to the light. Both sheets carry the same signature."]
	if revisit_level > 0:
		progress(state.color).get_or_add("return_visits", {}).erase(str(revisit_level))
		leave_visit()
	elif state.result == "cleared":
		state.home_departure = true
		if story_available(): state.get_or_add("public_leg_filed_night",home.night)
		book_public_final()
	else:
		state.filed_final = true
		if Ninth.active(self): progress(state.color).ninth_finished = true

const EveningPost = preload("res://scripts/evening_post.gd")

func rest_at_home() -> void:
	Company.book(self).guest = ""
	Evening.finish_fixture(self)
	Tide.observe(self, "rest")
	var home := apartment()
	Asylum.feed_age(self) # Give an older turned save its grace period before the clock moves.
	Ninth.LastCarriage.before_rest(self)
	var spent_night_together := Household.home_tonight(self)
	home.night += 1
	Social.deliver_apologies(self)
	Ninth.rested(self)
	CellarLife.rested(self)
	EveningPost.deliver(self)
	if story_available(): Evenings.deliver(self)
	Household.after_rest(self,spent_night_together)
	Harbour.after_rest(self)
	Overseas.sync(self)
	Following.sync(self)
	BlueNote.deliver_reference(self)
	if not Ninth.active(self) and home.clue == 0 and tailor_progress() >= 1:
		home.clue = 1
		home.mail.threshold = ["Under the door · A folded score slip", "A thumbprint in copper dust. On the reverse, in small capitals: Come back to the Copper Cellar. Win the ranked return match and I’ll send you the carbon copy."]
	if tailor_progress() >= 4 and not home.mail.has("tailor"):
		home.mail.tailor = ["The tailor · Your jacket", "I left the jacket in your wardrobe. The second district checks collars at the door. Yours will pass."]
	if tailor_progress() >= 8 and not home.mail.has("palace"):
		home.mail.palace = ["The cloakroom · Evening list", "Your evening suit is upstairs. The Glass Palace admits evening dress. Wear it even if you only mean to watch."]

func chapter() -> Dictionary:
	if is_classic():
		return content.chapters[0]
	return chapter_at(state.level)

func chapter_at(level: int) -> Dictionary:
	@warning_ignore("integer_division")
	var index: int = (level - 1) / 4
	return content.chapters[mini(index,content.chapters.size()-1)]

func venue() -> Dictionary:
	if Ladder.at_asylum(self): return Ladder.ASYLUM_SITE
	if Ladder.at_tide(self): return Ladder.TideRoute.SITE
	if Festivals.is_fixture(self):
		var festival: Dictionary = Festivals.catalogue()[state.house.festival.id]
		for district in content.chapters:
			for room in district.venues:
				if room.id == festival.seat:
					return room.merged({"name":festival.name,"type":"Festival Cassino"},true)
	if is_tournament():
		var series := tournament_series()
		if series.is_empty(): return venue_at([1,5,9][mini(state.level,3)-1])
		if series.format == "championship":
			return venue_at([1,5,8,9,10,12][series.number-1])
		return venue_at([1,5,9][(series.number-1)%3])
	if is_classic() and not state.get("venue_id", "").is_empty():
		var room := Ladder.venue_named(self,state.venue_id)
		if not room.is_empty(): return room
	return venue_at(1 if is_classic() else state.level)

func venue_at(level: int) -> Dictionary:
	if Ladder.active(self) and not is_classic(): return Ladder.venue_at(self,level)
	return venue_on_route(level, state)

func venue_on_route(level: int, route: Dictionary) -> Dictionary:
	@warning_ignore("integer_division")
	var chapter_index: int = (level - 1) / 4
	var index := (level - 1) % 4
	if index < 3 and route.get("varied_route", false):
		var fixed := clampi(route.get("route_prefix", 0) - chapter_index * 4, 0, 3)
		if index >= fixed:
			var order: Array = Variety.ROUTES[route.color][chapter_index]
			index = order.filter(func(position): return position >= fixed)[index - fixed]
	return content.chapters[chapter_index].venues[index]

func is_guest_duel() -> bool:
	return state.has("visitor_duel")

func friendly_match() -> bool:
	return state.get("visitor_duel",{}).has("friendly")

func cleared_venue() -> bool:
	if not story_available() or state.get("practice",false): return false
	if Ninth.active(self) and revisit_level == 0:
		return state.result in ["cleared","won"] or Ninth.record(self).get("public_titles",{}).has(venue().id)
	return state.level <= progress(state.color).cleared

func patron_available(name_tag: String, id := "", allow_snub := false) -> bool:
	if playing_as(name_tag) or (not allow_snub and Asylum.snubs(self,id)): return false
	var file := circuit_file()
	if file.people.get(name_tag,{}).get("status","alive") != "alive": return false
	return id.is_empty() or file.get("relief_shift","") != id or inquiry().get("12") == "witness"

func floor_patrons() -> Array:
	var present: Array = []
	for id in visitor_guests():
		var npc: Dictionary = visitors.npc(id)
		if not npc.is_empty() and patron_available(npc.name,id): present.append(npc)
	var special := guests.present(self)
	if not special.is_empty() and patron_available(guests.cast[special].name,special):
		present.append(guests.cast[special])
	var regulars: Array = Following.REGULARS.keys().filter(func(who): return Following.available(self,who))
	var watcher := Following.Supporters.spectator(self)
	if not watcher.is_empty() and watcher not in regulars: regulars.append(watcher)
	for who in regulars:
		if patron_available(who,backstories.ids.get(who,"")) and at_night_post(who,venue().id) and not present.any(func(patron): return patron.name == who):
			present.append({"name":who,"trait":"collector","personality":"Keeps a close count.",
				"dialogue":["Your cut.","One deal before the next fixture.","Let's see what's left on the cloth."]})
	return present

func at_night_post(actor: String, site: String) -> bool:
	if not state.is_empty() and not is_classic():
		var person: Dictionary = circuit_file().people.get(actor,{})
		if person.get("status","alive") != "alive": return false
	return NightRoster.location(NightRoster.bookings(self),actor,site) == site

const OFF_DUTY_CONTACTS := {
	"cellar": ["Cellar cashier","Nell","Beatrice Pike","Alice Dyer","Elias Vane"],
	"boiler": ["Marnie Flint"],
	"lock-in": ["Len"],
	"jazz": ["Leon Bellamy","Lionel Ash","Odette Bell"],
	"carriage": ["The conductor","The purser","Mae Orr","Alice Dyer","Enid Rusk"],
	"salon": ["Elias Vane"],
	"casino": ["Marcel Finch","Elias Vane","Ruth Dyer","Alice Dyer"],
	"penthouse": ["Ruth Dyer","Sylvia Crane"],
	"vault": ["Palace clerk"],
	"asylum": ["Gallery porter","Asylum cornet player"],
	"service_stair": ["Keeper"],
}

func opening_companion_contact(actor: String, site: String) -> bool:
	if actor != "Kit" or not story_available() or not Ninth.active(self) or opening_contact() != actor:
		return false
	var route := itinerary()
	return (site == "cellar" or (route.level == 1 and site == venue_on_route(1,route).id)) and at_night_post(actor,site)

func off_duty_cast(site: String) -> Array:
	var names: Array = OFF_DUTY_CONTACTS.get(site,[]).duplicate()
	var posts := NightRoster.bookings(self)
	for actor: String in NightRoster.Weekly.SUPPER_VISITS:
		if NightRoster.Weekly.SUPPER_VISITS[actor].get(Week.weekday(apartment().night),"") == site and NightRoster.location(posts,actor) == site:
			names.append(actor)
	for actor: String in NightRoster.Weekly.WEEK:
		if actor in names or NightRoster.location(posts,actor) != site: continue
		if not visitors.npc(backstories.ids.get(actor,"")).is_empty() or actor in Following.REGULARS: continue
		if actor in ["Jeanette Voerman","Therese Voerman","H. P. Lovecraft","Nikola Tesla","The Host"]: continue
		if state.players.any(func(player): return player.name == actor) and not state.get("awaiting_seat",false): continue
		names.append(actor)
	for contact: String in LocalInvestigations.authored_contacts(self,site):
		if contact not in names: names.append(contact)
	return names

func off_duty_contact(actor: String, site: String) -> bool:
	if not story_available(): return false
	if ordinary_off_duty_contact(actor,site) or actor in LocalInvestigations.authored_contacts(self,site): return true
	# An accepted case supplies its own introduction on a real shift. A
	# separate story (such as attending Odette's set) keeps its own gates.
	return LocalInvestigations.topics(self,actor,site).any(func(topic): return topic.action in ["account","supplement","amend","report","after"])

func ordinary_off_duty_contact(actor: String, site: String) -> bool:
	if opening_companion_contact(actor,site): return patron_available(actor)
	if actor not in OFF_DUTY_CONTACTS.get(site,[]) and NightRoster.Weekly.post(self,actor,apartment().night) != site:
		# A public fixture can book someone outside their weekly rota. While
		# the table is open for conversation, a real case topic still applies.
		if LocalInvestigations.topics(self,actor,site).is_empty(): return false
	if site == "cellar" and actor in ["Nell","Alice Dyer","Elias Vane"]: return CellarLife.contact(self,actor)
	if actor == "Beatrice Pike" and site == "cellar": return CellarLife.supper_contact(self)
	if actor == "Len" and circuit_file().people.get(actor,{}).get("status") != "alive": return false
	if site == "casino" or (site == "penthouse" and actor == "Sylvia Crane"):
		return Ninth.active(self) and patron_available(actor) and at_night_post(actor,site)

	if actor == "Elias Vane" and site == "salon" and Ninth.active(self): return patron_available(actor) and at_night_post(actor,site)
	if actor in ["Elias Vane","Ruth Dyer"] and not circuit_file().get("vane",{}).has("fate"): return false
	if actor == "Odette Bell" and not Overseas.book(self).has("heard_set"): return false
	return patron_available(actor,backstories.ids.get(actor,"")) and at_night_post(actor,site)

func public_seat_wait() -> String:
	var attendance := match_attendance_conflict()
	if not attendance.is_empty(): return attendance + " Rest at home and return on an open evening."
	if state.result.is_empty() and not match_in_progress(): return public_daily_wait(state.level)
	return ""

func match_attendance_conflict() -> String:
	if not story_available() or not state.get("awaiting_seat",false) or not state.result.is_empty() or match_in_progress():
		return ""
	var posts := NightRoster.sightings(self)
	var site: String = venue().id
	for rival in state.players.slice(1):
		if not Social.refuses(self,rival.name) and posts.get(rival.name,site) != site:
			return NightRoster.conflict(self,rival.name,site)
	return ""

func substitute_hostile_opponents() -> void:
	if not story_available() or state.get("practice",false) or not state.result.is_empty() or not state.last.is_empty(): return
	var reserved: Array = state.players.map(func(seat): return seat.name)
	var site: String = venue().id
	var reserves := ["Ada Finch","Rose Mercer","Wes Halden"]
	var crew: Dictionary = staff.roster[site]
	var names: Array = chapter().roster.map(func(actor): return actor.name)
	names.append_array([crew.bar,crew.server])
	names.append_array(reserves)
	for seat in state.players.slice(1):
		if not Social.refuses(self,seat.name): continue
		var previous: String = seat.name
		var available := names.filter(func(actor):
			return actor not in reserved and not Social.refuses(self,actor) and patron_available(actor,backstories.ids.get(actor,"")) and NightRoster.conflict(self,actor,site).is_empty()
		)
		if available.is_empty(): available = reserves.filter(func(actor): return actor not in reserved)
		var replacement: String = available.front()
		reserved.append(replacement)
		seat.name = replacement
		seat.skill = Opponent.base_skill(custom_opponent(replacement))
		seat.previously_beaten = TableReactions.victories(self).has(replacement)
		seat.refused_by = previous
		seat.tell = "The steward seated %s in %s’s place. The fixture and house rules are unchanged." % [replacement,previous]
		state.get_or_add("withdrawals",{})[previous] = replacement
	if state.has("withdrawals"):
		state.players = state.players.duplicate()
		attach_rivals()

func friendly_tables() -> Array:
	var tables := []
	if not cleared_venue() or not state.get("awaiting_seat",false) or match_in_progress() or fatigued() or state.has("victory_reward") or state.has("film_resume"):
		return tables
	var site: String = venue().id
	if membership_due(site) > 0: return tables
	var present := floor_patrons().filter(func(npc): return not Social.refuses(self,npc.name) and NightRoster.busy(self,npc.name,site).is_empty())
	for npc in present:
		tables.append({"title":venue().name,"rules":"Royal" if state.level % 4 == 0 else "Classic","npc":npc,"public":true})
	var district := Circuit.district(site)
	var annex := Circuit.ANNEXES.has(site)
	var local := local_qualification(site) if annex else circuit_room(district)
	var members: Array = Visitors.PRIVATE_MEMBERS[site]
	if local.invited:
		var title: String = Circuit.ANNEXES[site][0] if annex else Circuit.ROOMS[district][0]
		for member in present.filter(func(npc): return npc.get("id","") in members):
			var choice := {"title":title,"rules":"Classic","npc":member,"room":district,"deals":3}
			if annex: choice.annex = site
			tables.append(choice)
	for variant in apartment().get("variant_wins",{}):
		if not Evenings.INVITES.has(variant) or Evenings.venue_level(self,variant) != state.level or not Evenings.unavailable(self,variant,true,false).is_empty(): continue
		var host_id := Evenings.host_id(self,variant)
		for member in present:
			var member_id: String = member.get("id","")
			if member_id == host_id or member_id in members:
				tables.append({"title":Evenings.INVITES[variant][2],"rules":variant,"npc":member})
	return tables

func join_friendly(index: int) -> bool:
	var choices := friendly_tables()
	if index < 0 or index >= choices.size(): return false
	return open_friendly(choices[index])

func asylum_friendly_host() -> Dictionary:
	if not Asylum.invited(self) or not story_available() or fatigued() or state.has("victory_reward") or state.has("film_resume"): return {}
	if is_guest_duel() or not Asylum.owner_present(self): return {}
	var owner := Asylum.on_duty(self)
	var host: Dictionary = guests.cast[owner]
	return host if patron_available(host.name,owner) and not Social.refuses(self,host.name) else {}

func join_asylum_friendly() -> bool:
	var host := asylum_friendly_host()
	if host.is_empty(): return false
	return open_friendly({"title":"The Asylum · Private gallery","rules":"Classic","npc":host,"asylum":Asylum.on_duty(self)})

func open_friendly(choice: Dictionary) -> bool:
	if not choice.has("asylum") and membership_due(venue().id) > 0: return false
	if Social.refuses(self,choice.npc.name) or save() != OK: return false
	var paused := state
	var duel := {"friendly":choice,"paused":paused,"stake":0,"local_entry":not choice.has("asylum"),"round":1}
	if choice.has("asylum"):
		duel.asylum = choice.asylum
		duel.from_home = true
	if choice.rules not in ["Classic","Royal"]: duel.variant = choice.rules
	state = {"color":paused.color,"level":paused.level,"dealer":1,"sweep_scoring":true,
		"varied_route":paused.get("varied_route",false),"route_prefix":paused.get("route_prefix",0),
		"visitor_duel":duel,"totals":[0,0],"goal":Rules.PRESETS[choice.rules][1].get("goal",21)}
	start_table()
	return true

func duel_opponent() -> Dictionary:
	return side_opponent(state.visitor_duel)

func side_opponent(duel: Dictionary) -> Dictionary:
	if duel.has("friendly"): return duel.friendly.npc
	if duel.has("town"): return Town.opponent(self,duel.town)
	if duel.has("asylum"): return guests.cast[duel.asylum]
	if duel.has("challenge"): return private_games.opponent(self, duel.challenge)
	if duel.has("guest"):
		return guests.cast[duel.guest]
	if duel.has("tide"):
		return Tide.opponent(self,duel)
	if not duel.has("room"):
		return visitors.npc(duel.id)
	var host := visitors.npc(duel.id)
	var district_final: bool = duel.get("restricted",false) and not duel.has("annex")
	if district_final and duel.room == 4 and circuit_file().has("nell_qualifier"):
		var greetings := {"independent":"Paid my own way. You remember the fare?", "conditional":"Read the small print. This one I chose myself.", "sponsored":"Look who they put in the blank."}
		host = {"name":"Nell", "trait":"sweeper", "personality":"Plays for a clear table", "dialogue":["One spade was enough last time.", greetings[circuit_file().nell_qualifier], "Leave me a pair and I’ll show you."]}
	elif district_final and duel.room == 1 and vane_record().has("1"):
		var greeting := "I have the other half of Bell’s carbon." if vane_record()["1"] == "share" else "Just the two of us this time. Nobody to read the result aloud."
		host = {"name":"Elias Vane", "trait":"builder", "personality":"Builds early and holds the capturing rank",
			"dialogue":["My father buys the tickets. I play the hand.", greeting, "You saw the build. Did you see what I kept?"]}
	elif district_final and duel.room == 6 and circuit_file().people.get("Len", {}).get("status") == "alive":
		var recall := settlement_recollection("len")
		host = {"name": "Len", "trait": "collector", "personality": "Counts every captured card",
			"dialogue": ["Two knuckles to the felt. Nell taught you that?", recall if recall != "" else "I used to sit behind the scorer. I always wanted this chair.", "A fish for the sweep. The chips are on me."]}
	var entrant := persona_name() if not persona_id().is_empty() else ""
	if duel.get("perspective",-1) >= 0: entrant = Circuit.PERSPECTIVES[duel.room][0]
	var site: String = duel.get("annex",duel.get("local_qualifier",Circuit.DISTRICTS[duel.room][0]))
	if host.name != entrant and not Social.refuses(self,host.name) and NightRoster.conflict(self,host.name,site).is_empty(): return host
	for id in Visitors.PRIVATE_MEMBERS[site]:
		var deputy := visitors.npc(id)
		if deputy.name != entrant and patron_available(deputy.name,id) and not Social.refuses(self,deputy.name) and NightRoster.conflict(self,deputy.name,site).is_empty(): return deputy
	var crew: Dictionary = staff.roster[site]
	var dealer := "Wes Halden"
	for candidate: String in [crew.bar,crew.server,"Ada Finch","Rose Mercer"]:
		if candidate != entrant and not Social.refuses(self,candidate) and NightRoster.conflict(self,candidate,site).is_empty():
			dealer = candidate
			break
	return {"name":dealer,"trait":"collector","personality":"Keeps the official count.",
		"dialogue":["Your cut.","I’ll keep the house seat tonight.","Let’s check the tally."]}

func count_at(level: int) -> int:
	return campaign_roster(level).size()

func campaign_roster(level: int) -> Array:
	if Ladder.fixture_active(self): return Ladder.roster(self)
	if level % 4 == 0 or state.get("title_level", 0) == level:
		return [boss_at(level)]
	var chapter_entry := chapter_at(level)
	var base: Array = chapter_entry.roster
	var shift := maxi(0, chapter_entry.venues.find(venue_at(level))) if state.get("varied_route", false) else 0
	var count: int = Bosses.SEATS[venue_at(level).id]
	var roster := []
	for index in range(count):
		var rival: Dictionary = base[(index + shift) % base.size()]
		if backstories.ids.get(rival.name, "") != persona_id():
			roster.append(rival)
	if roster.is_empty():
		roster.append(base[(1 + shift) % base.size()])
	if state.get("runoff_level",0) == level:
		for rival in roster:
			if rival.name == state.get("runoff_opponent",""):
				return [rival]
	return roster

func boss_loadout() -> Dictionary:
	return state.get("boss_loadout", {})

func passive() -> Dictionary:
	return state.get("passive", {})

func agenda() -> Dictionary:
	var definition: Array = Variety.AGENDAS[state.color]
	var key: String = chapter().name
	var collection := progress(state.color)
	var record: Dictionary = collection.agendas.get_or_add(key, {"count": 0})
	@warning_ignore("integer_division")
	var chapter_index: int = (state.level - 1) / 4
	return {"title": definition[0], "goal": definition[1] % definition[2],
		"arc": Variety.ARCS[state.color][chapter_index], "count": record.count, "target": definition[2]}

func advance_agenda(move: Dictionary, context: Dictionary) -> void:
	var goal := agenda()
	if goal.count >= goal.target or not Variety.agenda_met(state.color, move, context):
		return
	var collection := progress(state.color)
	var record: Dictionary = collection.agendas[chapter().name]
	record.count += 1
	if record.count == goal.target:
		change_credits(credit_reward(5))
		collection.rebinds += 1
		collection.study += 1
		state.notice = goal.title + " complete · +%d credits, one transmutation, and one study level" % credit_reward(5)

func champion_move_skill(level: int) -> float:
	return lerpf(.52,.92,clampf(float(level-1)/(LEVELS-1),0,1))

func attach_rivals() -> void:
	if is_classic():
		return
	var collection := progress(state.color)
	for rival in state.players.slice(1):
		var ability := Opponent.base_skill(rival)
		if not is_guest_duel() and not state.get("practice",false):
			var champion := champion_move_skill(state.level)
			var experience := (champion-.52)*.35
			ability = champion if rival.has("boss_id") else minf(champion-.06,ability*.85+.05+experience)
		rival.opponent_skill = clampf(ability + Social.Speech.npc_stat(rival.name,"skill_adjustment",0.0),0,1)
		var record := Memory.memory(collection, rival.name)
		var history: Dictionary = profile.get("boss_history", {}).get(rival.get("boss_id", ""), {})
		if not record.get("legacy_seen", false):
			var earlier := history.keys().filter(func(color_id): return color_id != state.color)
			if not earlier.is_empty():
				var legacy: Dictionary = history[earlier.back()]
				if record.noticed == 0 and record.last_choice.is_empty():
					record.affinity = clampi(legacy.affinity, -3, 3)
					record.builds = mini(legacy.builds, 4)
					record.sweeps = mini(legacy.sweeps, 4)
				record.past_boss_color = earlier.back()
				record.legacy_seen = true
		backstories.impression(profile, backstories.ids.get(rival.name, ""), record, "affinity")
		rival.memory = record

func shift_rival(name: String, amount: int) -> void:
	Memory.change(progress(state.color), name, amount)
	if story_available() and amount < 0:
		for rival in state.players.slice(1):
			if rival.name == name:
				add_agitation(rival, -amount * 2)
	attach_rivals()

func boss() -> Dictionary:
	if Ladder.fixture_active(self):
		return boss_at(state.level) if state.ladder_fixture.kind == "boss" and not Ladder.at_asylum(self) else {}
	return boss_at(state.level) if not is_classic() and not is_guest_duel() and (state.level % 4 == 0 or state.get("title_level", 0) == state.level) else {}

func boss_at(level: int, route := {}) -> Dictionary:
	if Ladder.active(self) and not is_classic(): return Ladder.venue_at(self,level).get("champion",chapter_at(level).boss)
	if route.is_empty(): route = state
	if level == LEVELS and route.has("settlement_rival"):
		return route.settlement_rival
	var chapter_entry := chapter_at(level)
	var original: Dictionary = venue_on_route(level,route).get("champion", chapter_entry.boss)
	if level == LEVELS and not is_classic() and route.has("color"):
		var file: Dictionary = profile.colors.get(route.color,{}).get("circuit_file", {})
		var hearing: Dictionary = file.get("interviews", {})
		var challenger := "June" if hearing.get("3", true) == false else "Vale" if file.get("kitchen_promise") == "kept" else ""
		if file.get("vane", {}).get("fate") == "claimant":
			challenger = "Elias Vane"
		if not challenger.is_empty() and challenger.to_lower() != persona_id():
			var finalist := original.duplicate()
			finalist.name = challenger
			finalist.style = "builder" if challenger == "Elias Vane" else "controller" if challenger == "June" else "suit"
			finalist.tell = "Announces builds early and guards the capturing rank" if challenger == "Elias Vane" else "Keeps control of the table" if challenger == "June" else "Counts every spade"
			return finalist
	if backstories.ids.get(original.name, "") != persona_id():
		return original
	var deputy: Dictionary = chapter_entry.roster[0]
	var alternate := original.duplicate()
	alternate.name = deputy.name
	alternate.style = deputy.style
	alternate.tell = deputy.tell
	if alternate.has("introduction"):
		alternate.introduction = "%s asked me to defend the title when you took the other chair. Same house rule." % original.name
	return alternate

func target() -> int:
	if is_classic():
		return state.get("goal", 21)
	return base_target() + state.get("unsupported_target",0) + state.get("boss_pressure", 0) - state.get("qualifying_allowance", 0)

func violet_runoff_available() -> bool:
	if state.color != "violet" or venue().id not in ["speakeasy","casino"] or state.count <= 1:
		return false
	var attempts: Dictionary = progress("violet").get("campaign_attempts",{}).get(str(state.level),{})
	return int(attempts.get("losses",0)) >= 2

func late_retry_venue() -> bool:
	return Ninth.active(self) and venue().id in ["casino","penthouse","vault"] and state.level > progress(state.color).cleared

func close_finish_allowance(marks: int) -> float:
	if late_retry_venue():
		return .20 if marks >= 4 else .16 if marks >= 2 else .08 if marks == 1 else 0.0
	if state.level >= 9 and marks >= 4: return .16
	return .08 if marks >= 2 else 0.0

func runoff_score() -> int:
	return ceili(1.25 * target())

func base_target() -> int:
	if Ladder.fixture_active(self): return int(state.ladder_fixture.target)
	var seats_factor: float = [1.0, .67, .49][state.count - 1]
	var route_factor := .90 if state.level == LEVELS and state.color == "blue" else 1.0
	return roundi(chapter().targets[(state.level - 1) % 4] * seats_factor * route_factor)

func guided_opening() -> bool:
	return state.get("practice", false) or (profile.get("guided", false) and not is_classic() and not is_guest_duel() and state.color == "red" and state.level == 1 and not state.has("title_level") and progress("red").cleared == 0)

const OpeningDraw = preload("res://scripts/opening_draw.gd")

func needs_opening_draw() -> bool:
	return state.has("opening_draw") and state.last.is_empty() and state.result.is_empty() and not state.get("awaiting_seat",false)

func complete_opening_draw() -> void:
	var draw: Dictionary = state.get("opening_draw",{})
	if draw.is_empty() or draw.winner < 0: return
	var first: int = draw.winner
	var count: int = state.players.size()
	var old_first: int = (state.dealer + 1) % count
	var hands: Array = state.players.map(func(seat): return seat.hand)
	if not is_classic():
		var variants: Dictionary = color(state.color).variants
		for card in hands[0]:
			state.bank -= int(variants.get(card.get("variant",""),{}).get("arrival",0))
	for seat in state.players:
		seat.hand = hands[posmod(seat.seat-first+old_first,count)]
		seat.erase("landing")
	if not is_classic():
		var variants: Dictionary = color(state.color).variants
		for card in state.players[0].hand:
			state.bank += int(variants.get(card.get("variant",""),{}).get("arrival",0))
	state.turn = first
	state.packet_starter = first
	state.deal_starter = first
	state.dealer = posmod(first-1,count)
	state.erase("opening_draw")
	call_lift()

func next_deal_starter() -> void:
	var count: int = state.players.size()
	var previous: int = state.get("deal_starter", (state.dealer+1)%count)
	state.dealer = previous
	if state.has("deal_starter"): state.deal_starter = (previous+1)%count

func start_table(continuing_match := false) -> void:
	var card_count_title := Ladder.card_count_title(self)
	state.erase("awaiting_seat")
	state.erase("withdrawals")
	state.erase("attempt_filed")
	state.erase("result_night")
	state.erase("return_after_loss")
	state.erase("post_result_floor")
	state.erase("post_private_result")
	state.erase("career_result_page")
	state.erase("forfeit_destination")
	state.erase("venue_seated")
	state.erase("left_match")
	state.erase("forfeited")
	state.erase("claim_from_tally")
	if continuing_match:
		# A fresh deal replenishes the chatter budget, but the players have met.
		state.table_open_spoken = true
		var pace: Dictionary = state.get("table_speech_pace",{})
		state.table_speech_pace = {"quiet_plays":pace.get("quiet_plays",0),"last_seat":pace.get("last_seat",0)}
	else:
		state.erase("table_open_spoken")
		state.erase("table_speech_pace")
		if tournament_series().is_empty(): state.erase("table_recent_lines")
		state.erase("table_outlook_spoken")
	state.erase("table_close_lines")
	state.erase("qualifier_credit")
	if state.get("qualifier_credit_level",0) == state.level and not state.has("title_level") and state.has("next_qualifier_credit"):
		state.qualifier_credit = state.next_qualifier_credit
	state.erase("next_qualifier_credit")
	state.erase("requests_closed")
	state.erase("acknowledged_calls")
	state.erase("deck_trait")
	state.erase("preparation_paid")
	state.erase("preparation_suits")
	state.erase("unsupported_target")
	state.erase("study_at_table")
	state.erase("alternate_cut")
	state.erase("first_place")
	state.erase("close_finish")
	state.erase("title_notice")
	if state.get("runoff_level",0) != state.level or state.has("title_level"):
		state.erase("runoff_level")
		state.erase("runoff_opponent")
	if state.get("runner_up_level",0) != state.level:
		state.erase("runner_up_level")
		state.erase("runner_up_finishes")
		state.erase("runoff_offer")
	if state.get("title_level", 0) != state.level:
		state.erase("qualifier_summary")
		state.erase("title_level")
		state.erase("qualifier_purse")
	Evenings.apply_rules(state)
	state.erase("entry_greeting")
	state.erase("wire_play")
	state.erase("voucher_move")
	state.erase("settlement_rival")
	if state.level == LEVELS and story_available():
		state.settlement_rival = boss_at(LEVELS).duplicate()
	if not is_classic():
		state.count = 1 if is_guest_duel() else count_at(state.level)
		state.dealer %= state.count + 1
		state.qualifying_allowance = 0
		if story_available() and not state.get("practice",false) and state.level >= 5 and state.level > progress(state.color).cleared:
			var missing := 2 - district_backing()
			var rate := 0.04 if state.level < 9 else 0.06
			state.unsupported_target = roundi(base_target() * rate * missing)
		if not is_guest_duel():
			var marks: int = progress(state.color).get("close_finishes",{}).get(str(state.level),0)
			state.qualifying_allowance = roundi(base_target() * close_finish_allowance(marks))
	state.social_turns = 0
	state.coach_turn = 0
	state.agitation = {}
	var roster := custom_roster() if is_classic() else [] if is_guest_duel() else campaign_roster(state.level)
	state.players = [{"seat": 0, "name": state.quick_player.get("player_name","You") if is_classic() else persona_name()}]
	if is_guest_duel() and state.visitor_duel.get("perspective", -1) >= 0:
		state.players[0].name = Circuit.PERSPECTIVES[state.visitor_duel.room][0]
	for index in range(state.count):
		var seat: Dictionary = {} if is_guest_duel() else roster[index].duplicate()
		if is_guest_duel():
			var guest: Dictionary = duel_opponent()
			seat = {"name": guest.name, "style": guest.trait, "tell": guest.personality}
			var established := custom_opponent(guest.name)
			if established.has("skill"): seat.skill = established.skill
		if not boss().is_empty():
			seat.merge({"boss_id": boss().id, "boss_color": Ladder.STARTER_DECK if card_count_title else state.color, "boss_streak": 0})
		if TableReactions.personal_table(self): seat.previously_beaten = TableReactions.victories(self).has(seat.name)
		seat["seat"] = index + 1
		state.players.append(seat)
		if is_classic() and not state.get("practice",false):
			for other in range(seat.seat): TableReactions.custom_relationship(self,seat.seat,other)
	for player in state.players:
		player.merge({"pile": [], "sweeps": 0, "points": 0, "last": "", "house": state.get("house", {})}, true)
		if partnerships():
			player.team = player.seat % 2
	state.garment_use = "" if is_classic() or is_guest_duel() or card_count_title else Wardrobe.effect(self)
	var loadout: Dictionary = state.get("custom_pack",{})
	state.deck = Rules.shuffled_deck(loadout.get("equipped",{}) if is_classic() or is_guest_duel() else progress(state.color).equipped)
	if is_classic() and not loadout.is_empty():
		for card in state.deck:
			if card.has("variant"): card.tier = loadout.tiers.get(card.variant,0)
	if not is_classic() and not is_guest_duel():
		var tiers: Dictionary = Changes.ledger(progress(state.color)).tiers
		for card in state.deck:
			if card.has("variant"):
				card.tier = tiers.get(card.variant,0)

	if state.get("house", {}).get("short_deck", false):
		state.deck = state.deck.filter(func(card): return card.rank <= 10)
	var extra := 0
	if is_classic(): extra = loadout.get("jokers",0)
	elif not card_count_title and not state.get("practice",false) and not friendly_match(): extra = joker_count(state.color)
	state.stock_jokers = extra
	if extra:
		for serial in range(extra):
			state.deck.append({"joker":true,"suit":"♠","rank":10,"id":"joker-"+str(serial+1)})
		state.deck.shuffle()
	if state.has("house"): state.house.joker_count = extra
	state.boss_loadout = {}
	state.boss_pressure = 0
	var used_order := continuing_match and regular_drink_limit_reached()
	state.drinks = drinks.new_match()
	if used_order: state.drinks.prior_order = true
	var keepsake: String = Collectibles.account(profile).equipped
	state.loot_item = "" if is_classic() or is_guest_duel() or loot.item(keepsake).is_empty() else keepsake
	state.loot_used = false
	state.loot_armed = false
	state.loot_reveal = {}
	state.erase("victory_reward")
	state.replay_payout = false
	state.standings = []
	state.erase("score_slips")
	state.erase("lead_capture")
	state.erase("signature_example")
	state.erase("chest_receipt")
	state.tally_seen = false
	state.erase("match_summary_seen")
	state.capture_purse = 0
	state.drink_purse = 0
	state.placement_credits = 0
	state.stake_paid = 0
	state.signature_awarded = ""
	state.debt_paid = 0
	state.briefing_seen = false
	state.chapter_story_seen = false
	state.new_story_clear = false
	state.introductions = []
	state.item = Items.new_deal()
	if not signature_item().is_empty():
		for card in state.deck:
			if card.id == signature_item().slot:
				card["deal_item"] = state.color
				break
	if not boss().is_empty():
		@warning_ignore("integer_division")
		var stage: int = (state.level - 1) / 4
		state.boss_loadout = Bosses.boss_prints(boss().id, state.color, stage)
		var mark := "boss_foil" if card_count_title else "boss_print"
		for card in state.deck:
			if state.boss_loadout.has(card.id):
				card[mark] = state.boss_loadout[card.id]
	if state.get("practice",false):
		# Only practice can guarantee the lesson's sum capture. Career coaching
		# suggests plays from the same shuffle used by every ranked fixture.
		var opening := ["♣3", "♦5", "♠9", "♦3", "♥8", "♠3", "♥3", "♣6", "♣9", "♣11", "♣12", "♣13"]
		var arranged := []
		for id in opening:
			var index: int = state.deck.find_custom(func(card): return card.id == id)
			arranged.append(state.deck.pop_at(index))
		state.deck = arranged + state.deck
	state.table = state.deck.slice(0, 4)
	for i in state.table.size():
		if Rules.joker_free(state.table[i]): state.table[i] = Rules.joker_table_face(state.table[i],state.get("house",{}))
	state.deck = state.deck.slice(4)
	state.turn = (state.dealer + 1) % state.players.size()
	state.erase("opening_draw")
	if continuing_match and state.has("deal_starter"):
		state.packet_starter = state.turn
	elif not continuing_match:
		state.erase("packet_starter")
		state.erase("deal_starter")
		# Tutorial choreography and authored puzzle hands have a prescribed opening.
		if not state.get("practice",false): state.opening_draw = OpeningDraw.begin(state.players.size())

	state.merge({"last_capture": -1, "result": "", "score": 0, "streak": 0, "previous_rank": 0,
		"previous_suit": "", "unlocked": [], "next_color": "", "last": "", "combo": "", "notice": "",
		"previous_move": "", "last_rival": "", "captures": 0, "bank": 0, "captured_slots": {},
		"passive": {} if is_classic() or is_guest_duel() or Ladder.at_asylum(self) or Ladder.at_tide(self) else Variety.roll(venue().id, stories.rng)}, true)
	state.erase("public_trails")
	refill()
	call_lift()
	if Ladder.fixture_active(self):
		start_campaign_drinks(progress(state.color))
	elif not is_classic() and not is_guest_duel():
		var collection := progress(state.color)
		substitute_hostile_opponents()
		attach_rivals()
		for rival in state.players.slice(1):
			rival.recalled_hand = rival.memory.get("remembered_hand",{}).duplicate(true)
		meet_rivals(true)
		prepare_event()
		prepare_table_encounter()
		start_campaign_drinks(collection)
	if not Ladder.active(self): guests.schedule(self)
	if is_guest_duel():
		state.dialogue = state.players[1].name + " · “" + duel_opponent().dialogue[1] + "”"
	elif state.introductions.is_empty():
		announce(state.players[1].name, "arrival")

func call_lift() -> void:
	var seat: Dictionary = state.players[1]
	if state.turn == 0 and seat.get("boss_id","") == "penthouse-title":
		Bosses.call_landing(seat,state.table)

func signature_item() -> Dictionary:
	if is_classic() or is_guest_duel() or Ladder.card_count_title(self):
		return {}
	if Ladder.active(self):
		return Ladder.deck_keepsake(self,state.color) if state.get("loot_item","").is_empty() else {}
	if progress(state.color).cleared < 4:
		return {}
	return Items.SIGNATURES.get(state.color, {})

func table_item() -> Dictionary:
	if not state.has("item"):
		state.item = Items.new_deal()
	return state.item

func item_access() -> String:
	var signature := signature_item()
	if signature.is_empty():
		return "Campaign item only"
	if not state.result.is_empty():
		return "The match is over"
	var item := table_item()
	if item.used:
		return "Already used this deal"
	if state.turn != 0:
		return "Use it on your turn"
	if not item.claimed and not state.players[0].hand.any(func(card): return card.has("deal_item")):
		return "Find the marked card in your hand or capture it"
	return ""

func use_item() -> bool:
	if not item_access().is_empty():
		return false
	var item := table_item()
	var signature := signature_item()
	item.claimed = true
	item.used = true
	item.notice = signature.name + " used"
	match signature.kind:
		"voucher":
			item.orders = maxi(0, 2 - personal_orders())
			item.notice = signature.name + " · %d subsidised orders left" % item.orders
		"guard":
			if not boss().is_empty():
				item.guard = 30
				item.notice = "House Insurance · 30 pressure covered"
			else:
				item.armed = true
		_:
			item.armed = true
	return true

func claim_item(move: Dictionary) -> void:
	if table_item().claimed or signature_item().is_empty():
		return
	if ([move.card] + Rules.cards_in(move.items)).any(func(card): return card.has("deal_item")):
		table_item().claimed = true
		table_item().notice = "Claimed " + signature_item().name

func personal_orders() -> int:
	return drink_state().servings.filter(func(glass): return glass.source != "Drinks voucher" and (glass.get("order", false) or glass.source == "Your order")).size()

const DRINK_LIMIT := "Drink limit reached for this match."

func regular_drink_limit_reached() -> bool:
	var service := drink_state()
	return service.get("prior_order", false) or service.servings.any(func(glass):
		return ((glass.status != "pending" and not Ladder.active(self)) or glass.get("order", false)
			or glass.get("house_tab", false) or glass.source == "Your order"))

func has_drink_chit() -> bool:
	return not signature_item().is_empty() and table_item().orders > 0

func voucher_covers(drink: Dictionary) -> bool:
	return has_drink_chit() and Items.covers(state.color, drink)

func drink_delay(drink: Dictionary, use_voucher := false) -> int:
	if Ladder.fixture_active(self) and (int(drink.duration) == 1 or drink.effect in DrinkService.TIMED_EFFECTS):
		return 0
	if story_available() or Ladder.fixture_active(self):
		if drink.id in ["soda","coffee"]: return 0
		# Local score drinks are ready at the rail on the final hand.
		if state.deck.is_empty() and drinks.available(venue().id,drink) and drink.effect in DrinkService.SCORING_EFFECTS:
			return 0
	return maxi(1, int(drink.delay) - 1) if not use_voucher and voucher_covers(drink) and state.color == "green" else int(drink.delay)

func drink_duration(drink: Dictionary, use_voucher := false) -> int:
	var rounds := DrinkService.campaign_order_duration(drink) if Ladder.fixture_active(self) else int(drink.duration)
	return rounds + int(not use_voucher and voucher_covers(drink) and state.color == "white")

func drink_state() -> Dictionary:
	if not state.has("drinks"):
		state.drinks = drinks.new_match()
	return state.drinks

func qualifier_drinks_active() -> bool:
	return Ladder.fixture_active(self) and Ladder.is_qualifier(state.ladder_fixture)

func drink_score_active() -> bool:
	return qualifier_drinks_active() or (Ladder.fixture_active(self)
		and state.ladder_fixture.kind == "exhibition" and Ladder.complete(self))

func qualifier_drink_multiplier(service: Dictionary) -> float:
	return drinks.served_score_multiplier(service) if drink_score_active() else 1.0

func drink_cost(drink: Dictionary) -> int:
	if is_classic():
		return 0
	var price: int = drink.cost
	var duration := drink_duration(drink)
	var usable := clampi(remaining_drink_turns() - drink_delay(drink), 1, duration)
	# The house charges for the turns it can serve, with a two-credit minimum.
	if usable < duration:
		price = mini(price, maxi(2, ceili(float(price) * usable / duration)))
	return maxi(0, price - int(state.get("garment_use","") == "bar") - (10 if voucher_covers(drink) else 0))

func drink_vouchers() -> int:
	return int(profile.get("drink_vouchers", 0))

func can_use_drink_voucher() -> bool:
	return drink_vouchers() > 0 and not is_classic() and not state.get("practice", false)

func voucher_quest_available(id: String) -> bool:
	return id in DRINK_VOUCHER_QUESTS and not id in profile.get("drink_voucher_quests", [])

func drinks_enabled() -> bool:
	var duel: Dictionary = state.get("visitor_duel",{})
	if duel.has("friendly") or duel.has("challenge") or duel.has("asylum") or duel.has("town"): return false
	return not is_classic() or state.get("house",{}).get("drinks",true)

func service_profile() -> Dictionary:
	if not is_classic(): return profile
	if not state.has("quick_service"):
		var source := {"colors":profile.colors}
		state.quick_service = {"colors":{}, "drink_stats":profile.get("drink_stats",drinks.stats(source)).duplicate(true)}
	return state.quick_service

func can_order_drink(id: String, use_voucher := false) -> String:
	if not drinks_enabled(): return "Drinks are off for this match"
	if not drinks.index.has(id):
		return "Unknown drink"
	var drink: Dictionary = drinks.index[id]
	if use_voucher and not can_use_drink_voucher():
		return "No drinks voucher available"
	if not use_voucher and not drinks.available(venue().id, drink):
		return "Not served here"
	if not use_voucher and not drinks.unlocked(service_profile(), drink):
		return drinks.requirement(service_profile(), drink)
	if not state.result.is_empty():
		return "The match is over"
	if state.get("awaiting_seat",false):
		return "Take your seat to order"
	if not use_voucher and not voucher_covers(drink) and regular_drink_limit_reached():
		return DRINK_LIMIT
	if state.turn != 0:
		return "Order on your turn"
	if remaining_drink_turns() <= drink_delay(drink, use_voucher):
		return "Not enough rounds left for service"
	if not use_voucher and not is_classic() and credits_available() < drink_cost(drink):
		return "Not enough credits"
	return ""

func order_drink(id: String, use_voucher := false) -> bool:
	if not can_order_drink(id, use_voucher).is_empty():
		return false
	var drink: Dictionary = drinks.index[id]
	var covered := not use_voucher and voucher_covers(drink)
	var delay := drink_delay(drink, use_voucher)
	var extra := drink_duration(drink, use_voucher) - int(drink.duration)
	var paid := 0 if use_voucher or is_classic() else drink_cost(drink)
	if Ladder.fixture_active(self) and (paid > 0 or use_voucher):
		var purchases: Dictionary = Ladder.drink_history(self).purchases
		var first_purchase := paid > 0 and drinks.is_house_drink(id) and not purchases.has(id)
		if first_purchase: purchases[id] = true
		if checkpoint_drink_history(paid,use_voucher) != OK:
			if first_purchase: purchases.erase(id)
			return false
	if use_voucher:
		profile.drink_vouchers = drink_vouchers() - 1
	elif not is_classic():
		change_credits(-paid)
	var source: String = signature_item().name if covered else "Your order"
	drinks.add(drink_state(), id, "Drinks voucher" if use_voucher else source, delay, true, extra)
	if not signature_item().is_empty() and table_item().orders > 0:
		table_item().orders = maxi(0, 2 - personal_orders())
		table_item().notice = "%d subsidised orders left" % table_item().orders
	if delay == 0:
		drinks.serve(drink_state(),service_profile())
		update_drink_tactics()
	else:
		drink_state().notice = drink.name + (" ordered on the voucher" if covered or use_voucher else " ordered")
	return true

func checkpoint_drink_history(paid := 0, used_voucher := false) -> Error:
	# File only purchases and sobriety against the last between-match checkpoint.
	# The hand and other live effects must never become resumable.
	if storage.checkpoint_path != save_path or not storage.baseline.has("ladder"): return ERR_UNAVAILABLE
	var checkpoint: Dictionary = storage.baseline.duplicate(true)
	if paid > int(checkpoint.ladder.credits) or (used_voucher and int(checkpoint.get("drink_vouchers",0)) < 1):
		return ERR_UNAVAILABLE
	checkpoint.ladder.drink_history = Ladder.drink_history(self).duplicate(true)
	checkpoint.ladder.credits = int(checkpoint.ladder.credits)-paid
	if used_voucher: checkpoint.drink_vouchers = int(checkpoint.get("drink_vouchers",0))-1
	if checkpoint.has("personas"):
		checkpoint.personas.runs = profile.get("personas",{}).get("runs",{})
	var error := storage.store(save_path,checkpoint,false)
	if error == OK: honours.sync_career_account(self,checkpoint)
	return error

func note_consumed_drinks() -> void:
	if not Ladder.fixture_active(self) or Ladder.complete(self): return
	var history := Ladder.drink_history(self)
	if not history.from_start or int(history.consumed) == DrinkService.Consumption.ALCOHOLIC: return
	var consumed: int = DrinkService.Consumption.NONE
	for glass: Dictionary in drink_state().servings:
		if glass.status == "live":
			consumed = maxi(consumed,DrinkService.Consumption.ALCOHOLIC if DrinkService.alcoholic(drinks.index[glass.id]) else DrinkService.Consumption.ALCOHOL_FREE)
	if consumed > int(history.consumed):
		history.consumed = consumed
		if checkpoint_drink_history() != OK: state.notice = "Drink history will be saved with the match result."

func remaining_drink_turns() -> int:
	var seats: int = state.players.size()
	if seats <= 0: return 0
	var stock: int = state.deck.size()
	var packet_size := seats * int(state.get("house",{}).get("hand_size",4))
	@warning_ignore("integer_division")
	var packets := stock / packet_size
	var first: int = state.turn if state.get("house",{}).get("draw",false) else (
		int(state.packet_starter)+packets+1 if state.has("packet_starter") else int(state.dealer)+1)
	@warning_ignore("integer_division")
	return state.players[0].hand.size() + stock / seats + int(posmod(-first,seats) < stock % seats)

func start_campaign_drinks(collection: Dictionary) -> void:
	var key := str(state.level)
	var ordered: String = state.get("ladder_bar_order","")
	state.erase("ladder_bar_order")
	if drinks.index.has(ordered):
		var order: Dictionary = drinks.index[ordered]
		var extra := drink_duration(order)-int(order.duration)
		drinks.add(drink_state(),ordered,"Your order",int(order.delay),true,extra)
	var item := equipped_collectible() if not Ladder.card_count_title(self) else {}
	if item.get("kind") == "drink":
		drinks.add(drink_state(), item.id, "Collection", 1)
	var accept_gifts := not Ladder.active(self) or bool(Ladder.drink_history(self).accept_gifts)
	if accept_gifts:
		var gifts := drinks.legacy_gifts(collection.visitors.drinks.get(key, []))
		for gift in gifts:
			drinks.add(drink_state(), gift.id, gift.source, 0)
	collection.visitors.drinks.erase(key)
	var record := drinks.stats(profile)
	record.visited[venue().id] = true
	record.venues = record.visited.size()
	var gift_rolls: Dictionary = collection.get_or_add("drink_gift_rolls", {})
	if accept_gifts and not gift_rolls.has(key):
		gift_rolls[key] = true
		if drinks.rng.randf() < .08:
			var guests := visitor_guests()
			var sender: String = staff.crew(self).bar if guests.is_empty() else str(visitors.npc(guests[0]).name)
			var gift := drinks.random_gift(profile, venue().id)
			if not gift.is_empty():
				drinks.add(drink_state(), gift, sender, 1)
	drinks.serve(drink_state(), profile)
	update_drink_tactics()

func maybe_reward_drink(source: String) -> void:
	if remaining_drink_turns() <= 1 or drinks.rng.randf() >= .26:
		return
	var gift := drinks.random_gift(profile, venue().id)
	if not gift.is_empty():
		drinks.add(drink_state(), gift, source, 1)

func update_drink_tactics() -> void:
	if Ladder.card_count_title(self): return
	var modifiers := drinks.tactics(drink_state(),is_classic() or is_guest_duel(),qualifier_drinks_active())
	var equipped := equipped_collectible()
	if equipped.get("kind") == "tactic":
		modifiers[equipped.condition] += equipped.value
	for rival in state.players.slice(1):
		rival.drink_tactics = modifiers

func visitor_guests() -> Array:
	if not story_available(): return []
	var wallet := progress(state.color)
	var address: String = venue().id
	var bookings := NightRoster.bookings(self)
	var posts := {}
	for npc in visitors.catalog:
		if bookings.has(npc.name): posts[npc.id] = bookings[npc.name]
	var present := visitors.guests(wallet, address, state.level, persona_id(), apartment().night, posts)
	# An open conversation belongs to this fixture, even if its speaker
	# would otherwise have gone home by the time the player returns.
	var key: String = state.get("event_key", str(state.level))
	var event: Dictionary = wallet.events.get(key,{})
	if key.get_slice(":",0) == str(state.level) and event.get("status","") == "pending":
		var speaker: String = event.get("speaker","")
		var id: String = backstories.ids.get(speaker,"")
		if id not in present and not visitors.npc(id).is_empty() and bookings.get(speaker,address) == address:
			present.append(id)
	return present.filter(func(id): return patron_available(visitors.npc(id).name,id))

func story_available() -> bool:
	return not Ladder.active(self) and not state.is_empty() and not is_classic() and not is_guest_duel()

func story_connections() -> Dictionary:
	var all: Dictionary = profile.get_or_add("story_connections", {})
	return all.get_or_add(persona_id(), {})

func meet_character(id: String, role: String) -> Dictionary:
	if id.is_empty():
		return {}
	var ledger := story_connections()
	var previous: Dictionary = ledger.get(id, {}).duplicate()
	var updated := previous.duplicate()
	var room := venue()
	updated.venue = room.name
	updated.role = role
	updated.table = story_table()
	if previous.get("venue", "") != room.name:
		updated.erase("place")
	ledger[id] = updated
	return previous

func inquiry() -> Dictionary:
	return progress(state.color).get_or_add("flood_inquiry", {})

func circuit_file(deck_id: String = "") -> Dictionary:
	var collection := progress(str(state.color) if deck_id.is_empty() else deck_id)
	var file: Dictionary = collection.get_or_add("circuit_file", {})
	var legacy := not file.has("people")
	file.merge({"rooms": {}, "evidence": {}, "interviews": {}, "people": {}, "endings": {}, "perspectives": {}})
	if file.get("kitchen_promise") == "kept" and file.interviews.get("3",true) == false:
		file.kitchen_promise = "broken"
	if legacy:
		var acts: Dictionary = collection.get("flood_inquiry", {})
		if acts.has("4") or acts.has("8"):
			var status := "missing"
			if acts.has("8"):
				status = "alive" if acts["8"] == "station" else "dead"
			file.people.Len = {"trust": 0, "respect": 0, "suspicion": 0, "status": status}
		if acts.has("12"):
			file.endings[acts["12"]] = true
	return file

func opening_contact() -> String:
	var route := itinerary()
	if route.get("story_revision",0) != Ninth.REVISION: return "Nell"
	var career := progress(route.color)
	var file: Dictionary = career.get("circuit_file",{})
	if file.has("opening_contact"): return file.opening_contact
	# Older cuts and careers had already set out with Nell. Preserve that
	# introduction even when the registered player is a woman.
	var prior_stake: String = file.get("first_stake",{}).get("backer","")
	if prior_stake == "kit": return "Kit"
	if int(route.level) > 1 or route.get("briefing_seen",false) or not route.get("result","").is_empty() or file.get("films",{}).has("ninth_opening") or route.get("film_resume",{}).get("key","") == "ninth_opening" or not prior_stake.is_empty() or career.get("ninth_seat",{}).get("declined_stake",false):
		return "Nell"
	if persona_id().is_empty() and not profile.has("registered_sex") and not profile.has("registry_portrait"):
		return "Nell"
	return "Kit" if Social.sex(self) == "female" else "Nell"

func first_stake_choices() -> Array[String]:
	var contact := opening_contact()
	if Ninth.active(self) and not Ninth.chapter_actor_willing(self,contact): return ["bell"]
	return [contact.to_lower(), "bell"]

func first_stake_available() -> bool:
	return story_available() and persona_id().is_empty() and state.color == "red" and state.level == 1 and state.result.is_empty() and not circuit_file().has("first_stake") and not progress(state.color).get("ninth_seat",{}).get("declined_stake",false)

func take_first_stake(backer: String) -> bool:
	if not first_stake_available() or backer not in first_stake_choices():
		return false
	var file := circuit_file()
	if Ninth.active(self): file.opening_contact = opening_contact()
	file.first_stake = {"backer": backer, "paid": false}
	circuit_person(Narrative.ENTRY_TERMS[backer].actor).trust += 1
	return true

func settle_first_stake() -> void:
	var stake: Dictionary = circuit_file().get("first_stake", {})
	if state.level != 1 or stake.is_empty() or stake.paid:
		return
	var fee: int = Narrative.ENTRY_TERMS[stake.backer].fee
	progress(state.color).credits -= fee
	stake.paid = true
	state.stake_paid = fee
	if Ninth.active(self):
		var backer: String = Narrative.ENTRY_TERMS[stake.backer].actor
		family_letter("entry_carbon_" + str(state.color),"The cashier · Entry paid","Your first purse repaid %d credits to %s. Your entry is paid in full." % [fee,backer])
	else:
		family_letter("entry_carbon_" + str(state.color),"The cashier · Your entry carbon",Narrative.ENTRY_CARBONS[stake.backer])

func resolve_nell_qualifier() -> void:
	if state.level != 3 or state.color != "red" or not persona_id().is_empty():
		return
	var file := circuit_file()
	if file.has("nell_qualifier"):
		return
	var stake: Dictionary = file.get("first_stake", {})
	var route := "sponsored"
	if stake.get("backer") == "nell" and stake.get("paid", false):
		route = "independent"
	elif file.interviews.has("0") or vane_record().get("1") == "share":
		route = "conditional"
	file.nell_qualifier = route

func vane_record() -> Dictionary:
	return circuit_file().get_or_add("vane", {})

func vane_scene_due() -> bool:
	return story_available() and state.result == "cleared" and Narrative.VANE_SCENES.has(state.level) and not vane_record().has(str(state.level)) and (state.level == 1 or vane_record().has("1")) and (state.level != 9 or vane_record().has("5"))

func record_available(level: int) -> bool:
	return story_available() and (maxi(progress(state.color).cleared, state.level - 1) >= level or (state.level == level and state.result in ["cleared","won"]))

func depositions() -> Dictionary:
	return circuit_file().get_or_add("depositions", {})

func evidence_question(level: int) -> bool:
	if not Narrative.EVIDENCE_QUESTIONS.has(level) or not record_available(level): return false
	if circuit_file().get("evidence_questions",{}).has(str(level)): return false
	if Narrative.CHAPTER_ENDINGS.has(level):
		if state.level != level or inquiry().has(str(level)) or state.result not in ["cleared","won"]: return false
	elif Narrative.VANE_SCENES.has(level):
		if vane_record().has(str(level)) or (level != 1 and not vane_record().has("1")) or (level == 9 and not vane_record().has("5")): return false
	elif depositions().has(str(level)): return false
	return statements.learned(self,Narrative.EVIDENCE_QUESTIONS[level][0])

func ask_evidence_question(level: int) -> bool:
	if not evidence_question(level): return false
	var notes: Dictionary = circuit_file().get_or_add("evidence_questions",{})
	notes[str(level)] = Narrative.EVIDENCE_QUESTIONS[level][1]
	if save() == OK: return true
	notes.erase(str(level))
	return false

func take_deposition(level: int, choice: String) -> bool:
	if Ninth.active(self): return false
	if not record_available(level) or not Narrative.DEPOSITIONS.has(level) or depositions().has(str(level)):
		return false
	var scene: Dictionary = Narrative.DEPOSITIONS[level]
	if not scene.choices.has(choice):
		return false
	depositions()[str(level)] = choice
	if level == 7:
		circuit_person("Alice Dyer").status = "alive" if choice == "ashore" else "dead"
		if vane_record().get("carbon_visit",false) or vane_record().has("keeper"):
			var kitchen := "Alice came round in the coat you lent her. She sat in your chair because the sleeves kept catching on the stove. I’ve hung the coat by the stove for you." if choice == "ashore" else "I got Alice’s shift card today. I’ve made enough stew for tomorrow too. Come and sit here if you can. We don’t have to talk about the crossing."
			family_letter("dyer_kitchen_"+str(state.color),"Ruth Dyer · Your place by the stove",kitchen)
	if level == 6:
		circuit_person("June").trust += 1 if choice == "seal" else -1
	return true

func resolve_vane(choice: String, level := 0) -> bool:
	if Ninth.active(self): return false
	if level == 0:
		level = state.level
	if (level == 5 and not vane_record().has("1")) or (level == 9 and not vane_record().has("5")):
		return false
	if not record_available(level) or not Narrative.VANE_SCENES.has(level) or vane_record().has(str(level)) or not Narrative.VANE_SCENES[level].choices.has(choice):
		return false
	var record := vane_record()
	var bond := circuit_person("Elias Vane")
	record[str(level)] = choice
	match level:
		1:
			bond.respect += 1
			bond.trust += 1 if choice == "share" else -1
			family_letter("dyer_supper_"+str(state.color),"Ruth Dyer · The late shift",Narrative.CARBON_SUPPER)
		5:
			record.carbon_visit = true
			family_letter("carbon_visit_"+str(state.color),"Elias Vane · At your door","I owe you an account of what went through Father’s hands. Ruth is coming with me. Answer us in the apartment post before the family guarantee is filed.")
			bond.trust += 1 if choice == "copy" else -1
			bond.suspicion += int(choice == "object")
		9:
			if choice == "file":
				record.fate = "independent"
			else:
				record.fate = "witness" if bond.trust > 0 else "claimant"
			settle_carbon(record)
	return true

func family_letter(key: String, heading: String, body: String) -> void:
	apartment().read.erase(key)
	Tide.note(self,key,heading,body)

func carbon_pending() -> bool:
	if not story_available() or Ninth.active(self): return false
	var record := vane_record()
	return record.has("5") and not record.has("9") and not record.has("keeper") and not record.get("visit_dismissed",false)

func entrust_carbon(keeper: String) -> bool:
	if not carbon_pending() or not Narrative.CARBON_REPLY.has(keeper): return false
	var record := vane_record()
	var bond := circuit_person("Elias Vane")
	record.keeper = keeper
	if keeper == "elias": bond.trust += 1
	if save() == OK: return true
	record.erase("keeper")
	if keeper == "elias": bond.trust -= 1
	return false

func settle_carbon(record: Dictionary) -> void:
	if record.has("carbon_outcome"): return
	if not record.has("keeper"):
		if record.get("carbon_visit",false):
			record.carbon_outcome = "unanswered"
			family_letter("carbon_result_"+str(state.color),"Ruth Dyer · The unclaimed envelope",Narrative.CARBON_PAYOFF.unanswered)
		return
	var outcome := "family" if record.keeper == "family" else "broken" if record.fate == "claimant" else "kept"
	record.carbon_outcome = outcome
	if outcome == "broken":
		change_relationship("Ruth Dyer",-3)
	else:
		award_relationship_stage("Ruth Dyer")
		circuit_room(5 if outcome == "family" else 1).invited = true
	family_letter("carbon_result_"+str(state.color),"Ruth Dyer · A place at supper",Narrative.CARBON_PAYOFF[outcome])

func vane_recollection(level: int) -> String:
	var record := vane_record()
	if level == 1 and circuit_file().has("first_stake"):
		return "On the floor under the chalkboard you find Alice’s shift card. There is brick dust in the crease, and Elias’s score is still on the back."
	if level == 5 and record.has("1"):
		return "He greets you by name and shows you the postmarks first." if record["1"] == "share" else "He checks the corridor for an audience before he unfolds the tickets."
	if level == 9 and record.has("5"):
		if record.get("keeper") == "elias":
			return "Ruth unfolds the receipt Elias signed at your flat. He sees her smooth it against the rail before he takes out his father’s guarantee."
		if record.get("keeper") == "family":
			return "Ruth is already at the rail. Three laundry workers have signed across the fold. Elias looks at their names before he takes out his father’s guarantee."
		return "He takes your pencil from his pocket. He kept it after you copied the ticket." if record["5"] == "copy" else "He sets the Palace driver’s calling card on the scales as well. You remember the car outside the ticket office."
	return ""

func circuit_room(index: int, deck_id: String = "") -> Dictionary:
	var room: Dictionary = circuit_file(deck_id).rooms.get_or_add(str(index), {})
	room.merge({"scores": [], "invited": false, "entries": 0, "wins": 0})
	return room

func file_disclosure(index: int, choice: int) -> bool:
	if not circuit_access(index) or choice not in [0, 1]:
		return false
	var room := circuit_room(index)
	if room.has("disclosure") or not circuit_file().evidence.has(Circuit.ROOMS[index][4]):
		return false
	room.disclosure = choice
	if Ninth.active(self): room.get_or_add("filing_nights",{})[Circuit.DISTRICTS[index][0]] = apartment().night
	return true

func circuit_access(index: int, include_paused := false) -> bool:
	var route := itinerary() if include_paused else state
	if (not story_available() and not (include_paused and is_guest_duel())) or index < 0 or index >= Circuit.ROOMS.size():
		return false
	for level in range(1, mini(LEVELS,reached_public_level(route))+1):
		if Circuit.district(venue_on_route(level,route).id) == index:
			return true
	return false

func circuit_person(actor: String) -> Dictionary:
	return circuit_file().people.get_or_add(actor, {"trust": 0, "respect": 0, "suspicion": 0, "status": "alive"})

const RELATIONSHIP_LABELS := [
	"Hatred", "Hostility", "Strong dislike", "Distrust", "Guarded", "Neutral",
	"Friendly", "Established friendship", "Close friendship", "Deep trust", "Maximum attachment"
]

func relationship_record(actor: String) -> Dictionary:
	var key := Social.actor_key(actor)
	var records: Dictionary = apartment().get("relationships",{})
	return records.get(key,records.get(Social.NAMES.get(key,key),{}))

func relationship_value(actor: String) -> int:
	return clampi(int(relationship_record(actor).get("value",Social.Speech.npc_stat(actor,"starting_rapport",5.0))),0,10)

func relationship_label(actor: String) -> String:
	return RELATIONSHIP_LABELS[relationship_value(actor)]

func change_relationship(actor: String, delta: int) -> void:
	if actor.is_empty() or delta == 0: return
	actor = Social.actor_key(actor)
	var record: Dictionary = apartment().get_or_add("relationships",{}).get_or_add(actor,relationship_record(actor).duplicate(true))
	record.value = clampi(relationship_value(actor) + delta,0,10)

func award_relationship_stage(actor: String) -> void:
	change_relationship(actor,1)

func record_daily_relationship(actor: String, delta: int) -> void:
	if actor.is_empty() or delta == 0: return
	actor = Social.actor_key(actor)
	var record: Dictionary = apartment().get_or_add("relationships",{}).get_or_add(actor,relationship_record(actor).duplicate(true))
	var night: int = apartment().night
	if record.get("social_night",-1) == night: return
	record.social_night = night
	change_relationship(actor,clampi(delta,-1,1))

const WEEKLY_CONVERSATIONS = preload("res://data/weekly_conversations.json")
const QUESTION_INTERVAL := 7

func personal_conversation(actor: String, at_contact := false) -> Array:
	actor = Social.actor_key(actor)
	if state.is_empty() or is_classic() or state.get("practice",false) or friendly_match() or Social.refuses(self,actor):
		return []
	if state.get("visitor_duel",{}).get("perspective",-1) >= 0: return []
	if not patron_available(actor,backstories.ids.get(actor,"")) or Household.distant(self,actor):
		return []
	var crew: Dictionary = staff.crew(self)
	var at_table: bool = state.players.slice(1).any(func(seat): return seat.name == actor)
	var visitor_id: String = backstories.ids.get(actor,"")
	if not at_contact and actor not in [crew.bar,crew.server] and not at_table and visitor_id not in visitor_guests() and not Following.available(self,actor):
		return []
	var letter := Ninth.rail_letter_talk(self,actor)
	if not letter.is_empty(): return letter
	if actor == "Mara" and Ninth.mara_withholds_backing(self): return []
	if not Household.confidence_breach(self,actor).is_empty(): return []
	var record := relationship_record(actor)
	if record.get("personal_talk_night",-1) != apartment().night:
		var personal_return := social_return(actor,record)
		if not personal_return.is_empty(): return personal_return
	var prior: Dictionary = record.get("personal_replies",{})
	var bank: Array = WEEKLY_CONVERSATIONS.data.get(actor,[])
	if record.get("personal_talk_night",-1) != apartment().night:
		for question: Array in bank:
			var details: Dictionary = question[3]
			if not details.get("follow_up",false) or prior.has(question[0]) or not prior.has(details.after): continue
			if details.has("site") and details.site != staff.site(self): continue
			if relationship_value(actor) < int(details.trust): continue
			var follow_up := question.duplicate()
			follow_up[1] = details.prompts[int(prior[details.after])+1]
			return follow_up
	var previous_night: int = record.get("weekly_question_night",record.get("personal_talk_night",record.get("cellar_talk_night",-1)))
	if previous_night >= 1 and apartment().night - previous_night < QUESTION_INTERVAL: return []
	if record.get("social_night",-1) == apartment().night: return []
	if not bank.is_empty():
		var answered: Dictionary = record.get("weekly_answers",{})
		var favour_personal := answered.size() >= 3 and answered.size() % 2 == 1
		var available: Array = []
		for question: Array in bank:
			var details: Dictionary = question[3]
			if details.get("follow_up",false) or relationship_value(actor) < int(details.trust) or answered.has(details.id) or prior.has(question[0]): continue
			if details.has("site") and details.site != staff.site(self): continue
			if not favour_personal or int(details.trust) > 0: return question
			if available.is_empty(): available = question
		return available
	var topics: Array = Narrative.CELLAR_CONVERSATIONS.get(actor,[]) + staff.conversations.get(actor,[])
	var index: int = record.get("personal_topics",record.get("cellar_topics",0))
	if index < topics.size():
		var scene: Array = topics[index]
		var link: Dictionary = scene[3] if scene.size() == 4 and scene[3] is Dictionary else {}
		if link.has("site"):
			if staff.site(self) != link.site or not prior.has(link.after):
				return []
		elif index > 0 and relationship_value(actor) < 6:
			return []
		if not link.is_empty():
			if prior.has(link.after):
				scene = scene.duplicate()
				scene[1] = link.prompts[int(prior[link.after])+1]
		return scene
	return []

func social_return(actor: String, record: Dictionary) -> Array:
	if not Ninth.active(self): return []
	var work := preload("res://scripts/origin_work.gd").topic(self,actor,record)
	if not work.is_empty(): return work
	if actor != "Ren Navarro": return []
	var replies: Dictionary = record.get("side_talks",{})
	if Ninth.record(self).get("ash_answer_delivered",false) and Ninth.record(self).get("ash","") == "expose" and not replies.has("Ren’s locked drawer"):
		return ["Ren’s locked drawer","The secretary called at the paper. He asked which window the letters come through. I showed him the public box. Your empty envelope is under my music, upstairs. The editor has the enclosure. Do you want it back?",[["Keep it under lock. You may need the handwriting.","I’ll put it with the contracts. My sister has the other key.",1],["Let me take the envelope home.","Take it. I kept my own note of the visit. Nobody else here has your name.",0]],"side_talk"]
	if replies.has("Ren’s locked drawer") and not replies.has("The secretary’s second visit"):
		var later := "He asked to see the envelope. My sister had the other key and I told him so. It’s still upstairs." if replies["Ren’s locked drawer"] == 0 else "He came back for the envelope. I could tell him quite truthfully that he wouldn’t find it in my desk. I left you out of it."
		return ["The secretary’s second visit",later,[["Did he leave you alone after that?","He went down to the public counter. I watched him buy the evening paper like everybody else.",0]],"side_talk"]
	if not persona_id().is_empty() or backstories.journal(profile).origin != "printer" or record.has("work_withdrawn"): return []
	if not replies.has("A shift on the sports page"):
		if progress(state.color).cleared < 4: return []
		return ["A shift on the sports page","Our regular setter cut his thumb on a chase. I can give you his Saturday sports column. The sponsor wants a picture of himself above the winner. I’ve got room for one block.",[["Print the winner. I’ll set the sponsor’s name below.","Take my composing stick. Her father bought three copies the last time she played.",1],["Give the sponsor the picture. Leave me room for every player’s score.","I can sell him that. He gets his photograph and the whole result goes in.",0],["Let the apprentice have the shift. I’ve finished with print.","I’ll sit with her until she’s locked the page. Thank you for telling me.",0]],"side_talk"]
	if not replies.has("Saturday’s sports page") and apartment().night >= record.get("printer_issue_night",0):
		var pick: int = replies["A shift on the sports page"]
		var report: String = ["The winner’s father came in before breakfast. Bought the last six copies. We’ve put your name beside the Saturday shift if you want it again.","The sponsor paid for a second run. A woman came for the full scores. Her daughter played fourth. I marked her copy before the ink was dry.","The apprentice turned two sevens upside down. Saw it herself before the run. Here, she kept a clean copy for you."][pick]
		return ["Saturday’s sports page",report,[["May I keep the proof?","Fold it once along the column rule. Your fingers will remember.",1]],"side_talk"]
	return []

func answer_personal_conversation(actor: String, topic: String, answer: int, at_contact := false) -> String:
	actor = Social.actor_key(actor)
	var scene := personal_conversation(actor,at_contact)
	if scene.is_empty() or scene[0] != topic or answer < 0 or answer >= scene[2].size():
		return ""
	if scene.size() == 4 and scene[3] is String and scene[3] == "rail_letter":
		var recalled: Dictionary = Ninth.record(self).get_or_add("letter_conversations",{})
		recalled[actor] = answer
		if save() == OK: return scene[2][answer][1]
		recalled.erase(actor)
		capture_snapshot()
		return ""
	var relationships: Dictionary = apartment().get_or_add("relationships",{})
	var previous: Dictionary = relationships.get(actor,{}).duplicate(true)
	var record: Dictionary = relationships.get_or_add(actor,relationship_record(actor).duplicate(true))
	var reply: Array = scene[2][answer]
	if scene.size() == 4 and scene[3] is String and scene[3] == "side_talk":
		record.get_or_add("side_talks",{})[topic] = answer
		if topic == "A shift on the sports page":
			var issue_night: int = apartment().night + 1
			while Week.weekday(issue_night) != 5: issue_night += 1
			record.printer_issue_night = issue_night
		if topic not in ["Ren’s locked drawer","The secretary’s second visit"]:
			record.get_or_add("work_notes",{})[topic] = [scene[1],reply[0],reply[1],apartment().night]
	else:
		record.personal_topics = int(record.get("personal_topics",record.get("cellar_topics",0))) + 1
		record.get_or_add("personal_replies",{})[scene[0]] = int(reply[2])
		if scene.size() == 4 and scene[3] is Dictionary and scene[3].get("follow_up",false):
			record.get_or_add("weekly_question_night",record.get("personal_talk_night",-1))
		else: record.weekly_question_night = apartment().night
		if scene.size() == 4 and scene[3] is Dictionary and scene[3].has("id") and not scene[3].get("follow_up",false):
			record.get_or_add("weekly_answers",{})[scene[3].id] = answer
	record.personal_talk_night = apartment().night
	record_daily_relationship(actor,int(reply[2]))
	if save() == OK: return reply[1]
	if previous.is_empty(): relationships.erase(actor)
	else: relationships[actor] = previous
	capture_snapshot()
	return ""

func make_amends(actor: String) -> bool:
	if not Social.can_make_amends(self,actor): return false
	var wallet := progress(state.color)
	if wallet.credits < 8: return false
	var record: Dictionary = apartment().relationships[actor]
	var previous := record.duplicate(true)
	if record.get("amends_night",-1) == apartment().night: return false
	record.amends_night = apartment().night
	record.apology = "pending"
	wallet.credits -= 8
	if save() == OK: return true
	apartment().relationships[actor] = previous
	wallet.credits += 8
	capture_snapshot()
	return false

func file_grievance(actor: String) -> bool:
	if not story_available() or not Social.refuses(self,actor) or relationship_value(actor) != 1: return false
	if not patron_available(actor,backstories.ids.get(actor,"")): return false
	var record: Dictionary = apartment().relationships[actor]
	var old: Dictionary = record.duplicate(true)
	record.value = 0
	record.grievance_night = apartment().night
	if save() == OK: return true
	apartment().relationships[actor] = old
	capture_snapshot()
	return false

func disliked(actor: String, id: String) -> bool:
	var wallet := progress(state.color)
	return relationship_value(actor) <= 2 or wallet.visitors.bonds.get(id,{}).get("regard",0) < 0 or wallet.rivals.get(actor,{}).get("affinity",0) < 0

func record_circuit_evidence(id: String, kind: String, source: String) -> void:
	var file := circuit_file()
	file.evidence[id] = true
	var sources: Dictionary = file.get_or_add("evidence_sources",{})
	sources.get_or_add(id,{"kind":kind,"source":source,"venue":venue().name,"night":int(apartment().night)})

func knows_case_subject(actor: String) -> bool:
	if apartment().get("personal_introductions",{}).has(actor): return true
	if playing_as(actor): return true
	if case_profile(actor) > 0: return true
	if actor == "Len": return circuit_file().has("first_stake") or apartment().get("met_at_tram",false)
	var id := private_games.actor_id(self,actor)
	return not id.is_empty() and story_connections().has(id)

func knows_winter_reflection() -> bool:
	var file := circuit_file()
	return file.evidence.has("Winter Photograph") and (circuit_room(4).has("disclosure") or file.interviews.get("5", false) or file.get("audience") == "double")

func special_interview(index: int) -> bool:
	var requirement: String = Circuit.INTERVIEWS[index][6]
	if requirement == "Winter Photograph":
		return knows_winter_reflection()
	if requirement == "familiar":
		return story_connections().get("nell", {}).has("place") or persona_id() == "nell"
	if index == 1 and (circuit_person("Nell").trust < 0 or circuit_file().interviews.get("3",true) == false):
		return false
	return circuit_file().evidence.has(requirement)

func can_compare_interview(index: int) -> bool:
	return circuit_access(index) and not circuit_file().interviews.has(str(index)) and special_interview(index) and statements.learned(self,Circuit.INTERVIEW_EXHIBITS[index][0])

func interview(index: int, special: bool, compare := false) -> bool:
	if compare and (not special or not can_compare_interview(index)): return false
	if not circuit_access(index) or circuit_file().interviews.has(str(index)) or (special and not special_interview(index)):
		return false
	var scene: Array = Circuit.INTERVIEWS[index]
	var file := circuit_file()
	file.interviews[str(index)] = special
	if compare: file.get_or_add("interview_exhibits",{})[str(index)] = Circuit.INTERVIEW_EXHIBITS[index][3]
	record_circuit_evidence(scene[9],"Testimony",scene[0])
	var person := circuit_person(scene[0])
	if index == 1 and special:
		file["kitchen_promise"] = "given" if not file.interviews.has("3") else "kept"
	if index == 3 and file.get("kitchen_promise") == "given":
		file.kitchen_promise = "kept" if special else "broken"
		circuit_person("Mara").trust += 1 if special else -2
		change_relationship("Mara",1 if special else -3)
	if special and not compare and scene[5] == "Intimidation":
		change_relationship(scene[0],-1)
	else:
		award_relationship_stage(scene[0])
	if index == 3 and not special:
		circuit_person("Palace clerk").status = "alive" if file.get("audience") == "supper_guard" else "missing"
		person.suspicion += 2
	elif special and not compare and scene[5] == "Intimidation":
		person.suspicion += 1
		person.trust -= 1
	elif special and not compare and scene[5] == "Persuasion":
		pass # The promise is recorded above; persuasion itself is neutral.
	elif special:
		person.respect += 1
		person.trust += 1
	else:
		person.trust += 1
	return true

func audience_options() -> Array:
	if not circuit_access(3) or circuit_file().has("audience"):
		return []
	var evidence: Dictionary = circuit_file().evidence
	return Circuit.AUDIENCE.keys().filter(func(key):
		var offer: Dictionary = Circuit.AUDIENCE[key]
		if key == "favour" and progress(state.color).get("fare_advanced", false):
			return false
		if offer.has("puzzle"):
			return profile.get("score_puzzles", {}).get(offer.puzzle, {}).get("solved", false)
		if offer.has("witness"):
			return statements.record(self, offer.witness).get("ending") == "backed" and not circuit_file().interviews.has("3")
		if offer.get("requires") == "Winter Photograph":
			return knows_winter_reflection()
		return not offer.has("requires") or evidence.has(offer.requires))

func resolve_audience(choice: String) -> bool:
	if choice not in audience_options():
		return false
	circuit_file().audience = choice
	var patron := circuit_person("The Host")
	match choice:
		"favour":
			progress(state.color).fare_advanced = true
			progress(state.color).credits += 18
			patron.trust += 1
		"press", "charge", "double", "chair":
			if choice == "press": patron.trust -= 1
			patron.suspicion += 2
			patron.respect += 1
		"terms", "supper_guard":
			pass # The Host honours the agreement without a personal favour.
		"familiar":
			patron.trust += 2
		_:
			patron.respect += 1
	return true

func case_clues(actor: String) -> Dictionary:
	var file := circuit_file()
	match actor:
		"Ellis":
			return {"The signed concession":depositions().has("6"), "The two entries in the door book":file.perspectives.has("1")}
		"Ruth Dyer":
			return {"The laundry’s flood claim":depositions().has("11"), "The blue laundry ticket":circuit_room(4).get("receipts", {}).has("penthouse")}
		"Elias Vane":
			var record := vane_record()
			return {"The opening result":record.has("1"), "The duplicate tickets":record.has("5"), "The family guarantee":record.has("9"), "The registrar’s ruling":record.has("fate")}
		"Alice Dyer":
			return {"The ferry crossing":depositions().has("7"), "The family’s claim":depositions().has("11")}
		"Osric Bell":
			return {"The Winter photograph testimony":depositions().has("10"), "The scorer’s brass counter":file.evidence.has("Brass Counter")}
	var findings := {}
	for clue in Circuit.PROFILE_CLUES.get(actor, []):
		findings[clue] = file.evidence.has(clue)
	if actor in ["Len","June"]:
		findings["The night train hearing"] = inquiry().has("8")
	elif actor in ["Nell","Mara"]:
		findings["The kitchen letter"] = inquiry().has("4")
	else:
		findings["The witness minutes"] = file.interviews.has("6")
	return findings

func case_profile(actor: String) -> int:
	var clues := case_clues(actor)
	return floori(100.0 * clues.values().count(true) / clues.size())

func witness_ready() -> bool:
	var file := circuit_file()
	if not inquiry().has("4") or not inquiry().has("8") or not file.has("audience"):
		return false
	if file.perspectives.size() != Circuit.PERSPECTIVES.size() or file.interviews.size() != Circuit.ROOMS.size():
		return false
	for index in Circuit.ROOMS.size():
		if not circuit_room(index).has("disclosure"):
			return false
	for site in Circuit.ANNEXES:
		if not circuit_room(Circuit.district(site)).get("receipts", {}).has(site):
			return false
	return depositions().size() == Narrative.DEPOSITIONS.size() and Circuit.PROFILE_CLUES.keys().all(func(actor): return case_profile(actor) == 100) and Circuit.ROOMS.all(func(room): return file.evidence.has(room[4]))

# A district interview counts once, even though it also places a slip in evidence.
func district_backing() -> int:
	var file := circuit_file()
	if Ninth.active(self):
		var hosts: Dictionary = Ninth.record(self).societies
		if hosts.size() >= 2 or LocalInvestigations.earned_backing(file): return 2
		for statement in file.get("witness_statements",{}).values():
			if statement.get("ending","") == "backed": return 2
		return mini(2,hosts.size())
	var backing: int = file.interviews.size()
	for district in file.rooms.values():
		if district.has("disclosure"): backing += 1
	for statement in file.get("witness_statements",{}).values():
		if statement.has("ending"): return 2
	return mini(2,backing)

func inquiry_options() -> Array:
	var choices: Array = Narrative.DECISIONS.get(state.level, {}).keys()
	if state.level == LEVELS and not witness_ready():
		choices.erase("witness")
	if state.level == LEVELS:
		if district_backing() < 2: choices.erase("publish")
		for key in Narrative.GUARANTEES:
			if key == "wage_clause" and (circuit_file().endings.has("sign") or circuit_file().get("kitchen_promise") == "broken"):
				continue
			var terms: Dictionary = Narrative.GUARANTEES[key]
			var record := statements.record(self, terms.actor)
			var witness := circuit_person(statements.witness_name(self, terms.actor))
			if record.get("ending") == "backed" and witness.status == "alive" and witness.trust > witness.suspicion and inquiry().get(terms.chapter) == terms.decision:
				choices.append(key)
	return choices

func reopen_settlement() -> bool:
	if not story_available() or not inquiry().has("12") or inquiry()["12"] == "witness" or not witness_ready():
		return false
	var earlier: String = inquiry()["12"]
	circuit_file().amended_from = earlier
	inquiry()["12"] = "witness"
	apply_settlement("witness")
	var file := circuit_file()
	family_letter("amended_settlement_" + state.color,"Court dispatch · Amended settlement", "The court has reopened the earlier settlement. " + str(Narrative.DECISIONS[12].witness[1]))
	if file.get("night_copy",{}).has("12"):
		var old_ending: String = Narrative.DECISIONS[12][earlier][1]
		file.night_copy["12"] = str(file.night_copy["12"]).trim_suffix(old_ending).strip_edges() + " " + str(Narrative.DECISIONS[12].witness[1])
		file.get_or_add("copy_read",{}).erase("12")
	return true

func local_qualification(site: String) -> Dictionary:
	var room := circuit_room(Circuit.district(site))
	var record: Dictionary = room.get_or_add("local_qualifiers", {}).get_or_add(site, {"scores":[], "invited":false})
	var public_scores: Array = room.get("public", {}).get(site, [])
	if room.get("annexes", {}).has(site) or (public_scores.size() == 5 and Circuit.median(public_scores) >= Circuit.PUBLIC_BENCHMARK[site]):
		record.invited = true
	return record

func file_local_exhibit(site: String, entrusted: bool) -> bool:
	if not Circuit.ANNEXES.has(site) or not circuit_access(Circuit.district(site)):
		return false
	var room := circuit_room(Circuit.district(site))
	var receipts: Dictionary = room.get_or_add("receipts", {})
	if receipts.has(site) or not room.get("annexes", {}).has(site):
		return false
	receipts[site] = entrusted
	if Ninth.active(self): room.get_or_add("filing_nights",{})[site] = apartment().night
	return true

func venue_reached(site: String) -> bool:
	for level in range(1,mini(LEVELS,reached_public_level(state))+1):
		if venue_at(level).id == site:
			return true
	return false

func private_terms(index: int, site := "") -> Dictionary:
	var room := circuit_room(index)
	var record := room if site.is_empty() else local_qualification(site)
	var stake: int = Circuit.ROOMS[index][2]
	var won: bool = room.wins > 0 if site.is_empty() else room.get("annexes",{}).has(site)
	var purse: int = Circuit.ROOMS[index][3]
	var account := Collectibles.account(profile)
	var prize_key := "private:%s:%s" % [state.color,index if site.is_empty() else site]
	if won or account.get("awards",{}).has(prize_key):
		purse = floori((purse + int(account.get("credit_quarters",0))) / 4.0)
	var terms := {"due":stake,"advance":0,"purse":purse,"backer":"","note":""}
	if won or not record.invited: return terms
	# A countersigned delivery is the authority, including in older saves where
	# qualifying on the median first meant no sponsor name was stored.
	var target := "d%d" % index if site.is_empty() else site
	var filings: Dictionary = circuit_file().get("witness_statements",{})
	for id in filings:
		if filings[id].get("commission","") == "delivered" and statements.cases.has(id) and statements.cases[id].commission.site == target:
			terms.backer = statements.witness_name(self,id)
			break
	if terms.backer == "": return terms
	terms.decider = int(record.get("close_series",0)) >= 2
	if record.get("backing_used",false):
		terms.note = "Win this table’s free qualifier to renew %s’s backing." % terms.backer
		return terms
	terms.due = clampi(progress(state.color).credits,0,stake)
	terms.advance = stake - terms.due
	terms.purse = maxi(0,purse-int(terms.advance))
	terms.note = "%s has signed for this seat. You pay %d credits. Your backer puts up %d and is repaid from the purse." % [terms.backer,terms.due,terms.advance] if terms.advance > 0 else "%s’s signature covers a short stake for one series. You can pay the full stake today." % terms.backer
	return terms

func private_room_level(index: int, annex := "") -> int:
	if index < 0 or index >= Circuit.DISTRICTS.size(): return 0
	var host: String = Circuit.DISTRICTS[index][0] if annex.is_empty() else annex
	for level in range(1, LEVELS + 1):
		if venue_at(level).id == host: return level
	return 0

func at_private_room(index: int, annex := "") -> bool:
	var level := private_room_level(index,annex)
	return level > 0 and venue().id == venue_at(level).id

func private_hostility(index: int, annex := "") -> String:
	if index == 4 and annex.is_empty() and Ninth.active(self) and Ninth.record(self).has("vigil_disclosure_night"):
		return "The Vigil has closed its private table. You can still play on the public floor."
	var address: String = annex if annex != "" else Circuit.DISTRICTS[index][0]
	var proprietor: String = staff.roster[address].bar
	if relationship_value(proprietor) != 0: return ""
	return "%s has withdrawn your private invitation. The public qualifier and its records are still available." % proprietor

func enter_local_circuit(index: int, restricted: bool, perspective := -1, annex := "") -> bool:
	return at_private_room(index,annex) and enter_circuit(index,restricted,perspective,annex)

const PrivateAccess = preload("res://scripts/private_room_access.gd")

func enter_circuit(index: int, restricted: bool, perspective := -1, annex := "") -> bool:
	if fatigued() or not circuit_access(index):
		return false
	if restricted and not private_hostility(index,annex).is_empty(): return false
	if restricted and PrivateAccess.protected_room(self,annex):
		if not PrivateAccess.knows_password(self) or not PrivateAccess.organiser_at_door(self): return false
	if not annex.is_empty() and (perspective != -1 or not Circuit.ANNEXES.has(annex) or Circuit.district(annex) != index or not venue_reached(annex)):
		return false
	if perspective != -1 and (restricted or perspective not in [0, 1] or not Circuit.PERSPECTIVES.has(index) or circuit_file().perspectives.has(str(index))):
		return false
	var level := private_room_level(index,annex)
	if level == 0: return false
	if membership_due(venue_at(level).id) > 0: return false
	var spec: Array = Circuit.ROOMS[index]
	var room := circuit_room(index)
	var collection := progress(state.color)
	var terms := {"due":0,"advance":0,"backer":""}
	if restricted:
		var record := room if annex.is_empty() else local_qualification(annex)
		terms = private_terms(index,annex)
		if not record.invited or collection.credits < terms.due:
			return false
		collection.credits -= int(terms.due)
		if terms.backer != "": record.backing_used = true
		room.entries += 1
	var paused := state
	state = {"color": paused.color, "level": level, "dealer": 1, "varied_route": paused.get("varied_route", false),
		"route_prefix": paused.get("route_prefix", 0), "sweep_scoring": true,
		"visitor_duel": {"id": spec[1], "paused": paused, "stake":terms.due,"stake_advance":terms.advance,
			"room": index, "perspective": perspective, "restricted": restricted, "round": 1, "margin": 0}}
	if restricted and terms.get("decider",false):
		state.visitor_duel.deals = 1
	if not annex.is_empty():
		if restricted:
			state.visitor_duel.annex = annex
			state.visitor_duel.id = Circuit.ANNEXES[annex][1]
		else:
			state.visitor_duel.local_qualifier = annex
	start_table()
	return true

const PETITION_DIRECTIONS := "At any public table on this circuit, open Actions → Private Rooms → Dossier. Choose whether to reopen the settlement."

func petition_pending() -> bool:
	return not Ninth.active(self) and inquiry().get("12","") in ["publish","sign","leave"] and witness_ready()

func deliver_case_post() -> void:
	var mail: Dictionary = apartment().mail
	var petition_key := "petition_"+str(state.color)
	if not mail.has(petition_key) and petition_pending():
		family_letter(petition_key,"Vale · Petition ready to file","I have the last signature. I can put the case before the court again, if you give the word. Your first ruling stands until then. — Vale")
	if not mail.has("lantern_seal") and sealed_lantern_deck() != "":
		Tide.note(self,"lantern_seal","Pearl Finch · Your sealed hand","I put your name across the wrapper myself. The till was untouched. Get some sleep. When we open again, ask for your packet at the Paper Lantern. — Pearl")
	if statements.Reckonings.scene(self,"mara") == "mara/broken" and not mail.has("kitchen_names_"+str(state.color)):
		family_letter("kitchen_names_"+str(state.color),"Mara · The names on the kitchen sheet","Mrs Pike heard her own name read out. I promised her it would stay in the kitchen because you promised me. Reply to this note. I’ll speak to you at the hatch. — Mara")
	var courier: String = circuit_file().get("courier","")
	if statements.cases.has(courier):
		var key := "entrusted_%s_%s" % [state.color,courier]
		if not mail.has(key):
			var exhibit: String = statements.cases[courier].exhibit
			Tide.note(self,key,statements.witness_name(self,courier)+" · Your copy of the docket","Entrusted to you: the %s, for the free qualifier at %s. The scorer signs after a winning deal. Keep this docket for your records." % [exhibit,statements.destination(courier)])

func apartment_lead() -> String:
	if not story_available(): return ""
	if lantern_closed() or sealed_lantern_deck() != "": return lantern_inquiry_note()
	var file := circuit_file()
	var courier: String = file.get("courier","")
	if statements.cases.has(courier):
		return "You have the %s. %s" % [statements.cases[courier].exhibit,statements.directions(self,courier)]
	if file.get("kitchen_promise") == "broken":
		if statements.Reckonings.scene(self,"mara") != "":
			return "Mara heard the kitchen names read out. Open her letter in Post and arrange to meet her at the hatch."
	if carbon_pending(): return "Elias and Ruth are waiting for your answer. Open Post → The office copy before filing the family guarantee at table nine."
	if apartment().has("lantern_raid_night") and not apartment().get("lantern_door_receipt",false):
		return lantern_inquiry_note()
	return ""

func story_stakes() -> String:
	if Ninth.active(self): return Ninth.summary(self)
	var acts := inquiry()
	if acts.has("12"):
		return ("The hearing is over. " + str(Narrative.DECISIONS[12][acts["12"]][1]) + " " + relief_account()).strip_edges()
	var reason: String
	if depositions().has("11") and acts.has("8"):
		reason = "Ruth wants the hearing doors open. You gave her the claim number. Reach the Host’s table and you can ask him, in her name, what happened to her street." if depositions()["11"] == "ruth" else "Vale has put his name against the price of keeping the Palace dry. At the final table you get to decide who pays when the water comes again."
	elif acts.has("8"):
		reason = "Len wrote down his own hours. At the Palace you can put his account beside the claim they paid." if acts["8"] == "station" else "You read June’s signature into the record. Len’s last shift is still marked paid. The Palace holds the other half of that receipt."
	elif acts.has("4"):
		reason = "Nell has sent her letter. June travels with the championship. Stay in the draw and you can board the night train with her." if acts["4"] == "letter" else "Mara trusted you with the address. June can take you aboard the night train. You can go looking for Len without telling Nell where Mara found him."
	elif vane_record().has("1"):
		reason = "You saw who kept the score. Alice’s shift card and the public result tell different stories. Mara keeps the kitchen copy upstairs."
	elif circuit_file().get("first_stake",{}).get("paid",false):
		reason = "Your entry is paid. On the second copy someone charged it to relief. Compare your carbon with the scorer’s account in the Case File."
	elif circuit_file().get("first_stake",{}).get("backer","") == "nell":
		reason = "Nell put up your entry. Six credits from your first winning purse go towards her fare. You can carry her brother’s page upstairs together."
	elif circuit_file().get("first_stake",{}).get("backer","") == "bell":
		reason = "Bell advanced your entry. The cashier copied your name onto a relief slip. Win the purse, settle the loan and ask whose account paid for your seat."
	elif state.color == "red" and persona_id().is_empty() and apartment().get("met_at_tram",false):
		reason = "Nell recognised the fish Len drew beside a sweep. Win a seat upstairs and show Mara the page. Nell wants to know when her brother last held that pencil."
	else:
		reason = "The local scorers keep the shift sheets. Earning a seat gives you a chance to see the originals and ask who signed them."
	if progress(state.color).cleared >= 3 and district_backing() < 2:
		reason += " Nell marked the district interviews in your Case File. Scorers will back your entry upstairs if two districts sign. Ren needs those signatures before she can print a claim against the Palace."
	return reason

func public_runoff_opponent() -> String:
	return state.get("runoff_offer",state.get("runoff_opponent",""))

func public_objective(include_context := true) -> String:
	if not story_available() or state.get("practice",false): return ""
	if revisit_level != 0:
		if Ninth.staying(progress(state.color if return_color.is_empty() else return_color)):
			return "Return visit · Play for the replay purse, or leave when you’re ready."
		return "Return visit · You can finish this table for its replay purse or return to your apartment and pick up the public circuit."
	var reason := (Ninth.summary(self,true) if Ninth.active(self) else story_stakes()) if include_context else ""
	if (Ninth.active(self) and Ninth.record(self).has("ending")) or inquiry().has("12"): return story_stakes()
	var level := frontier()
	var venue_name: String = venue_at(level).name
	if Ninth.pending(self):
		if state.has("victory_reward"):
			return "Open the victory chest at %s to collect your title reward." % venue_name
		var site: String = venue().id
		var speaker := Ninth.chapter_floor_speaker(self,site)
		if not speaker.is_empty():
			return "Speak to %s on the floor at %s. Look for the gold question mark." % [speaker,venue_name]
		var follow_up: String = Ninth.SCENES.get(site,{}).get("title","The final offer")
		return "At %s, select “%s” beside the gold question mark." % [venue_name,follow_up]
	if Ninth.active(self) and state.result in ["cleared","won"] and not state.get("home_departure",false):
		return "Leave %s and return to your apartment." % venue_name
	if state.result in ["cleared","won"] and not state.get("home_departure",false):
		return "Reopen the result at %s to finish the night’s business. %s" % [venue_name,reason]
	var instruction := "Take your seat at %s for the next fixture." % venue_name
	var barrier := travel_barrier(level)
	var seat_wait := ""
	if barrier.is_empty() and level == state.level and not is_guest_duel():
		seat_wait = public_seat_wait()
	if not barrier.is_empty():
		instruction = venue_name + " · " + barrier
		if barrier.begins_with("Closed on "): instruction += " Rest at home to advance the day."
	elif not seat_wait.is_empty():
		return venue_name + " · " + seat_wait
	elif state.get("title_notice",false):
		instruction = "Your qualifier is won. Return to %s for the reserved Royal title match with %s." % [venue_name,boss_at(level).name]
	elif level == state.level:
		var opponent := public_runoff_opponent()
		var started: bool = state.get("venue_seated",false) or not str(state.get("last","")).is_empty()
		if started and match_in_progress():
			instruction = "Resume your saved deal at %s." % venue_name
			if not opponent.is_empty(): instruction = "Resume the heads-up runoff against %s at %s." % [opponent,venue_name]
		elif not opponent.is_empty():
			instruction = "At %s, take your seat for the heads-up runoff against %s." % [venue_name,opponent]
		elif state.result == "lost" or state.get("return_after_loss",false):
			var fixture := "the qualifier" if boss().is_empty() else "the title rematch against " + str(state.players[1].name)
			instruction = "At %s, take your seat to retry %s." % [venue_name,fixture]
	return (instruction + " " + reason).strip_edges()

func district_referral(index: int) -> String:
	if index < 0 or index >= Circuit.REFERRALS.size() or not circuit_file().interviews.has(str(index)) or circuit_file().interviews.has(str(index+1)): return ""
	var actor: String = Circuit.INTERVIEWS[index+1][0]
	if circuit_file().people.get(actor,{}).get("status","alive") != "alive" or (actor == "Mara" and circuit_file().get("kitchen_promise") == "broken"):
		return "The clerk has kept the referral on file. "+actor+" cannot give the follow-up interview."
	var lead: String = Circuit.REFERRALS[index]
	var venue := venue_at(private_room_level(index+1))
	if not venue_reached(venue.id):
		return lead+" The clerk has pencilled in %s, campaign table %d. Keep the slip until you reach it." % [venue.name,private_room_level(index+1)]
	return lead+" "+private_room_directions(index+1,"","Interviews")+" The house opens "+Week.hours(venue.id)+"."

func case_lead() -> String:
	if petition_pending(): return PETITION_DIRECTIONS
	var courier: String = circuit_file().get("courier", "")
	if statements.cases.has(courier):
		return "You have the %s. %s" % [statements.cases[courier].exhibit,statements.directions(self,courier)]
	if inquiry().get("12") == "witness":
		return "The claim has been voided. Your signed records remain here."
	for level in [4, 8]:
		if record_available(level) and not inquiry().has(str(level)):
			return "Complete the table %d chapter statement in the case file." % level
	for level in [1,5,6,7,9,10,11]:
		var rivalry := Narrative.VANE_SCENES.has(level)
		var record := vane_record() if rivalry else depositions()
		if not record.has(str(level)):
			var title: String = Narrative.VANE_SCENES[level].title if rivalry else Narrative.DEPOSITIONS[level].title
			return "Read “%s” in the case file." % title if record_available(level) else "Clear public table %d to reach “%s”." % [level, title]
	for index in Circuit.ROOMS.size():
		var spec: Array = Circuit.ROOMS[index]
		if not circuit_file().interviews.has(str(index)):
			if index > 0: return district_referral(index-1)
			return "Nell kept the scorer’s copy of the entry receipt. Ask her whose account paid for the seat. "+private_room_directions(0,"","Interviews")
		if not circuit_file().evidence.has(spec[4]):
			return private_exhibit_lead(index)
		if not circuit_room(index).has("disclosure"):
			return exhibit_custody(index)
		if Circuit.PERSPECTIVES.has(index) and not circuit_file().perspectives.has(str(index)):
			var account: Array = Circuit.PERSPECTIVES[index]
			return "%s · %s. %s Play through their account at %s. %s" % [account[0],account[1],account[2],spec[0],private_room_directions(index,"","Interviews")]
	for site in Circuit.ANNEXES:
		if not circuit_room(Circuit.district(site)).get("receipts", {}).has(site):
			return private_exhibit_lead(Circuit.district(site),site)
	if not circuit_file().has("audience"):
		return "After June’s hearing, the Host left a fare envelope beside the register. Ask him what taking it would mean. " + private_room_directions(3,"","Interviews")
	return "Present the witness petition at settlement." if witness_ready() else "Carry the ledger to the next championship."

func exhibit_custody(index: int, site := "", deck_id := "") -> String:
	var room := circuit_room(index,deck_id)
	var exhibit: String
	var route := itinerary()
	if not deck_id.is_empty() and deck_id != route.color: route = progress(deck_id).get("snapshot",{})
	route = route.get("visitor_duel",{}).get("paused",route)
	var canonical: bool = route.get("story_revision",0) == Ninth.REVISION
	if site.is_empty():
		exhibit = Circuit.ROOMS[index][4]
		if not circuit_file(deck_id).evidence.has(exhibit): return ""
		if room.has("disclosure"):
			var choices: Array = PrivateAccess.DISTRICT_AWARDS[index].choices if canonical else Circuit.DISCLOSURES[index]
			var outcome: String = choices[int(room.disclosure)][1]
			return "%s · %s" % [exhibit,outcome]
	else:
		if not room.get("annexes",{}).has(site): return ""
		exhibit = Circuit.ANNEXES[site][2]
		if room.get("receipts",{}).has(site):
			var receipt: String = Ninth.LOCAL_EXHIBITS[site][2] if canonical else Circuit.ANNEX_RECEIPTS[site][1]
			var outcome := receipt if room.receipts[site] else "The clerk seals the original and gives you a numbered receipt."
			return "%s · %s" % [exhibit,outcome]
	return "You won the %s. Choose who keeps the original there. %s" % [exhibit,private_room_directions(index,site)]

func private_room_directions(index: int, site := "", section := "Tables") -> String:
	var host := venue_at(private_room_level(index,site))
	if section == "Tables":
		var entrance: String = Circuit.ROOMS[index][0]
		if not site.is_empty() and site != Circuit.DISTRICTS[index][0] and Circuit.ANNEXES.has(site):
			entrance = Circuit.ANNEXES[site][0]
		return "World Map → %s. Approach %s from the venue floor." % [host.name,entrance]
	return "World Map → %s. At the venue, open Actions → Private Rooms → %s → %s." % [host.name,Circuit.ROOMS[index][0],section]

func private_exhibit_lead(index: int, site := "") -> String:
	if PrivateAccess.protected_room(self,site) and not PrivateAccess.discovered(self):
		return "Ask Martin Fuse at the Blind Door where the locksmiths play."
	var district: Array = Circuit.ROOMS[index]
	var room := circuit_room(index)
	var name: String = district[0] if site == "" else Circuit.ANNEXES[site][0]
	var path := private_room_directions(index,site)
	var carrier: String = circuit_file().get("courier","")
	if statements.carried_exhibit_for(self,site if site != "" else "d%d" % index) != "":
		return statements.directions(self,carrier)
	var custody := exhibit_custody(index,site)
	if custody != "": return custody
	var qualifier: Dictionary = room if site == "" else local_qualification(site)
	if not qualifier.invited:
		return "%s Play the free qualifier for %s. Your last five qualifying scores need a median of %d. The scorer has %d/5 on file." % [path,name,Circuit.BENCHMARK[index],qualifier.scores.size()]
	var terms := private_terms(index,site)
	if terms.advance > 0: return "%s Enter %s. %s%s" % [path,name,terms.note," Win the deciding deal." if terms.get("decider",false) else ""]
	var stake: int = district[2]
	var shortfall := maxi(0,stake-int(progress(state.color).credits))
	if shortfall > 0:
		if terms.backer != "": return "%s %s · %s" % [path,name,terms.note]
		return "%s Your invitation to %s is on file. You need %d more credit%s for the %d-credit stake. The free qualifiers are still open." % [path,name,shortfall,"" if shortfall == 1 else "s",stake]
	if terms.get("decider",false): return "%s Enter %s for %d credits. Your witness arranged one deciding deal. Win it outright." % [path,name,stake]
	return "%s Enter %s for %d credits and win on aggregate over three deals." % [path,name,stake]

func settlement_epilogue() -> String:
	var file := circuit_file()
	var lines := [Narrative.aftermath(inquiry())]
	var order := relief_account()
	if order != "": lines.append(order)
	var prior: String = file.get("amended_from","")
	if prior in ["sign","publish","leave"]:
		lines.append({"sign":"Your signature is still on the first agreement. Vale draws a line through the Palace claim and writes the petition number beside your name.","publish":"The morning edition hangs beside the amended order. Someone has clipped the two dates together for the families who came back to testify.","leave":"On the day you walked out, the clerk left the petition line empty. Your return is entered there now, in Vale’s hand."}[prior])
	if inquiry().has("12"):
		var account: String = file.get("hearing_work",{}).get(inquiry()["12"],"")
		if account != "": lines.append(account)
	if inquiry().has("12") and apartment().has("lantern_raid_night"):
		if apartment().get("lantern_inquiry",0) == 3:
			lines.append("Pearl keeps a second copy of the matched entries upstairs with the florist." if apartment().get("lantern_door_receipt",false) else "Silas sends Pearl a copy of his dispatch for the Lantern. Ellis leaves a space for it in his door book.")
		else:
			lines.append("After the hearing Pearl goes back to the Lantern and sets the torn book under the reading lamp. She leaves the entry for the missing blue slip open.")
	if apartment().get("lantern_door_receipt",false):
		lines.append(lantern_door_result())
	for witness in file.get("reckonings",{}):
		var receipt: Dictionary = file.reckonings[witness]
		lines.append(statements.Reckonings.AFTER_HEARING[receipt.scene][int(receipt.pick)])
	var terms: Dictionary = Narrative.GUARANTEES.get(file.get("guarantee",""),{})
	if not terms.is_empty():
		if inquiry().get("12") == terms.ending: lines.append(terms.letter)
		elif inquiry().get("12") == "witness":
			lines.append("The clerk attaches the earlier agreement to the amended ruling. Its signatures show how the first settlement was reached.")
	var finalist: String = file.get("hearing_finalist",state.get("settlement_rival", {}).get("name", ""))
	if Narrative.FINAL_HEARING.has(finalist):
		lines.append(Narrative.FINAL_HEARING[finalist][1])
	if file.has("nell_qualifier"):
		lines.append(Narrative.NELL_EPILOGUES[file.nell_qualifier])
	if file.get("vane", {}).has("fate"):
		lines.append(Narrative.VANE_FATES[file.vane.fate])
	if vane_record().has("carbon_outcome"):
		lines.append(Narrative.CARBON_PAYOFF[vane_record().carbon_outcome])
	if file.get("kitchen_promise") == "broken":
		lines.append("Mara takes the kitchen names off the rota before the reporters arrive. Yours is the only coat she leaves outside.")
	elif file.get("kitchen_promise") == "kept" and not file.get("reckonings",{}).has("mara"):
		lines.append("Mara signs the kitchen’s testimony herself. Beside her signature she leaves room for yours.")
	if file.people.get("Palace clerk", {}).get("status") == "missing":
		lines.append("At the hearing they read the clerk’s deposition into the minutes. His sister sits beside the empty chair.")
	if file.perspectives.has("3"):
		var version := int(file.perspectives["3"] == Circuit.PERSPECTIVES[3][4])
		lines.append(Circuit.PERSPECTIVE_RESULTS[3][version])
	if file.get("audience") == "favour":
		var receipt: Dictionary = file.get("receipt_settlement", {})
		if inquiry().get("12") == "witness":
			lines.append("Vale stamps the fare receipt settled. Any shifts still owed are struck from the rota.")
		elif not receipt.is_empty():
			lines.append("The cashier collects %d credits on your fare receipt. The relief hall records %d shifts against the rest." % [receipt.cash,receipt.shifts])
		else:
			lines.append("The cashier transfers the eighteen-credit advance to the Ninth Seat. Nell pins the street office’s duplicate over the till so anyone can see what your seat cost.")
	elif file.get("audience") == "supper_guard":
		lines.append("The Palace clerk comes to supper in his own coat. Elspeth hands back his safe-conduct. On its reverse he has written his address in case anyone needs him to testify again.")
	elif file.get("audience") == "terms":
		lines.append("At closing time Mara pays every cook. Their guarantee was the one the Host put in writing.")
	if depositions().has("7"):
		lines.append("Alice takes Ruth to the hearing in her dock coat." if depositions()["7"] == "ashore" else "Ruth brings Alice’s shift card to the hearing. Nobody asks her to take the empty chair away.")
	if depositions().has("10"):
		lines.append("Bell’s signature hangs in the public hall." if depositions()["10"] == "attest" else "The laundry receipt goes into the register. Bell keeps his usual seat by the window.")
	for id in file.get("witness_statements", {}):
		var witness: Dictionary = file.witness_statements[id]
		if witness.has("ending"):
			lines.append(statements.cases[id].endings[witness.ending])
	return " ".join(lines)

func record_ranked_deal(room: Dictionary, scores: Array, points: int, benchmark: int) -> void:
	scores.append(points)
	if scores.size() > 5:
		scores.pop_front()
	if scores.size() == 5 and Circuit.median(scores) >= benchmark:
		room.invited = true

func settle_circuit() -> void:
	var duel: Dictionary = state.visitor_duel
	var room := circuit_room(duel.room)
	var spec: Array = Circuit.ROOMS[duel.room]
	var points: int = state.players[0].points
	duel.margin += points - int(state.players[1].points)
	state.result = "guest_win" if duel.margin > 0 else "guest_loss" if duel.margin < 0 else "guest_draw"
	if duel.get("perspective", -1) >= 0:
		var episode: Array = Circuit.PERSPECTIVES[duel.room]
		circuit_file().perspectives[str(duel.room)] = episode[3 + duel.perspective]
		duel.outcome = Circuit.PERSPECTIVE_RESULTS[duel.room][duel.perspective]
		if state.result == "guest_win":
			victory_reward("Witness table victory")
		var witness := circuit_person(episode[0])
		if duel.perspective == 0:
			witness.trust += 1
		else:
			witness.respect += 1
	elif not duel.restricted:
		var ranked_points := points - int(state.players[0].get("score_parts", {}).get("sweeps", 0))
		var qualifier := local_qualification(duel.local_qualifier) if duel.has("local_qualifier") else room
		record_ranked_deal(qualifier, qualifier.scores, ranked_points, Circuit.BENCHMARK[duel.room])
		var fee := 0
		if state.result == "guest_win":
			fee = side_match_payout("qualifier:%s:%s" % [state.color, duel.get("local_qualifier", duel.room)], 3, "Qualifier victory")
		progress(state.color).credits += fee
		duel.outcome = "%d Cassino points recorded. Public appearance fee: %d credits." % [ranked_points, fee]
		if state.result == "guest_win":
			if qualifier.get("backing_used",false):
				qualifier.erase("backing_used")
				duel.outcome += " The scorer renewed your witness’s backing for the next series."
			var sponsor: String = circuit_file().get("courier","")
			var receipt := statements.deliver(self)
			if not receipt.is_empty():
				if not qualifier.invited:
					qualifier.sponsor = sponsor
				qualifier.invited = true
				receipt += " " + statements.receipt_terms(self,sponsor)
				duel.delivery_receipt = receipt
				duel.outcome += " " + receipt
		if state.result != "guest_win":
			var carrier: String = circuit_file().get("courier","")
			if statements.cases.has(carrier) and statements.cases[carrier].commission.site == duel.get("local_qualifier","d%d" % duel.room):
				statements.record(self,carrier).returned_unsigned = true
				duel.delivery_notice = "The scorer hands back the %s unsigned. It stays with you. Come back to the free qualifier for %s." % [statements.cases[carrier].exhibit,statements.destination(carrier)]
				duel.outcome += " " + duel.delivery_notice
		var cutting := NightMail.qualifier_result(self)
		if cutting != "":
			duel.cutting_result = cutting
			duel.outcome += " " + cutting
	elif duel.round < duel.get("deals",3):
		duel.outcome = "Deal %d of 3 complete. Aggregate margin: %+d." % [duel.round, duel.margin]
	elif duel.margin > 0:
		var prior: bool = room.get("annexes", {}).has(duel.annex) if duel.has("annex") else room.wins > 0
		var prize := side_match_payout("private:%s:%s" % [state.color, duel.get("annex", duel.room)], int(spec[3]), str(spec[0]) + " victory", prior)
		var repaid := mini(prize,int(duel.get("stake_advance",0)))
		prize -= repaid
		progress(state.color).credits += prize
		if duel.has("annex"):
			var exhibit: Array = Circuit.ANNEXES[duel.annex]
			room.get_or_add("annexes", {})[duel.annex] = true
			var canonical: bool = duel.paused.get("story_revision",0) == Ninth.REVISION
			var description: String = Ninth.LOCAL_EXHIBITS[duel.annex][0] if canonical else exhibit[3]
			if canonical: Ninth.Knowledge.receive(self,"annex/"+duel.annex,exhibit[2],"examined after the private title","player","firsthand")
			duel.outcome = "Won %d credits and the %s. %s" % [prize, exhibit[2], description]
		else:
			room.wins += 1
			record_circuit_evidence(spec[4],"Exhibit",spec[0]+" scorer")
			duel.outcome = "Won %d credits. Filed: %s." % [prize, spec[4]]
		if prior:
			duel.outcome = "Repeat victory · %d credits. %s" % [prize,exhibit_custody(duel.room,duel.get("annex",""))]
		else:
			duel.outcome += " When you return, the scorer will ask who keeps the original."
		if repaid > 0: duel.outcome += " The scorer returned %d credits to your backer from the purse." % repaid
		var record := local_qualification(duel.annex) if duel.has("annex") else room
		record.erase("backing_used")
		record.erase("close_series")
	else:
		var record := local_qualification(duel.annex) if duel.has("annex") else room
		if duel.get("deals",3) == 3 and duel.margin >= -3 and private_terms(duel.room,duel.get("annex","")).get("backer","") != "":
			record.close_series = mini(2,int(record.get("close_series",0))+1)
		duel.outcome = "The title requires an outright aggregate win. Your invitation stands."
		if record.get("close_series",0) >= 2: duel.outcome += " Your witness has secured a one-deal return match. Win it outright to file the exhibit."
		var terms := private_terms(duel.room,duel.get("annex",""))
		if terms.backer != "": duel.outcome += " " + str(terms.note)

func decide_inquiry(choice: String) -> bool:
	if Ninth.active(self): return false
	if not story_available() or state.get("practice", false) or state.result not in ["won", "cleared"]:
		return false
	if choice not in inquiry_options():
		return false
	if state.level in [4, 8]:
		return file_chapter(state.level, choice)
	if inquiry().has("12"):
		return false
	if Narrative.GUARANTEES.has(choice):
		circuit_file().guarantee = choice
		var terms: Dictionary = Narrative.GUARANTEES[choice]
		Tide.note(self, "settlement_%s_%s" % [state.color, choice], statements.witness_name(self, terms.actor) + " · Your copy", terms.letter)
		choice = terms.ending
	var finalist: String = state.get("settlement_rival",{}).get("name","")
	if finalist != "": circuit_file().hearing_finalist = finalist
	inquiry()["12"] = choice
	apply_settlement(choice)
	return true

func file_chapter(level: int, choice: String) -> bool:
	if Ninth.active(self): return false
	if level not in [4, 8] or not record_available(level) or state.get("practice", false):
		return false
	var record := inquiry()
	if record.has(str(level)) or not Narrative.DECISIONS[level].has(choice):
		return false
	record[str(level)] = choice
	if level == 4:
		circuit_person("Nell").trust += 1 if choice == "letter" else -1
		change_relationship("Nell",1 if choice == "letter" else -1)
		if not record.has("8"):
			circuit_person("Len").status = "missing"
	else:
		circuit_person("Len").status = "alive" if choice == "station" else "dead"
	return true

func relief_account() -> String:
	var id: String = circuit_file().get("relief_shift","")
	if id == "": return ""
	if inquiry().get("12") == "witness":
		return social_actor(id) + " brings home the cancelled relief order. The registrar has returned the room key. The rent paid while the order stood is gone."
	return str(Narrative.RELIEF_ORDERS[id])

func apply_settlement(choice: String) -> void:
	apartment().last_settlement = choice
	var file := circuit_file()
	if choice in ["leave","sign"] and district_backing() < 2:
		var friends: Dictionary = Company.book(self).friends
		var available := Narrative.RELIEF_ORDERS.keys().filter(func(id): return id != persona_id() and circuit_person(social_actor(id)).status == "alive")
		var known := available.filter(func(id): return friends.has(id) and Company.present(self,id))
		if not available.is_empty():
			var id: String = available[0] if known.is_empty() else known[0]
			file.relief_shift = id
			if Company.book(self).guest == id: Company.book(self).guest = ""
			family_letter("relief_order_"+state.color,"Quay relief office · "+social_actor(id)+"’s forwarding address",relief_account())
	elif choice == "witness" and file.has("relief_shift"):
		family_letter("relief_return_"+state.color,"Quay relief office · "+social_actor(file.relief_shift)+"’s room key",relief_account())
	if file.get("audience") == "favour" and choice in ["publish", "leave"]:
		var purse := progress(state.color)
		var repaid := mini(18, purse.credits)
		purse.credits -= repaid
		file.receipt_settlement = {"cash":repaid, "shifts":18 - repaid}
	if choice == "witness" and file.has("receipt_settlement"):
		file.receipt_settlement.shifts = 0
	match choice:
		"sign":
			if not file.endings.has("sign"):
				progress(state.color).credits += credit_reward(12 if file.get("guarantee") == "wage_clause" else 24)
			circuit_person("The Host").trust += 2
		"publish":
			circuit_person("The Host").suspicion += 2
			circuit_person("Mara").respect += 2
		"leave":
			circuit_person("Nell").trust += 1
		"witness":
			circuit_person("Vale").respect += 2
	file.get_or_add("hearing_work",{})[choice] = statements.hearing_work(self,choice)
	file.endings[choice] = true

func dock_tally_stage() -> int:
	# Knowledge belongs to this persona and circuit. Revisiting a room cannot advance it.
	var route := itinerary()
	if route.get("story_revision",0) == Ninth.REVISION: return 0
	var cleared := int(progress(route.color).cleared)
	var record: Dictionary = progress(route.color).get("flood_inquiry", {})
	var palace_stage := 9
	while venue_on_route(palace_stage,route).id != "casino":
		palace_stage += 1
	if record.get("palace_claim_seen", false) or (record.has("8") and cleared >= palace_stage):
		return 3
	if record.has("4"):
		return 2
	return 1 if cleared > 0 else 0

func settlement_recollection(id: String) -> String:
	var file := circuit_file()
	var agreement: String = file.get("guarantee","")
	var amended := file.has("amended_from")
	if id == "mara":
		if file.get("kitchen_promise") == "broken": return kitchen_greeting(file)
		if agreement == "wage_clause":
			return "They changed the ruling. They didn’t take twelve credits out of my cooks’ pockets. I still have every pay slip." if amended else "Twelve for you, twelve across my counter. Mrs Pike asked to count hers twice. First time she’d ever been paid the whole shift."
		var meeting: Dictionary = file.get("reckonings",{}).get("mara",{})
		if meeting.get("scene") == "mara/kept":
			return "Six suppers. My name was enough for all six. You've got the count if the clerk comes asking." if meeting.pick == 0 else "The book’s still under my flour tin. I can tell you how many we fed. Nobody needs their names."
	if id == "len" and agreement == "print_run" and inquiry().get("8") == "station":
		return "Ren left my pencil mark just as I wrote it. People bring the paper to me now. I can tell them which shift was mine."
	if id == "ren" and agreement == "print_run":
		return "I set the new ruling under the date of the first edition. Len’s initials are still on his page. You can read both at the rail." if amended else "Len sent the proof back with his initials. I kept his pencil mark in the plate. See it there, just under the fare?"
	if id == "nell" and agreement == "second_key":
		return "Vale took a copy for court. I kept the key. A woman came round for her wage slip while you were out, and I could let her in." if amended else "That second key’s on my bootlace. Yesterday a porter asked for his page while you were playing. I could open the book for him myself."
	return ""

func kitchen_greeting(file: Dictionary) -> String:
	var meeting: Dictionary = file.get("reckonings",{}).get("mara",{})
	if meeting.get("scene","") == "mara/broken":
		return "I pinned your correction where he could reach it. I’m keeping the supper book. Cut when you’re ready." if meeting.pick == 0 else "You said the hearing needed those names. You have my answer. Shall we cut?"
	return "You read the kitchen names aloud. Somebody took my cook’s picture on her way home. We can play cards. That’s all."

func house_introduction() -> Dictionary:
	if not story_available() or state.get("practice",false): return {}
	var room := venue()
	var defender: String = boss_at(state.level).name
	var key := "%s/%s" % [room.id,defender]
	if apartment().get("house_introductions",{}).has(key): return {}
	var rail: Array = Stories.TITLE_RAIL[room.id]
	var speaker := "At the rail"
	var crew: Dictionary = staff.crew(self)
	for local: String in [rail[0],crew.bar,crew.server]:
		if backstories.ids.get(local,"__staff") != persona_id() and at_night_post(local,room.id):
			speaker = local
			break
	var line: String = rail[1]
	var holder: String = room.get("champion",chapter().boss).name
	if defender != holder:
		line += " " + str(Stories.CHALLENGER_REPUTATION.get(defender,"%s is defending the house title in %s’s place tonight." % [defender,holder]))
	return {"speaker":speaker,"text":line + " " + Stories.TABLE_TIPS[room.id],"key":key}

func table_story_lines() -> Array:
	var lines := []
	var heard: Dictionary = circuit_file().get("story_heard", {})
	var arrivals := Company.arrival(self)
	var remembered: Dictionary = apartment().get("passages_heard", {})
	if not Ninth.active(self) and not arrivals.is_empty() and not Company.earlier_copy(self,venue().id):
		var thread: String = Narrative.TABLE_THREADS.get(venue().id, "")
		if not thread.is_empty():
			lines.append({"speaker":"", "text":thread})
	for actor in state.get("withdrawals",{}):
		var replacement: String = state.withdrawals[actor]
		var key: String = "withdrawal/"+actor+"/"+replacement
		if not heard.has(key):
			lines.append({"speaker":"","text":"%s declined the fixture. The steward has given the house seat to %s. The published rules and purse still stand." % [actor,replacement],"memory":key})
	for intro in state.get("introductions", []):
		if state.get("withdrawals",{}).has(intro.name): continue
		var spoken: String = intro.text
		var recall := settlement_recollection(backstories.ids.get(intro.name,""))
		if recall != "": spoken = recall
		var key: String = "intro/" + intro.name + "/" + spoken
		if not heard.has(key) and not (apartment().get("personal_introductions",{}).has(intro.name) and spoken == first_words(intro.name)):
			lines.append({"speaker":intro.name, "text":spoken, "memory":key})
	# Some itineraries seat other rivals here. Give the local a first meeting of their own.
	if not arrivals.is_empty():
		var local: String = arrivals[0].speaker
		var local_id: String = backstories.ids.get(local, "")
		if not local_id.is_empty() and Narrative.FIRST_WORDS.has(local_id):
			var greeting := settlement_recollection(local_id)
			if greeting == "": greeting = first_words(local)
			var key := "intro/" + local + "/" + greeting
			if not heard.has(key) and not (apartment().get("personal_introductions",{}).has(local) and greeting == first_words(local)) and not lines.any(func(line): return line.speaker == local):
				lines.append({"speaker":local, "text":greeting,"memory":key})
	if not Ninth.active(self): lines.append_array(arrivals)
	var loss := Company.retry_line(self)
	if not loss.is_empty() and not heard.has(loss.memory):
		lines.append(loss)
	for change in statements.room_changes(self):
		if not heard.has(change.memory):
			lines.append(change)
			break
	var finalist: String = state.get("settlement_rival", {}).get("name", "")
	if not Ninth.active(self) and not arrivals.is_empty() and Narrative.FINAL_HEARING.has(finalist):
		lines.append({"speaker":finalist, "text":Narrative.FINAL_HEARING[finalist][0]})
	return lines.filter(func(line):
		if line.get("memory","").begins_with("case/"):
			return true
		var voice: String = line.get("speaker","")
		return not remembered.get(voice,{}).has(line.text))

func heard_briefing(lines: Array) -> void:
	if Following.enabled(self): Harbour.book(self).get_or_add("seen",{})[venue().id] = true
	if venue().id == "casino":
		inquiry().palace_claim_seen = true
	var file := circuit_file()
	if not Company.arrival(self).is_empty():
		file.get_or_add("guided_addresses", []).append(venue().id)
	var remembered: Dictionary = apartment().get_or_add("passages_heard", {})
	for line in lines:
		remembered.get_or_add(line.get("speaker",""), {})[line.text] = true
		if line.has("memory"):
			file.get_or_add("story_heard", {})[line.memory] = true

func meet_rivals(introduce := false) -> void:
	for rival in state.players.slice(1):
		var id: String = backstories.ids.get(rival.name, "")
		var affinity: int = rival.get("memory", {}).get("affinity", 0)
		for previous_color in profile.colors:
			if previous_color != state.color:
				affinity = maxi(affinity, profile.colors[previous_color].get("rivals", {}).get(rival.name, {}).get("affinity", 0))
		backstories.visit(profile, id, story_table(), venue().name, affinity)
		if introduce and not id.is_empty():
			var previous := meet_character(id, "rival")
			var introduced: bool = apartment().get("personal_introductions",{}).has(rival.name)
			if introduced and previous.is_empty():
				previous = {"role":"contact"}
			elif not introduced and not previous.has("place") and not previous.has("choice") and not previous.has("conversation"):
				previous = {}
			if previous.is_empty():
				for earlier in profile.colors.values():
					var recent: Dictionary = earlier.get("rivals", {}).get(rival.name, {})
					if not recent.get("results", {}).is_empty():
						previous = {"venue": "", "choice": recent.get("last_choice", "")}
						break
			var fallback := "I’m %s. %s" % [rival.name, stories.line(rival.name, "arrival", {})]
			var comment := first_words(rival.name) if previous.is_empty() else Narrative.greeting(id, previous, venue().name, persona_name(), fallback)
			if comment.is_empty(): comment = fallback
			var file: Dictionary = progress(state.color).get("circuit_file", {})
			var relationship: Dictionary = file.get("people", {}).get(rival.name, {})
			if rival.name == "Mara" and file.get("kitchen_promise") == "broken":
				comment = kitchen_greeting(file)
			elif rival.name == "June" and file.get("interviews", {}).get("3", true) == false:
				comment = "The clerk’s sister still waits for him at the station. If you see her, let her speak first."
			elif relationship.get("suspicion", 0) > 0:
				comment += " We’ll keep our voices down this time."
			state.introductions.append({"name": rival.name, "text": comment})
			record_line(rival.name, comment)
		refresh_persona_unlock(id)

func meet_visitor(id: String) -> bool:
	if not story_available() or not visitor_guests().has(id):
		return false
	var affinity: int = progress(state.color).visitors.bonds.get(id, {}).get("regard", 0)
	for previous_color in profile.colors:
		if previous_color != state.color:
			affinity = maxi(affinity, profile.colors[previous_color].get("visitors", {}).get("bonds", {}).get(id, {}).get("regard", 0))
	var fresh := backstories.visit(profile, id, story_table(), venue().name, affinity)
	refresh_persona_unlock(id)
	return fresh

func campaign_table_key(color_id: String, level: int) -> String:
	var prefix := "" if persona_id().is_empty() else persona_id() + ":"
	return prefix + ("%s:%02d" % [color_id, level])

func story_table() -> String:
	return campaign_table_key(state.color, state.level)

# A regular carries their conversations between houses. Old saves filed heard
# lines under each table, so collect those once when the speaker is next needed.
func visitor_topics_heard(id: String) -> Dictionary:
	var visits: Dictionary = progress(state.color).visitors
	var speakers: Dictionary = visits.get_or_add("topics_heard",{})
	if not speakers.has(id):
		var heard := {}
		for meeting: Dictionary in visits.meetings.values():
			if not meeting.has(id): continue
			var past: Dictionary = meeting[id]
			for topic in past.get("spoken_topics",[]): heard[topic] = true
			if past.get("discovery_spoken",false) and past.has("discovery"):
				heard[past.discovery] = true
			var last: String = past.get("last_spoken","")
			if not last.is_empty() and not past.has("spoken_topics"):
				for topic in visitors.npc(id).dialogue + biography_lines(id):
					if last.ends_with(topic): heard[topic] = true
		speakers[id] = heard
	return speakers[id]

func visitor_visit(id: String) -> Dictionary:
	var before := backstories.heard(profile, id).size()
	meet_visitor(id)
	var visit := visitors.meeting(progress(state.color), id, state.level)
	backstories.impression(profile, id, progress(state.color).visitors.bonds[id], "regard")
	if not visit.has("recognition_checked"):
		visit.recognition_checked = true
		var prior := meet_character(id, "visitor")
		var guest := visitors.npc(id)
		var introduced: bool = apartment().get("personal_introductions",{}).has(guest.name)
		if introduced and prior.is_empty():
			prior = {"role":"contact"}
		elif not introduced and not prior.has("place") and not prior.has("choice") and not prior.has("conversation"):
			prior = {}
		if not prior.is_empty():
			visit.recognition = Narrative.greeting(id, prior, venue().name, persona_name(), "")
		else:
			var greeting := first_words(guest.name)
			visit.introduction = guest.dialogue[visit.line] if greeting.is_empty() else greeting
	if before > 0 and backstories.heard(profile, id).size() > before and not visitors.has_offer(progress(state.color), id, state.level):
		visit.discovery = biography_lines(id)[before]
	return visit

func biography_lines(actor_id: String) -> Array:
	if itinerary().get("story_revision",0) == Ninth.REVISION and Ninth.PATRON_BIOGRAPHY.has(actor_id):
		return Ninth.PATRON_BIOGRAPHY[actor_id]
	return backstories.content.cast.get(actor_id,{}).get("beats",[])

func visitor_print(id: String) -> String:
	var signature: String = color(state.color).visitor_prizes[id]
	return signature if Changes.available(progress(state.color),signature) else offer_card()

func unlock_visitor_print(id: String) -> String:
	var print := visitor_print(id)
	if not print.is_empty():
		Changes.award(self, market_candidates(), visitors.npc(id).name, print)
	return print

func visitor_offer(id: String) -> Dictionary:
	var visitor := visitors.npc(id)
	var collection := progress(state.color)
	if not visitors.has_offer(collection, id, state.level):
		return {"enabled": false, "conversation": true, "text": ""}
	var offer := {"enabled": true, "conversation": false, "text": ""}
	var bond: Dictionary = collection.visitors.bonds.get(id, {})
	match visitor.offer:
		"drink":
			offer.enabled = state.level < LEVELS
			var drink: Dictionary = drinks.index[Drinks.SUBSTITUTIONS[visitor.item]]
			offer.text = drink.name + " for the next venue · " + drink.text + " · " + str(drink.duration) + " rounds"
		"quest":
			offer.enabled = state.level < LEVELS
			offer.text = "Next venue: " + Stories.QUESTS[visitor.trait] + commission_terms(visitor.trait) + " · Earn " + visitor.item + (", a card change, and %d credits" % credit_reward(6) if not collection.get("paid_commissions", {}).has(id) else " · bounty already collected")
			if voucher_quest_available(id):
				offer.text += " · Drinks voucher"
			for job in collection.visitors.quests:
				if job.id == id and not job.done and (not job.get("abandoned",false) or job.level == state.level+1):
					offer.enabled = false
					offer.text = "You withdrew from this table’s commission." if job.get("abandoned",false) else "I’m still waiting to hear how you get on at " + venue_at(job.level).name + "."
					break
		"tip":
			offer.text = "Ask for the visitor’s thoughts on table strategy."
		"market":
			var price := market_price(visitor.name)
			offer.enabled = not visitor_print(id).is_empty() and Changes.ledger(collection).points >= price
			offer.text = "Card choice · " + print_label(visitor_print(id)) + " · " + str(price) + " Cassino points (installation included)"
			offer.price = price
		"trade":
			var spare := trade_card()
			var reward := visitor_print(id)
			offer.enabled = not spare.is_empty() and not reward.is_empty()
			if reward.is_empty():
				offer.text = "The tray is empty. There are no more card choices here."
			elif spare.is_empty():
				offer.text = "Replace an already upgraded card in your deck. Bring me the old card when you come back."
			else:
				offer.text = "Trade " + print_label(spare) + " for " + print_label(reward)
		"steal":
			offer.enabled = collection.credits >= 5 and not visitor_print(id).is_empty()
			offer.text = "50% chance of a card change · Otherwise Cress keeps 5 credits"
		"gift":
			offer.enabled = not visitor_print(id).is_empty()
			offer.text = "Accept " + print_label(visitor_print(id)) + " as a card-change option"
		"loan":
			offer.enabled = collection.debt == 0
			offer.text = "+16 credits, +20 debt · Up to 6 repaid on each clear"
		"duel":
			var membership := membership_seat_notice(venue().id)
			if not membership.is_empty(): return {"enabled":false,"conversation":false,"text":membership}
			offer.enabled = collection.credits >= visitor.stake
			var prize := " and " + print_label(visitor_print(id)) if not visitor_print(id).is_empty() else ""
			offer.text = "One deal · Stake %d credits · Win %d credits%s · Ties refund the stake" % [visitor.stake, visitor.payout, prize]
	if visitor.offer in ["steal", "gift"] and collection.get("claimed_offers", {}).has(id + "/" + str(venue().id)):
		offer.enabled = false
		offer.text = "You have already settled this offer here."
	return offer

func talk_to_visitor(id: String, accept: bool) -> bool:
	if not visitor_guests().has(id):
		return false
	var visitor := visitors.npc(id)
	var collection := progress(state.color)
	var visit := visitor_visit(id)
	if not visitors.has_offer(collection, id, state.level) or visit.status != "open":
		return false
	if not accept:
		if visitor.offer == "quest":
			if visit.get("commission_declined",false): return false
			visit.commission_declined = true
			visit.reply = visitor.decline_line
			return true
		visitors.remember(collection, id, state.level, "you passed on their offer.", 0)
		meet_character(id, "visitor")
		story_connections()[id].conversation = "you passed on their offer."
		story_connections()[id].conversation_venue = venue().name
		visit.reply = visitor.decline_line
		return true
	var offer := visitor_offer(id)
	if (visitor.offer=="duel" and fatigued()) or not offer.enabled:
		return false
	var result: String
	var regard := 1
	if visitor.offer in ["steal", "gift"]:
		collection.get_or_add("claimed_offers", {})[id + "/" + str(venue().id)] = true
	match visitor.offer:
		"drink":
			var key := str(state.level + 1)
			var gifts := drinks.legacy_gifts(collection.visitors.drinks.get(key, []))
			gifts.append({"id": Drinks.SUBSTITUTIONS[visitor.item], "source": visitor.name})
			collection.visitors.drinks[key] = gifts
			result = "you accepted a drink. It will be waiting at the next venue."
		"quest":
			collection.visitors.quests.append({"id": id, "level": state.level + 1, "trait": visitor.trait, "done": false})
			result = "you agreed to try their challenge at the next venue."
		"tip":
			result = Strategy.advice(state)
		"market":
			Changes.ledger(collection).points -= offer.price
			result = "you bought a choice featuring " + print_label(unlock_visitor_print(id)) + "."
			Changes.ledger(collection).queue.back().prepaid = true
		"trade":
			var spare := trade_card()
			var bought := unlock_visitor_print(id)
			collection.owned.erase(spare)
			result = "you exchanged " + print_label(spare) + " for a choice featuring " + print_label(bought) + "."
		"steal":
			if visitors.rng.randf() < .5:
				result = "you caught the switch and earned a choice featuring " + print_label(unlock_visitor_print(id)) + "."
			else:
				collection.credits -= 5
				regard = -2
				result = "Cress slipped away with your five credits."
		"gift":
			result = "you accepted a choice featuring " + print_label(unlock_visitor_print(id)) + "."
		"loan":
			collection.credits += 16
			collection.debt += 20
			result = "you took the advance. Lev will collect after table wins."
		"duel":
			collection.credits -= visitor.stake
			visit.status = "duel"
			var paused := state.duplicate(true)
			state = {"color": paused.color, "level": paused.level, "dealer": 1, "varied_route": paused.varied_route,
				"route_prefix": paused.get("route_prefix", 0), "sweep_scoring": paused.sweep_scoring,
				"visitor_duel": {"id": id, "paused": paused, "stake": visitor.stake, "payout": visitor.payout}}
			start_table()
			return true
	if visitor.offer != "quest" and regard > 0:
		visitors.record_item(collection, visitor)
		discover_character_item(id, visitor.item)
	# Service offers still have a unique print in the deck catalogue.
	if visitor.offer in ["drink", "tip", "loan"] and Changes.available(collection,color(state.color).visitor_prizes[id]):
		result += " They included a choice featuring " + print_label(unlock_visitor_print(id)) + "."
	var keepsake: String = {"bea": "paper_crane", "suri": "cinder_lapel_pin"}.get(id, "")
	if not keepsake.is_empty() and QuestRewards.collectible(self, keepsake, visitor.name):
		var gift_name: String = loot.item(keepsake).name
		result += " They offered you " + gift_name + "."
	visitors.remember(collection, id, state.level, result, regard)
	meet_character(id, "visitor")
	story_connections()[id].conversation = result
	story_connections()[id].conversation_venue = venue().name
	visit.reply = result if visitor.offer == "tip" else visitor.accept_line
	if result.contains("choice featuring"):
		var held := Changes.pending(self)
		if not held.is_empty() and held.source == visitor.name and not Changes.affordable(self,held):
			visit.reply += " I’ll put the pair aside for you. Look in View Deck after your next win."
	return true

func equipped_collectible() -> Dictionary:
	return loot.item(state.get("loot_item", ""))

# The reward and the completed match are committed in the same save.
func victory_reward(source: String) -> void:
	if state.has("victory_reward"):
		return
	state.victory_reward = loot.roll_reward(profile, source, true)
	var luck := 0.01 if backstories.journal(profile).origin == "bookie" else 0.0
	if drinks.rng.randf() < DRINK_VOUCHER_CHANCE + luck:
		profile.drink_vouchers = drink_vouchers() + 1
		state.victory_reward.drink_voucher = true
	if advice_rng.randf() < ADVICE_CHEST_CHANCE:
		grant_advice_voucher()
		state.victory_reward.advice_voucher = true

func side_match_payout(key: String, amount: int, source: String, previously_won := false) -> int:
	var account := Collectibles.account(profile)
	var wins: Dictionary = account.get_or_add("awards", {})
	state.replay_payout = previously_won or wins.has(key)
	wins[key] = true
	victory_reward(source)
	return credit_reward(replay_credits(amount) if state.replay_payout else amount)

func replay_credits(amount: int) -> int:
	var account := Collectibles.account(profile)
	# Keep fractional credits for small appearance fees across repeat wins.
	var quarters := int(account.get("credit_quarters", 0)) + amount
	account.credit_quarters = quarters % 4
	return floori(quarters / 4.0)

func equip_reward(id: String) -> bool:
	var previous: String = Collectibles.account(profile).equipped
	if not loot.equip(profile, id):
		return false
	if persist_profile() == OK:
		return true
	Collectibles.account(profile).equipped = previous
	return false

func can_use_collectible(selected := {}) -> bool:
	if state.is_empty() or is_classic() or is_guest_duel() or Ladder.card_count_title(self) or needs_opening_draw() or state.turn != 0 or not state.result.is_empty() \
			or state.get("loot_used", false) or state.get("awaiting_seat",false) or state.get("awaiting_claim",false):
		return false
	match equipped_collectible().get("kind"):
		"tide_egg": return Ladder.fixture_active(self)
		"xray":
			return not next_rival_with_cards().is_empty()
		"ace":
			return not selected.is_empty() and selected.rank != 1 and state.players[0].hand.has(selected) \
				and state.deck.any(func(card): return card.rank == 1) and Rules.reserves(state.players[0], selected, state.table)
	return false

func next_rival_with_cards() -> Dictionary:
	for rival: Dictionary in state.players.slice(1):
		if not rival.hand.is_empty(): return rival
	return {}

func collectible_reveals_card(seat: int, card: String) -> bool:
	var reveal: Dictionary = state.get("loot_reveal",{})
	return reveal.get("seat",-1) == seat and (reveal.get("id","") == card or card in reveal.get("cards",[]))

func use_collectible(selected := {}) -> bool:
	if not can_use_collectible(selected):
		return false
	var item := equipped_collectible()
	match item.kind:
		"tide_egg": state.loot_armed = true
		"ace":
			var index: int = state.deck.find_custom(func(card): return card.rank == 1)
			var hand_index: int = state.players[0].hand.find(selected)
			state.players[0].hand[hand_index] = state.deck[index]
			state.deck[index] = selected
		"xray":
			var rival := next_rival_with_cards()
			state.loot_reveal = {"seat":rival.seat,"id":rival.hand[0].id}
			if item.get("full_hand",false): state.loot_reveal.cards = rival.hand.map(func(card): return card.id)
	state.loot_used = true
	return true

func advice_vouchers() -> int:
	return int(profile.get("advice_vouchers",0))

func grant_advice_voucher() -> void:
	profile.advice_vouchers = advice_vouchers() + 1

func voucher_turn() -> bool:
	return not state.is_empty() and not is_classic() and not state.get("practice",false) and state.turn == 0 and state.result.is_empty() and not needs_opening_draw() and not state.get("awaiting_claim",false) and not state.get("awaiting_seat",false)

func voucher_bonus(move: Dictionary) -> float:
	if move.type != "capture":
		return 0
	var value := 5.0 if move.remaining.is_empty() else 0.0
	if not is_guest_duel():
		value += sqrt(float(capture_score(move).points))
	return value

func redeem_advice() -> Dictionary:
	if not voucher_turn():
		return {}
	if state.has("voucher_move"):
		return state.voucher_move
	if advice_vouchers() == 0:
		return {}
	var move := Opponent.choose(state.table,player(),voucher_bonus)
	if move.is_empty():
		return {}
	state.voucher_move = move
	profile.advice_vouchers = advice_vouchers() - 1
	if save() != OK:
		state.erase("voucher_move")
		grant_advice_voucher()
		return {}
	return move

func commission_terms(trait_id: String) -> String:
	var origin := backstories.origin(profile)
	if trait_id == origin.get("easy", ""):
		return " · Your trade also qualifies with a capture of two or more table cards"
	if trait_id == origin.get("hard", ""):
		return " · Your employer requires two demonstrations"
	return ""

func check_visitor_quests(move: Dictionary, previous_rank: int) -> void:
	var collection := progress(state.color)
	for quest in collection.visitors.quests:
		if quest.done or quest.get("abandoned",false) or quest.level != state.level:
			continue
		var origin := backstories.origin(profile)
		var favoured: bool = quest.trait == origin.get("easy", "")
		var alternate: bool = favoured and move.type == "capture" and Rules.cards_in(move.items).size() >= 2
		if not alternate and not stories.met(quest.trait, move, {"streak": state.streak, "previous_rank": previous_rank}):
			continue
		if quest.trait == origin.get("hard", "") and not quest.get("demonstrated", false):
			quest.demonstrated = true
			state.visitor_notice = "First demonstration recorded. Your employer needs one more."
			continue
		var guest := visitors.npc(quest.id)
		quest.done = true
		var paid: Dictionary = collection.get_or_add("paid_commissions", {})
		var bounty := 0 if paid.has(quest.id) else credit_reward(6)
		if not paid.has(quest.id): award_relationship_stage(guest.name)
		paid[quest.id] = true
		collection.credits += bounty
		var print := unlock_visitor_print(guest.id) if bounty > 0 else ""
		if not collection.visitors.items.has(guest.item):
			QuestRewards.offer(self,"commission",guest.id,guest.item,"A keepsake from "+guest.name+" for completing their commission.",guest.name)
		collection.visitors.bonds[quest.id].last = "you completed " + guest.item + "."
		state.visitor_notice = guest.name + " · Quest complete · +%d credits" % bounty + (" and " + print_label(print) if not print.is_empty() else "")
		if voucher_quest_available(guest.id):
			profile.get_or_add("drink_voucher_quests", []).append(guest.id)
			QuestRewards.offer(self,"voucher",guest.id,"Drinks voucher","Redeem this at the bar for a drink.",guest.name)
			state.visitor_notice += " · Drinks voucher"
		if favoured and not profile.get("origin_sponsor", false):
			var room := circuit_room(origin.room)
			if not room.invited:
				profile.origin_sponsor = true
				room.invited = true
				Tide.note(self, "origin_sponsor", guest.name + " · Letter of introduction",
					"Your work on my commission will stand as a reference at the " + str(Circuit.ROOMS[origin.room][0]) + ". Bring the usual stake. They will waive the qualifying deals.")
				state.visitor_notice += " · Private invitation"
		maybe_reward_drink(guest.name)

func visitor_status() -> Array:
	if is_classic() or is_guest_duel():
		return []
	var collection := progress(state.color)
	var messages := []
	for quest in collection.visitors.quests:
		if quest.level == state.level and not quest.get("abandoned",false):
			messages.append(( "Completed · " if quest.done else "Visitor quest · ") + Stories.QUESTS[quest.trait] + commission_terms(quest.trait))
	return messages

func prepare_event() -> void:
	var collection := progress(state.color)
	var level := str(state.level) + (":title" if state.has("title_level") else "")
	var returning := {}
	for rival in state.players.slice(1):
		if TableReactions.relationship(self,rival.name,false) == "distant": continue
		var candidate := Memory.rematch(collection, rival, venue().id)
		if not candidate.is_empty() and (returning.is_empty() or candidate.retry):
			returning = candidate
			if candidate.retry:
				break
		if candidate.is_empty() and rival.memory.has("past_boss_color"):
			var past := color(rival.memory.past_boss_color)
			var stance: int = rival.memory.affinity
			returning = {"id": "boss-return-" + rival.name, "speaker": rival.name, "title": "Back in a New Color",
				"text": "%s remembers facing your %s deck. This time their cards carry the %s colors." % [
					rival.name, past.name, color(state.color).name],
				"type": "tip" if stance >= 2 else "streak" if rival.boss_id != "last-call" else "sweep",
				"status": "pending", "rematch": true, "retry": false, "stake": 6 if stance <= -2 else 0}
	if state.has("title_level") and not collection.events.has(level) and not table_encounter().is_empty():
		collection.events[level] = {"status": "quiet"}
	if not collection.events.has(level):
		var forced: bool = returning.get("retry", false) or str(returning.get("id", "")).begins_with("boss-return-")
		if forced:
			collection.events[level] = returning
		else:
			if not returning.is_empty():
				returning.ordinary = true
			collection.events[level] = campaign_event(returning)
			var qualifier: Dictionary = collection.events.get(state.get("qualifier_summary",{}).get("event_key",""),{})
			if qualifier.has("id") and qualifier.id == collection.events[level].get("id",""):
				collection.events[level] = {"status":"quiet"}
	state.event_key = level
	var first: Dictionary = collection.events[level]
	if first.get("status", "") in ["quest", "pending", "tip"] or first.get("rematch", false):
		return
	# An attempt at a boss or venue can earn one follow-up, even after its original encounter.
	var repeat := level + ":return"
	if not returning.is_empty() and collection.rivals[returning.speaker].results.get(venue().id, {}).get("lost", 0) > 0:
		if not collection.events.has(repeat):
			collection.events[repeat] = returning
		state.event_key = repeat

func event_speakers() -> Array:
	var names: Array = state.players.slice(1).map(func(rival): return rival.name)
	for who in state.get("qualifier_summary",{}).get("speakers",[]):
		if who not in names and patron_available(who,backstories.ids.get(who,"")) and at_night_post(who,venue().id):
			names.append(who)
	for id in visitor_guests():
		names.append(visitors.npc(id).name)
	return names.filter(func(actor): return not Social.refuses(self,actor))

func campaign_event(returning := {}) -> Dictionary:
	var events: Dictionary = progress(state.color).events
	var prior: String = str(state.level - 1)
	if events.get(prior, {}).get("status", "quiet") != "quiet" or events.get(prior + ":return", {}).get("status", "quiet") != "quiet":
		return {"status": "quiet"}
	var chapter_start: int = state.level - (state.level - 1) % 4
	for level in range(chapter_start, state.level):
		var earlier: Dictionary = events.get(str(level), {})
		if (not earlier.get("rematch", false) or earlier.get("ordinary", false)) and earlier.get("status", "quiet") != "quiet":
			return {"status": "quiet"}
	var scripted := "bar-tab" if state.color == "red" and state.level == 1 and progress("red").cleared == 0 else ""
	return stories.chapter_event(venue().id, event_speakers(), scripted, venue_offer_available, returning)

func venue_offer_available(event: Dictionary) -> bool:
	var collection := progress(state.color)
	if int(event.get("stake", 0)) > collection.credits:
		return false
	match event.type:
		"loan": return collection.debt == 0
		"market": return not offer_card().is_empty() and (Changes.ledger(collection).points >= market_price(event.speaker) or not trade_card().is_empty())
	return true

func current_event() -> Dictionary:
	if Ladder.active(self) or is_classic() or is_guest_duel():
		return {}
	var collection := progress(state.color)
	var key: String = state.get("event_key", str(state.level))
	if not collection.events.has(key):
		collection.events[key] = campaign_event()
	var event: Dictionary = collection.events[key]
	if event.get("status") == "pending":
		var speaker: String = event.get("speaker", "")
		if not event_speakers().has(speaker): return {"status": "quiet"}
		if event.get("rematch",false) and TableReactions.relationship(self,speaker,false) == "distant":
			return {"status": "quiet"}
		if str(event.get("id","")).begins_with("rematch-"):
			event.text = Memory.rematch_offer(event)
	return event

func market_candidates() -> Array:
	var deck := color(state.color)
	var pool := []
	var level := mini(LEVELS, int(state.level) + 1)
	for shelf in range(level,0,-1):
		pool.append_array(deck.rewards[shelf])
	pool.append_array(deck.starters.slice(0,mini(5,level)*3))
	return pool

func offer_card() -> String:
	var wallet := progress(state.color)
	for id in market_candidates():
		if Changes.available(wallet,id):
			return id
	return ""

func market_price(speaker: String) -> int:
	var collection := progress(state.color)
	var id: String = backstories.ids.get(speaker, "")
	var regard: int = collection.visitors.bonds.get(id, {}).get("regard", 0)
	var rapport: int = collection.rivals.get(speaker, {}).get("affinity", 0)
	var district := floori((state.level - 1) / 4.0)
	var person: Dictionary = circuit_file().get("people", {}).get(speaker, {})
	var goodwill := signi(int(person.get("trust", 0)) - int(person.get("suspicion", 0)))
	var personal_terms := signi(relationship_value(speaker) - 5)
	return 6 + 2 * district - clampi(regard + rapport + goodwill + personal_terms + int(collection.standing), -3, 3)

func pending_venue_events() -> Array:
	var active := current_event()
	var events := [active] if active.get("status") == "pending" else []
	var key: String = state.get("qualifier_summary",{}).get("event_key","")
	var earlier: Dictionary = progress(state.color).events.get(key,{})
	if earlier.get("status") == "pending" and not is_same(earlier,active) and earlier.speaker in event_speakers():
		events.append(earlier)
	return events

func event_options(event := {}) -> Array:
	if event.is_empty(): event = current_event()
	if event.get("status") != "pending":
		return []
	var collection := progress(state.color)
	var offer := offer_card()
	var choices := []
	match event.type:
		"help":
			choices.append({"id": "help", "label": "Cover the cost · 8 credits", "enabled": collection.credits >= 8})
			choices.append({"id": "witness", "label": "Stay and back them up", "enabled": true})
		"market":
			var cost := market_price(event.speaker)
			var trade := trade_card()
			var caption: String = "Card choice · " + print_label(offer) + " · " + str(cost) + " Cassino points (installed)" if not offer.is_empty() else "No new card changes here"
			choices.append({"id": "buy", "label": caption, "enabled": not offer.is_empty() and Changes.ledger(collection).points >= cost})
			choices.append({"id": "trade", "label": "Trade " + print_label(trade) + " for " + print_label(offer) if not trade.is_empty() and not offer.is_empty() else "Trade · requires a retired card", "enabled": not trade.is_empty() and not offer.is_empty()})
		"shady":
			choices.append({"id": "shady", "label": "Take " + print_label(offer) + " · 5 credits, −2 standing", "enabled": not offer.is_empty() and collection.credits >= 5})
			choices.append({"id": "report", "label": "Turn it in · +1 standing", "enabled": true})
		"tip":
			choices.append({"id": "tip", "label": "Ask about table strategy", "enabled": true})
		"loan":
			choices.append({"id": "loan", "label": "Take the advance · +16 credits, +20 debt", "enabled": collection.debt == 0})
		_:
			var stake: int = event.get("stake", 0)
			if state.result.is_empty() and is_same(event,current_event()):
				choices.append({"id": "quest", "label": "Take the challenge" + (" · stake %d credits" % stake if stake else ""),
					"enabled": collection.credits >= stake})
			else:
				choices.append({"id":"debrief", "label":"Ask how the deal looked from the rail", "enabled":true})
	choices.append({"id":"pass", "label":"Pass and play" if state.result.is_empty() else "Decline", "enabled":true})
	return choices

func trade_card() -> String:
	var collection := progress(state.color)
	for id in collection.owned:
		if color(state.color).variants.has(id) and not collection.equipped.values().has(id) and not Changes.ledger(collection).queue.any(func(batch): return id in batch.get("ids",[])):
			return id
	return ""

func print_label(id: String) -> String:
	if id.is_empty():
		return ""
	var variant: Dictionary = color(state.color).variants[id]
	var slot := bound_slot(id)
	return Rules.RANKS[int(slot.substr(1))] + slot.left(1) + " " + variant.name

func unlock_event_print() -> String:
	var offer := offer_card()
	if not offer.is_empty():
		Changes.award(self,market_candidates(),"Card dealer",offer)
	return offer

func resolve_event(choice: String, event := {}) -> bool:
	if event.is_empty(): event = current_event()
	if not event_options(event).any(func(option): return option.id == choice and option.enabled):
		return false
	var collection := progress(state.color)
	var affinity := {"help": 2, "witness": 1, "buy": 1, "trade": 2, "shady": 1, "report": -2, "tip": 1, "loan": 1}
	event.status = "resolved"
	match choice:
		"help":
			collection.credits -= 8
			collection.standing += 2
			var found := unlock_event_print()
			event.outcome = "You helped. A grateful regular offered a card choice featuring " + print_label(found) + "." if not found.is_empty() else "You helped. Your standing rose by 2."
		"witness":
			collection.standing += 1
			event.outcome = "They didn't have to face it alone. Your standing rose by 1."
		"buy":
			Changes.ledger(collection).points -= market_price(event.speaker)
			event.outcome = "Purchased a choice featuring " + print_label(unlock_event_print()) + "."
			Changes.ledger(collection).queue.back().prepaid = true
		"trade":
			var offered := trade_card()
			var found := unlock_event_print()
			collection.owned.erase(offered)
			event.outcome = "Traded " + print_label(offered) + " for a choice featuring " + print_label(found) + "."
		"shady":
			collection.credits -= 5
			collection.standing -= 2
			event.outcome = "Took " + print_label(unlock_event_print()) + ". Your standing fell by 2."
		"report":
			collection.standing += 1
			event.outcome = "You turned the unlisted card in. Your standing rose by 1."
		"tip","debrief":
			event.outcome = share_strategy(event.speaker)
		"loan":
			collection.credits += 16
			collection.debt += 20
			event.outcome = "You took the advance. Up to 6 credits go toward the debt on each table win."
		"quest":
			collection.credits -= event.get("stake", 0)
			event.status = "quest"
			event.outcome = Stories.QUESTS[event.type]
		_:
			event.outcome = "You went straight to the table."
	if affinity.has(choice):
		shift_rival(event.speaker, affinity[choice])
		record_daily_relationship(event.speaker,affinity[choice])
		var phrases := {"help": "cover the expense", "witness": "speak up", "buy": "buy a card change",
			"trade": "trade retired cards", "shady": "take the unlisted card", "report": "turn in the card",
			"tip": "ask for advice", "loan": "take the advance"}
		Memory.memory(collection, event.speaker).last_choice = phrases[choice]
		var character: String = backstories.ids.get(event.speaker, "")
		if not character.is_empty():
			meet_character(character, "rival")
			story_connections()[character].choice = phrases[choice]
			story_connections()[character].choice_venue = venue().name
	state.notice = event.outcome
	return true

func check_side_quest(move: Dictionary, previous_rank: int) -> void:
	var event := current_event()
	if event.get("status") != "quest":
		return
	if not stories.met(event.type, move, {"streak": state.streak, "previous_rank": previous_rank}):
		return
	event.status = "completed"
	shift_rival(event.speaker, 2)
	var collection := progress(state.color)
	var stake: int = event.get("stake", 0)
	var paid: Dictionary = collection.get_or_add("paid_challenges", {})
	var key := "%s/%s/%s" % [venue().id, event.speaker, event.type]
	var bounty := 0 if paid.has(key) else credit_reward(8)
	if not paid.has(key): award_relationship_stage(event.speaker)
	paid[key] = true
	collection.credits += bounty + stake
	var award := unlock_event_print() if bounty > 0 else ""
	event.outcome = ("Rematch challenge won" if event.get("rematch", false) else "Side quest complete") + " · +%d credits" % bounty + (" · stake returned" if stake else "") + (" · " + print_label(award) if not award.is_empty() else "")
	state.notice = event.outcome
	maybe_reward_drink(event.speaker)

func share_strategy(speaker: String, move := {}) -> String:
	# Away from the felt, a friend can offer a general tip without commenting
	# on the still face-down opening deal or treating a finished deal as live.
	var off_table: bool = state.get("awaiting_seat",false) or not state.result.is_empty()
	var tip: String = Strategy.GUIDE[(int(state.level)-1) % (Strategy.GUIDE.size()-1)][1] if off_table else Strategy.advice(state, move)
	record_line(speaker, tip)
	return tip

func can_share_strategy(id: String, visitor: bool) -> bool:
	if is_classic() or is_guest_duel(): return false
	var speaker: String = visitors.npc(id).get("name",id) if visitor else id
	var actor: String = id if visitor else private_games.actor_id(self,speaker)
	var person: Dictionary = circuit_file().people.get(speaker,{})
	if Household.distant(self,speaker) or disliked(speaker,actor): return false
	if speaker == "Mara" and Ninth.mara_withholds_backing(self): return false
	if person.get("status","alive") != "alive" or person.get("suspicion",0) > person.get("trust",0) + 1: return false
	if id.to_lower() == "mara" and circuit_file().get("kitchen_promise") == "broken": return false
	var collection := progress(state.color)
	if visitor:
		var disposition: String = statements.record(self, id).get("ending", "")
		return id in visitor_guests() and disposition != "exposed" and (disposition == "backed" or collection.visitors.bonds.get(id, {}).get("regard", 0) > 0)
	return state.players.slice(1).any(func(seat): return seat.name == id) and collection.rivals.get(id, {}).get("affinity", 0) > 0

func friendly_tip(id: String, visitor: bool, once := false) -> String:
	if not can_share_strategy(id, visitor): return ""
	var tips: Dictionary = state.get_or_add("friendly_strategy", {})
	var key := "%d:%s:%s" % [state.level, "visitor" if visitor else "rival", id]
	var speaker: String = visitors.npc(id).name if visitor else id
	if tips.has(key):
		return "" if once else tips[key]
	tips[key] = share_strategy(speaker)
	return tips[key]

func announce(speaker: String, category: String) -> void:
	var seen: Dictionary = state.get_or_add("dialogue_seen", {})
	var comment := stories.line(speaker, category, seen)
	if comment.is_empty():
		return
	record_line(speaker, comment)

func record_line(speaker: String, comment: String) -> void:
	var line := speaker + " · “" + comment + "”"
	state.dialogue = line
	var history: Array = state.get_or_add("dialogue_log", [])
	history.push_front(line)
	if history.size() > 16:
		history.pop_back()

func joker_count(deck_id: String) -> int:
	return progress(deck_id).get("act_jokers",{}).values().count("added")

func pending_joker() -> int:
	if not story_available() or state.get("practice",false): return 0
	var wallet := progress(state.color)
	for act in range(1,4):
		if wallet.cleared >= act*4 and not wallet.get("act_jokers",{}).has(str(act)):
			return act
	return 0

func decide_joker(act: int, accept: bool) -> bool:
	if act == 0 or pending_joker() != act: return false
	var book: Dictionary = progress(state.color).get_or_add("act_jokers",{})
	book[str(act)] = "added" if accept else "declined"
	if save() == OK: return true
	book.erase(str(act))
	return false

func upcoming_hands() -> Array:
	var count: int = state.players.size()
	var batch: int = mini(state.deck.size(),state.get("house",{}).get("hand_size",4)*count)
	@warning_ignore("integer_division")
	var even: int = batch / count
	var hands := []
	hands.resize(count)
	var start := 0
	for offset in range(1,count+1):
		var end := start + even + int(offset <= batch % count)
		hands[(state.dealer+offset) % count] = state.deck.slice(start,end)
		start = end
	return hands

func refill() -> void:
	var hands := upcoming_hands()
	var dealt := 0
	for seat in state.players:
		seat.hand = hands[seat.seat]
		seat.standard_hand_points = 0
		dealt += seat.hand.size()
	state.deck = state.deck.slice(dealt)
	if not is_classic():
		var variants: Dictionary = color(state.color).variants
		for card in state.players[0].hand:
			state.bank += int(variants.get(card.get("variant", ""), {}).get("arrival", 0))

# Only the first seat that can actually reply matters. Merely having a matching
# card elsewhere at the table does not expose a sweep on the next play.
func vampire_reply_hand() -> Array:
	if Ladder.card_count_title(self) or state.turn != 0 or not state.result.is_empty() or state.get("awaiting_claim",false) or state.get("lantern_interrupted",false) or not Asylum.playing_as_kindred(self): return []
	if not state.get("house",{}).get("final_sweep",true):
		var cards_left: int = state.deck.size()
		for seat in state.players: cards_left += seat.hand.size()
		if cards_left <= 2: return []
	for rival in state.players.slice(1):
		if not rival.hand.is_empty(): return rival.hand
	if player().hand.size() != 1 or state.deck.is_empty() or state.get("house",{}).get("draw",false): return []
	for hand in upcoming_hands().slice(1):
		if not hand.is_empty(): return hand
	return []

func exposes_sweep(move: Dictionary, reply_hand: Array) -> bool:
	if reply_hand.is_empty(): return false
	var felt := Rules.table_after(move)
	if felt.is_empty(): return false
	var house: Dictionary = state.get("house",{})
	if not reply_hand.any(func(card): return Rules.capture(card,felt,house)): return false
	# A target-winning capture ends the variant or opens its victory claim.
	if move.type == "capture" and live_scoring() and target_race():
		return live_totals([move.card] + Rules.cards_in(move.items))[0] < state.goal
	return true

func refill_order() -> Array:
	var result := []
	for offset in range(1, state.players.size() + 1):
		result.append((state.dealer + offset) % state.players.size())
	return result

func player() -> Dictionary:
	return state.players[state.turn]

func opponent_move() -> Dictionary:
	if state.turn <= 0: return {}
	# The decision sees the public felt and the acting seat's own cards and
	# record. Other hands, their piles and the stock stay in the rules engine.
	return Opponent.choose(state.table,player(),Callable(),true)

func boss_capture_limit() -> int:
	if boss().get("id", "") == "hold-the-line":
		match state.color:
			"blue": return 14
			"black": return 15
	return 15 + 5 * floori((state.level-1)/4.0)

func host_opening_factor() -> float:
	return .95 if state.color in ["blue", "black"] else .8

func boss_rule_text() -> String:
	var active := boss()
	if Ladder.card_count_title(self): return Bosses.KITS.get(active.get("id",""),{}).get("plan","Highest Cassino count wins.")
	if active.get("id", "") == "hold-the-line":
		return active.rule.replace("×0.8", "×%s" % str(host_opening_factor()))
	return active.get("rule", "")

func boss_pressure_limit() -> int:
	var rate := .08 if boss().get("id", "") == "hold-the-line" and state.color in ["blue", "black"] else .25
	return roundi(base_target() * rate)

func boss_forecast() -> Dictionary:
	if boss().is_empty():
		return {}
	var exposed := Rules.cards_in(state.table).filter(func(card): return card.has("boss_print"))
	var public_max := Bosses.LANDING_PRESSURE if state.table.any(func(item): return item.get("lift_owner",-1) == 1) else 0
	for card in exposed:
		public_max += int(card.boss_print.pressure)
	var remaining := maxi(0, boss_pressure_limit() - int(state.boss_pressure))
	var public_pressure := roundi(public_max * drinks.tactics(drink_state(), false).pressure)
	var guard: int = table_item().guard
	return {"visible": maxi(0, mini(public_pressure, mini(remaining, boss_capture_limit())) - guard),
		"per_capture": maxi(0, mini(remaining, boss_capture_limit()) - guard),
		"limit": boss_capture_limit(), "exposed": exposed.size(), "remaining": remaining}

func bound_slot(variant: String) -> String:
	var collection := progress(state.color)
	return collection.bindings.get(variant, color(state.color).variants[variant].slot)

func match_in_progress() -> bool:
	if state.get("left_match",false) or state.get("title_notice",false): return false
	if state.get("awaiting_seat",false) and not state.get("venue_seated",false) and String(state.get("last","")).is_empty():
		return false
	var result: String = state.result
	if result.is_empty() or result == "variant_next": return true
	if is_classic(): return result == "cleared" and not tournament_series().get("fixture_filed",false)
	var duel: Dictionary = state.get("visitor_duel", {})
	return duel.get("restricted", false) and duel.round < duel.get("deals", 3)

func leave_match() -> void:
	if is_guest_duel():
		# A private table suspends the campaign deal. Leaving surrenders the
		# private stake and restores the suspended deal without settling a win.
		if state.visitor_duel.has("variant") and not state.visitor_duel.has("friendly"):
			Evenings.record_booking(self,state.visitor_duel.variant)
		state = state.visitor_duel.paused


func record_public_attempt(outcome: String) -> void:
	if not story_available() or state.get("practice",false) or state.get("attempt_filed",false): return
	var wallet := progress(state.color)
	if revisit_level == 0 and state.level > wallet.cleared:
		var counts: Dictionary = wallet.get_or_add("campaign_attempts",{}).get_or_add(str(state.level),{})
		counts[outcome] = int(counts.get(outcome,0)) + 1
	else:
		record_other_campaign_match("wins" if outcome == "qualifiers" else outcome)
	state.attempt_filed = true

func forfeit_match() -> void:
	if is_classic() and state.get("match_forfeit_filed",false): return
	if not match_in_progress() and not state.get("left_match",false): return
	state = state.duplicate()
	state.erase("awaiting_seat")
	if not tournament_series().is_empty():
		state.series = state.series.duplicate(true)
		state.series.complete = true
		state.series.withdrawn = true
	# The previous deal is already banked when a player leaves between deals.
	if is_classic() and state.result == "cleared":
		state.left_match = true
		state.match_forfeit_filed = true
		state.result = "lost"
		return
	var scoring: Array = deal_scoring().map(func(seat): return seat.duplicate())
	Rules.score_deal(scoring, state.sweep_scoring, state.get("house",{}), true)
	build_standings(scoring)
	var player_row: Dictionary = state.standings.filter(func(row): return row.seat == 0)[0]
	state.standings.erase(player_row)
	var rank := 1
	for i in state.standings.size():
		if i > 0 and state.standings[i].points < state.standings[i-1].points: rank = i+1
		state.standings[i].place = rank
	player_row.place = state.standings.size() + 1
	player_row.points = 0
	player_row.parts = {"specials":0,"cards":0,"spades":0,"sweeps":0}
	state.standings.append(player_row)
	if Ladder.fixture_active(self):
		state.left_match = true
		Ladder.result(self,false,player_row,true)
		return
	if is_classic():
		record_match_deal()
		state.totals = match_points(state.deal_scores[str(state.level)])
		state.match_forfeit_filed = true
	state.left_match = true
	if not is_classic(): state.get_or_add("career_result_page","tally")
	state.result = "guest_loss" if is_guest_duel() else "lost"
	if story_available() and state.result == "lost": state.result_night = apartment().night
	if is_guest_duel() and not state.get("attempt_filed",false):
		record_other_campaign_match("forfeits")
		state.attempt_filed = true
	record_public_attempt("forfeits")
	state.erase("runoff_offer")
	state.erase("awaiting_claim")
	state.erase("claim_from_tally")

func advance() -> void:
	if is_guest_duel():
		if not state.result.is_empty():
			var duel: Dictionary = state.visitor_duel
			if state.result == "variant_next" or (duel.get("restricted", false) and duel.round < duel.get("deals",3)):
				duel.round += 1
				next_deal_starter()
				start_table(true)
				return
			if duel.has("variant") and not duel.has("friendly"): Evenings.record_booking(self,duel.variant)
			state = duel.paused
			if not duel.has("friendly") and not duel.has("variant") and not duel.has("challenge") and not duel.has("asylum") and not duel.has("town"): attach_rivals()
		return
	if is_classic():
		if state.result in ["won","practice_done"] or state.get("match_forfeit_filed",false):
			if Festivals.is_fixture(self): return
			open_classic(state.count, state.sweep_scoring, true, state.get("house", {}), is_tournament(), state.get("goal", 21), state.get("venue_id", ""), state.get("practice", false))
		elif state.result == "cleared":
			if tournament_series().get("fixture_filed",false):
				state.series.number += 1
				open_series_fixture()
			else:
				state.level += 1
				next_deal_starter()
				start_table(true)
		return
	if state.result == "cleared":
		advance_campaign_venue()
	elif state.result == "lost":
		if state.has("runoff_offer"):
			state.runoff_level = state.level
			state.runoff_opponent = state.runoff_offer
			state.erase("runoff_offer")
		if state.count > 1 or state.get("alternate_cut",false):
			state.dealer = (state.dealer + 1) % state.players.size()
		start_table()
	elif state.result == "won":
		if Ninth.active(self) and not state.get("filed_final",false): return
		Requests.close_venue(self)
		if state.next_color.is_empty() or state.next_color == "secret":
			open_color(state.color, state.sweep_scoring, true)
		else:
			open_color(state.next_color, state.sweep_scoring)

const ScoreSlip = preload("res://scripts/score_slip.gd")
const CaptureMeter = preload("res://scripts/capture_meter.gd")

func take_turn(move: Dictionary) -> bool:
	if state.get("awaiting_seat",false) or fatigued(): return false
	if state.get("lantern_interrupted",false) or state.get("awaiting_claim", false) or not state.result.is_empty():
		return false
	state.erase("voucher_move")
	state.erase("opening_draw")
	var seat := player()
	var card_count_title := Ladder.card_count_title(self)
	if seat.seat == 0: note_consumed_drinks()
	if seat.seat==0 and not card_count_title and not Festivals.is_fixture(self) and not friendly_match() and state.get("visitor_duel",{}).get("town","")!="ward" and Asylum.uses_blood_supply(self) and Asylum.playing_as_kindred(self) and Asylum.book(self).get("fed_point",false) and not seat.has("fed_point"):
		seat.fed_point = 1
		Asylum.book(self).fed_point = false
	state.erase("signature_example")
	var previous_rank: int = state.previous_rank
	var high_combo := false
	var drink_points := 0
	var tide_points := 0
	if seat.seat == 0 and not is_classic() and not is_guest_duel():
		if move.type == "capture":
			var context := capture_context(move)
			var slots: Dictionary = state.get_or_add("captured_slots", {})
			for card in context.cards:
				slots[card.id] = true
			var combo := capture_score(move)
			if qualifier_drinks_active():
				Ladder.Sets.settle(state,context.cards,combo.set_reward)
			tide_points = combo.tide_points
			if tide_points: state.loot_armed = false
			if not card_count_title: DeckTrait.captured(state,context,combo.deck_bonus)
			if combo.item_triggered:
				table_item().armed = false
				table_item().notice = signature_item().name + " triggered"
			claim_item(move)
			drink_points = combo.points
			if not Ladder.fixture_active(self): advance_agenda(move, context)
			var ordinary_credits: int = combo.credits
			if Ladder.fixture_active(self):
				ordinary_credits -= int(combo.drink_credits)
				state.drink_purse = int(state.get("drink_purse",0)) + int(combo.drink_credits)
			state.capture_purse = mini(6, int(state.get("capture_purse", 0)) + ordinary_credits)
			state.bank = 0
			state.captures = context.captures
			high_combo = combo.mult >= 8.0
			state.score += combo.points
			state.streak += 1
			state.previous_rank = move.card.rank
			state.previous_suit = move.card.suit
			state.combo = combo.text
		elif move.type == "trail":
			var bridge := family_of(move.card) == "bridge"
			if DeckTrait.trail(state,move.card):
				state.combo = "Keep time · streak held at %d" % state.streak
			else:
				state.streak = maxi(0, state.streak - 1) if bridge else 0
				state.combo = "Bridge · combo reduced to " + str(state.streak) if bridge else ""
		elif move.type == "build":
			var family := family_of(move.card)
			var bank := 26 if family == "draft" else 32 if family == "trap" else 0
			if state.color == "blue" and table_item().armed:
				bank += 55
				table_item().armed = false
				table_item().notice = "Drafting Kit triggered"
			if bank:
				state.bank = state.get("bank", 0) + bank
				state.combo = "Build bank · +" + str(state.bank) + " base on your next capture"
		state.previous_move = move.type
		Memory.observe(progress(state.color), state.players.slice(1), move, venue().id)
		if move.type == "capture":
			for rival in state.players.slice(1):
				var stolen: bool = move.items.any(func(item): return item.get("owner", -1) == rival.seat)
				var swept: int = int(move.remaining.is_empty())
				add_agitation(rival, 3 * int(stolen) + swept)
		if not Ladder.active(self):
			check_side_quest(move, previous_rank)
			check_visitor_quests(move, previous_rank)
		if move.type == "capture" and (high_combo or move.remaining.is_empty() or state.streak >= 3):
			var witness: Dictionary = state.players[1 + ((state.streak - 1) % state.count)]
			announce(witness.name, "shock" if high_combo else "rival")
	elif seat.seat > 0:
		if not card_count_title and (story_available() or Ladder.fixture_active(self)) and not state.get("practice",false): DeckTrait.rival_play(state,move)
		if seat.has("boss_color"):
			update_boss_pressure(seat, move)
		state.last_rival = move.type
		if is_guest_duel():
			var guest := duel_opponent()
			var line: int = (seat.pile.size() + seat.hand.size()) % guest.dialogue.size()
			state.dialogue = guest.name + " · “" + guest.dialogue[line] + "”"
		else:
			announce(seat.name, "capture" if move.type == "capture" else "setup")
	if seat.seat == 0 and drinks_enabled():
		drinks.observe(service_profile(), drink_state(), move, drink_points)
		if not account_id.is_empty() and not state.get("practice",false) and not friendly_match():
			honours.record_drink_awards(self,service_profile())
			save_live_achievements()
	if state.get("loot_reveal", {}).get("seat") == seat.seat:
		state.loot_reveal = {}
	if story_available() and not state.get("practice",false): Memory.remember_exchange(self,seat,move)
	var pack_paid := is_classic() and state.has("custom_pack") and DeckTrait.custom_play(state,seat,move)
	seat.hand = seat.hand.filter(func(card): return card.id != move.card.id)
	var board_before: Array = state.table
	state.table = Rules.table_after(move)
	var card_name := Rules.spoken_label(move.card)
	var taken := " + ".join(move.items.map(func(item): return Rules.spoken_label(item)))
	match move.type:
		"capture":
			var record_capture: bool = (story_available() or Ladder.fixture_active(self)) and not state.get("practice",false)
			var previous_count := ScoreSlip.secured(state,seat.seat) if record_capture else {}
			if tide_points: seat.tide_points = int(seat.get("tide_points",0)) + tide_points
			var sweeps_before: int = seat.sweeps
			var captured: Array = [move.card] + Rules.cards_in(move.items)
			state.last_capture = seat.seat
			if state.table.is_empty() and (state.get("house", {}).get("final_sweep", true) or not (state.deck.is_empty() and state.players.all(func(entry): return entry.hand.is_empty()))):
				seat.sweeps += 1
			honours.capture_played(self,seat,captured,state.sweep_scoring and seat.sweeps > sweeps_before)
			seat.pile += captured
			if seat.seat == 0 and not Ladder.active(self): BlueNote.observe_capture(self,move,state.table.is_empty())
			seat.last = card_name + " took " + taken
			if tide_points: seat.last += " · Turning Tide +%d Cassino points" % tide_points
			if seat.seat == 0 and secret_power():
				seat.charter_points = seat.get("charter_points",0) + 3
				seat.last += " · %s +3 Cassino points" % secret_capture_label()
			if record_capture:
				ScoreSlip.capture(state,seat,move,board_before,state.sweep_scoring and seat.sweeps > sweeps_before,previous_count)
		"build":
			if Bosses.announced_build(seat,move): move.build.lift_owner = seat.seat
			seat.last = card_name + " · " + Rules.build_label(move.build)
		"trail":
			seat.last = card_name + " trailed"
	if pack_paid: seat.last += " · "+str(DeckTrait.TRAITS[state.color][0])+" +1 match point"
	if seat.get("boss_last_gain", 0) > 0:
		seat.last += " · +" + str(seat.boss_last_gain) + " pressure"
	state.last = seat.name + " · " + seat.last
	if state.get("house", {}).get("draw", false) and not state.deck.is_empty():
		seat.hand.append(state.deck.pop_front())
	if live_scoring() and move.type == "capture":
		var index := int(seat.team if partnerships() else seat.seat)
		if target_race() and not tournament_series().get("decider",false) and live_totals()[index] >= state.goal:
			if seat.seat == 0 and state.house.get("claims", false):
				state.awaiting_claim = true
				return false
			state.totals = live_totals()
			if is_guest_duel():
				record_live_standings()
				Evenings.settle(self, seat.seat == 0)
				return false
			record_live_standings()
			state.result = "won"
			record_match_deal()
			close_custom_fixture()
			return false
	var fresh: bool = state.players.all(func(entry): return entry.hand.is_empty())
	if fresh and Ladder.fixture_active(self) and state.ladder_fixture.kind == "boss":
		Ladder.TitleReport.note_hand(state)
	if fresh and state.deck.is_empty():
		drinks.next_round(drink_state(), service_profile(), true)
		finish()
		return false
	state.turn = (state.turn + 1) % state.players.size()
	if fresh:
		if state.has("packet_starter"):
			state.packet_starter = (state.packet_starter+1)%state.players.size()
			state.turn = state.packet_starter
			state.dealer = posmod(state.turn-1,state.players.size())
		refill()
	while state.players[state.turn].hand.is_empty():
		state.turn = (state.turn + 1) % state.players.size()
	call_lift()
	if state.turn == 0 and seat.seat != 0:
		if drink_state().get("played", false):
			drinks.next_round(drink_state(), service_profile())
		update_drink_tactics()
	if seat.seat == 0:
		drink_state().played = true
		state.social_turns = state.get("social_turns", 0) + 1
		if state.social_turns == 3 and story_available() and not state.get("practice",false): Evening.finish_fixture(self)
	elif state.turn == 0 and story_available():
		maybe_table_encounter()
	return fresh

func social_log() -> Dictionary:
	return TableEncounters.account(progress(state.color)) if story_available() else {}

func social_record() -> Dictionary:
	if not story_available():
		return {}
	return social_log().tables.get(str(state.level), {})

func table_encounter() -> Dictionary:
	var event: Dictionary = social_record().get("event", {})
	if event.get("status") == "pending" and Social.refuses(self,social_actor(event.actor)): return {}
	if event.has("lead") and event.get("status") == "pending" and not Company.present(self,event.actor): return {}
	return event

func prepare_table_encounter() -> void:
	var log := social_log()
	var key := str(state.level)
	if log.tables.has(key):
		return
	var record := {"window": TableEncounters.WINDOWS[encounters.random.randi_range(0, 2)],
		"chance": encounters.random.randf(), "checked": false}
	log.tables[key] = record
	for lead in log.leads:
		if lead.status != "pending":
			continue
		if lead.level < state.level:
			lead.status = "missed"
			log.notes.append("Missed the appointment at " + lead.venue_name + ".")
			continue
		if lead.level == state.level and lead.venue == venue().id:
			record.checked = true
			record.event = {"id": lead.id, "kind": "follow_" + lead.kind, "actor": lead.target,
				"title": "An appointment kept", "body": lead.request, "lead": lead.id, "status": "pending"}
			break

func add_agitation(rival: Dictionary, amount: int) -> void:
	if amount <= 0 or rival.has("boss_id") or rival.has("relieved"):
		return
	var tension: Dictionary = state.get_or_add("agitation", {})
	tension[rival.seat] = mini(18, tension.get(rival.seat, 0) + amount)

func social_actor(id: String) -> String:
	return backstories.content.cast.get(id, {}).get("name", "")

func maybe_table_encounter() -> void:
	var record := social_record()
	if record.is_empty() or record.checked or state.social_turns < record.window:
		return
	record.checked = true
	var tension: Dictionary = state.get("agitation", {})
	var agitated: Array = state.players.slice(1).filter(func(rival):
		var losing: bool = state.score >= target() * .6 and state.players[0].pile.size() >= rival.pile.size() + 6
		var threshold := 4 if rival.get("memory", {}).get("affinity", 0) <= -2 else 8
		return not rival.has("boss_id") and not rival.has("relieved") and tension.get(rival.seat, 0) + (4 if losing else 0) >= threshold)
	var chance: float = record.chance
	if not agitated.is_empty() and chance < .24 and replace_agitated_rival(agitated[0]):
		record.departure = agitated[0].get("relieved", agitated[0].name)
		return
	if chance >= TableEncounters.CHANCE or current_event().get("status", "quiet") != "quiet":
		return
	var excluded: Array = [persona_id()]
	for who in Household.book(self).get("departed",{}): excluded.append(backstories.ids.get(who,""))
	for rival in state.players.slice(1):
		excluded.append(backstories.ids.get(rival.name, ""))
	var posts := NightRoster.bookings(self)
	var address: String = venue().id
	for who in posts:
		if posts[who] != address and backstories.ids.has(who): excluded.append(backstories.ids[who])
	var log := social_log()
	var last: String = log.get("latest_kind", "")
	var offered: Array = log.get_or_add("offered", [])
	var event := encounters.choose(venue().id, excluded, last, offered)
	if event.is_empty():
		return
	if state.level >= LEVELS and event.kind in ["meeting", "message", "promise"]:
		return
	if TableEncounters.TARGETS.get(event.id, "!") == persona_id():
		return
	event.status = "pending"
	record.event = event
	log.latest_kind = event.kind
	offered.append(event.id)
	if event.kind == "theft":
		var wallet := progress(state.color)
		event.lost = mini(wallet.credits, 2 + int(event.roll) % 5)
		wallet.credits -= event.lost
		if event.lost == 0:
			record.event = {}
			return
		log.notes.append("%s · %d credits went missing. The floor staff can still help if you speak up." % [event.title, event.lost])
		record_line(social_actor(event.actor), "Some of your change is missing.")
		return
	record_line(social_actor(event.actor), "Have you got a moment?")

func replace_agitated_rival(rival: Dictionary) -> bool:
	var excluded: Array = [persona_name()]
	for seat in state.players:
		excluded.append(seat.name)
	for visitor_id in visitor_guests():
		excluded.append(social_actor(visitor_id))
	var candidates := ["Otto Pines", "Quinn", "Rook", "Ellis", "Mara", "Celeste", "Kit"]
	for name in candidates:
		if name in excluded or not at_night_post(name,venue().id):
			continue
		var departed: String = rival.name
		rival.relieved = departed
		rival.name = name
		rival.skill = Opponent.base_skill(custom_opponent(name))
		rival.previously_beaten = TableReactions.victories(self).has(name)
		rival.style = "keeper" if name == "Otto Pines" else "controller"
		rival.tell = "Playing out a vacated seat"
		rival.last = "Took over " + departed + "’s seat"
		attach_rivals()
		meet_rivals()
		social_log().notes.append("%s left the table. %s finished the same seat." % [departed, name])
		record_line(departed, "I've had enough for tonight. Let the house finish my hand.")
		record_line(name, "I'll finish the seat. Its cards, builds and captured pile stay as they were.")
		return true
	return false

func encounter_choices() -> Array:
	var event := table_encounter()
	if event.get("status") != "pending":
		return []
	var collection := progress(state.color)
	var choices := []
	for row in TableEncounters.KINDS[event.kind]:
		var enabled := true
		match row[0]:
			"buy": enabled = Changes.ledger(collection).points >= market_price(social_actor(event.actor)) and not offer_card().is_empty()
			"sell": enabled = not trade_card().is_empty()
			"barter": enabled = not trade_card().is_empty() and not offer_card().is_empty()
			"pawn": enabled = not social_log().satchel.is_empty()
			"risk": enabled = collection.credits >= 6
			"pay": enabled = collection.credits >= 5
			"agree": enabled = free_appointment_level() > 0
		var caption: String = "Choose a card change · %d Cassino points (installed)" % market_price(social_actor(event.actor)) if row[0] == "buy" else row[1]
		choices.append({"id": row[0], "label": caption, "enabled": enabled})
	return choices

func free_appointment_level() -> int:
	var pending: Array = social_log().leads.filter(func(lead): return lead.status == "pending")
	if pending.size() >= 2:
		return -1
	for level in range(state.level + 1, LEVELS + 1):
		if not pending.any(func(lead): return lead.level == level):
			return level
	return -1

func make_appointment(event: Dictionary) -> String:
	var level := free_appointment_level()
	var place := venue_at(level)
	var target: String = TableEncounters.TARGETS.get(event.id, event.actor)
	var request := "You found %s. They ask to speak where the other players can't hear." % social_actor(target)
	if event.kind == "message":
		request = "%s is here. They stop when you mention who sent you." % social_actor(target)
	elif event.kind == "promise":
		request = "%s offers fifteen credits for the parcel you promised to keep." % social_actor(target)
	social_log().leads.append({"id": event.id, "kind": event.kind, "source": event.actor,
		"target": target, "level": level, "venue": place.id, "venue_name": place.name,
		"request": request, "status": "pending"})
	return "Meet %s at %s (table %02d). The house opens %s." % [social_actor(target), place.name, level,Week.hours(place.id)]

func social_rapport(id: String, delta: int) -> void:
	if delta == 0:
		return
	var guest := visitors.npc(id)
	if guest.is_empty():
		shift_rival(social_actor(id), delta)
	else:
		var bond: Dictionary = progress(state.color).visitors.bonds.get_or_add(id, {"visits": 0, "regard": 0, "last": ""})
		bond.regard = clampi(bond.regard + delta, -6, 6)

func meet_table_visitor() -> void:
	var event := table_encounter()
	if event.get("status") != "pending":
		return
	var id: String = event.actor
	var guest := visitors.npc(id)
	var collection := progress(state.color)
	var affinity: int
	if guest.is_empty():
		affinity = collection.rivals.get(social_actor(id), {}).get("affinity", 0)
	else:
		affinity = collection.visitors.bonds.get(id, {}).get("regard", 0)
	if not event.has("introduction"):
		var previous := meet_character(id, "visitor")
		event.introduction = Narrative.greeting(id, previous, venue().name, persona_name(),
			"I’m %s." % social_actor(id)) + " "
	backstories.visit(profile, id, story_table(), venue().name, affinity)
	refresh_persona_unlock(id)

func resolve_table_encounter(choice: String) -> bool:
	if not encounter_choices().any(func(option): return option.id == choice and option.enabled):
		return false
	meet_table_visitor()
	var event := table_encounter()
	var log := social_log()
	var wallet := progress(state.color)
	var outcome := "You turned back to the game."
	var affinity := 0
	match choice:
		"listen":
			affinity = 1
			outcome = "You talked between turns. They thanked you for making time."
			if event.kind == "flirt":
				outcome = "You shared a quiet conversation. They left the next invitation up to you."
			elif event.actor == "otto" and state.result.is_empty():
				outcome = share_strategy(social_actor(event.actor))
			elif event.roll < 25 and state.result.is_empty() and remaining_drink_turns() > 1:
				var gift := drinks.random_gift(profile, venue().id)
				if not gift.is_empty():
					drinks.add(drink_state(), gift, social_actor(event.actor), 1)
					outcome += " A " + drinks.index[gift].name + " is on its way."
			if event.kind == "chat" and statements.available(self,event.actor) and not statements.record(self,event.actor).has("ending"):
				var invitations: Array = circuit_file().get_or_add("work_contacts",[])
				if not event.actor in invitations:
					invitations.append(event.actor)
					outcome += " “" + str(statements.cases[event.actor].episodes[0].prompt) + "” " + statements.lead_line(self,event.actor)
		"buy":
			Changes.ledger(wallet).points -= market_price(social_actor(event.actor))
			outcome = "You bought a choice featuring " + print_label(unlock_event_print()) + "."
			Changes.ledger(wallet).queue.back().prepaid = true
		"sell":
			var spare := trade_card()
			var label := print_label(spare)
			wallet.owned.erase(spare)
			wallet.credits += 8
			outcome = "You sold " + label + " for 8 credits."
		"barter":
			var spare := trade_card()
			var label := print_label(spare)
			var gained := print_label(unlock_event_print())
			wallet.owned.erase(spare)
			outcome = "You traded " + label + " for " + gained + "."
		"pawn":
			outcome = "They bought " + log.satchel.pop_front() + " for 3 credits."
			wallet.credits += 3
		"agree":
			outcome = make_appointment(event)
			affinity = 1
		"risk":
			wallet.credits -= 6
			if event.roll < 22 and not offer_card().is_empty():
				outcome = "The claim was inflated, but there was a card-change offer inside: " + print_label(unlock_event_print()) + "."
			else:
				var trinket: String = {"sealed_miracle": "Brass clip with no seal", "river_pass": "Expired floor pass",
					"invisible_ink": "Plain tinted glass"}[event.id]
				log.satchel.append(trinket)
				outcome = trinket + " went in your satchel. It has no effect at the table."
		"inspect":
			outcome = "The pitch fell apart when you asked for a demonstration. You kept your credits."
		"challenge":
			if event.roll < 74:
				wallet.credits += event.lost
				outcome = "The floor staff recovered all %d credits." % event.lost
			else:
				outcome = "The floor staff found nobody with the change. You lost %d credits." % event.lost
		"report":
			outcome = "The house staff took the matter away from the table. Your deal continued."
			wallet.standing += 1
		"pay":
			wallet.credits -= 5
			outcome = "They took 5 credits and left. The other players saw the exchange."
			wallet.standing -= 1
		"stand":
			affinity = 1 if event.roll < 55 else -1
			if event.roll < 55:
				outcome = "They shoved past a chair, then backed off when people stood with you."
			else:
				var cost := mini(4, int(wallet.credits))
				wallet.credits -= cost
				outcome = "The floor staff separated you. You paid %d credits for a broken glass." % cost
	if event.kind.begins_with("follow_"):
		var appointment := Requests.appointment(self,event)
		outcome = resolve_appointment(event, choice)
		if not appointment.is_empty(): appointment.outcome = outcome
	elif choice == "decline" and event.kind == "theft":
		outcome = "You let the %d missing credits go." % event.lost
	social_rapport(event.actor, affinity)
	if not event.kind.begins_with("follow_"):
		record_daily_relationship(social_actor(event.actor),affinity)
	event.status = "resolved"
	event.outcome = outcome
	var actor: String = event.actor
	if not actor.is_empty():
		meet_character(actor, "visitor")
		story_connections()[actor].conversation = outcome
		story_connections()[actor].conversation_venue = venue().name
	log.notes.append(event.title + " · " + outcome)
	record_line(social_actor(event.actor), outcome)
	return true

func resolve_appointment(event: Dictionary, choice: String) -> String:
	var log := social_log()
	for lead in log.leads:
		if lead.id != event.lead or lead.status != "pending":
			continue
		var wallet := progress(state.color)
		match choice:
			"complete":
				lead.status = "complete"
				social_rapport(lead.source, 2)
				award_relationship_stage(social_actor(lead.source))
				if lead.kind == "meeting":
					return TableEncounters.SECRETS[lead.id]
				wallet.credits += credit_reward(6)
				return "The message reached " + social_actor(lead.target) + ". The sender left you %d credits for finding them." % credit_reward(6)
			"refuse":
				lead.status = "complete"
				wallet.credits += credit_reward(10)
				social_rapport(lead.source, 2)
				award_relationship_stage(social_actor(lead.source))
				return "You refused the sale and returned the parcel. " + social_actor(lead.source) + " thanked you with %d credits." % credit_reward(10)
			"betray":
				lead.status = "broken"
				wallet.credits += 15
				social_rapport(lead.source, -3)
				change_relationship(social_actor(lead.source),-3)
				return "You took 15 credits. " + social_actor(lead.source) + " heard that you sold the parcel."
			_:
				lead.status = "declined"
				return "You ended the appointment without agreeing to anything."
	return "That appointment has already ended."

func update_boss_pressure(seat: Dictionary, move: Dictionary) -> void:
	seat.boss_last_gain = 0
	if Ladder.card_count_title(self):
		if move.type == "capture": seat.boss_streak += 1
		elif move.type == "trail": seat.boss_streak = 0
		return
	if move.type == "trail":
		seat.boss_streak = 0
	elif move.type == "capture":
		var bonus := Bosses.score(seat, move, [move.card] + Rules.cards_in(move.items))
		var applied := clampi(roundi(bonus * drinks.tactics(drink_state(), false).pressure), 0,
			mini(boss_capture_limit(), maxi(0, boss_pressure_limit() - int(state.boss_pressure))))
		var absorbed := mini(applied, table_item().guard)
		if absorbed > 0:
			applied -= absorbed
			table_item().guard -= absorbed
			table_item().notice = "House Insurance absorbed %d pressure" % absorbed
		state.boss_pressure += applied
		seat.boss_last_gain = applied
		var key := str(seat.boss_id)
		if applied > 0 and story_available() and not state.get("practice",false) and not apartment().get("seen_signatures",{}).has(key) and Bosses.signature(seat,move,[move.card]+Rules.cards_in(move.items)):
			apartment().get_or_add("seen_signatures",{})[key] = true
			state.signature_example = {"seat":seat.seat,"title":Bosses.KITS[key].title,"pressure":applied}
		seat.boss_streak += 1
		seat.boss_rank = move.card.rank
		seat.boss_suit = move.card.suit

func target_race() -> bool:
	return not is_tournament() or state.get("house", {}).get("race", false)

func live_scoring() -> bool:
	return state.get("house", {}).get("live", false)

func live_totals(extra_capture_cards := []) -> Array:
	if not live_scoring() or not state.result.is_empty():
		return state.totals
	return match_points(provisional_deal_points(extra_capture_cards))

func match_points(deal_points: Array) -> Array:
	var totals: Array = state.totals.duplicate()
	if state.get("claim_from_tally",false): return totals
	for index in deal_points.size():
		totals[index] += deal_points[index]
	return totals

func provisional_deal_points(extra_capture_cards := []) -> Array:
	var scoring := []
	for index in (2 if partnerships() else state.players.size()):
		scoring.append({"seat": index, "pile": [], "sweeps": 0})
	for seat in state.players:
		var row: Dictionary = scoring[seat.team if partnerships() else seat.seat]
		row.fed_point = row.get("fed_point",0) + seat.get("fed_point",0)
		row.pile.append_array(seat.pile)
		row.sweeps += seat.sweeps
		row.charter_points = row.get("charter_points",0) + seat.get("charter_points",0)
		row.pack_point = row.get("pack_point",0) + seat.get("pack_point",0)
	if not extra_capture_cards.is_empty():
		var row: Dictionary = scoring[0]
		row.pile.append_array(extra_capture_cards)
		if secret_power(): row.charter_points += 3
	Rules.score_deal(scoring, state.sweep_scoring, state.get("house",{}), true)
	return scoring.map(func(row): return row.points)

func pile_standings() -> Array:
	var active: bool = state.result.is_empty()
	var duel: Dictionary = state.get("visitor_duel",{})
	var aggregate: bool = (is_classic() and not state.get("practice",false)) or duel.has("variant") or duel.get("friendly",{}).get("deals",1) > 1
	var points := provisional_deal_points()
	for row in state.get("standings",[]):
		if not active: points[row.seat] = row.points
	if aggregate:
		points = match_points(points) if active else state.totals
	var placement := points
	var margin_series: bool = duel.get("restricted",false) and duel.get("deals",3) > 1
	if margin_series:
		var margin: int = duel.margin
		if active: margin += points[0] - points[1]
		placement = [margin,0]
	var rows := []
	for index in points.size():
		var score: int = placement[index]
		rows.append({"points":points[index], "deal_only":margin_series, "team":partnerships(),
			"place":1+placement.filter(func(total): return total > score).size(), "tied":placement.count(score) > 1})
	return rows

func claim_victory() -> bool:
	if not live_scoring() or not target_race() or not state.house.get("claims", false) or state.turn != 0 or not state.result.is_empty() or needs_opening_draw() or tournament_series().get("decider",false):
		return false
	state.totals = live_totals()
	state.forfeited = state.totals[0] < state.goal
	if is_guest_duel():
		record_live_standings()
		Evenings.settle(self, not state.forfeited)
		return true
	if not state.get("claim_from_tally",false): record_live_standings()
	state.erase("awaiting_claim")
	state.erase("claim_from_tally")
	state.result = "won"
	record_match_deal()
	close_custom_fixture()
	return true

func record_live_standings() -> void:
	var scoring := deal_scoring()
	Rules.score_deal(scoring,state.sweep_scoring,state.house,true)
	build_standings(scoring)

func record_tournament() -> void:
	if not is_tournament():
		return
	var record: Dictionary = profile.get_or_add("tournament_record", {"wins": 0, "best": 0})
	record.best = maxi(record.best, state.totals[0])
	var highest: int = state.totals.max()
	record.latest = "%s finished the latest tournament on %d points. The high score was %d." % [state.players[0].name, state.totals[0], highest]
	if not state.get("forfeited", false) and state.totals[0] == highest and state.totals.count(highest) == 1:
		record.wins += 1

func close_custom_fixture() -> void:
	if Festivals.is_fixture(self):
		if not state.get("forfeited",false) and Festivals.tied_fixture(self):
			state.result = "cleared"
		return
	var series := tournament_series()
	if series.is_empty():
		record_tournament()
		return
	if state.get("forfeited",false):
		series.complete = true
		series.withdrawn = true
		return
	var totals: Array = state.totals
	var tied_for_exit: bool = series.format == "knockout" and totals.count(totals.min()) > 1
	var tied_bracket: bool = series.format == "championship" and series.stage > 0 and totals[0] == totals[1]
	if tied_for_exit or tied_bracket:
		series.decider = true
		state.result = "cleared"
		return
	series.erase("decider")
	Series.finish(series,totals,state.house.merged({"sweeps":state.sweep_scoring},true),state.goal)
	series.fixture_filed = true
	state.result = "won" if series.complete else "cleared"
	if not series.complete: return
	var record: Dictionary = profile.get_or_add("tournament_record",{"wins":0,"best":0})
	var best := 0
	for fixture in series.history:
		if not fixture.simulated: best = maxi(best,fixture.scores[0])
	record.best = maxi(record.best,best)
	record.latest = "%s · %s" % [Series.title(series.format),", ".join(series.leaders.map(func(id): return Series.entrant(series,id)))]
	if series.leaders == [0]: record.wins += 1

func record_match_deal() -> void:
	var scores: Array = []
	scores.resize(state.totals.size())
	for row: Dictionary in state.standings:
		scores[row.seat] = row.points
	state.get_or_add("deal_scores",{})[str(state.level)] = scores

func deal_scoring() -> Array:
	var scoring: Array = state.players
	if partnerships():
		scoring = [{"seat": 0, "pile": [], "sweeps": 0}, {"seat": 1, "pile": [], "sweeps": 0}]
		for seat in state.players:
			scoring[seat.team].pile.append_array(seat.pile)
			scoring[seat.team].sweeps += seat.sweeps
			scoring[seat.team].fed_point = scoring[seat.team].get("fed_point",0) + seat.get("fed_point",0)
			scoring[seat.team].charter_points = scoring[seat.team].get("charter_points",0) + seat.get("charter_points",0)
			scoring[seat.team].pack_point = scoring[seat.team].get("pack_point",0) + seat.get("pack_point",0)
	return scoring

func finish() -> void:
	if not state.result.is_empty() or state.get("claim_from_tally",false):
		return
	if state.last_capture >= 0:
		state.players[state.last_capture].pile += Rules.cards_in(state.table)
		state.table = []
	var scoring := deal_scoring()
	Rules.score_deal(scoring, state.sweep_scoring, state.get("house", {}))
	honours.deal_scored(self,scoring[0])
	build_standings(scoring)
	if partnerships():
		state.team_points = scoring.map(func(team): return team.points)
	if is_guest_duel():
		finish_visitor_duel()
		return
	if is_classic():
		for seat in scoring:
			state.totals[seat.seat] += seat.points
		record_match_deal()
		if state.get("practice", false):
			state.result = "practice_done"
			return
		var highest: int = state.totals.max()
		var over: bool = state.level >= int(state.get("house", {}).get("deals", 3)) if not target_race() else highest >= state.get("goal", 21) and state.totals.count(highest) == 1
		if over and Festivals.is_fixture(self) and state.house.get("claims",false) and state.totals[0] == highest:
			# End-of-deal majorities can move the player over the live claim line.
			# The ledger is banked here, so a claim must use it as filed.
			state.awaiting_claim = true
			state.claim_from_tally = true
			state.turn = 0
			return
		state.result = "won" if over else "cleared"
		if over: close_custom_fixture()
		return
	state.score += state.players[0].points * 10
	var collection := progress(state.color)
	collection.best = maxi(collection.best, state.score)
	var player_row: Dictionary = state.standings.filter(func(row): return row.seat == 0)[0]
	var outright_first: bool = player_row.place == 1 and (state.standings.size() == 1 or state.standings[1].place != 1)
	if Ladder.fixture_active(self):
		Ladder.result(self,outright_first,player_row)
		return
	var rail_witness := Following.Supporters.spectator(self)
	if rail_witness.is_empty() and venue().id == "boiler" and Evening.travelling_with_nell(self):
		rail_witness = "Nell"
	if rail_witness.is_empty() and state.has("final_friend") and not Asylum.snubs(self,state.final_friend):
		rail_witness = state.final_friend
	Following.result(self,int(player_row.place))
	state.first_place = outright_first
	if (state.count == 3 or state.level >= 5) and outright_first and state.level > collection.cleared and state.score < target() and (late_retry_venue() or state.level >= 9 or state.score >= target() * 0.85):
		var finishes: Dictionary = collection.get_or_add("close_finishes", {})
		finishes[str(state.level)] = mini(4 if state.level >= 9 or late_retry_venue() else 2, finishes.get(str(state.level), 0) + 1)
		state.close_finish = finishes[str(state.level)]
	else:
		state.erase("close_finish")
	var quay_qualifier: bool = state.color in ["orange","yellow"] and venue().id == "penthouse" and boss().is_empty() and revisit_level == 0 and state.level > collection.cleared
	var effective_score: int = state.score + int(state.get("qualifier_credit",0)) if quay_qualifier else state.score
	var won: bool = outright_first and effective_score >= target()
	state.erase("next_qualifier_credit")
	if quay_qualifier and outright_first and not won:
		state.qualifier_credit_level = state.level
		state.next_qualifier_credit = mini(int(state.score),ceili(target()*.25))
	if not outright_first and state.score >= target() and state.count == 1 and revisit_level == 0 and state.level > collection.cleared:
		var stage := "%s/%s" % [venue().id,state.players[1].name]
		if stage in ["carriage/Vale","salon/June","casino/Marcel Finch"]:
			var misses: Dictionary = collection.get_or_add("title_cut_counts",{})
			misses[stage] = mini(2,int(misses.get(stage,0)) + 1)
			state.alternate_cut = misses[stage] >= 2
	var qualifier := boss().is_empty() and venue().has("champion")
	var promote := qualifier and won
	record_public_attempt("qualifiers" if promote else "wins" if won else "losses")
	var close_quay: bool = quay_qualifier and state.standings[0].points - player_row.points <= 1 and state.score >= ceili(target()*.9)
	var violet_runoff: bool = violet_runoff_available() and (state.score >= target() or (state.standings[0].points - player_row.points <= 1 and state.score >= ceili(target()*.9)))
	var late_runoff: bool = late_retry_venue() and not outright_first and state.standings[0].points - player_row.points <= 2 and state.score < target() and state.score >= ceili(target() * .85)
	if qualifier and not won and state.count > 1 and state.level > collection.cleared and player_row.place <= 2 and (state.score >= target() or close_quay or violet_runoff or late_runoff):
		state.runner_up_level = state.level
		state.runner_up_finishes = int(state.get("runner_up_finishes",0)) + 1
		if close_quay or violet_runoff or late_runoff or state.runner_up_finishes >= 2 or state.score >= runoff_score():
			for row in state.standings:
				if row.seat != 0:
					var rival: Dictionary = state.players[row.seat]
					state.runoff_offer = rival.get("relieved",rival.name)
					break
	BlueNote.record_result(self,won)
	var records: Dictionary = collection.get_or_add("table_records", {})
	var room := venue()
	if (qualifier or not room.has("champion")) and not state.has("runoff_level") and not state.get("practice",false) and not state.get("debug",false):
		var district_record := circuit_room(Circuit.district(room.id))
		var public_scores: Array = district_record.get_or_add("public", {}).get_or_add(room.id, [])
		var base_points: int = state.players[0].points - state.players[0].score_parts.sweeps
		record_ranked_deal(district_record, public_scores, base_points, Circuit.PUBLIC_BENCHMARK[room.id])
		if Circuit.ANNEXES.has(room.id):
			local_qualification(room.id)
	if not records.has(room.id) or int(records[room.id].score) < state.score:
		records[room.id] = {"score": state.score, "place": player_row.place, "cassino": player_row.points,
			"level": state.level, "cleared": records.get(room.id, {}).get("cleared", false)}
	if won and not promote:
		records[room.id].cleared = true
	state.result = "lost"
	if story_available(): state.result_night = apartment().night
	if won and state.level > collection.cleared and not boss().is_empty() and state.players.size() == 2:
		var rival: Dictionary = state.players[1]
		var past: Dictionary = Memory.memory(collection, rival.get("relieved",rival.name)).results.get(room.id,{})
		ScoreSlip.keepsake(self, rail_witness, int(past.get("lost",0)))
	for rival in state.players.slice(1):
		var original: String = rival.get("relieved", rival.name)
		if TableReactions.personal_table(self) and state.players[0].points > rival.points:
			TableReactions.victories(self)[rival.name] = true
		Memory.finish_table(collection, original, venue().id, won)
		var character: String = backstories.ids.get(original, "")
		if not character.is_empty():
			meet_character(character, "rival")
			story_connections()[character].place = "first" if won else "missed"
			var relation := circuit_person(original)
			if won:
				relation.respect = mini(10, relation.respect + 1)
		if won:
			discover_rival_item(original)
		if rival.has("boss_id"):
			var bosses: Dictionary = profile.get_or_add("boss_history", {})
			var history: Dictionary = bosses.get_or_add(rival.boss_id, {})
			var record := Memory.memory(collection, rival.name)
			history[state.color] = {"affinity": record.affinity, "builds": record.builds,
				"sweeps": record.sweeps, "won": won or history.get(state.color, {}).get("won", false)}
	var event := current_event()
	if event.get("rematch", false) and event.get("status") == "quest":
		event.status = "resolved"
		event.outcome = "Rematch challenge missed." + (" The house kept your stake." if event.get("stake", 0) else "")
		if event.get("stake", 0) > 0:
			shift_rival(event.speaker, -1)
		state.notice = event.outcome
	if won:
		private_games.honour_scorecards(self)
	if promote:
		state.qualifier_summary = {"score":effective_score,"credit":state.get("qualifier_credit",0),"target":target(),"cassino":player_row.points}
		state.qualifier_summary.speakers = state.players.slice(1).map(func(rival): return rival.name)
		state.qualifier_summary.event_key = state.get("event_key",str(state.level))
		state.qualifier_summary.banter = TableReactions.new().closing(self)
		var qualifier_slip := ScoreSlip.featured(state)
		if not qualifier_slip.is_empty(): state.qualifier_summary.slip = qualifier_slip
		state.qualifier_purse = state.get("capture_purse", 0)
		state.title_level = state.level
		start_table()
		state.title_notice = true
		return
	state.career_result_page = "tally"
	state.placement_credits = 12 + maxi(int(state.get("capture_purse", 0)), int(state.get("qualifier_purse", 0))) if won else 0
	state.replay_payout = state.level <= collection.cleared
	if state.replay_payout:
		state.placement_credits = replay_credits(state.placement_credits)
	state.placement_credits = credit_reward(state.placement_credits)
	state.won_cassino_points = int(state.players[0].points) if won else 0
	Changes.ledger(collection).points += state.won_cassino_points
	collection.credits += state.placement_credits
	Company.away(self)
	if not won:
		Company.setback(self)
		return
	state.result = "won" if state.level == LEVELS else "cleared"
	settle_first_stake()
	resolve_nell_qualifier()
	var origin := backstories.origin(profile)
	if state.level == LEVELS and revisit_level == 0 and not origin.is_empty():
		var honours: Dictionary = profile.get_or_add("origin_honours", {})
		var key: String = backstories.journal(profile).origin
		if not honours.has(key):
			honours[key] = origin.relic
			Tide.note(self, "honour_" + key, "Career honour · " + origin.name, origin.beats[3] + " Your keepsake: " + origin.relic + ".")
	var completed: bool = collection.cleared == LEVELS
	victory_reward(venue().name + " victory")
	var first_clear: bool = state.level > collection.cleared
	var unclaimed_title: bool = room.has("champion") and not collection.get("title_offers", {}).has(room.id)
	var story_clear: bool = Ninth.active(self) and revisit_level == 0 and not state.get("practice",false) and Ninth.record_title(self)
	state.new_story_clear = first_clear or story_clear
	if story_clear: apartment().last_public_win_night = apartment().night
	if first_clear:
		apartment().last_public_win_night = apartment().night
		preload("res://scripts/harbour_gazette.gd").record_title(self,room,player_row)
		var drink_stats := drinks.stats(profile)
		drink_stats.clears = int(drink_stats.get("clears", 0)) + 1
		if state.level == 4:
			state.signature_awarded = Items.SIGNATURES[state.color].name
		for rival in state.players.slice(1):
			var bond := 1 if rival.style in ["builder", "keeper", "collector"] else -1
			shift_rival(rival.name, bond)
	if not boss().is_empty() and (first_clear or unclaimed_title):
		var stats := drinks.stats(profile)
		stats.bosses = int(stats.get("bosses", 0)) + 1
		collection.rebinds += 1
	var payment := mini(6, mini(int(collection.debt), maxi(0, int(collection.credits))))
	collection.credits -= payment
	collection.debt -= payment
	state.debt_paid = payment
	collection.cleared = maxi(collection.cleared, state.level)
	var entry := color(state.color)
	var reward: Array = entry.rewards[state.level].duplicate()
	if first_clear and state.level <= 5:
		var offset: int = (state.level - 1) * 3
		reward.append_array(entry.starters.slice(offset, offset + 3))
	if not boss().is_empty():
		var prize: String = entry.boss_prizes[boss().id]
		reward.append(prize)
		personas.note_item(profile, backstories.ids.get(boss().name, ""), print_label(prize))
	if state.score >= target() * 2.5:
		reward.append(entry.masterworks[state.level])
	if room.has("champion") and boss().name == room.champion.name:
		file_champion_reference(room)
	if first_clear or unclaimed_title:
		if unclaimed_title:
			collection.get_or_add("title_offers", {})[room.id] = true

		var preferred := ""
		if not boss().is_empty() and state.score >= target() * 2.5:
			reward = [entry.masterworks[state.level],entry.boss_prizes[boss().id]]
		if not boss().is_empty():
			preferred = entry.boss_prizes[boss().id]
		elif state.score >= target() * 2.5:
			preferred = entry.masterworks[state.level]
		if not reward.any(func(id): return Changes.available(collection,id)):
			reward = market_candidates()
		state.unlocked = Changes.award(self,reward,venue().name,preferred)
		if state.unlocked.is_empty():
			collection.rebinds += 1
	elif state.score >= target() * 2.5 and Changes.available(collection,entry.masterworks[state.level]):
		state.unlocked = Changes.award(self,entry.rewards[state.level],venue().name+" · Masterwork",entry.masterworks[state.level])
	var public := public_colors()
	var index := public.find(entry)
	if state.result == "won" and not completed and index >= 0 and index + 1 < public.size():
		state.next_color = public[index + 1].id

func champion_reference(witness: String) -> String:
	var file := circuit_file()
	return file.get("champion_references",{}).get(witness,file.get("local_case_references",{}).get(witness,""))

func champion_investigation(witness: String) -> Dictionary:
	if LocalInvestigations.replaces_legacy(self,witness):
		var case: Dictionary = LocalInvestigations.definitions()[witness]
		var contact: String = case.deputy if playing_as(case.owner[0]) and case.has("deputy_opening") else case.owner[0]
		return {"key":LocalInvestigations.key(witness),"title":case.title,"contact":contact,"site":case.owner[1]}
	if witness == "ida" and RingsideCase.replaces_old_file(self):
		return {"key":RingsideCase.KEY,"title":RingsideCase.TITLE,"contact":RingsideCase.IDA,"site":RingsideCase.HOME}
	return {}

func champion_investigation_lead(room: Dictionary, case: Dictionary) -> String:
	if progress(state.color).get("journal_choices",{}).get("abandoned",{}).has(case.key):
		return "You withdrew from “%s”. The investigation is closed on this circuit." % case.title
	if not circuit_file().get(case.key,{}).is_empty():
		return "Follow “%s” in Journal → Threads. File your account for the title rematch at %s." % [case.title,room.name]
	return "Speak to %s at %s about “%s”. A filed account earns a title rematch at %s." % [case.contact,LocalInvestigations.site_name(self,case.site),case.title,room.name]

func champion_case_filed(room: Dictionary) -> bool:
	if circuit_file().get("champion_carbons",{}).has(room.id): return true
	var witness: String = room.champion.witness
	var case := champion_investigation(witness)
	if not case.is_empty():
		var file: Dictionary = circuit_file().get(case.key,{})
		return file.has("filing") or file.has("decision")
	var file := statements.record(self,witness)
	return file.has("trade") or file.has("ending")

func can_file_champion_carbon(room: Dictionary) -> bool:
	if not story_available() or not room.has("champion") or champion_case_filed(room): return false
	var witness: String = room.champion.witness
	if champion_reference(witness).is_empty(): return false
	var case := champion_investigation(witness)
	if not case.is_empty():
		if progress(state.color).get("journal_choices",{}).get("abandoned",{}).has(case.key): return false
		if patron_available(case.contact): return false
		# Once opened, an ordinary local case can also be filed with its deputy.
		if LocalInvestigations.pending(self,witness):
			return not patron_available(LocalInvestigations.definitions()[witness].deputy)
		return true
	return statements.available(self,witness) and not statements.can_help(self,witness)

func file_champion_carbon(room: Dictionary) -> bool:
	if not can_file_champion_carbon(room): return false
	var copies: Dictionary = circuit_file().get_or_add("champion_carbons",{})
	copies[room.id] = true
	if save() == OK: return true
	copies.erase(room.id)
	return false

func file_champion_reference(room: Dictionary) -> void:
	var host: Dictionary = room.champion
	var references: Dictionary = circuit_file().get_or_add("champion_references", {})
	var case_title: String = statements.cases[host.witness].title
	var case := champion_investigation(host.witness)
	if not case.is_empty():
		references = circuit_file().get_or_add("local_case_references",{})
		case_title = case.title
	var deputised: bool = state.players[1].get("refused_by","") == host.name
	var sender: String = state.players[1].name if deputised else host.name
	var source: String = "The house ledger preserves %s’s reference. “%s”" % [host.name,host.reference] if deputised else host.reference
	if champion_reference(host.witness).is_empty():
		references[host.witness] = sender + " · " + source
		var lead := "Open Journal → Threads and look for “%s”. A filed statement or working copy will get you a title rematch at %s." % [case_title,room.name]
		if not case.is_empty(): lead = champion_investigation_lead(room,case)
		if champion_case_filed(room):
			lead = "“%s” is already on file. Come back for another title game and collect the house award." % case_title
		Tide.note(self, "title_" + room.id, sender + " · A signed reference", source + " " + lead)
	elif champion_case_filed(room):
		var inlays: Dictionary = Tide.book(self).get_or_add("inlays", {})
		if not inlays.has(room.id) and QuestRewards.offer(self,"inlay",room.id,host.inlay,host.setting,sender):
			Tide.note(self, "inlay_" + room.id, sender + " · " + host.inlay,
				"After the rematch, %s wraps a small ornament in your copy of “%s”. %s" % [sender,case_title,host.setting])

func champion_leads(witness := "") -> Array:
	var lines := []
	var inlays: Dictionary = Tide.book(self).get("inlays",{})
	for level in range(1,LEVELS+1):
		var room := venue_at(level)
		if not room.has("champion") or inlays.has(room.id): continue
		var host: Dictionary = room.champion
		if witness != "" and witness != host.witness: continue
		var pending := Tide.pending_inlay_lead(self,room)
		if not pending.is_empty():
			lines.append(pending)
			continue
		if champion_reference(host.witness).is_empty():
			if Tide.book(self).steps[2] == 3:
				lines.append("%s · Win the title at %s for the maker’s signed reference." % [host.name,room.name])
			continue
		var arc: Dictionary = statements.cases[host.witness]
		var case := champion_investigation(host.witness)
		if champion_case_filed(room):
			lines.append("%s · Your case is on file. On the World Map select %s and Rematch Champion." % [host.name,room.name])
		elif not case.is_empty():
			if can_file_champion_carbon(room):
				lines.append("Open the signed reference from %s in apartment Post and file the maker’s carbon for “%s”." % [host.name,case.title])
			else:
				lines.append(champion_investigation_lead(room,case))
		elif not statements.available(self,host.witness):
			lines.append("%s · Keep the reference for “%s”. Statements opens this case at campaign table %d." % [host.name,arc.title,statements.opening_level(self,arc.district)])
		elif can_file_champion_carbon(room):
			lines.append("Open Post → %s%s · A signed reference. File the maker’s carbon of “%s” for the title rematch." % ["Match receipts and references → " if Ninth.active(self) else "",host.name,arc.title])
		elif not statements.trade_source(self,host.witness).is_empty():
			lines.append("%s · At the apartment desk, find %s’s case, “%s”, under Journal → Threads. Open the statement and choose “%s”." % [host.name,statements.witness_name(self,host.witness),arc.title,statements.trades[host.witness].action])
		else:
			lines.append("%s · Open Journal → Threads and finish “%s”. The filed statement counts toward the title rematch." % [host.name,arc.title])
	return lines

func campaign_position() -> Dictionary:
	var snapshot: Array = state.players.map(func(seat):
		return {"seat": seat.seat, "pile": seat.pile, "sweeps": seat.sweeps, "fed_point":seat.get("fed_point",0),
			"tide_points":seat.get("tide_points",0), "name": seat.name})
	Rules.score_deal(snapshot, state.sweep_scoring)
	var score: int = snapshot[0].points
	var place := 1 + snapshot.filter(func(seat): return seat.points > score).size()
	return {"place": place, "ties": snapshot.filter(func(seat): return seat.points == score).size(), "points": score,
		"ledger": snapshot.map(func(seat): return "%s: %d Cassino points" % [seat.name, seat.points])}

func build_standings(scoring: Array) -> void:
	var rows := []
	for seat in scoring:
		var name: String = seat.name if not partnerships() else "Your team" if seat.seat == 0 else "Opposing team"
		rows.append({"seat": seat.seat, "name": name, "points": seat.points, "parts": seat.score_parts})
	rows.sort_custom(func(a, b): return a.points > b.points or (a.points == b.points and a.seat < b.seat))
	var place := 1
	for index in range(rows.size()):
		if index > 0 and rows[index].points != rows[index - 1].points:
			place = index + 1
		rows[index].place = place
	state.standings = rows

func finish_visitor_duel() -> void:
	if not state.result.is_empty(): return
	settle_visitor_result()
	# Variant series can also end mid-deal and record their result in settle().
	if not friendly_match() and not state.visitor_duel.has("variant"):
		TableReactions.remember_private_win(self)
		if not match_in_progress():
			var outcome: String = {"guest_win":"wins","guest_loss":"losses","guest_draw":"draws"}.get(state.result,"")
			if outcome != "": record_other_campaign_match(outcome)

func settle_visitor_result() -> void:
	if friendly_match() and not state.visitor_duel.has("variant"):
		var duel: Dictionary = state.visitor_duel
		for seat in state.players:
			state.totals[seat.seat] += seat.points
		if duel.round < duel.friendly.get("deals",1):
			state.result = "variant_next"
			duel.outcome = "The count carries into the next deal."
		else:
			var margin: int = state.totals[0] - state.totals[1]
			state.result = "guest_win" if margin > 0 else "guest_loss" if margin < 0 else "guest_draw"
			duel.outcome = "Friendly match · No rewards."
		return
	if state.visitor_duel.has("town"):
		Town.finish_table(self)
		return
	if state.visitor_duel.has("asylum"):
		Asylum.settle(self)
		return
	if state.visitor_duel.has("challenge"):
		private_games.settle(self)
		return
	if state.visitor_duel.has("variant"):
		for seat in state.players:
			state.totals[seat.seat] += seat.points
		if state.totals.max() >= state.goal and state.totals[0] != state.totals[1]:
			Evenings.settle(self, state.totals[0] > state.totals[1])
		else:
			state.result = "variant_next"
			state.visitor_duel.outcome = "The count carries into the next deal."
		return
	if state.visitor_duel.has("guest"):
		guests.settle(self)
		return
	if state.visitor_duel.has("tide"):
		Tide.settle(self)
		return
	if state.visitor_duel.has("room"):
		settle_circuit()
		return
	var guest := duel_opponent()
	var collection := progress(state.color)
	var player_points: int = state.players[0].points
	var rival_points: int = state.players[1].points
	state.result = "guest_draw" if player_points == rival_points else "guest_win" if player_points > rival_points else "guest_loss"
	var detail: String
	var stake: int = state.visitor_duel.get("stake", 6)
	var payout: int = state.visitor_duel.get("payout", 12)
	if state.result == "guest_win":
		payout = side_match_payout("duel:%s:%s" % [state.color, guest.id], payout, guest.name + " duel prize")
		collection.credits += stake + payout
		var print := unlock_visitor_print(guest.id)
		if not collection.visitors.items.has(guest.item):
			QuestRewards.offer(self,"commission",guest.id,guest.item,"A keepsake from "+guest.name+" for completing their commission.",guest.name)
		detail = "you won the duel, recovered your stake and earned %d credits" % payout + (" and " + print_label(print) if not print.is_empty() else "") + "."
	elif state.result == "guest_draw":
		collection.credits += stake
		detail = "the deal tied, so your stake was returned."
	else:
		detail = "you lost the %d-credit stake." % stake
	if state.result == "guest_win":
		var prize: String = private_games.award(self, guest.name)
		if prize != "": detail += " " + prize
	state.visitor_duel.outcome = detail
	visitors.remember(collection, guest.id, state.level, detail, 1 if state.result != "guest_loss" else -1)
	visitor_visit(guest.id).reply = guest.accept_line

func family_of(card: Dictionary) -> String:
	return color(state.color).variants.get(card.get("variant", ""), {}).get("family", "")

func capture_context(move: Dictionary) -> Dictionary:
	var cards := [move.card] + Rules.cards_in(move.items)
	var human: Dictionary = state.players[0]
	return {"cards": cards, "played": move.card, "items": move.items,
		"straight_match": Rules.straight_match(move),
		"streak": state.streak + 1, "captures": state.get("captures", 0) + 1,
		"stock": state.deck.size(), "remaining": move.remaining.size(), "previous_suit": state.previous_suit, "sweep": move.remaining.is_empty(), "prior_sweeps": human.sweeps,
		"pile": human.pile, "held": human.hand.filter(func(card): return card.id != move.card.id),
		"suits": Variety.suit_count(cards), "wallet": credits_available(),
		"own_build": move.items.any(func(item): return item.get("owner", -1) == 0),
		"rival_build": move.items.any(func(item): return item.get("owner", -1) > 0),
		"builds": move.items.filter(func(item): return item.has("cards")).size(),
		"cassino": cards.any(func(card): return CassinoRules.scoring_id(card) in ["♦10", "♠2"]),
		"pair": cards.any(func(card): return card.rank == 1) and cards.any(func(card): return card.rank == 2),
		"relay": state.previous_rank > 0 and (state.previous_rank > 10) != (move.card.rank > 10),
		"previous_move": state.get("previous_move", ""), "last_rival": state.get("last_rival", "")}

func capture_score(move: Dictionary, preview_drink := "", use_voucher := false, explain_meter := false) -> Dictionary:
	if Ladder.card_count_title(self):
		return {"points":0,"base":0,"mult":1.0,"deck_bonus":0,"tide_points":0,"item_triggered":false,
			"credits":0,"drink_credits":0,"text":"","qualifier_factor":1.0}
	var ctx := capture_context(move)
	if preview_drink != "" and not use_voucher:
		ctx.wallet -= drink_cost(drinks.index[preview_drink])
	var deck := color(state.color)
	var bank: int = state.get("bank", 0)
	var tally := {"base": ctx.cards.size() * 10 + (25 if ctx.sweep else 0) + bank,
		"factor": 1.0, "add": 1 + .10 * (ctx.streak - 1), "credits": 0}
	var triggers := ["Build Bank"] if bank > 0 else []
	var sources: Variant = [] if explain_meter else null
	var card_factors: Array[Dictionary] = []
	var audible_cards := {}
	CaptureMeter.credit(sources,-1,"Build bank",bank)
	var ladder_fixture := Ladder.fixture_active(self)
	var settle_preparation: bool = ladder_fixture and state.ladder_fixture.kind in ["heat","exhibition"]
	var outfit_tier := Wardrobe.rarity(int(apartment().outfit)) if ladder_fixture else -1
	var clothing_points := Wardrobe.capture_points(state.get("garment_use",""),ctx,outfit_tier)
	if clothing_points:
		if not settle_preparation:
			tally.base += clothing_points
			CaptureMeter.credit(sources,-1,"Wardrobe",clothing_points)
		triggers.append("Wardrobe")

	if not persona_id().is_empty() and not is_classic() and not is_guest_duel():
		var live: bool = preview_drink != "" or drink_state().servings.any(func(serving): return serving.status == "live")
		var trait_points := personas.bonus(persona_id(), ctx, live, state.previous_rank)
		if trait_points > 0:
			tally.base += trait_points
			CaptureMeter.credit(sources,-1,personas.entries[persona_id()].trait,trait_points)
			triggers.append(personas.entries[persona_id()].trait)
	var collectible := equipped_collectible()
	var bonus := Collectibles.points(collectible,ctx,ladder_fixture)
	if bonus > 0:
		if not settle_preparation:
			tally.base += bonus
			CaptureMeter.credit(sources,-1,collectible.name,bonus)
		triggers.append(collectible.name)
	var qualifies := print_condition(move, ctx.cards, ctx.streak)
	for index in ctx.cards.size():
		var card: Dictionary = ctx.cards[index]
		tally.base += Rules.special(card) * 10
		var variant: Dictionary = deck.variants.get(card.get("variant", ""), {})
		if variant.is_empty():
			continue
		var echo: bool = variant.seal == "echo" and ctx.sweep
		var family: String = variant.get("family", "")
		var triggered := false
		var before_edition: int = tally.base
		var before_factor: float = tally.factor
		var before_add: float = tally.add
		for repetition in range(2 if echo else 1):
			tally.base += int(variant.base) + int(card.get("tier",0))
			tally.factor *= variant.factor if qualifies else .8 if variant.risk else 1.0
			triggered = Variety.card_score(family, card, ctx, tally) or triggered
		if explain_meter:
			# The reveal lays out table cards first and the played card last.
			var face: int = ctx.cards.size() - 1 if index == 0 else index - 1
			CaptureMeter.credit(sources,face,variant.name,tally.base-before_edition)
			var ratio: float = tally.factor / before_factor if before_factor > 0 else 1.0
			if echo or triggered or tally.base != before_edition or not is_equal_approx(ratio,1.0) or tally.add != before_add:
				audible_cards[face] = {"echo":echo,"multiply":ratio > 1.0,"add":tally.add > before_add}
			if ratio > 1.0 or tally.add > before_add:
				card_factors.append({"card":face,"label":variant.name,"ratio":maxf(1.0,ratio),"add":maxf(0.0,tally.add-before_add)})
		if triggered and "/boss-" in str(card.get("variant","")):
			triggers.append(variant.name)
			continue
		triggers.append(Rules.label(card) + (" echo" if echo else "") + (" " + family.capitalize() if triggered else ""))
	var study: int = 0 if Ladder.fixture_active(self) else progress(state.color).study
	if study > 0 and Variety.agenda_met(state.color, move, ctx):
		tally.base += study * 12
		CaptureMeter.credit(sources,-1,"Capture study",study * 12)
		tally.add += study * .10
		triggers.append("Capture Study " + str(study))
	var reserve: int = ctx.held.filter(func(card): return deck.variants.get(card.get("variant", ""), {}).get("seal") == "reserve").size()
	if reserve > 0:
		tally.add += .15 * reserve
		triggers.append("Reserve ×" + str(reserve))
	var item_bonus := Items.capture_bonus(state.color, ctx) if table_item().armed else {}
	if not item_bonus.is_empty():
		tally.base += item_bonus.get("base", 0)
		CaptureMeter.credit(sources,-1,signature_item().name,item_bonus.get("base", 0))
		tally.credits += item_bonus.get("credits", 0)
		tally.factor *= item_bonus.get("factor", 1.0)
		triggers.append(signature_item().name)
	var service := drink_state()
	if preview_drink != "":
		service = {"servings":service.servings + [{"id":preview_drink,"status":"live","order":true}]}
	var drink_bonus := drinks.score(service,ctx,qualifier_drinks_active())
	tally.base += drink_bonus.base
	CaptureMeter.credit(sources,-1,"Drink bonus",drink_bonus.base)
	tally.add += drink_bonus.add
	tally.factor *= drink_bonus.factor
	tally.credits += drink_bonus.credits
	triggers.append_array(drink_bonus.labels)
	var house := passive()
	var before_house: int = tally.base
	if not house.is_empty() and Variety.venue_score(venue().id, house, ctx, tally):
		triggers.append(house.title)
		CaptureMeter.credit(sources,-1,house.title,tally.base-before_house)
	if Ladder.fixture_active(self):
		var heat := Ladder.focus_bonus(state.ladder_fixture,ctx)
		if not heat.is_empty():
			tally.base += heat.base
			triggers.append(heat.name)
			CaptureMeter.credit(sources,-1,heat.name,heat.base)
	var challenge := boss_factor(move, ctx.streak)
	if not is_equal_approx(challenge, 1.0):
		triggers.append(boss().challenge)
	# Stacked equipment can help meet the score contract. The seat still has to win at Cassino.
	var mult := contract_multiplier(tally.add * tally.factor * challenge)
	var deck_bonus := DeckTrait.bonus(state.color,state.get("deck_trait",{}),ctx)
	if deck_bonus: triggers.append("%s +%d" % [DeckTrait.TRAITS[state.color][0],deck_bonus])
	if state.color == "red" and ctx.captures % 3 == 0 and state.get("capture_purse",0) < 6:
		tally.credits += 1
		triggers.append("Till receipt")
	var subtotal := roundi(tally.base * mult) + deck_bonus
	var swept := CaptureMeter.scoring_sweep(state,move)
	var quality := CaptureMeter.proximity(state,state.players[0],ctx.cards,swept,float(subtotal)/maxi(1,target()))
	var peak := CaptureMeter.peak_factor(quality)
	var scoring: String = state.get("house",{}).get("scoring","classic")
	var context := {}
	if scoring == "diamond": context.prior_sets = CaptureMeter.diamond_sets(state.players[0].pile)
	var merit := CaptureMeter.value(ctx.cards,move.items,swept,scoring,subtotal,null,context)
	var laps := CaptureMeter.laps_for(merit)
	var bonus_factor := CaptureMeter.factor(laps,peak)
	var points := roundi(subtotal * bonus_factor)
	var earned_before_drink := points
	var calculation := "%d base × %.2f%s" % [tally.base,mult," + %d" % deck_bonus if deck_bonus else ""]
	if laps: calculation = "(%s) × %.2f full-bar bonus" % [calculation,bonus_factor]
	var qualifier_factor := qualifier_drink_multiplier(service)
	if qualifier_factor > 1.0:
		points = roundi(points * qualifier_factor)
		calculation = "(%s) × %.2f %s drink" % [calculation,qualifier_factor,"qualifier" if qualifier_drinks_active() else "exhibition"]
	var set_reward := {}
	var preparation: Array[Dictionary] = []
	if settle_preparation:
		CaptureMeter.credit(preparation,-1,drinks.scoring_order_name(service),points-earned_before_drink)
		if clothing_points:
			CaptureMeter.credit(preparation,-1,Wardrobe.name_for(self,int(apartment().outfit)),clothing_points)
		if bonus:
			CaptureMeter.credit(preparation,-1,collectible.name,bonus)
		if qualifier_drinks_active():
			set_reward = Ladder.Sets.reward(state,int(apartment().outfit),state.get("loot_item",""),service,ctx)
		if not set_reward.is_empty():
			CaptureMeter.credit(preparation,-1,set_reward.name,set_reward.points)
			triggers.append(set_reward.name)
		var equipment_total: int = clothing_points + bonus + set_reward.get("points",0)
		points += equipment_total
		if equipment_total: calculation += " + %d preparation" % equipment_total
	var tide_points := 0
	if state.get("loot_armed",false) and collectible.get("kind","") == "tide_egg":
		var factor: int = collectible.campaign_factor
		tide_points = collectible.cassino_points
		CaptureMeter.credit(preparation,-1,collectible.name,points*(factor-1))
		points *= factor
		calculation = "(%s) × %d" % [calculation,factor]
		triggers.append("Turning Tide · +%d Cassino points" % tide_points)
	var score := {"deck_bonus":deck_bonus,"peak_proximity":quality,"peak_intensity":CaptureMeter.intensity(quality),"peak_factor":peak,"subtotal":subtotal,"meter_value":merit,"meter_laps":laps,"meter_factor":bonus_factor,"qualifier_factor":qualifier_factor,"points":points,"base":tally.base,"mult":mult,"triggers":triggers,"credits":tally.credits,"drink_credits":drink_bonus.credits,"item_triggered":not item_bonus.is_empty(),"tide_points":tide_points,"set_reward":set_reward,
		"text": "%s = %d · streak %d%s" % [calculation,points,ctx.streak,
			" · " + ", ".join(triggers) if not triggers.is_empty() else ""]}
	if explain_meter:
		if settle_preparation:
			score.capture_award = earned_before_drink
			score.preparation_sources = preparation
		score.meter_sources = sources
		score.audible_cards = audible_cards
		score.occult_bonus = tide_points > 0 or (state.color == "secret" and (deck_bonus > 0 or not item_bonus.is_empty()))
		if not card_factors.is_empty():
			var add: float = tally.add
			var factor: float = tally.factor * challenge
			for edition in card_factors:
				add -= edition.add
				factor /= edition.ratio
			score.before_card_factors = roundi(tally.base * contract_multiplier(add * factor))
			for edition in card_factors:
				add += edition.add
				factor *= edition.ratio
				edition.scaled_total = roundi(tally.base * contract_multiplier(add * factor))
			score.card_factors = card_factors
		score.merge(context)
	return score

func contract_multiplier(raw: float) -> float:
	var capped := minf(raw,6.0 + floori((state.level - 1) / 4.0) * 2.0)
	if capped > 1.0 and profile.get("guided",false) and state.color == "red":
		var share := clampf((state.level - 1) / 5.0,.20,1.0)
		return 1.0 + (capped - 1.0) * share
	return capped

func boss_factor(move: Dictionary, streak: int) -> float:
	match boss().get("id", ""):
		"last-call": return 1.6 if move.remaining.size() <= 1 else .8
		"change-of-suit":
			return 1.0 if state.previous_suit.is_empty() else 1.6 if state.previous_suit != move.card.suit else .8
		"hold-the-line":
			return 1.75 if streak >= 3 else host_opening_factor() if streak == 1 else 1.0
	var contract: String = Bosses.KITS.get(boss().get("id", ""), {}).get("contract", "")
	if not contract.is_empty():
		var player_context := {"seat": 0, "boss_suit": state.previous_suit, "boss_streak": streak - 1, "boss_color": state.color}
		if Bosses.qualifies(contract, player_context, move, [move.card] + Rules.cards_in(move.items)):
			return 1.35
	return 1.0

func print_condition(move: Dictionary, cards: Array, streak: int) -> bool:
	match state.color:
		Ladder.STARTER_DECK: return Rules.straight_match(move)
		"orange": return cards.size() >= 4
		"yellow": return move.remaining.size() <= 1
		"green": return streak >= 2
		"blue": return move.items.any(func(item): return item.has("cards"))
		"indigo": return state.previous_rank > 0 and (state.previous_rank > 10) != (move.card.rank > 10)
		"violet": return cards.any(func(card): return card.rank <= 2)
		"black": return cards.filter(func(card): return card.suit == "♠").size() >= 2 or cards.any(func(card): return CassinoRules.scoring_id(card) in ["♦10", "♠2"])
		"white":
			var suits := {}
			for card in cards:
				suits[card.suit] = true
			return suits.size() >= 3
		"secret": return move.items.any(func(item): return item.has("cards")) or (streak >= 2 and move.remaining.is_empty())
	return true
