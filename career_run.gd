extends Node
## Persistent career run — calendar bookings, Crowd, Contender Rank.

const START_HP := 28
const CAREER_MAP_PATH := "res://career_map.tscn"
const MATCH_SCENE_PATH := "res://main.tscn"
const MAX_SIGNATURES := 5
const MAX_FINISHERS := 3
const CROWD_ARCHETYPE_NEED := 30

var active: bool = false
var act_index: int = 0
var route: Dictionary = {}

var week_index: int = 1
var week_offers: Array[Dictionary] = []
var crowd: int = 12
var contender_rank: int = 0
var is_number_one: bool = false

var offense_deck: Array[Dictionary] = []
var defense_deck: Array[Dictionary] = []
var cash: int = 50
var alignment: int = 0
var rivalry: int = 0
var current_rival_id: String = "crusher"
var pending_ambush: bool = false

var player_hp: int = START_HP
var player_max_hp: int = START_HP
var limb_max_bonus := {"head": 0, "torso": 0, "arms": 0, "legs": 0}
var heat_seed: int = 0
var has_manager: bool = false
var perks: Array[String] = []
var act1_cleared: bool = false

var match_pending: bool = false
var match_config: Dictionary = {}
var last_result: Dictionary = {}
var awaiting_rewards: bool = false
var reward_draft: Array[Dictionary] = []
var reward_cash: int = 0
var reward_special: String = ""

var awaiting_promo: bool = false
var pending_promo: Dictionary = {}
var last_crowd_delta: int = 0
var last_rank_delta: int = 0
var archetype_unlocked: bool = false
var awaiting_coach_scene: bool = false
var last_unlock_message: String = ""
## Cards waiting for signature/finisher slot placement UI.
var pending_placements: Array[Dictionary] = []


func _ready() -> void:
	pass


func start_new_run() -> void:
	active = true
	act_index = 0
	route = Act1Route.build()
	week_index = 1
	crowd = 12
	contender_rank = 0
	is_number_one = false
	offense_deck = CardFactory.starter_offense()
	defense_deck = CardFactory.starter_defense()
	cash = 50
	alignment = 0
	rivalry = 0
	current_rival_id = "crusher"
	pending_ambush = false
	player_hp = START_HP
	player_max_hp = START_HP
	limb_max_bonus = {"head": 0, "torso": 0, "arms": 0, "legs": 0}
	heat_seed = 0
	has_manager = false
	perks.clear()
	act1_cleared = false
	match_pending = false
	match_config = {}
	last_result = {}
	awaiting_rewards = false
	reward_draft.clear()
	reward_cash = 0
	reward_special = ""
	awaiting_promo = false
	pending_promo = {}
	last_crowd_delta = 0
	last_rank_delta = 0
	archetype_unlocked = false
	awaiting_coach_scene = false
	last_unlock_message = ""
	pending_placements.clear()
	refresh_week_offers()


func refresh_week_offers() -> void:
	week_offers = Act1Route.generate_week_offers(
		week_index,
		crowd,
		contender_rank,
		is_number_one,
		rivalry,
		pending_ambush,
		act1_cleared
	)


func advance_week() -> void:
	week_index += 1
	heat_seed = 0
	refresh_week_offers()


func has_pending_match() -> bool:
	return active and match_pending and not match_config.is_empty()


func title_eligible() -> bool:
	return is_number_one and crowd >= int(route.get("crowd_title_need", Act1Route.CROWD_TITLE_NEED))


func contender_eligible() -> bool:
	return not is_number_one and contender_rank >= int(route.get("rank_contender_need", Act1Route.RANK_CONTENDER_NEED))


func get_offer(offer_id: String) -> Dictionary:
	for o in week_offers:
		if str(o.get("id", "")) == offer_id:
			return o
	return {}


func shop_price_mult() -> float:
	if alignment >= 50:
		return 0.75
	if alignment >= 25:
		return 0.85
	if alignment <= -50:
		return 1.35
	if alignment <= -25:
		return 1.20
	return 1.0


