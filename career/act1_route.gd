extends RefCounted
class_name Act1Route
## Independent Circuit — weekly booking calendar (not a hard route to the belt).


const CROWD_TITLE_NEED := 70
const RANK_CONTENDER_NEED := 40


static func build() -> Dictionary:
	return {
		"act": 1,
		"title": "ACT 1: INDEPENDENT CIRCUIT",
		"subtitle": "Get over. Earn #1 Contender. Then challenge for regional gold.",
		"boss_title": "Regional Champion",
		"crowd_title_need": CROWD_TITLE_NEED,
		"rank_contender_need": RANK_CONTENDER_NEED,
	}


static func promo_align() -> Dictionary:
	return {
		"id": "promo_align",
		"type": "promo",
		"name": "Post-Match Promo",
		"desc": "Mic time after your bout. Play to the crowd.",
		"choices": [
			{"id": "face", "label": "Bow and thank the locals", "align": 20, "cash": 15, "heat_seed": 0, "crowd": 6},
			{"id": "heel", "label": "Call the building a dump", "align": -20, "cash": 40, "heat_seed": 0, "crowd": 5},
			{"id": "tween", "label": "Keep it vague — get paid", "align": 0, "cash": 25, "heat_seed": 1, "crowd": 3},
		],
	}


static func promo_tv() -> Dictionary:
	return {
		"id": "promo_tv",
		"type": "promo",
		"name": "TV Tap Promo",
		"desc": "Camera's rolling. Make them care.",
		"choices": [
			{"id": "face", "label": "Promise a fair fight", "align": 25, "cash": 20, "heat_seed": 1, "crowd": 8},
			{"id": "heel", "label": "Call out the champ dirty", "align": -25, "cash": 50, "heat_seed": 2, "crowd": 7},
			{"id": "rival", "label": "Call out The Crusher", "align": -5, "cash": 10, "heat_seed": 2, "rivalry": 30, "crowd": 6},
		],
	}


static func _filler_bouts() -> Array:
	return [
		{"slot": "midcard", "you": false, "label": "Local tag bout"},
		{"slot": "main", "you": false, "label": "Veterans main event"},
	]


static func _card_with_you(billing: String, bout_label: String, extra: Array = []) -> Array:
	var card: Array = []
	var slots := ["opener", "midcard", "main"]
	for s in slots:
		if s == billing:
			card.append({"slot": s, "you": true, "label": bout_label})
		else:
			var filled := false
			for e in extra:
				if str(e.get("slot", "")) == s:
					card.append(e)
					filled = true
					break
			if not filled:
				match s:
					"opener":
						card.append({"slot": s, "you": false, "label": "Dark match — enhancement talent"})
					"midcard":
						card.append({"slot": s, "you": false, "label": "Local tag bout"})
					"main":
						card.append({"slot": s, "you": false, "label": "Veterans main event"})
	return card


static func _show_offer(
	id: String,
	show_name: String,
	desc: String,
	match_type: String,
	billing: String,
	opponent: Dictionary,
	rivalry_gain: int,
	promo: Dictionary,
	rank_value: int
) -> Dictionary:
	var bout := "YOU vs %s" % str(opponent.get("name", "Opponent"))
	return {
		"id": id,
		"kind": "show",
		"type": match_type,
		"name": show_name,
		"desc": desc,
		"billing": billing,
		"opponent": opponent,
		"rival_id": "crusher",
		"rivalry_gain": rivalry_gain,
		"rank_value": rank_value,
		"promo_after": not promo.is_empty(),
		"promo": promo,
		"card": _card_with_you(billing, bout),
	}


static func _prep_gym(id: String) -> Dictionary:
	return {
		"id": id,
		"kind": "prep",
		"type": "gym",
		"name": "Community Gym",
		"desc": "Rest, condition, or polish a card before the next show.",
	}


static func _prep_shop(id: String) -> Dictionary:
	return {
		"id": id,
		"kind": "prep",
		"type": "shop",
		"name": "Merch Table",
		"desc": "Cards, recovery, manager hire.",
	}


