extends RefCounted

const FORMATS := ["standard","knockout","championship"]
const TITLES := ["Standard","Knock-out","Championship"]
const ROUNDS := ["Quarter-finals","Semi-finals","Final"]
const GROUPS := ["A","B","C","D"]
const LEAGUE_POINTS := [3,2,1,0]

static func title(format: String) -> String:
	return TITLES[FORMATS.find(format)] if format in FORMATS else "Tournament"

static func begin(format: String, names: Array, seats: int, fixtures: int, partners: bool) -> Dictionary:
	var ids := range(16 if format == "championship" else 2 if partners else seats)
	var series := {"format":format,"names":names,"partners":partners,"history":[],"points":{},"margin":{},
		"played":{},"table":ids.duplicate(),"stage":0,"fixture":0,"number":1,
		"fixtures":fixtures,"groups":[],"bracket":[],"eliminated":[],"complete":false,"leaders":[]}
	if format == "championship":
		series.draw_order = ids.duplicate()
		series.draw_order.shuffle()
		for group in range(4):
			series.groups.append(ids.slice(group*4,group*4+4))
		series.table = group_pairs(series.groups[0],0)[0]
	return series

static func entrant(series: Dictionary, id: int) -> String:
	if series.partners:
		return "%s & %s" % [series.names[id],series.names[id+2]]
	return series.names[id]

static func heading(series: Dictionary) -> String:
	match series.format:
		"standard": return "League match %d/%d" % [series.number,series.fixtures]
		"knockout": return "Final" if series.number == 3 else "Match %d/3" % series.number
	return "Group A · Match %d/3" % mini(series.fixture+1,3) if series.stage == 0 else ROUNDS[series.stage-1]

static func last_played(series: Dictionary) -> Dictionary:
	for index in range(series.history.size()-1,-1,-1):
		if not series.history[index].simulated: return series.history[index]
	return {}

static func rank(series: Dictionary, ids: Array) -> Array:
	var order := ids.duplicate()
	order.sort_custom(func(a,b):
		var points: Dictionary = series.points
		var margin: Dictionary = series.margin
		if points.get(str(a),0) != points.get(str(b),0): return points.get(str(a),0) > points.get(str(b),0)
		if margin.get(str(a),0) != margin.get(str(b),0): return margin.get(str(a),0) > margin.get(str(b),0)
		if series.has("draw_order"): return series.draw_order.find(a) < series.draw_order.find(b)
		return a < b)
	return order

static func same_rank(series: Dictionary, first: int, second: int) -> bool:
	return series.points.get(str(first),0) == series.points.get(str(second),0) and series.margin.get(str(first),0) == series.margin.get(str(second),0)

static func award(series: Dictionary, ids: Array, scores: Array, group: bool) -> void:
	var sum: int = 0
	for score in scores: sum += score
	var high: int = scores.max()
	for seat in ids.size():
		var value: int = scores[seat]
		var key := str(ids[seat])
		var better := scores.filter(func(score): return score > value).size()
		var points: int = LEAGUE_POINTS[better] if ids.size() == 4 else [3,1,0][better]
		if group or ids.size() == 2: points = 0 if value != high else 1 if scores.count(high) > 1 else 3
		series.points[key] = series.points.get(key,0) + points
		# Equivalent to the sum of the margins against each other entrant.
		series.margin[key] = series.margin.get(key,0) + value*ids.size()-sum
		series.played[key] = series.played.get(key,0) + 1

static func group_pairs(group: Array, day: int) -> Array:
	var order: Array = [[0,1,2,3],[0,2,1,3],[0,3,1,2]][day]
	return [[group[order[0]],group[order[1]]],[group[order[2]],group[order[3]]]]

static func log_result(series: Dictionary, ids: Array, scores: Array, label: String, simulated: bool) -> void:
	series.history.append({"table":ids.duplicate(),"scores":scores.duplicate(),"label":label,"simulated":simulated})