func face_kickout_bonus() -> float:
	if alignment <= 25:
		return 0.0
	return clampf(float(alignment) / 100.0 * 0.05, 0.0, 0.05)


func is_defense_tag(tag: String) -> bool:
	return tag in ["sell", "hope", "reversal"]


func signature_cards() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for c in offense_deck:
		if CardFactory.is_signature_card(c):
			out.append(c)
	return out


func finisher_cards() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for c in offense_deck:
		if CardFactory.is_finisher_card(c):
			out.append(c)
	return out


## Returns true if card was added immediately; false if queued for placement UI.
func add_card_to_deck(card: Dictionary) -> bool:
	var c := CardFactory.duplicate_card(card)
	if is_defense_tag(str(c.tag)):
		defense_deck.append(c)
		return true
	if CardFactory.is_signature_card(c) or CardFactory.is_finisher_card(c):
		pending_placements.append(c)
		return false
	offense_deck.append(c)
	return true


func has_pending_placement() -> bool:
	return not pending_placements.is_empty()


func current_placement_card() -> Dictionary:
	if pending_placements.is_empty():
		return {}
	return pending_placements[0]


func place_big_move_in_empty() -> bool:
	if pending_placements.is_empty():
		return false
	var c: Dictionary = pending_placements[0]
	var is_sig := CardFactory.is_signature_card(c)
	var owned := signature_cards() if is_sig else finisher_cards()
	var cap := MAX_SIGNATURES if is_sig else MAX_FINISHERS
	if owned.size() >= cap:
		return false
	offense_deck.append(CardFactory.duplicate_card(c))
	pending_placements.remove_at(0)
	return true


func place_big_move_replace(deck_index: int) -> bool:
	if pending_placements.is_empty():
		return false
	if deck_index < 0 or deck_index >= offense_deck.size():
		return false
	var incoming: Dictionary = pending_placements[0]
	var existing: Dictionary = offense_deck[deck_index]
	var in_sig := CardFactory.is_signature_card(incoming)
	var ex_sig := CardFactory.is_signature_card(existing)
	var in_fin := CardFactory.is_finisher_card(incoming)
	var ex_fin := CardFactory.is_finisher_card(existing)
	if in_sig and not ex_sig:
		return false
	if in_fin and not ex_fin:
		return false
	offense_deck[deck_index] = CardFactory.duplicate_card(incoming)
	pending_placements.remove_at(0)
	return true


func skip_pending_placement() -> void:
	if not pending_placements.is_empty():
		pending_placements.remove_at(0)


func remove_offense_at(index: int) -> void:
	if index >= 0 and index < offense_deck.size():
		offense_deck.remove_at(index)


func polish_card(deck_is_offense: bool, index: int, mode: String) -> bool:
	var deck_ref: Array[Dictionary] = offense_deck if deck_is_offense else defense_deck
	if index < 0 or index >= deck_ref.size():
		return false
	var c: Dictionary = deck_ref[index].duplicate(true)
	match mode:
		"cost":
			c.cost = maxi(0, int(c.cost) - 1)
		"res":
			c.res = int(c.res) + 1
		"pin":
			c.pin_quality = float(c.get("pin_quality", 0.0)) + 0.04
		_:
			return false
	deck_ref[index] = c
	if deck_is_offense:
		offense_deck = deck_ref
	else:
		defense_deck = deck_ref
	return true


func heal_missing_pct(pct: float) -> int:
	var missing := player_max_hp - player_hp
	var gain := int(ceil(float(missing) * pct))
	player_hp = mini(player_max_hp, player_hp + gain)
	return gain


func buy_recovery(cost: int) -> bool:
	var price := int(round(float(cost) * shop_price_mult()))
	if cash < price:
		return false
	cash -= price
	heal_missing_pct(0.4)
	return true


func hire_manager(cost: int) -> bool:
	if has_manager:
		return false
	var price := int(round(float(cost) * shop_price_mult()))
	if cash < price:
		return false
	cash -= price
	has_manager = true
	return true


func buy_card(card: Dictionary, base_cost: int) -> bool:
	var price := int(round(float(base_cost) * shop_price_mult()))
	if cash < price:
		return false
	cash -= price
	add_card_to_deck(card)
	return true