## Build this week's bookable offers from career meters (not a fixed path).
static func generate_week_offers(
	week: int,
	crowd: int,
	rank: int,
	is_number_one: bool,
	rivalry: int,
	pending_ambush: bool,
	act1_cleared: bool
) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if act1_cleared:
		out.append({
			"id": "cleared_rest",
			"kind": "prep",
			"type": "gym",
			"name": "Champion's Gym",
			"desc": "Act 1 cleared. Act 2 is locked for now.",
		})
		return out

	## Forced ambush week when rivalry boils over.
	if pending_ambush or rivalry >= 100:
		out.append(_show_offer(
			"w%d_ambush" % week,
			"RIVAL AMBUSH",
			"The Crusher jumps the booking — dirty power.",
			"ambush",
			"main",
			OpponentKit.crusher_ambush(),
			0,
			{},
			10
		))
		out.append(_prep_gym("w%d_gym_ambush" % week))
		return out

	## Title shot — only when Crowd + #1 Contender.
	if is_number_one and crowd >= CROWD_TITLE_NEED:
		out.append(_show_offer(
			"w%d_title" % week,
			"PPV MAIN — Regional Title",
			"You earned this. Crowd behind you. #1 Contender. vs 'Iron' Rex.",
			"boss",
			"main",
			OpponentKit.regional_champion(),
			0,
			{
				"id": "promo_champ",
				"type": "promo",
				"name": "Title Promo",
				"desc": "Belts and microphones.",
				"choices": [
					{"id": "face", "label": "Raise the belt for the town", "align": 30, "cash": 40, "crowd": 10},
					{"id": "heel", "label": "Hold the belt over their heads", "align": -30, "cash": 60, "crowd": 8},
				],
			},
			0
		))

	## #1 Contender match when rank is ready.
	if not is_number_one and rank >= RANK_CONTENDER_NEED:
		out.append(_show_offer(
			"w%d_contender" % week,
			"Contender Showcase",
			"#1 Contender match — beat Gatekeeper Vance or stay midcard.",
			"contender",
			"main",
			OpponentKit.gatekeeper(),
			35,
			promo_tv(),
			15
		))

	## Standard weekly pool — weighted by progress.
	var pool: Array[Dictionary] = []
	pool.append(_show_offer(
		"w%d_house_opener" % week,
		"Armory House Show",
		"Opener spot — get reps, get seen.",
		"singles",
		"opener",
		OpponentKit.local_jobber(),
		20,
		promo_align() if week <= 2 or randf() < 0.45 else {},
		5
	))
	pool.append(_show_offer(
		"w%d_hs_gym" % week,
		"High School Gym",
		"Midcard vs an athletic peer.",
		"singles",
		"midcard",
		OpponentKit.high_school_athlete(),
		25,
		promo_align() if randf() < 0.4 else {},
		8
	))
	pool.append(_show_offer(
		"w%d_fairgrounds" % week,
		"Fairgrounds Bout",
		"Midcard brawl — chops and powerslams.",
		"singles",
		"midcard",
		OpponentKit.fairgrounds_brawler(),
		25,
		{},
		8
	))
	if crowd >= 25 or rank >= 15 or week >= 3:
		pool.append(_show_offer(
			"w%d_marquee" % week,
			"House Show Marquee",
			"Main-ish vs Veteran Ace Harlan — mat chain, toe holds.",
			"marquee",
			"main",
			OpponentKit.house_show_veteran(),
			30,
			promo_tv() if randf() < 0.5 else {},
			12
		))

	pool.shuffle()
	var show_slots := 2
	if is_number_one:
		show_slots = 1
	for i in mini(show_slots, pool.size()):
		## Avoid duplicating title/contender ids already added.
		var o: Dictionary = pool[i]
		var skip := false
		var o_opp: Dictionary = o.get("opponent", {})
		var o_name := str(o_opp.get("name", ""))
		for existing in out:
			var e: Dictionary = existing
			var e_opp: Dictionary = e.get("opponent", {})
			if str(e.get("type", "")) == str(o.get("type", "")) and str(e_opp.get("name", "")) == o_name:
				skip = true
				break
		if not skip:
			out.append(o)

	## Always offer prep.
	if week % 2 == 0:
		out.append(_prep_shop("w%d_shop" % week))
		out.append(_prep_gym("w%d_gym" % week))
	else:
		out.append(_prep_gym("w%d_gym" % week))
		if week >= 2:
			out.append(_prep_shop("w%d_shop" % week))

	return out
