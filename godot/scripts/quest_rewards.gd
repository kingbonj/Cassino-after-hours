extends RefCounted

static func pending(game) -> Dictionary:
	return game.apartment().get("quest_reward_offers",{})

static func offer(game,kind: String,id: String,title: String,tip: String,source: String) -> bool:
	var offers: Dictionary = game.apartment().get_or_add("quest_reward_offers",{})
	var key := kind+"/"+id
	if kind == "commission": key += "/"+str(game.state.color)
	if offers.has(key): return false
	offers[key] = {"kind":kind,"id":id,"title":title,"tip":tip,"source":source,"color":game.state.color}
	return true

static func collectible(game,id: String,source: String) -> bool:
	if game.loot.account(game.profile).owned.has(id): return false
	var item: Dictionary = game.loot.item(id)
	if item.is_empty(): return false
	return offer(game,"collectible",id,item.name,Collectibles.tooltip(item),source)

static func inspection(game,reward: Dictionary) -> String:
	match reward.kind:
		"collectible":
			var item: Dictionary = game.loot.item(reward.id)
			if not item.is_empty(): return Collectibles.tooltip(item)
		"garment":
			var index := int(reward.id)
			var tip: String = game.Wardrobe.use_tooltip(game,index)
			var milestone: int = game.Wardrobe.CLOTHES[index][1]
			if milestone > game.tailor_progress(): tip += "\nAccept the fitting now. After clearing table %d, choose this outfit in your apartment wardrobe." % milestone
			else: tip += "\nAccept the outfit, then choose it in your apartment wardrobe."
			return tip
		"gallery": return game.Asylum.gift_use(game,reward.title)
		"fragment","inlay": return game.Tide.piece_use(game,reward.kind == "inlay",true)
		"fan": return game.Following.Supporters.gift_tooltip(game,reward.id,reward.title)
		"sail_loft": return game.SailLoft.gift_tip(game)
	return reward.tip

static func accept(game,key: String) -> bool:
	if game.state.is_empty() or game.is_classic() or game.friendly_match() or game.state.get("practice",false): return false
	var offers := pending(game)
	if not offers.has(key): return false
	var before: Dictionary = game.profile.duplicate(true)
	var reward: Dictionary = offers[key]
	offers.erase(key)
	match reward.kind:
		"collectible":
			game.loot.gift(game.profile,reward.id)
			var actor: String = game.backstories.ids.get(reward.source,"")
			if actor != "": game.personas.note_item(game.profile,actor,reward.title)
		"commission":
			var guest: Dictionary = game.visitors.npc(reward.id)
			var wallet: Dictionary = game.progress(reward.color)
			if not wallet.visitors.items.has(guest.item): game.visitors.record_item(wallet,guest)
			game.discover_character_item(guest.id,guest.item)
		"sail_loft": game.SailLoft.book(game).gift = reward.title
		"gallery": game.Asylum.book(game).get_or_add("items",[]).append(reward.title)
		"fan":
			var record: Dictionary = game.Following.Supporters.record(game,reward.id)
			record.gift = game.Following.Supporters.FANS[reward.id].gift
			if record.get("bond","") == "parcel": record.bond = "club"
		"deck": game.Tide.book(game).erase("unclaimed_secret")
		"fragment": game.Tide.receive_fragment(game,int(reward.id))
		"inlay":
			game.Tide.book(game).get_or_add("inlays",{})[reward.id] = reward.title
			game.Tide.refresh(game)
		"private": game.profile.get_or_add("private_prizes",{})[reward.id] = reward.title
		"voucher": game.profile.drink_vouchers = game.drink_vouchers()+1
		"festival_souvenir": game.apartment().get_or_add("festival_souvenirs",{})[reward.id] = reward.title
		"festival_legendary": game.profile.get_or_add("festival_claimed",{})[reward.id] = reward.title
		"garment": pass # The fitting is recorded. Removing its outstanding offer releases the garment.
		_:
			offers[key] = reward
			return false
	if game.save() == OK: return true
	game.profile = before
	return false