func apply_promo_choice(choice: Dictionary) -> void:
	alignment = clampi(alignment + int(choice.get("align", 0)), -100, 100)
	cash += int(choice.get("cash", 0))
	heat_seed = maxi(heat_seed, int(choice.get("heat_seed", 0)))
	if choice.has("rivalry"):
		_add_rivalry(int(choice.rivalry))
	var cdelta := int(choice.get("crowd", 0))
	if cdelta != 0:
		_add_crowd(cdelta)


func finish_promo() -> void:
	awaiting_promo = false
	pending_promo = {}
	advance_week()


func _add_rivalry(amount: int) -> void:
	if amount <= 0:
		return
	rivalry = mini(100, rivalry + amount)
	if rivalry >= 100:
		pending_ambush = true


func _add_crowd(amount: int) -> void:
	var before := crowd
	crowd = clampi(crowd + amount, 0, 100)
	if not archetype_unlocked and before < CROWD_ARCHETYPE_NEED and crowd >= CROWD_ARCHETYPE_NEED:
		awaiting_coach_scene = true
		last_unlock_message = "Your coach wants a word — Crowd %d unlocked big-move rights." % CROWD_ARCHETYPE_NEED


func begin_archetype_unlock_from_coach() -> void:
	## Called after the coach cutscene — queue sig + finisher for slot placement.
	archetype_unlocked = true
	awaiting_coach_scene = false
	pending_placements.append(CardFactory.young_lion_signature())
	pending_placements.append(CardFactory.young_lion_finisher())
	last_unlock_message = (
		"Coach unlocked your spots. Place [b]Dojo Diving Elbow[/b] and [b]Lion's Finish[/b] (max %d sig / %d fin)."
		% [MAX_SIGNATURES, MAX_FINISHERS]
	)


func _add_rank(amount: int) -> void:
	contender_rank = clampi(contender_rank + amount, 0, 100)


func launch_match_for_offer(offer: Dictionary) -> void:
	var opp: Dictionary = offer.get("opponent", {})
	match_config = {
		"offer_id": str(offer.get("id", "")),
		"node_id": str(offer.get("id", "")),
		"node_type": str(offer.get("type", "singles")),
		"opponent": opp.duplicate(true),
		"rival_id": str(offer.get("rival_id", "")),
		"rivalry_gain": int(offer.get("rivalry_gain", 0)),
		"rank_value": int(offer.get("rank_value", 5)),
		"title": str(offer.get("name", "Match")),
		"billing": str(offer.get("billing", "")),
		"promo_after": bool(offer.get("promo_after", false)),
		"promo": (offer.get("promo", {}) as Dictionary).duplicate(true),
	}
	match_pending = true
	get_tree().change_scene_to_file(MATCH_SCENE_PATH)


func complete_prep_offer(_offer: Dictionary) -> void:
	advance_week()


func record_match_end(
	won: bool,
	stars: int,
	score: int,
	hp_after: int,
	landed_moves: Array = []
) -> void:
	var used: Array[Dictionary] = []
	for m in landed_moves:
		used.append((m as Dictionary).duplicate(true))
	last_result = {
		"won": won,
		"stars": stars,
		"score": score,
		"hp_after": hp_after,
		"node_id": str(match_config.get("node_id", "")),
		"node_type": str(match_config.get("node_type", "")),
		"rival_id": str(match_config.get("rival_id", "")),
		"rivalry_gain": int(match_config.get("rivalry_gain", 0)),
		"rank_value": int(match_config.get("rank_value", 5)),
		"landed_moves": used,
	}
	player_hp = clampi(hp_after, 1, player_max_hp)
	match_pending = false