static func simulate(house: Dictionary, goal: int, decisive: bool) -> Array:
	var scores: Array = []
	if house.get("race",false):
		scores = [goal+randi_range(0,2),randi_range(maxi(0,goal-14),goal-1)]
	else:
		var deals: int = house.get("deals",1)
		var per_deal: int = {"spade":17,"diamond":3}.get(house.get("scoring","classic"),11)
		if house.get("short_deck",false) and house.get("scoring","classic") == "spade": per_deal = 13
		if house.get("sweeps",false): per_deal += 1
		var points: int = deals*per_deal
		var first := clampi(roundi(randfn(points*.5,maxf(1.0,sqrt(deals)*2.6))),0,points)
		scores = [first,points-first]
		if decisive and scores[0] == scores[1]: scores[0] += 1
	scores.shuffle()
	return scores

static func finish(series: Dictionary, scores: Array, house: Dictionary, goal: int) -> void:
	var ids: Array = series.table
	var label := heading(series)
	log_result(series,ids,scores,label,false)
	match series.format:
		"standard":
			award(series,ids,scores,false)
			if series.number == series.fixtures:
				var order := rank(series,ids)
				series.leaders = order.filter(func(id): return same_rank(series,id,order[0]))
				series.complete = true
		"knockout":
			var knocked: int = ids[scores.find(scores.min())]
			series.eliminated.append(knocked)
			series.table = ids.filter(func(id): return id != knocked)
			if series.table.size() == 1:
				series.leaders = series.table.duplicate()
				series.complete = true
			elif knocked == 0:
				# Finish the remaining tables off-screen after elimination.
				while series.table.size() > 1:
					var rival_scores: Array = []
					for i in series.table.size(): rival_scores.append(simulate(house,goal,true)[0])
					while rival_scores.count(rival_scores.min()) > 1:
						rival_scores[rival_scores.find(rival_scores.min())] += 1
					var loser: int = series.table[rival_scores.find(rival_scores.min())]
					log_result(series,series.table,rival_scores,"Final" if series.table.size() == 2 else "Match 2/3",true)
					series.eliminated.append(loser)
					series.table.erase(loser)
				series.leaders = series.table.duplicate()
				series.complete = true
		"championship":
			if series.stage == 0:
				group_day(series,scores,house,goal)
			else:
				knockout_day(series,scores,house,goal)

static func group_day(series: Dictionary, scores: Array, house: Dictionary, goal: int) -> void:
	award(series,series.table,scores,true)
	for index in series.groups.size():
		var pairs := group_pairs(series.groups[index],series.fixture)
		for pair in pairs:
			if 0 in pair: continue
			var result := simulate(house,goal,false)
			award(series,pair,result,true)
			log_result(series,pair,result,"Group %s · Match %d/3" % [GROUPS[index],series.fixture+1],true)
	series.fixture += 1
	if series.fixture < 3:
		series.table = group_pairs(series.groups[0],series.fixture)[0]
		return
	var qualified: Array = series.groups.map(func(group): return rank(series,group).slice(0,2))
	var a: Array = qualified[0]
	var b: Array = qualified[1]
	var c: Array = qualified[2]
	var d: Array = qualified[3]
	series.bracket = [[[a[0],b[1]],[c[0],d[1]],[b[0],a[1]],[d[0],c[1]]]]
	series.stage = 1
	if not 0 in a:
		series.exit_stage = "Group stage"
		knockout_day(series,[],house,goal)
	else:
		open_round(series)

static func open_round(series: Dictionary) -> void:
	for pair in series.bracket[series.stage-1]:
		if 0 in pair:
			series.table = [0,pair[1] if pair[0] == 0 else pair[0]]
			return

static func knockout_day(series: Dictionary, scores: Array, house: Dictionary, goal: int) -> void:
	while series.stage <= 3:
		var winners := []
		var round: Array = series.bracket[series.stage-1]
		for pair in round:
			if 0 in pair and not scores.is_empty():
				if scores[1] > scores[0]: series.exit_stage = ROUNDS[series.stage-1]
				winners.append(0 if scores[0] > scores[1] else series.table[1])
			else:
				var result := simulate(house,goal,true)
				log_result(series,pair,result,ROUNDS[series.stage-1],true)
				winners.append(pair[result.find(result.max())])
		if winners.size() == 1:
			series.complete = true
			series.leaders = winners
			return
		var next := []
		for index in range(0,winners.size(),2):
			next.append([winners[index],winners[index+1]])
		series.bracket.append(next)
		series.stage += 1
		if 0 in winners:
			open_round(series)
			return
		scores = []
