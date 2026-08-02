extends RefCounted
class_name CardPool
## Draft / shop pools — climb from Young Lion basics into midcard toys.


static func _typed(cards: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for c in cards:
		out.append(c as Dictionary)
	return out


static func common_offense() -> Array[Dictionary]:
	## Incremental upgrades a young lion would learn on the road.
	const ADV := "advantage"
	const GRD := "grounded"
	return _typed([
		CardFactory.make("Knife-Edge Chop", 1, 2, "strike", [], "", 0, 0.0, false, false, 1, "torso"),
		CardFactory.make("Shoulder Tackle", 1, 2, "strike", [], "", 0, 0.0, false, false, 1, "torso"),
		CardFactory.make("Dropkick", 1, 3, "strike", [], "", 0, 0.0, false, false, 1, "head"),
		CardFactory.make("European Uppercut", 1, 2, "strike", [], "", 0, 0.0, false, false, 1, "head"),
		CardFactory.make("Arm Drag", 1, 2, "setup", [], ADV, 0, 0.0, false, false, 2, "arms"),
		CardFactory.make("Waistlock Takeover", 1, 1, "setup", [], ADV, 0, 0.0, false, false, 1, "torso"),
		CardFactory.make("Irish Whip", 1, 1, "setup", [], ADV, 0, 0.0, false, false, 1),
		CardFactory.make("Hip Toss", 2, 3, "impact", [ADV], GRD, 0, 0.0, false, false, 0, "torso"),
		CardFactory.make("Body Slam", 2, 3, "impact", [ADV], GRD, 0, 0.0, false, false, 0, "torso"),
		CardFactory.make("Butterfly Suplex", 2, 4, "impact", [ADV], GRD, 0, 0.0, false, false, 0, "torso"),
		CardFactory.make("Snap Suplex", 2, 4, "impact", [ADV], GRD, 0, 0.0, false, false, 0, "head"),
		CardFactory.make("Mounted Punches", 1, 2, "ground", [GRD], GRD, 0, 0.0, false, false, 0, "head"),
		CardFactory.make("Grounded Elbows", 1, 2, "ground", [GRD], GRD, 0, 0.0, false, false, 0, "head"),
		CardFactory.make("Hook the Leg", 0, 0, "pin", [GRD], "", 0, 0.08),
		CardFactory.make("Catch Breath", 1, 0, "rest", [], ""),
		CardFactory.make("Headlock", 1, 0, "submission", [ADV, GRD], "", 0, 0.0, false, false, 0, "head", 15),
		CardFactory.make("Boston Crab", 2, 1, "submission", [GRD], "", 0, 0.0, false, false, 0, "legs", 25),
	])


static func rare_offense() -> Array[Dictionary]:
	## Midcard / signature tools — earned via steal, shop, or Crowd unlock.
	const ADV := "advantage"
	const GRD := "grounded"
	const DAZ := "dazed"
	return _typed([
		CardFactory.make("Schoolboy", 1, 0, "pin", [GRD], "", 0, 0.12, false, false, 0, "", 0, false, "rare"),
		CardFactory.make("German Suplex", 2, 5, "impact", [ADV], GRD, 0, 0.0, false, false, 0, "torso", 0, false, "rare"),
		CardFactory.make("Lariat", 2, 4, "strike", [], "", 0, 0.0, false, false, 2, "head", 0, false, "rare"),
		CardFactory.make("Diving Elbow", 2, 5, "signature", [ADV, DAZ, GRD], GRD, 5, 0.0, false, false, 0, "", 0, false, "rare", "signature"),
		CardFactory.young_lion_signature(),
		CardFactory.make("Powerbomb", 2, 5, "impact", [ADV], GRD, 0, 0.0, false, false, 0, "torso", 0, false, "rare"),
		## Submissions with explicit big-move categories
		CardFactory.make("Crossface", 2, 1, "submission", [ADV, GRD], "", 0, 0.0, false, false, 0, "head", 28, false, "rare", "signature"),
		CardFactory.make("Figure Four", 3, 2, "submission", [GRD], "", 0, 0.0, false, false, 0, "legs", 35, false, "rare", "finisher"),
		CardFactory.young_lion_finisher(),
	])


static func common_defense() -> Array[Dictionary]:
	return _typed([
		CardFactory.make("Sell the Blow", 0, 0, "sell", [], ""),
		CardFactory.make("Hope Spot", 2, 0, "hope", [], ""),
		CardFactory.make("Reversal", 2, 0, "reversal", [], ""),
	])


static func rare_defense() -> Array[Dictionary]:
	return _typed([
		CardFactory.make("Hope Spot", 2, 0, "hope", [], "", 0, 0.0, false, false, 0, "", 0, false, "rare"),
		CardFactory.make("Reversal", 2, 0, "reversal", [], "", 0, 0.0, false, false, 0, "", 0, false, "rare"),
	])


static func heel_illegal() -> Array[Dictionary]:
	const ADV := "advantage"
	return _typed([
		CardFactory.make("Low Blow", 1, 4, "setup", [], ADV, 0, 0.0, false, false, 0, "torso", 0, true, "rare"),
		CardFactory.make("Eye Gouge", 1, 3, "setup", [], ADV, 0, 0.0, false, false, 0, "head", 0, true, "rare"),
		CardFactory.make("Ref Distraction", 1, 2, "setup", [], ADV, 0, 0.0, false, false, 3, "", 0, true, "rare"),
	])


static func face_comeback() -> Array[Dictionary]:
	const ADV := "advantage"
	const GRD := "grounded"
	const DAZ := "dazed"
	return _typed([
		CardFactory.make("Crowd Surge", 1, 0, "taunt", [], "", 0, 0.0, false, false, 0, "", 0, false, "rare"),
		CardFactory.make("No Quit", 0, 0, "hope", [], "", 0, 0.0, false, false, 0, "", 0, false, "rare"),
		CardFactory.make("Fighting Spirit", 1, 3, "strike", [DAZ, ADV], "", 0, 0.0, false, false, 2, "head", 0, false, "rare"),
		CardFactory.make("Bridge Cover", 1, 0, "pin", [GRD], "", 0, 0.11, false, false, 0, "", 0, false, "rare"),
	])


static func draft_options(alignment: int, count: int = 3, prefer_rare: bool = false) -> Array[Dictionary]:
	var pool: Array[Dictionary] = []
	pool.append_array(common_offense())
	pool.append_array(common_defense())
	if prefer_rare or randf() < 0.35:
		pool.append_array(rare_offense())
		pool.append_array(rare_defense())
	if alignment <= -25:
		pool.append_array(heel_illegal())
	if alignment >= 40:
		pool.append_array(face_comeback())
	pool.shuffle()
	var out: Array[Dictionary] = []
	var seen := {}
	for c in pool:
		var key: String = str(c.name) + "|" + str(c.tag)
		if seen.has(key):
			continue
		seen[key] = true
		out.append(CardFactory.duplicate_card(c))
		if out.size() >= count:
			break
	while out.size() < count:
		out.append(CardFactory.duplicate_card(common_offense()[0]))
	return out


static func shop_offerings(alignment: int, crowd: int = 0) -> Array[Dictionary]:
	var pool: Array[Dictionary] = []
	pool.append_array(common_offense())
	pool.append_array(common_defense())
	## Once you're getting over, shops stock signatures / finishers.
	if crowd >= 30:
		pool.append_array(rare_offense())
		pool.append_array(rare_defense())
	elif crowd >= 20:
		## Tease: one rare may appear mid-climb.
		if randf() < 0.45:
			pool.append_array(rare_offense())
	if alignment <= -25:
		pool.append_array(heel_illegal())
	if alignment >= 40:
		pool.append_array(face_comeback())
	pool.shuffle()
	var out: Array[Dictionary] = []
	for i in mini(5, pool.size()):
		out.append(CardFactory.duplicate_card(pool[i]))
	return out


static func pick_rare(alignment: int) -> Dictionary:
	var pool: Array[Dictionary] = []
	pool.append_array(rare_offense())
	pool.append_array(rare_defense())
	if alignment <= -25:
		pool.append_array(heel_illegal())
	if alignment >= 40:
		pool.append_array(face_comeback())
	pool.shuffle()
	return CardFactory.duplicate_card(pool[0])


static func _catalog_by_name() -> Dictionary:
	var catalog := {}
	var pools: Array = [
		CardFactory.starter_offense(),
		CardFactory.starter_defense(),
		common_offense(),
		common_defense(),
		rare_offense(),
		rare_defense(),
		heel_illegal(),
		face_comeback(),
	]
	for pool in pools:
		for c in pool:
			var key := str((c as Dictionary).name)
			if not catalog.has(key):
				catalog[key] = c as Dictionary
	return catalog


## Convert a landed opponent kit move into a playable card (name match, else synth).
static func from_opp_move(move: Dictionary) -> Dictionary:
	var n := str(move.get("name", "Unknown Move"))
	var catalog := _catalog_by_name()
	if catalog.has(n):
		return CardFactory.duplicate_card(catalog[n])
	var res := maxi(1, int(move.get("res", 2)))
	var ground := bool(move.get("ground", false))
	var limb := str(move.get("limb", ""))
	if bool(move.get("submission", false)):
		var sub_base := int(move.get("sub_base", 25))
		## High-pressure holds become Finisher submissions; mid become Signature.
		var cat := ""
		var rarity := "common"
		if sub_base >= 40:
			cat = "finisher"
			rarity = "rare"
		elif sub_base >= 30:
			cat = "signature"
			rarity = "rare"
		return CardFactory.make(
			n, 2, maxi(1, mini(res, 2)), "submission", ["grounded"], "", 0, 0.0, false, false, 0, limb, sub_base, false, rarity, cat
		)
	if ground:
		return CardFactory.make(n, 2, res, "impact", ["advantage"], "grounded", 0, 0.0, false, false, 0, limb)
	var cost := 1 if res <= 3 else 2
	var poise := 1 if res >= 3 else 0
	return CardFactory.make(n, cost, res, "strike", [], "", 0, 0.0, false, false, poise, limb)


static func draft_from_landed_moves(landed: Array, count: int = 3) -> Array[Dictionary]:
	var unique: Array[Dictionary] = []
	var seen := {}
	for m in landed:
		var move: Dictionary = m as Dictionary
		var n := str(move.get("name", ""))
		if n == "" or seen.has(n):
			continue
		seen[n] = true
		unique.append(move)
	unique.shuffle()
	var out: Array[Dictionary] = []
	for move2 in unique:
		out.append(from_opp_move(move2))
		if out.size() >= count:
			break
	return out


## Higher match rating → better chance to offer a bonus card not from landed moves.
static func maybe_add_rating_bonus(
	draft: Array[Dictionary],
	stars: int,
	alignment: int,
	landed_names: Dictionary = {}
) -> Array[Dictionary]:
	var chance := clampf(0.12 * float(stars), 0.0, 0.65)
	if stars <= 0 or randf() >= chance:
		return draft
	var pool: Array[Dictionary] = []
	pool.append_array(common_offense())
	if stars >= 3:
		pool.append_array(rare_offense())
	if alignment <= -25:
		pool.append_array(heel_illegal())
	if alignment >= 40:
		pool.append_array(face_comeback())
	pool.shuffle()
	var taken := {}
	for c in draft:
		taken[str(c.get("name", ""))] = true
	for key in landed_names.keys():
		taken[str(key)] = true
	for c in pool:
		var n := str(c.get("name", ""))
		if n == "" or taken.has(n):
			continue
		var bonus := CardFactory.duplicate_card(c)
		bonus["reward_bonus"] = true
		draft.append(bonus)
		break
	return draft