func apply_post_match_and_prepare_rewards() -> void:
	if last_result.is_empty():
		awaiting_rewards = false
		return
	var won: bool = bool(last_result.won)
	var stars: int = int(last_result.stars)
	var node_type: String = str(last_result.node_type)
	var rank_value: int = int(last_result.get("rank_value", 5))

	last_crowd_delta = 0
	last_rank_delta = 0
	if won:
		last_crowd_delta = 4 + stars * 2
		if stars >= 4:
			last_crowd_delta += 3
		last_rank_delta = rank_value
		if node_type == "contender":
			is_number_one = true
			last_rank_delta = maxi(last_rank_delta, 10)
		heal_missing_pct(0.20)
		var base_cash := 20 + stars * 12
		if alignment <= -25:
			base_cash += 15
		if has_manager:
			base_cash += 10
		if "rival_cash" in perks:
			base_cash += 20
		reward_cash = base_cash
		cash += reward_cash
		var rid: String = str(last_result.rival_id)
		if rid != "" and rid == current_rival_id:
			_add_rivalry(int(last_result.rivalry_gain))
	else:
		last_crowd_delta = -4 - (1 if stars <= 1 else 0)
		last_rank_delta = -maxi(2, int(round(float(rank_value) * 0.35)))
		reward_cash = 5
		cash += reward_cash

	_add_crowd(last_crowd_delta)
	_add_rank(last_rank_delta)

	reward_draft.clear()
	reward_special = ""
	awaiting_rewards = true
	awaiting_promo = false
	pending_promo = {}

	if not won:
		reward_special = "loss"
		## Still allow post-match promo if booked.
		_queue_promo_from_match_config()
		return

	var offer_count := 3
	match node_type:
		"marquee":
			reward_special = "rare"
			offer_count = 1
			if randf() < 0.4:
				perks.append("marquee_aura")
				reward_special = "rare_perk"
		"ambush":
			reward_special = "rivalry_perk"
			if not ("rival_cash" in perks):
				perks.append("rival_cash")
			rivalry = 0
			pending_ambush = false
			offer_count = 3
		"contender":
			reward_special = "number_one"
			offer_count = 2
		"boss":
			reward_special = "belt"
			act1_cleared = true
			offer_count = 3
		_:
			offer_count = 3
	var landed: Array = last_result.get("landed_moves", [])
	reward_draft = CardPool.draft_from_landed_moves(landed, offer_count)
	var landed_names := {}
	for m in landed:
		landed_names[str((m as Dictionary).get("name", ""))] = true
	reward_draft = CardPool.maybe_add_rating_bonus(reward_draft, stars, alignment, landed_names)
	_queue_promo_from_match_config()


func _queue_promo_from_match_config() -> void:
	if bool(match_config.get("promo_after", false)):
		var promo: Dictionary = match_config.get("promo", {})
		if not promo.is_empty():
			awaiting_promo = true
			pending_promo = promo.duplicate(true)


func pick_reward_card(index: int) -> void:
	if index >= 0 and index < reward_draft.size():
		add_card_to_deck(reward_draft[index])
	finish_rewards()


func finish_rewards() -> void:
	awaiting_rewards = false
	reward_draft.clear()
	last_result = {}
	## Keep match_config promo fields until promo finishes; clear rest.
	if not awaiting_promo:
		match_config = {}
		heat_seed = 0
		advance_week()
	else:
		## Clear combat config but leave pending_promo already set.
		match_config = {}


func return_to_map() -> void:
	get_tree().change_scene_to_file(CAREER_MAP_PATH)


func alignment_label() -> String:
	if alignment <= -50:
		return "PURE HEEL"
	if alignment <= -25:
		return "HEEL"
	if alignment >= 50:
		return "PURE BABYFACE"
	if alignment >= 25:
		return "BABYFACE"
	return "TWEENER"


func crowd_label() -> String:
	if crowd >= 70:
		return "OVER"
	if crowd >= 45:
		return "GETTING OVER"
	if crowd >= 30:
		return "HAS MOVES"
	if crowd >= 25:
		return "KNOWN"
	return "GREEN"


func rank_label() -> String:
	if is_number_one:
		return "#1 CONTENDER"
	if contender_rank >= Act1Route.RANK_CONTENDER_NEED:
		return "CONTENDER READY"
	if contender_rank >= 20:
		return "MIDCARD"
	return "OPENER"
