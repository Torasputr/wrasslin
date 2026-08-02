extends Control
## Pin-focused wrasslin': drain kickout resistance, build Heat, pin when Grounded.
## States: Neutral → Advantage → Grounded. Win only via pin cards.

const MAX_AP := 3
const DRAW_COUNT := 5
const START_RESILIENCE := 28
const MAX_HEAT := 10
const SIG_HEAT_COST := 5
const FINISHER_HEAT_COST := 8

const STATE_NEUTRAL := "neutral"
const STATE_ADVANTAGE := "advantage"
const STATE_GROUNDED := "grounded"
const STATE_DAZED := "dazed"

const TIMING_SPEED := 1.35
const TIMING_TIMEOUT := 3.8
const COVER_ZONE_MIN := 0.10
const COVER_ZONE_MAX := 0.45
const KICKOUT_ZONE_MIN := 0.12
const KICKOUT_ZONE_MAX := 0.80

## Kickout% = HP% − Pin Quality − (AtkHeat/2)% + (DefHeat/2)% + Hope
## Heat is raw points halved into percent (Heat 10 → ±5%).
## Timing is a small nudge — clean cover ≠ free pin.
const TIMING_HIT_QUALITY := 0.04
const TIMING_MISS_QUALITY := -0.03
const KICKOUT_FLOOR := 0.0
const KICKOUT_CEIL := 0.95

const KICK_AT_1_THRESHOLD := 0.70
## Near Fall (2.9): Condition A — starting kickout ≤ this OR HP ≤ NEAR_FALL_HP_MAX.
const NEAR_FALL_KICKOUT_MAX := 0.35
const NEAR_FALL_HP_MAX := 0.30
## Near Fall Condition B — outer 10% on each edge of the timing zone (20% total).
const TIMING_EDGE_FRACTION := 0.10
const NEAR_FALL_HEAT := 3
const HOPE_SPOT_BONUS := 0.15
const KICKOUT_BONUS_CAP := 0.30
const SELL_HEAT := 4
const SELL_EXTRA_DAMAGE := 2
const REVERSAL_COUNTER_DAMAGE := 2
## Opponent cover quality (same scale as player pin cards).
const OPP_PIN_QUALITY_BASIC := 0.08
const OPP_PIN_QUALITY_FOLLOW := 0.12
const OPP_PIN_QUALITY_HEAT_BONUS_MAX := 0.06
## Poise: opponent's defensive guard. Must break it before forcing Advantage.
const OPP_MAX_POISE := 3
const POISE_REGEN_PER_TURN := 1
const CARD_SIZE := Vector2(148, 132)
## Limb system
const LIMB_MAX_HP := 1
const LIMB_WEAK_THRESHOLD := 2
## Submission tug-of-war
const PRESSURE_TAP_OUT := 100
const PRESSURE_ROPE_BREAK := 0
const PRESSURE_CRANK_SMALL := 18
const PRESSURE_CRANK_BIG := 35
const PRESSURE_CRAWL := 20
const PRESSURE_POWER_ESCAPE := 45
const PRESSURE_PASSIVE_PER_TICK := 8
const TANK_HOLD_DAMAGE := 15
const TANK_HOLD_HEAT_LOSS := 3
const OPP_SUB_BASE_PRESSURE := 40
const HEAD_FUMBLE_CHANCE := 0.25
const ARMS_SUB_PRESSURE_PENALTY := 5
const TORSO_ATTACK_PENALTY := 1
const LOCKUP_BEAT := 0.7
const LOCKUP_RESULT_BEAT := 0.95

var offensive_ap: int = MAX_AP
var defensive_ap: int = MAX_AP
var heat: int = 0
var peak_heat: int = 0
var near_fall_count: int = 0
var close_near_fall_count: int = 0
var turns_elapsed: int = 0
var sell_count: int = 0
var reversal_count: int = 0
var hope_count: int = 0
var brink_holds: int = 0
var clean_escapes: int = 0
var signature_plays: int = 0
var finisher_plays: int = 0
var big_move_auto_covers: int = 0
var big_move_kickouts: int = 0
var _big_move_cover_active: bool = false
var last_match_stars: int = 0
var last_match_score: int = 0
var last_match_won: bool = false
var player_kickout_bonus: float = 0.0
var extra_draw_next_turn: int = 0
var defense_open: bool = false
var _defense_choice: String = ""
var _defense_hoped: bool = false
var _pending_defense_move: Dictionary = {}
var _ui_busy: bool = false
var _hide_hand_for_anim: bool = false
var submission_active: bool = false
var submission_pressure: int = 0
var submission_limb: String = ""
var submission_card_name: String = ""
var opp_limb_pressure := {"head": 0, "torso": 0, "arms": 0, "legs": 0}
var player_limb_pressure := {"head": 0, "torso": 0, "arms": 0, "legs": 0}
var _submission_choice: String = ""
var _sub_player_attacking: bool = true
var _sub_crank_small_gain: int = PRESSURE_CRANK_SMALL
var _sub_crank_big_gain: int = PRESSURE_CRANK_BIG
var _sub_defense_ap: int = 0

var opp_resilience: int = START_RESILIENCE
var opp_max_resilience: int = START_RESILIENCE
var opp_state: String = STATE_NEUTRAL
var opp_poise: int = OPP_MAX_POISE
var opp_limbs := {"head": LIMB_MAX_HP, "torso": LIMB_MAX_HP, "arms": LIMB_MAX_HP, "legs": LIMB_MAX_HP}
var opp_heat: int = 0
var opp_fatigue: float = 0.0
var player_resilience: int = START_RESILIENCE
var player_max_resilience: int = START_RESILIENCE
var player_state: String = STATE_NEUTRAL
var player_limbs := {"head": LIMB_MAX_HP, "torso": LIMB_MAX_HP, "arms": LIMB_MAX_HP, "legs": LIMB_MAX_HP}
var player_fatigue: float = 0.0

var match_over: bool = false
var pin_in_progress: bool = false
var pending_intent: Dictionary = {}
var _career_match: bool = false
var _career_face_kickout: float = 0.0
var continue_button: Button = null
var opp_display_name: String = "Dojo Partner Sato"

var _timing_active: bool = false
var _timing_resolved: bool = false
var _timing_needle: float = 0.0
var _timing_dir: float = 1.0
var _timing_zone_start: float = 0.4
var _timing_zone_end: float = 0.6
var _timing_hit_success: bool = false
var _timing_edge_hit: bool = false
var _timing_player_defending: bool = true
var _timing_zone_color: Color = Color(0.49, 0.99, 0.6, 1)

var deck: Array[Dictionary] = []
var hand: Array[Dictionary] = []
var discard: Array[Dictionary] = []
var defense_deck: Array[Dictionary] = []
var defense_discard: Array[Dictionary] = []
var _stashed_offense_hand: Array[Dictionary] = []

var opp_moves: Array[Dictionary] = []
## Unique opponent moves that actually landed on you this match (for steal rewards).
var opp_moves_landed: Array[Dictionary] = []

@onready var opp_resilience_label: Label = %ResilienceLabel
@onready var opp_state_label: Label = %DownedLabel
@onready var opp_hp_bar: ProgressBar = %OppHpBar
@onready var opp_meta_label: Label = %OppMeta
@onready var intent_label: Label = %IntentLabel
@onready var intent_panel: PanelContainer = %IntentPanel
@onready var player_resilience_label: Label = %PlayerResilienceLabel
@onready var player_state_label: Label = %PlayerDownedLabel
@onready var player_hp_bar: ProgressBar = %PlayerHpBar
@onready var ap_label: Label = %APLabel
@onready var heat_label: Label = %HeatLabel
@onready var heat_bar: ProgressBar = %HeatBar
@onready var heat_meta_label: Label = %HeatMeta
@onready var chain_label: Label = %ChainLabel
@onready var hand_box: HBoxContainer = %Hand
@onready var hand_scroll: ScrollContainer = %HandScroll
@onready var hand_title: Label = %HandTitle
@onready var draw_pile: PanelContainer = %DrawPile
@onready var discard_pile: PanelContainer = %DiscardPile
@onready var draw_pile_label: Label = %DrawPileLabel
@onready var discard_pile_label: Label = %DiscardPileLabel
@onready var discard_top_label: Label = %DiscardTopLabel
@onready var defense_draw_pile: PanelContainer = %DefenseDrawPile
@onready var defense_discard_pile: PanelContainer = %DefenseDiscardPile
@onready var defense_draw_pile_label: Label = %DefenseDrawPileLabel
@onready var defense_discard_pile_label: Label = %DefenseDiscardPileLabel
@onready var defense_discard_top_label: Label = %DefenseDiscardTopLabel
@onready var pin_button: Button = %PinButton
@onready var end_turn_button: Button = %EndTurnButton
@onready var log_box: RichTextLabel = %Log
@onready var result_label: Label = %ResultLabel
@onready var rating_label: Label = %RatingLabel
@onready var opponent_panel: PanelContainer = %OpponentPanel
@onready var commentary_panel: PanelContainer = %CommentaryPanel
@onready var player_panel: PanelContainer = %PlayerPanel
@onready var heat_block: PanelContainer = %HeatBlock
@onready var defense_overlay: Control = %DefenseOverlay
@onready var defense_panel: PanelContainer = %DefensePanel
@onready var defense_title: Label = %DefenseTitle
@onready var defense_buttons: VBoxContainer = %DefenseButtons
@onready var pin_count_overlay: Control = %PinCountOverlay
@onready var pin_count_label: Label = %PinCountLabel
@onready var timing_panel: PanelContainer = %TimingPanel
@onready var timing_prompt: Label = %TimingPrompt
@onready var timing_track: TimingBar = %TimingTrack
@onready var timing_hit_button: Button = %TimingHitButton


func _ready() -> void:
	pin_button.visible = false
	pin_button.disabled = true
	end_turn_button.pressed.connect(_on_end_turn)
	timing_hit_button.pressed.connect(_on_timing_hit_pressed)
	result_label.visible = false
	rating_label.visible = false
	timing_panel.visible = false
	defense_overlay.visible = false
	defense_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pin_count_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_setup_continue_button()
	_setup_ui_styles()
	if CareerRun.has_pending_match():
		_setup_career_match()
	else:
		_setup_premade_match()
	_roll_intent()
	var player_goes_first := await _play_opening_lockup()
	if not player_goes_first:
		_log("[color=#ff8a8a]They seize the initiative — opponent goes first![/color]")
		defensive_ap = MAX_AP
		end_turn_button.disabled = true
		_refresh_ui()
		await _resolve_opponent_turn()
		if match_over:
			return
		_roll_intent()
	await _start_turn()


func _setup_premade_match() -> void:
	_build_standard_deck()
	_shuffle(deck)
	_shuffle(defense_deck)
	var kit: Dictionary = OpponentKit.dojo_peer()
	opp_display_name = str(kit.name)
	opp_max_resilience = int(kit.hp)
	opp_resilience = opp_max_resilience
	opp_poise = int(kit.poise)
	opp_moves.clear()
	opp_moves_landed.clear()
	for m in kit.moves:
		opp_moves.append((m as Dictionary).duplicate(true))
	_log("[b]DING DING DING![/b] Young Lion showcase — fundamentals only.")
	_log("You: dojo basics. Opponent: [b]%s[/b] (%s)." % [opp_display_name, str(kit.get("style", ""))])
	_log("Flow: Neutral → Setup → Advantage → Impact → Grounded → Pin.")


func _setup_continue_button() -> void:
	continue_button = Button.new()
	continue_button.name = "ContinueButton"
	continue_button.text = "CONTINUE"
	continue_button.visible = false
	continue_button.custom_minimum_size = Vector2(160, 40)
	continue_button.pressed.connect(_on_continue_pressed)
	end_turn_button.get_parent().add_child(continue_button)
	_style_button(continue_button, Color(0.18, 0.32, 0.22), Color(0.45, 0.9, 0.55), Color(0.25, 0.42, 0.3))


func _setup_career_match() -> void:
	_career_match = true
	var cfg: Dictionary = CareerRun.match_config
	var opp: Dictionary = cfg.get("opponent", {})
	opp_display_name = str(opp.get("name", "Opponent"))
	hand.clear()
	discard.clear()
	defense_discard.clear()
	_stashed_offense_hand.clear()
	deck.clear()
	defense_deck.clear()
	opp_moves_landed.clear()
	for c in CareerRun.offense_deck:
		deck.append((c as Dictionary).duplicate(true))
	for c in CareerRun.defense_deck:
		defense_deck.append((c as Dictionary).duplicate(true))
	_shuffle(deck)
	_shuffle(defense_deck)

	player_max_resilience = CareerRun.player_max_hp
	player_resilience = clampi(CareerRun.player_hp, 1, player_max_resilience)
	opp_max_resilience = int(opp.get("hp", START_RESILIENCE))
	opp_resilience = opp_max_resilience
	opp_poise = int(opp.get("poise", OPP_MAX_POISE))
	opp_moves.clear()
	var moves: Array = opp.get("moves", [])
	for m in moves:
		opp_moves.append((m as Dictionary).duplicate(true))
	if opp_moves.is_empty():
		opp_moves.append({"name": "Weak Chop", "res": 2, "ground": false, "flavor": "A chop.", "limb": "torso"})

	var base_limb := LIMB_MAX_HP
	player_limbs = {
		"head": base_limb + int(CareerRun.limb_max_bonus.get("head", 0)),
		"torso": base_limb + int(CareerRun.limb_max_bonus.get("torso", 0)),
		"arms": base_limb + int(CareerRun.limb_max_bonus.get("arms", 0)),
		"legs": base_limb + int(CareerRun.limb_max_bonus.get("legs", 0)),
	}
	opp_limbs = {"head": base_limb, "torso": base_limb, "arms": base_limb, "legs": base_limb}
	player_limb_pressure = {"head": 0, "torso": 0, "arms": 0, "legs": 0}
	opp_limb_pressure = {"head": 0, "torso": 0, "arms": 0, "legs": 0}

	_career_face_kickout = CareerRun.face_kickout_bonus()
	heat = CareerRun.heat_seed
	peak_heat = heat

	_log("[b]DING DING DING![/b] %s" % str(cfg.get("title", "Career Match")))
	_log("vs [b]%s[/b] · Your HP %d/%d · Align %s" % [
		opp_display_name, player_resilience, player_max_resilience, CareerRun.alignment_label()
	])
	if _career_face_kickout > 0.0:
		_log("Babyface perk: +%d%% kickout window." % roundi(_career_face_kickout * 100.0))
	if CareerRun.alignment <= -25:
		_log("Heel heat: illegal cards bypass Poise on setups.")


func _on_continue_pressed() -> void:
	if not _career_match:
		return
	CareerRun.apply_post_match_and_prepare_rewards()
	CareerRun.return_to_map()


func _play_opening_lockup() -> bool:
	## Cinematic coin-toss — not a mini-game. Winner goes first.
	_ui_busy = true
	end_turn_button.disabled = true
	pin_count_overlay.visible = true
	pin_count_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_refresh_ui()

	_log("\n[color=#ffd36a]OPENING LOCK-UP[/color] — Collar and elbow in the center of the ring.")
	_show_pin_count_step("COLLAR…", Color(0.95, 0.9, 0.8))
	await get_tree().create_timer(LOCKUP_BEAT).timeout
	_show_pin_count_step("AND ELBOW!", Color(0.98, 0.86, 0.42))
	await get_tree().create_timer(LOCKUP_BEAT).timeout
	_show_pin_count_step("LOCK-UP!", Color(1.0, 0.95, 0.55))
	await get_tree().create_timer(LOCKUP_BEAT * 0.85).timeout

	var result: Dictionary = _resolve_lockup_initiative()
	var player_won: bool = bool(result.won)
	var win_chance: float = float(result.chance)
	var dirty: bool = bool(result.get("dirty", false))

	if player_won:
		opp_state = STATE_ADVANTAGE
		var hg := _gain_heat(1)
		if dirty and _career_match:
			CareerRun.alignment = clampi(CareerRun.alignment - 5, -100, 100)
			_log(
				"[color=#ff8a8a]DIRTY LOCK-UP![/color] Eye rake. Advantage · +%d Heat · Align −5 (%+d) · [b]You go first[/b]."
				% [hg, CareerRun.alignment]
			)
			_show_pin_count_step("DIRTY WIN!", Color("ff8a8a"))
		else:
			_log(
				"[color=#7CFC9A]You win the lock-up![/color] Opponent → [b]Advantage[/b] · +%d Heat · [b]You go first[/b] (chance was %d%%)."
				% [hg, roundi(win_chance * 100.0)]
			)
			_show_pin_count_step("YOU WIN!", Color("7CFC9A"))
	else:
		_gain_heat_opponent(1)
		_log(
			"[color=#ff8a8a]They win the lock-up![/color] +1 Heat · [b]They go first[/b] (chance was %d%%)."
			% roundi(win_chance * 100.0)
		)
		_show_pin_count_step("THEY WIN!", Color("ff8a8a"))

	_refresh_ui()
	await get_tree().create_timer(LOCKUP_RESULT_BEAT).timeout
	pin_count_overlay.visible = false
	pin_count_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_busy = false
	_refresh_ui()
	return player_won


func _resolve_lockup_initiative() -> Dictionary:
	## Base coin-toss, nudged by size, Poise, and career alignment.
	var chance := 0.50
	if player_max_resilience > opp_max_resilience + 2:
		chance += 0.08
	elif player_max_resilience + 2 < opp_max_resilience:
		chance -= 0.08
	chance += (float(OPP_MAX_POISE) - float(opp_poise)) * 0.06
	var dirty := false
	if _career_match:
		if CareerRun.alignment >= 40:
			chance += 0.05
		elif CareerRun.alignment <= -25 and randf() < 0.55:
			chance += 0.12
			dirty = true
	chance = clampf(chance, 0.22, 0.78)
	var won := randf() < chance
	return {"won": won, "dirty": dirty and won, "chance": chance}


func _process(delta: float) -> void:
	if not _timing_active:
		return
	_timing_needle += _timing_dir * TIMING_SPEED * delta
	if _timing_needle >= 1.0:
		_timing_needle = 1.0
		_timing_dir = -1.0
	elif _timing_needle <= 0.0:
		_timing_needle = 0.0
		_timing_dir = 1.0
	_update_timing_visuals()


func _unhandled_input(event: InputEvent) -> void:
	if not _timing_active:
		return
	var pressed := false
	if event.is_action_pressed("ui_accept"):
		pressed = true
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE:
		pressed = true
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		pressed = true
	if pressed:
		_resolve_timing_press()
		get_viewport().set_input_as_handled()


func _build_standard_deck() -> void:
	hand.clear()
	discard.clear()
	defense_discard.clear()
	_stashed_offense_hand.clear()
	## Young Lion fundamentals — climb from basics, not finishers.
	deck.clear()
	defense_deck.clear()
	for c in CardFactory.starter_offense():
		deck.append(c.duplicate(true))
	for c in CardFactory.starter_defense():
		defense_deck.append(c.duplicate(true))


func _card(
	card_name: String,
	cost: int,
	res: int,
	tag: String,
	requires: Array = [],
	sets_state: String = "",
	heat_cost: int = 0,
	pin_quality: float = 0.0,
	pin_after: bool = false,
	ephemeral: bool = false,
	poise_break: int = 0,
	limb: String = "",
	sub_base_pressure: int = 0
) -> Dictionary:
	return {
		"name": card_name,
		"cost": cost,
		"res": res,
		"tag": tag,
		"requires": requires,
		"sets": sets_state,
		"heat_cost": heat_cost,
		"pin_quality": pin_quality,
		"pin_after": pin_after,
		"ephemeral": ephemeral,
		"poise_break": poise_break,
		"limb": limb,
		"sub_base_pressure": sub_base_pressure,
		"illegal": false,
		"rarity": "common",
		"big_move": "",
	}


func _state_label(state: String) -> String:
	match state:
		STATE_NEUTRAL:
			return "Neutral"
		STATE_ADVANTAGE:
			return "Advantage"
		STATE_GROUNDED:
			return "Grounded"
		STATE_DAZED:
			return "Dazed"
		_:
			return state.capitalize()


func _hp_pct(res: int, max_res: int = START_RESILIENCE) -> float:
	return float(res) / float(maxi(1, max_res))


func _pressure_decay_settings(hp_pct: float) -> Dictionary:
	## High HP (60%+): fast decay, low floor. Low HP (<40%): slow decay, high floor.
	if hp_pct >= 0.6:
		return {"decay": 8, "floor": 25}
	if hp_pct <= 0.4:
		return {"decay": 3, "floor": 75}
	var t := (hp_pct - 0.4) / 0.2
	return {
		"decay": roundi(lerpf(3.0, 8.0, t)),
		"floor": roundi(lerpf(75.0, 25.0, t)),
	}


func _heat_pin_bonus() -> float:
	## Attacker Heat shrinks kickout; defender Heat widens it. Each contributes Heat/2 percent.
	var attacker_penalty := (float(heat) * 0.5) * 0.01
	var defender_resist := (float(opp_heat) * 0.5) * 0.01
	return attacker_penalty - defender_resist


func _heat_pct_points(h: int) -> int:
	return roundi(float(h) * 0.5)


func _base_kickout_from_hp(res: int, max_res: int = START_RESILIENCE) -> float:
	return clampf(_hp_pct(res, max_res), 0.0, 1.0)


func _roll_intent() -> void:
	pending_intent = opp_moves.pick_random().duplicate()


func _intent_text() -> String:
	if pending_intent.is_empty():
		return "Intent: ???"
	var g := " → Grounded" if pending_intent.ground else ""
	var sub := " · SUBMISSION!" if bool(pending_intent.get("submission", false)) else ""
	return "Intent: %s (-%d HP%s%s)" % [pending_intent.name, pending_intent.res, g, sub]


func _start_turn() -> void:
	if match_over:
		return
	if player_state == STATE_GROUNDED or player_state == STATE_DAZED:
		player_state = STATE_NEUTRAL
		_log("You get back to Neutral, selling a little.")

	var opp_hp_pct := _hp_pct(opp_resilience)
	var opp_settings: Dictionary = _pressure_decay_settings(opp_hp_pct)
	var opp_decay: int = int(opp_settings.decay)
	var opp_floor: int = int(opp_settings.floor)
	for limb in opp_limb_pressure:
		var p: int = int(opp_limb_pressure[limb])
		if int(opp_limbs[limb]) > 0:
			opp_limb_pressure[limb] = 0
		elif p > opp_floor:
			opp_limb_pressure[limb] = maxi(opp_floor, p - opp_decay)
	var plr_hp_pct := _hp_pct(player_resilience)
	var plr_settings: Dictionary = _pressure_decay_settings(plr_hp_pct)
	var plr_decay: int = int(plr_settings.decay)
	var plr_floor: int = int(plr_settings.floor)
	for limb in player_limb_pressure:
		var p: int = int(player_limb_pressure[limb])
		if int(player_limbs[limb]) > 0:
			player_limb_pressure[limb] = 0
		elif p > plr_floor:
			player_limb_pressure[limb] = maxi(plr_floor, p - plr_decay)

	turns_elapsed += 1
	offensive_ap = MAX_AP
	defensive_ap = MAX_AP
	if player_kickout_bonus > 0.0:
		_log("Hope Spot buff fades.")
		player_kickout_bonus = 0.0

	var draw_n := DRAW_COUNT + extra_draw_next_turn
	if extra_draw_next_turn > 0:
		_log("Bonus draw: +%d cards." % extra_draw_next_turn)
	extra_draw_next_turn = 0
	_draw_cards(draw_n)
	_log("\n[color=#ffd36a]— Your turn %d —[/color] Opponent is [b]%s[/b]." % [
		turns_elapsed, _state_label(opp_state)
	])
	_log("[color=#ff8a8a]%s[/color]" % _intent_text())
	_ui_busy = true
	_hide_hand_for_anim = true
	_refresh_ui()
	await _animate_draw_into_hand()
	_hide_hand_for_anim = false
	_ui_busy = false
	_refresh_ui()


func _draw_cards(n: int) -> void:
	## Only pull from the Draw pile. If empty, shuffle Discard back into Draw first.
	for _i in n:
		if not _ensure_draw_pile():
			break
		hand.append(deck.pop_back())


func _ensure_draw_pile() -> bool:
	if not deck.is_empty():
		return true
	if discard.is_empty():
		return false
	var reshuffled := discard.size()
	deck.assign(discard)
	discard.clear()
	_shuffle(deck)
	_log(
		"[color=#7ec8ff]Draw pile empty[/color] — shuffled [b]%d[/b] discarded cards back into Draw."
		% reshuffled
	)
	## Defense only refreshes with the offense cycle — spent defense stays gone until then.
	_reshuffle_defense_with_offense()
	return not deck.is_empty()


func _ensure_defense_draw_pile() -> bool:
	## Never reshuffle mid-match on its own — wait for the offense draw refresh.
	return not defense_deck.is_empty()


func _reshuffle_defense_with_offense() -> void:
	if defense_discard.is_empty():
		return
	var n := defense_discard.size()
	defense_deck.append_array(defense_discard)
	defense_discard.clear()
	_shuffle(defense_deck)
	_log(
		"[color=#7ec8ff]Defense refreshed[/color] with offense cycle — [b]%d[/b] defense card(s) back in Draw."
		% n
	)


func _discard_card(card: Dictionary) -> void:
	## Played / leftover offense cards go to Offense Discard. Ephemeral options vanish.
	if bool(card.get("ephemeral", false)):
		return
	discard.append(card)


func _discard_defense_card(card: Dictionary) -> void:
	if bool(card.get("ephemeral", false)):
		return
	defense_discard.append(card)


func _draw_defense_cards(n: int) -> void:
	for _i in n:
		if not _ensure_defense_draw_pile():
			break
		hand.append(defense_deck.pop_back())


func _requires_met(card: Dictionary) -> bool:
	var req: Array = card.get("requires", [])
	if req.is_empty():
		return true
	return opp_state in req


func _is_defense_only(card: Dictionary) -> bool:
	## Defense deck cards — only playable during Active Defense.
	return str(card.tag) in ["reversal", "sell", "hope"]


func _can_play_card(card: Dictionary) -> bool:
	var tag := str(card.tag)
	if defense_open:
		if tag == "reversal" and defensive_ap < int(card.cost):
			return false
		if tag == "hope" and (defensive_ap < int(card.cost) or player_kickout_bonus >= KICKOUT_BONUS_CAP):
			return false
		if tag == "sell" and defensive_ap < int(card.cost):
			return false
		return tag in ["sell", "reversal", "hope"]
	if _is_defense_only(card):
		return false
	if offensive_ap < int(card.cost):
		return false
	if heat < int(card.get("heat_cost", 0)):
		return false
	if not _requires_met(card):
		return false
	return true


func _poise_label() -> String:
	var out := ""
	for i in OPP_MAX_POISE:
		out += "🛡" if i < opp_poise else "○"
	return out


func _player_limb_summary() -> String:
	var parts: Array[String] = []
	for limb in ["head", "torso", "arms", "legs"]:
		var hp: int = int(player_limbs[limb])
		var prefix: String = limb.substr(0, 1).to_upper()
		parts.append("%s:%d" % [prefix, hp])
	return " ".join(parts)


func _limb_summary() -> String:
	var parts: Array[String] = []
	for limb in ["head", "torso", "arms", "legs"]:
		var hp: int = int(opp_limbs[limb])
		var pres: int = int(opp_limb_pressure[limb])
		var prefix: String = limb.substr(0, 1).to_upper()
		if pres > 0:
			parts.append("%s:%d(%d%%)" % [prefix, hp, pres])
		else:
			parts.append("%s:%d" % [prefix, hp])
	return " ".join(parts)


func _play_card(index: int) -> void:
	if _ui_busy or match_over or pin_in_progress:
		return
	if index < 0 or index >= hand.size():
		return

	var card: Dictionary = hand[index]
	if defense_open:
		await _play_defense_card(index)
		return

	if not _can_play_card(card):
		if _is_defense_only(card):
			_log("%s is Active Defense only — hold it for their turn." % card.name)
		elif offensive_ap < int(card.cost):
			_log("Not enough Offensive AP.")
		elif heat < int(card.get("heat_cost", 0)):
			_log("Not enough Heat.")
		elif not _requires_met(card):
			_log("%s needs opponent in: %s (now %s)." % [
				card.name, str(card.requires), _state_label(opp_state)
			])
		return

	_ui_busy = true
	offensive_ap -= int(card.cost)
	await _animate_card_to_discard(index, card)
	hand.remove_at(index)
	_discard_card(card)

	var tag: String = str(card.tag)
	match tag:
		"taunt":
			var th := _gain_heat(2)
			_log("%s. You play to the crowd. (+%d Heat → %d)" % [card.name, th, heat])
			_ui_busy = false
			_refresh_ui()
			return
		"rest":
			offensive_ap += 2
			_log("%s. You catch your breath. (+2 Offensive AP → %d)" % [card.name, offensive_ap])
			_ui_busy = false
			_refresh_ui()
			return
		"pin":
			_ui_busy = false
			_refresh_ui()
			await _start_pin_from_card(card)
			return

	## Offense spots
	var res_damage: int = int(card.res)
	var heat_cost := int(card.get("heat_cost", 0))
	if heat_cost > 0:
		_spend_heat(heat_cost)

	if res_damage > 0:
		opp_resilience = maxi(0, opp_resilience - res_damage)
		_add_fatigue(false, float(res_damage) / 40.0)

	var limb_target: String = str(card.get("limb", ""))
	if limb_target != "" and limb_target in opp_limbs:
		opp_limbs[limb_target] = maxi(0, int(opp_limbs[limb_target]) - 1)
		var lhp: int = int(opp_limbs[limb_target])
		var color := "[color=#e8c45e]" if lhp > LIMB_WEAK_THRESHOLD else "[color=#e85e5e]"
		_log("%sTargeted %s![/color] (%d/%d)" % [color, limb_target.capitalize(), lhp, LIMB_MAX_HP])

	## Poise determines whether you can force state transitions.
	var sets: String = str(card.get("sets", ""))
	var poise_break := int(card.get("poise_break", 0))
	if poise_break > 0 and opp_poise > 0:
		opp_poise = maxi(0, opp_poise - poise_break)
		_log("[color=#5ec4e8]Guard cracked![/color] Poise %s" % _poise_label())
	if sets != "":
		## Poise only blocks setup transitions (Neutral → Advantage).
		## Once you have Advantage, grapples/signatures/finishers always land.
		var poise_blocks := opp_poise > 0 and tag == "setup" and not bool(card.get("illegal", false))
		if poise_blocks:
			_log("[color=#aaa]Opponent's guard absorbs the position shift.[/color]")
		else:
			if bool(card.get("illegal", false)) and tag == "setup" and opp_poise > 0:
				_log("[color=#ff8a8a]ILLEGAL![/color] Poise ignored.")
			opp_state = sets

	if tag in ["setup", "impact", "ground", "strike", "signature", "finisher", "submission"]:
		_gain_heat(1)
	## Big spots cool their momentum — basics no longer wipe their Heat to 0.
	if tag in ["signature", "finisher"] or CardFactory.is_finisher_card(card):
		_lose_opp_heat(1)
	if tag == "impact" and sets == STATE_GROUNDED:
		_gain_heat(1)
		_lose_opp_heat(1)

	if CardFactory.is_signature_card(card):
		signature_plays += 1
		_big_move_cover_active = true
		_log("[color=#ffd36a]Signature spot![/color] The crowd pops.")
	elif CardFactory.is_finisher_card(card):
		finisher_plays += 1
		_big_move_cover_active = true
		_log("[color=#ffd36a]Finisher![/color] House on its feet.")

	_log("%s (-%d HP). Opponent → %d HP (%d%%) · State: [b]%s[/b]. You %d🔥 / They %d🔥" % [
		card.name,
		res_damage,
		opp_resilience,
		roundi(_hp_pct(opp_resilience) * 100.0),
		_state_label(opp_state),
		heat,
		opp_heat,
	])

	if bool(card.get("pin_after", false)) and opp_state == STATE_GROUNDED:
		if CardFactory.is_signature_card(card) or CardFactory.is_finisher_card(card):
			big_move_auto_covers += 1
			_big_move_cover_active = true
		_log("Finisher cover!" if CardFactory.is_finisher_card(card) else "Signature cover!")
		_ui_busy = false
		_refresh_ui()
		await _start_pin_from_card(card)
		return

	if tag == "submission" and limb_target != "":
		_ui_busy = false
		_refresh_ui()
		await _start_submission_hold(card, limb_target)
		_save_submission_pressure()
		if not match_over:
			_log("Hold released — turn ends.")
			_clear_hand_buttons()
			_refresh_ui()
			await _resolve_opponent_turn()
			if not match_over:
				for c in hand:
					_discard_card(c)
				hand.clear()
				_roll_intent()
				_start_turn()
		return

	_ui_busy = false
	_refresh_ui()


func _start_submission_hold(card: Dictionary, limb: String) -> void:
	var lhp: int = int(opp_limbs[limb])
	if lhp > 0:
		_log("%s applied but %s isn't compromised yet (%d/%d). Just dealing limb damage." % [
			card.name, limb.capitalize(), lhp, LIMB_MAX_HP])
		_refresh_ui()
		return

	submission_active = true
	_sub_player_attacking = true
	submission_limb = limb
	submission_card_name = card.name
	var sub_tier: int = maxi(1, int(card.get("res", 1)))
	## Submission-specific pressure gains (basic tier shares values; upgraded tier changes them).
	_sub_crank_small_gain = PRESSURE_CRANK_SMALL + (sub_tier - 1) * 4
	_sub_crank_big_gain = PRESSURE_CRANK_BIG + (sub_tier - 1) * 10
	var residual: int = int(opp_limb_pressure[limb])
	var sub_base: int = int(card.get("sub_base_pressure", 0))
	submission_pressure = mini(PRESSURE_TAP_OUT, residual + sub_base)
	## Pressure updates immediately on card play.
	opp_limb_pressure[limb] = submission_pressure
	_refresh_ui()

	_log("\n[color=#e85e5e]SUBMISSION![/color] %s on the %s!" % [card.name, limb.capitalize()])
	_log("Pressure +%d → %d/%d (was %d residual)." % [
		sub_base, submission_pressure, PRESSURE_TAP_OUT, residual])

	if submission_pressure >= PRESSURE_TAP_OUT:
		_log("[color=#ff5555]TAP OUT![/color] %s forces the submission on the %s!" % [
			submission_card_name, submission_limb.capitalize()])
		_gain_heat(3)
		submission_active = false
		_clear_hand_buttons()
		_refresh_ui()
		_end_match(true, "submission")
		return

	_log("Pressure: %d/%d · Offensive AP: %d" % [submission_pressure, PRESSURE_TAP_OUT, offensive_ap])

	if offensive_ap <= 0:
		_log("No AP left to crank — hold releases! Residual stored: %d. (+2 Heat)" % submission_pressure)
		_note_brink_hold(submission_pressure)
		_gain_heat(2)
		submission_active = false
		_refresh_ui()
		return

	while submission_active:
		_submission_choice = ""
		_show_submission_hand()
		_refresh_ui()

		while _submission_choice == "" and submission_active:
			await get_tree().process_frame

		if not submission_active:
			break

		match _submission_choice:
			"crank":
				offensive_ap -= 1
				submission_pressure = mini(PRESSURE_TAP_OUT, submission_pressure + _sub_crank_small_gain)
				opp_limb_pressure[limb] = submission_pressure
				_log("You crank the %s! Pressure +%d → %d. (Offensive AP left: %d)" % [
					submission_card_name, _sub_crank_small_gain, submission_pressure, offensive_ap])
			"torque":
				offensive_ap -= 2
				submission_pressure = mini(PRESSURE_TAP_OUT, submission_pressure + _sub_crank_big_gain)
				opp_limb_pressure[limb] = submission_pressure
				_log("You torque hard! Pressure +%d → %d. (Offensive AP left: %d)" % [
					submission_card_name, _sub_crank_big_gain, submission_pressure, offensive_ap])
			"release":
				_log("You release the hold voluntarily! The crowd roars. (+2 Heat)")
				_note_brink_hold(submission_pressure)
				_gain_heat(2)
				submission_active = false
				_clear_hand_buttons()
				_refresh_ui()
				break

		_refresh_ui()

		if submission_pressure >= PRESSURE_TAP_OUT:
			_log("[color=#ff5555]TAP OUT![/color] %s forces the submission on the %s!" % [
				submission_card_name, submission_limb.capitalize()])
			_gain_heat(3)
			submission_active = false
			_clear_hand_buttons()
			_refresh_ui()
			_end_match(true, "submission")
			return

		if offensive_ap <= 0:
			_log("Out of AP — hold releases! Residual pressure stored: %d. (+2 Heat)" % submission_pressure)
			_note_brink_hold(submission_pressure)
			_gain_heat(2)
			submission_active = false
			_clear_hand_buttons()
			_refresh_ui()
			break

	_save_submission_pressure()
	submission_active = false
	_clear_hand_buttons()
	_refresh_ui()


func _note_brink_hold(pressure: int) -> void:
	## Crowd loves a hold that almost finished before it broke.
	if pressure >= 70:
		brink_holds += 1


func _save_submission_pressure() -> void:
	if submission_limb == "":
		return
	if _sub_player_attacking:
		opp_limb_pressure[submission_limb] = submission_pressure
	else:
		player_limb_pressure[submission_limb] = submission_pressure



func _show_submission_hand() -> void:
	_clear_hand_buttons()
	var actions: Array[Dictionary] = []
	if offensive_ap >= 1:
		actions.append({"name": "Crank Hold", "id": "crank", "cost": 1, "desc": "+%d Pressure" % _sub_crank_small_gain})
	if offensive_ap >= 2:
		actions.append({"name": "Torque Hold", "id": "torque", "cost": 2, "desc": "+%d Pressure" % _sub_crank_big_gain})
	actions.append({"name": "Release Hold", "id": "release", "cost": 0, "desc": "+2 Heat, end hold"})

	for action in actions:
		var btn := Button.new()
		btn.custom_minimum_size = CARD_SIZE
		btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var colors: Dictionary = _card_tag_colors("submission")
		var normal := _flat_panel(colors.bg, colors.border, 8, 6)
		var hover := _flat_panel(
			Color(colors.bg.r + 0.08, colors.bg.g + 0.08, colors.bg.b + 0.08),
			colors.border, 8, 6)
		btn.add_theme_stylebox_override("normal", normal)
		btn.add_theme_stylebox_override("hover", hover)
		btn.add_theme_stylebox_override("pressed", hover)
		btn.add_theme_color_override("font_color", Color(0.98, 0.94, 0.88))
		btn.add_theme_color_override("font_hover_color", Color(1, 1, 1))

		var margin := MarginContainer.new()
		margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		margin.add_theme_constant_override("margin_left", 6)
		margin.add_theme_constant_override("margin_right", 6)
		margin.add_theme_constant_override("margin_top", 5)
		margin.add_theme_constant_override("margin_bottom", 4)
		btn.add_child(margin)

		var col := VBoxContainer.new()
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.size_flags_vertical = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 2)
		margin.add_child(col)

		var name_lbl := Label.new()
		name_lbl.text = str(action.name)
		name_lbl.add_theme_font_size_override("font_size", 14)
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(name_lbl)

		var cost_lbl := Label.new()
		cost_lbl.text = "%d AP" % int(action.cost)
		cost_lbl.add_theme_font_size_override("font_size", 13)
		cost_lbl.add_theme_color_override("font_color", Color(0.98, 0.86, 0.42))
		cost_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(cost_lbl)

		var fx_lbl := Label.new()
		fx_lbl.text = str(action.desc)
		fx_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		fx_lbl.add_theme_font_size_override("font_size", 12)
		fx_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(fx_lbl)

		var action_id: String = str(action.id)
		btn.pressed.connect(func() -> void: _on_submission_action(action_id))
		hand_box.add_child(btn)

	_center_hand_row()


func _on_submission_action(action_id: String) -> void:
	if not submission_active:
		return
	_submission_choice = action_id


func _start_pin_from_card(card: Dictionary) -> void:
	if opp_state != STATE_GROUNDED:
		_log("Can't pin — opponent isn't Grounded.")
		_refresh_ui()
		return
	var base_quality: float = float(card.get("pin_quality", 0.08))
	_log("Cover: [b]%s[/b] (Pin Quality %.0f%%)." % [card.name, base_quality * 100.0])
	var result: Dictionary = await _play_pin_sequence(true, base_quality)
	_resolve_pin_result(true, result)
	_refresh_ui()


func _gain_heat(amount: int) -> int:
	if amount <= 0:
		return 0
	var before := heat
	heat = mini(MAX_HEAT, heat + amount)
	peak_heat = maxi(peak_heat, heat)
	return heat - before


func _gain_heat_opponent(amount: int) -> void:
	if amount <= 0:
		return
	opp_heat = mini(MAX_HEAT, opp_heat + amount)
	_log("[color=#ff8a8a]Opponent momentum +%d[/color] (Their Heat: %d)" % [amount, opp_heat])


func _lose_opp_heat(amount: int) -> void:
	if amount <= 0 or opp_heat <= 0:
		return
	opp_heat = maxi(0, opp_heat - amount)


func _record_opp_move_landed(move: Dictionary) -> void:
	var n := str(move.get("name", ""))
	if n == "":
		return
	for existing in opp_moves_landed:
		if str(existing.get("name", "")) == n:
			return
	opp_moves_landed.append(move.duplicate(true))


func _spend_heat(amount: int) -> void:
	heat = maxi(0, heat - amount)


func _lose_heat(amount: int) -> int:
	if amount <= 0:
		return 0
	var before := heat
	heat = maxi(0, heat - amount)
	return before - heat


func _add_fatigue(for_player: bool, amount: float) -> void:
	if for_player:
		player_fatigue = clampf(player_fatigue + amount, 0.0, 1.0)
	else:
		opp_fatigue = clampf(opp_fatigue + amount, 0.0, 1.0)


func _player_kickout_chance_raw(pin_quality: float = 0.0) -> float:
	## Your heat helps you kick out, opponent heat + their cover quality make it harder.
	## Same half-Heat rule: you +Heat/2%, they −Heat/2%.
	var your_bonus := (float(heat) * 0.5) * 0.01
	var their_bonus := (float(opp_heat) * 0.5) * 0.01
	return clampf(
		_hp_pct(player_resilience, player_max_resilience)
		+ player_kickout_bonus
		+ _career_face_kickout
		+ your_bonus
		- their_bonus
		- pin_quality,
		0.0,
		0.95
	)


func _opponent_pin_quality() -> float:
	## Base cover + a little extra when they have Heat rolling.
	var heat_boost := (float(opp_heat) / float(MAX_HEAT)) * OPP_PIN_QUALITY_HEAT_BONUS_MAX
	return OPP_PIN_QUALITY_BASIC + heat_boost


func _opponent_follow_pin_quality() -> float:
	var heat_boost := (float(opp_heat) / float(MAX_HEAT)) * OPP_PIN_QUALITY_HEAT_BONUS_MAX
	return OPP_PIN_QUALITY_FOLLOW + heat_boost


func _starting_kickout(hp_res: int, pin_quality: float, player_is_defender: bool) -> float:
	## Pre-timing kickout window: HP%, cover quality, Heat, Hope — no timing nudge.
	if player_is_defender:
		return _player_kickout_chance_raw(pin_quality)
	return clampf(
		_base_kickout_from_hp(hp_res, opp_max_resilience) - pin_quality - _heat_pin_bonus(),
		KICKOUT_FLOOR,
		KICKOUT_CEIL
	)


func _compute_pin_kickout(hp_res: int, pin_quality: float, timing_hit: bool) -> float:
	var quality := pin_quality
	quality += TIMING_HIT_QUALITY if timing_hit else TIMING_MISS_QUALITY
	var chance := _base_kickout_from_hp(hp_res, opp_max_resilience) - quality - _heat_pin_bonus()
	return clampf(chance, KICKOUT_FLOOR, KICKOUT_CEIL)


func _is_near_fall(starting_ko: float, hp_res: int, timing_edge_hit: bool) -> bool:
	## Condition B: last-millisecond edge hit. Condition A: low starting KO% or low HP.
	if timing_edge_hit:
		return true
	if starting_ko <= NEAR_FALL_KICKOUT_MAX:
		return true
	if _hp_pct(hp_res) <= NEAR_FALL_HP_MAX:
		return true
	return false


func _kickout_tier(buffed_ko: float) -> String:
	if buffed_ko > KICK_AT_1_THRESHOLD:
		return "kick1"
	return "kick2"


func _update_timing_visuals() -> void:
	timing_track.set_zone(_timing_zone_start, _timing_zone_end, _timing_zone_color)
	timing_track.set_needle(_timing_needle)


func _on_timing_hit_pressed() -> void:
	if _timing_active:
		_resolve_timing_press()


func _resolve_timing_press() -> void:
	if not _timing_active or _timing_resolved:
		return
	_timing_resolved = true
	_timing_hit_success = (
		_timing_needle >= _timing_zone_start and _timing_needle <= _timing_zone_end
	)
	_timing_edge_hit = false
	if _timing_hit_success:
		var zone_w := _timing_zone_end - _timing_zone_start
		if zone_w > 0.0:
			var rel := (_timing_needle - _timing_zone_start) / zone_w
			_timing_edge_hit = rel <= TIMING_EDGE_FRACTION or rel >= (1.0 - TIMING_EDGE_FRACTION)
	_timing_active = false


func _run_timing_skill_check(preview_chance: float, player_defending: bool) -> bool:
	_timing_player_defending = player_defending
	var zone_width: float
	if player_defending:
		zone_width = clampf(preview_chance, KICKOUT_ZONE_MIN, KICKOUT_ZONE_MAX)
		_timing_zone_color = Color(0.49, 0.99, 0.6, 1)
		timing_prompt.text = "HIT TO KICK OUT! (zone ~%d%%)" % roundi(zone_width * 100.0)
	else:
		zone_width = clampf(1.0 - preview_chance, COVER_ZONE_MIN, COVER_ZONE_MAX)
		_timing_zone_color = Color(1.0, 0.83, 0.3, 1)
		timing_prompt.text = "HIT TO TIGHTEN THE COVER! (zone ~%d%%)" % roundi(zone_width * 100.0)

	var max_start := maxf(0.0, 1.0 - zone_width)
	_timing_zone_start = randf() * max_start
	_timing_zone_end = _timing_zone_start + zone_width
	_timing_needle = 0.0
	_timing_dir = 1.0
	_timing_hit_success = false
	_timing_edge_hit = false
	_timing_resolved = false

	timing_panel.visible = true
	pin_count_label.text = "COVER"
	pin_count_label.modulate = Color.WHITE
	for _i in 5:
		await get_tree().process_frame
		if timing_track.size.x >= 2.0:
			break
	_timing_active = true
	_update_timing_visuals()

	var elapsed := 0.0
	while not _timing_resolved and elapsed < TIMING_TIMEOUT:
		await get_tree().process_frame
		elapsed += get_process_delta_time()
	if not _timing_resolved:
		_timing_active = false
		_timing_resolved = true
		_timing_hit_success = false
		_timing_edge_hit = false
		_log("Too slow — cover gets loose.")
	timing_panel.visible = false
	return _timing_hit_success


func _show_pin_count_step(text: String, color: Color = Color.WHITE) -> void:
	pin_count_label.text = text
	pin_count_label.modulate = color
	_log("[b]%s[/b]" % text)


func _play_pin_sequence(against_opponent: bool, pin_quality: float) -> Dictionary:
	## Returns { outcome: "pin"|"kick1"|"kick2"|"near29", chance: float }
	pin_in_progress = true
	pin_count_overlay.visible = true
	pin_count_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	timing_panel.visible = false
	_refresh_ui()

	var player_defending := not against_opponent
	var hp := player_resilience if player_defending else opp_resilience
	var starting_ko := _starting_kickout(hp, pin_quality, player_defending)
	var preview := starting_ko
	if against_opponent:
		var atk_heat_pct := _heat_pct_points(heat)
		var def_heat_pct := _heat_pct_points(opp_heat)
		_log(
			"[color=#ffd36a]PIN ATTEMPT[/color] — HP%% %d · Quality %.0f%% · Your Heat %d🔥(−%d%%) · Their Heat %d🔥(+%d%%) → Kickout window [b]%d%%[/b]"
			% [
				roundi(_hp_pct(hp, opp_max_resilience) * 100.0),
				pin_quality * 100.0,
				heat, atk_heat_pct,
				opp_heat, def_heat_pct,
				roundi(preview * 100.0),
			]
		)
	else:
		var atk_heat_pct := _heat_pct_points(opp_heat)
		var def_heat_pct := _heat_pct_points(heat)
		_log(
			"[color=#ff8a8a]THEY PIN YOU[/color] — HP%% %d · Cover Quality %.0f%% · Their Heat %d🔥(−%d%%) · Your Heat %d🔥(+%d%%) · Hope +%d%% → Kickout window [b]%d%%[/b]"
			% [
				roundi(_hp_pct(hp, player_max_resilience) * 100.0),
				pin_quality * 100.0,
				opp_heat, atk_heat_pct,
				heat, def_heat_pct,
				roundi(player_kickout_bonus * 100.0),
				roundi(preview * 100.0),
			]
		)

	var hit := await _run_timing_skill_check(preview, player_defending)
	var chance: float
	var outcome := "pin"

	if player_defending:
		chance = _player_kickout_chance_raw(pin_quality)
		var kicked := hit
		if kicked:
			if _is_near_fall(starting_ko, hp, _timing_edge_hit):
				outcome = "near29"
				if _timing_edge_hit:
					_log("[color=#ffd36a]Last-millisecond kickout![/color] Edge of the zone — 2.9!")
				elif starting_ko <= NEAR_FALL_KICKOUT_MAX:
					_log(
						"[color=#ffd36a]High-stakes kickout![/color] Window was %d%% (≤%d%%)."
						% [roundi(starting_ko * 100.0), roundi(NEAR_FALL_KICKOUT_MAX * 100.0)]
					)
				else:
					_log(
						"[color=#ffd36a]High-stakes kickout![/color] HP at %d%% (≤%d%%)."
						% [roundi(_hp_pct(hp) * 100.0), roundi(NEAR_FALL_HP_MAX * 100.0)]
					)
			else:
				outcome = _kickout_tier(chance)
			await _animate_kickout(outcome)
		else:
			outcome = "pin"
			await _animate_three()
	else:
		chance = _compute_pin_kickout(hp, pin_quality, hit)
		var timing_txt := "Clean cover!" if hit else "Sloppy cover!"
		_log(
			"%s Timing %s%d%% → Window %d%% · Final kickout [b]%d%%[/b]"
			% [
				timing_txt,
				"+" if not hit else "-",
				roundi(abs(TIMING_HIT_QUALITY if hit else TIMING_MISS_QUALITY) * 100.0),
				roundi(starting_ko * 100.0),
				roundi(chance * 100.0),
			]
		)
		pin_count_label.text = "%d%%" % roundi(chance * 100.0)
		pin_count_label.modulate = Color("ffd36a")
		await get_tree().create_timer(0.4).timeout

		var soft_kick := chance > KICK_AT_1_THRESHOLD and not _is_near_fall(starting_ko, hp, false)
		if soft_kick:
			outcome = "kick1"
			_show_pin_count_step("1")
			await get_tree().create_timer(0.35).timeout
			_show_pin_count_step("KICK OUT!", Color("ff8a8a"))
			await get_tree().create_timer(0.7).timeout
		else:
			_show_pin_count_step("1")
			await get_tree().create_timer(0.4).timeout
			_show_pin_count_step("2")
			await get_tree().create_timer(0.4).timeout
			var roll := randf()
			var kicked := roll < chance
			_log("Count roll: %.0f vs %d%%" % [roll * 100.0, roundi(chance * 100.0)])
			if not kicked:
				outcome = "pin"
				_show_pin_count_step("3")
				await get_tree().create_timer(0.45).timeout
				_show_pin_count_step("PINFALL!", Color("7CFC9A"))
				await get_tree().create_timer(0.7).timeout
			elif _is_near_fall(starting_ko, hp, false):
				outcome = "near29"
				if starting_ko <= NEAR_FALL_KICKOUT_MAX:
					_log(
						"[color=#ffd36a]2.9![/color] Window was %d%% — miracle kickout at %d%% final."
						% [roundi(starting_ko * 100.0), roundi(chance * 100.0)]
					)
				else:
					_log(
						"[color=#ffd36a]2.9![/color] HP at %d%% — they had no business kicking out."
						% roundi(_hp_pct(hp) * 100.0)
					)
				await _animate_kickout(outcome)
			else:
				outcome = _kickout_tier(chance)
				await _animate_kickout(outcome)

	pin_count_overlay.visible = false
	pin_count_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	timing_panel.visible = false
	_timing_active = false
	pin_in_progress = false
	return {"outcome": outcome, "chance": chance}


func _shake_near_fall() -> void:
	var base := pin_count_overlay.position
	var tw := create_tween()
	for _i in 7:
		tw.tween_property(
			pin_count_overlay,
			"position",
			base + Vector2(randf_range(-10.0, 10.0), randf_range(-5.0, 5.0)),
			0.045
		)
	tw.tween_property(pin_count_overlay, "position", base, 0.06)


func _animate_kickout(outcome: String) -> void:
	if outcome == "near29":
		_show_pin_count_step("2.9!", Color("ffd36a"))
		await _shake_near_fall()
		await get_tree().create_timer(0.35).timeout
		_show_pin_count_step("NEAR FALL!", Color("ff8a8a"))
		await get_tree().create_timer(0.85).timeout
	else:
		_show_pin_count_step("KICK OUT!", Color("ff8a8a"))
		await get_tree().create_timer(0.85).timeout


func _animate_three() -> void:
	_show_pin_count_step("1")
	await get_tree().create_timer(0.35).timeout
	_show_pin_count_step("2")
	await get_tree().create_timer(0.35).timeout
	_show_pin_count_step("3")
	await get_tree().create_timer(0.4).timeout
	_show_pin_count_step("PINFALL!", Color("7CFC9A"))
	await get_tree().create_timer(0.7).timeout


func _resolve_pin_result(against_opponent: bool, result: Dictionary) -> void:
	var outcome: String = str(result.outcome)
	if against_opponent and _big_move_cover_active and outcome in ["kick1", "kick2", "near29"]:
		big_move_kickouts += 1
		_log("[color=#ffd36a]Big-move kickout![/color] The crowd loses it — match rating climbs.")
		_big_move_cover_active = false
	elif against_opponent and outcome == "pin":
		_big_move_cover_active = false
	match outcome:
		"pin":
			_end_match(against_opponent, "PINFALL!" if against_opponent else "PINFALL — YOU LOSE")
		"kick1":
			if against_opponent:
				opp_state = STATE_NEUTRAL
				_log("[color=#9ab]Kickout at 1.[/color] Easy bridge. Back to Neutral. No Heat.")
			else:
				player_state = STATE_NEUTRAL
				_log("[color=#9ab]You kick at 1.[/color] Easy. Back to Neutral.")
		"kick2":
			near_fall_count += 1
			var hg := _gain_heat(1)
			if against_opponent:
				opp_state = STATE_NEUTRAL
				opp_resilience = mini(opp_max_resilience, opp_resilience + 1)
				_log("[color=#ff8a8a]Kickout at 2.[/color] Near fall. (+%d Heat) State → Neutral." % hg)
			else:
				player_state = STATE_NEUTRAL
				player_resilience = mini(player_max_resilience, player_resilience + 1)
				_log("[color=#7CFC9A]You kick at 2.[/color] (+%d Heat)" % hg)
		"near29":
			near_fall_count += 1
			close_near_fall_count += 1
			var hg2 := _gain_heat(NEAR_FALL_HEAT)
			_gain_heat_opponent(NEAR_FALL_HEAT)
			if against_opponent:
				opp_state = STATE_DAZED
				opp_resilience = mini(opp_max_resilience, opp_resilience + 1)
				_add_fatigue(false, 0.08)
				_log(
					"[color=#ffd36a][b]2.9!!! NEAR FALL![/b][/color] Both sides +%d Heat (You %d). Opponent is [b]Dazed[/b]."
					% [hg2, heat]
				)
			else:
				player_state = STATE_DAZED
				player_resilience = mini(player_max_resilience, player_resilience + 1)
				_add_fatigue(true, 0.05)
				_log(
					"[color=#ffd36a][b]2.9!!![/b][/color] You pop the shoulder. Both sides +%d Heat (You %d). You're [b]Dazed[/b]."
					% [hg2, heat]
				)


func _on_end_turn() -> void:
	if match_over or pin_in_progress:
		return
	if defense_open:
		defense_open = false
		if _defense_choice == "":
			_defense_choice = "take"
		return
	_log("End turn — Offensive AP spent. Defensive AP: [b]%d[/b] for their turn." % defensive_ap)
	end_turn_button.disabled = true
	_clear_hand_buttons()
	_refresh_ui()
	await _resolve_opponent_turn()
	for c in hand:
		_discard_card(c)
	hand.clear()
	if match_over:
		_refresh_ui()
		return
	_roll_intent()
	await _start_turn()


func _deal_defense_hand() -> void:
	## Stash offense hand; show every remaining defense card (no random draw).
	await get_tree().process_frame
	_stashed_offense_hand.assign(hand)
	hand.clear()
	_clear_hand_buttons()
	hand.assign(defense_deck)
	defense_deck.clear()
	if hand.is_empty():
		_log(
			"[color=#e8c45e]No defense cards left[/color] — spent options return when your offense deck reshuffles. End Defense to take the hit."
		)
	else:
		_log(
			"Active Defense — all %d option(s) available. Sell / Reversal end the window; Hope applies now."
			% hand.size()
		)
	_hide_hand_for_anim = true
	_refresh_ui()
	await _animate_draw_into_hand()
	_hide_hand_for_anim = false
	_refresh_ui()


func _play_defense_card(index: int) -> void:
	if not defense_open or _ui_busy:
		return
	if index < 0 or index >= hand.size():
		return
	var card: Dictionary = hand[index]
	if not _can_play_card(card):
		if str(card.tag) == "reversal":
			_log("Need %d Defensive AP to Reverse." % int(card.cost))
		elif str(card.tag) == "hope":
			_log("Kickout buff already maxed or not enough DEF AP.")
		elif str(card.tag) == "sell":
			_log("Not enough Defensive AP.")
		return

	_ui_busy = true
	var tag := str(card.tag)
	defensive_ap -= int(card.cost)

	await _animate_card_to_discard(index, card)
	hand.remove_at(index)
	_discard_defense_card(card)

	## Every card activates immediately. Sell / Reversal are finales (close the window).
	match tag:
		"hope":
			_defense_hoped = true
			hope_count += 1
			var before := player_kickout_bonus
			player_kickout_bonus = minf(KICKOUT_BONUS_CAP, player_kickout_bonus + HOPE_SPOT_BONUS)
			_log(
				"[color=#7ec8ff]HOPE SPOT![/color] Kickout buff +%d%% this turn (now +%d%%). KO%% → %d%%."
				% [
					roundi((player_kickout_bonus - before) * 100.0),
					roundi(player_kickout_bonus * 100.0),
					roundi(_player_kickout_chance_raw() * 100.0),
				]
			)
		"sell":
			_defense_choice = "sell"
			sell_count += 1
			defense_open = false
			_log("[color=#ffd36a]SELL — finale.[/color] Closing Active Defense.")
		"reversal":
			_defense_choice = "reverse"
			reversal_count += 1
			defense_open = false
			_log("[color=#7ec8ff]REVERSAL — finale.[/color] Closing Active Defense.")

	_ui_busy = false
	_refresh_ui()


func _offer_defense_reaction(move: Dictionary) -> String:
	## Draw from Defense deck into a temporary hand; offense hand is stashed.
	defense_open = true
	_defense_choice = ""
	_defense_hoped = false
	_pending_defense_move = move
	_ui_busy = true
	_refresh_ui()
	await _deal_defense_hand()
	_ui_busy = false
	_log(
		"[color=#ff8a8a]Active Defense[/color] — incoming [b]%s[/b] (-%d HP%s). Defensive AP: %d. End Defense to take it."
		% [move.name, move.res, " → Grounded" if move.ground else "", defensive_ap]
	)
	_refresh_ui()

	while defense_open:
		await get_tree().process_frame

	_pending_defense_move = {}
	## Hope Spot is use-it-or-lose-it for this offense cycle — can't bank it every window.
	var kept: Array[Dictionary] = []
	for c in hand:
		if str(c.get("tag", "")) == "hope":
			_discard_defense_card(c)
			_log("[color=#e8c45e]Hope Spot fades[/color] — unused Hope is spent until your offense deck reshuffles.")
		else:
			kept.append(c)
	hand.clear()
	for c2 in kept:
		defense_deck.append(c2)
	hand.assign(_stashed_offense_hand)
	_stashed_offense_hand.clear()
	_refresh_ui()
	return _defense_choice if _defense_choice != "" else "take"


func _apply_opponent_attack(move: Dictionary, reaction: String) -> void:
	if reaction == "reverse":
		opp_state = STATE_ADVANTAGE
		opp_resilience = maxi(0, opp_resilience - REVERSAL_COUNTER_DAMAGE)
		var rh := _gain_heat(1)
		_log(
			"[color=#7ec8ff]REVERSAL![/color] You hijack %s. Counter %d HP. Opponent → Advantage. (+%d Heat) · DEF AP left: %d"
			% [move.name, REVERSAL_COUNTER_DAMAGE, rh, defensive_ap]
		)
		return

	_record_opp_move_landed(move)

	var dmg: int = int(move.res)
	if reaction == "sell":
		dmg += SELL_EXTRA_DAMAGE
		var sh := _gain_heat(SELL_HEAT)
		_log(
			"[color=#ffd36a]YOU SELL IT![/color] Extra damage for the crowd. +%d Heat → %d."
			% [sh, heat]
		)
		## Selling still puts them over — they keep working Heat.
		_gain_heat_opponent(1 if not move.ground else 2)
	elif _defense_hoped:
		_log("You eat the spot with fight in you. (No Heat loss — Hope Spot.)")
		_gain_heat_opponent(1 if not move.ground else 2)
	else:
		var lost := _lose_heat(1)
		if lost > 0:
			_log("You take it clean. (-%d Heat)" % lost)
		_gain_heat_opponent(1 if not move.ground else 2)

	player_resilience = maxi(0, player_resilience - dmg)
	_add_fatigue(true, float(dmg) / 40.0)

	var limb_target: String = str(move.get("limb", ""))
	if limb_target != "" and limb_target in player_limbs:
		player_limbs[limb_target] = maxi(0, int(player_limbs[limb_target]) - 1)
		var plhp: int = int(player_limbs[limb_target])
		var color := "[color=#e8c45e]" if plhp > LIMB_WEAK_THRESHOLD else "[color=#e85e5e]"
		_log("%sYour %s takes damage![/color] (%d/%d)" % [color, limb_target.capitalize(), plhp, LIMB_MAX_HP])

	if move.ground:
		player_state = STATE_GROUNDED
		_log(
			"%s — %s Your HP → %d. [color=#ff8a8a]You're Grounded.[/color] · KO%% %d"
			% [
				move.name,
				move.flavor,
				player_resilience,
				roundi(_player_kickout_chance_raw() * 100.0),
			]
		)
	else:
		if player_state == STATE_NEUTRAL:
			player_state = STATE_ADVANTAGE
		_log(
			"%s — %s Your HP → %d."
			% [move.name, move.flavor, player_resilience]
		)


func _opponent_submission_hold(move: Dictionary, limb: String) -> void:
	submission_active = true
	_sub_player_attacking = false
	submission_limb = limb
	submission_card_name = move.name
	var residual: int = int(player_limb_pressure[limb])
	var move_base: int = int(move.get("sub_base", OPP_SUB_BASE_PRESSURE))
	## Opponent Arms weakened → their submission pressure output drops by 5
	if int(opp_limbs["arms"]) <= 0:
		move_base = maxi(0, move_base - ARMS_SUB_PRESSURE_PENALTY)
		_log("[color=#e8c45e]Their arms are shot — hold pressure reduced by %d.[/color]" % ARMS_SUB_PRESSURE_PENALTY)
	submission_pressure = mini(PRESSURE_TAP_OUT, residual + move_base)
	player_limb_pressure[limb] = submission_pressure
	_sub_defense_ap = MAX_AP
	_refresh_ui()

	_log("\n[color=#ff8a8a]THEY LOCK IN %s![/color] Targeting your %s!" % [
		move.name.to_upper(), limb.capitalize()])
	_log("Pressure +%d → %d/%d (was %d residual). Hold DEF AP: %d" % [
		move_base, submission_pressure, PRESSURE_TAP_OUT, residual, _sub_defense_ap])

	if submission_pressure >= PRESSURE_TAP_OUT:
		_log("[color=#ff5555]YOU TAP OUT![/color] %s already has you dead to rights!" % submission_card_name)
		submission_active = false
		_clear_hand_buttons()
		_refresh_ui()
		_end_match(false, "submission")
		return

	while submission_active:
		_submission_choice = ""
		_show_defender_submission_hand()
		_refresh_ui()

		while _submission_choice == "" and submission_active:
			await get_tree().process_frame

		if not submission_active:
			break

		match _submission_choice:
			"crawl":
				_sub_defense_ap -= 1
				submission_pressure = maxi(0, submission_pressure - PRESSURE_CRAWL)
				player_limb_pressure[limb] = submission_pressure
				_log("You crawl toward the ropes! Pressure -%d → %d. (Hold DEF AP: %d)" % [
					PRESSURE_CRAWL, submission_pressure, _sub_defense_ap])
			"power_escape":
				_sub_defense_ap -= 2
				submission_pressure = maxi(0, submission_pressure - PRESSURE_POWER_ESCAPE)
				player_limb_pressure[limb] = submission_pressure
				_log("You power out! Pressure -%d → %d. (Hold DEF AP: %d)" % [
					PRESSURE_POWER_ESCAPE, submission_pressure, _sub_defense_ap])
			"tank":
				player_resilience = maxi(0, player_resilience - TANK_HOLD_DAMAGE)
				var lost_h := _lose_heat(TANK_HOLD_HEAT_LOSS)
				player_limb_pressure[limb] = submission_pressure
				_note_brink_hold(submission_pressure)
				_log("[color=#ffd36a]TANK THE HOLD![/color] You eat %d damage%s. HP → %d. Stored pressure: %d on %s." % [
					TANK_HOLD_DAMAGE,
					(" · -%d Heat" % lost_h) if lost_h > 0 else "",
					player_resilience,
					submission_pressure,
					limb.capitalize()])
				submission_active = false
				_clear_hand_buttons()
				_refresh_ui()
				return
			"tap":
				_log("[color=#ff5555]YOU TAP OUT![/color] You couldn't take the pain!")
				submission_active = false
				_clear_hand_buttons()
				_refresh_ui()
				_end_match(false, "submission")
				return

		_refresh_ui()

		if submission_pressure >= PRESSURE_TAP_OUT:
			_log("[color=#ff5555]YOU TAP OUT![/color] %s forces you to submit!" % submission_card_name)
			submission_active = false
			_clear_hand_buttons()
			_refresh_ui()
			_end_match(false, "submission")
			return

		if submission_pressure <= 0:
			_log("[color=#7ec8ff]CLEAN ESCAPE![/color] You reach the ropes! The ref forces the break.")
			clean_escapes += 1
			_gain_heat(2)
			player_limb_pressure[limb] = 0
			submission_active = false
			_clear_hand_buttons()
			_refresh_ui()
			return

		if _sub_defense_ap <= 0:
			_log("[color=#ff8a8a]Out of Hold Defense AP![/color] Tank the hold (0 AP) or Tap Out.")

		_refresh_ui()

	submission_active = false
	_clear_hand_buttons()
	_refresh_ui()


func _show_defender_submission_hand() -> void:
	_clear_hand_buttons()
	var actions: Array[Dictionary] = []
	if _sub_defense_ap >= 1:
		actions.append({"name": "Crawl to Ropes", "id": "crawl", "cost": 1, "desc": "-%d Pressure" % PRESSURE_CRAWL})
	if _sub_defense_ap >= 2:
		actions.append({"name": "Power Escape", "id": "power_escape", "cost": 2, "desc": "-%d Pressure" % PRESSURE_POWER_ESCAPE})
	actions.append({"name": "Tank & Hold", "id": "tank", "cost": 0, "desc": "-%d HP · -%d Heat · store" % [TANK_HOLD_DAMAGE, TANK_HOLD_HEAT_LOSS]})
	actions.append({"name": "Tap Out", "id": "tap", "cost": 0, "desc": "Give up"})

	for action in actions:
		var btn := Button.new()
		btn.custom_minimum_size = CARD_SIZE
		btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var colors: Dictionary = _card_tag_colors("reversal")
		var normal := _flat_panel(colors.bg, colors.border, 8, 6)
		var hover := _flat_panel(
			Color(colors.bg.r + 0.08, colors.bg.g + 0.08, colors.bg.b + 0.08),
			colors.border, 8, 6)
		btn.add_theme_stylebox_override("normal", normal)
		btn.add_theme_stylebox_override("hover", hover)
		btn.add_theme_stylebox_override("pressed", hover)
		btn.add_theme_color_override("font_color", Color(0.98, 0.94, 0.88))
		btn.add_theme_color_override("font_hover_color", Color(1, 1, 1))

		var margin := MarginContainer.new()
		margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		margin.add_theme_constant_override("margin_left", 6)
		margin.add_theme_constant_override("margin_right", 6)
		margin.add_theme_constant_override("margin_top", 5)
		margin.add_theme_constant_override("margin_bottom", 4)
		btn.add_child(margin)

		var col := VBoxContainer.new()
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.size_flags_vertical = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 2)
		margin.add_child(col)

		var name_lbl := Label.new()
		name_lbl.text = str(action.name)
		name_lbl.add_theme_font_size_override("font_size", 14)
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(name_lbl)

		var cost_lbl := Label.new()
		cost_lbl.text = "%d AP" % int(action.cost)
		cost_lbl.add_theme_font_size_override("font_size", 13)
		cost_lbl.add_theme_color_override("font_color", Color(0.98, 0.86, 0.42))
		cost_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(cost_lbl)

		var fx_lbl := Label.new()
		fx_lbl.text = str(action.desc)
		fx_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		fx_lbl.add_theme_font_size_override("font_size", 12)
		fx_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(fx_lbl)

		var action_id: String = str(action.id)
		btn.pressed.connect(func() -> void: _on_submission_action(action_id))
		hand_box.add_child(btn)

	_center_hand_row()


func _opponent_try_pin(context: String, pin_quality: float = -1.0) -> void:
	_log(context)
	var quality := pin_quality if pin_quality >= 0.0 else _opponent_pin_quality()
	var result: Dictionary = await _play_pin_sequence(false, quality)
	_resolve_pin_result(false, result)


func _resolve_opponent_turn() -> void:
	_log("\n[color=#9ab]— Opponent turn —[/color]")

	## Working Heat each turn so their momentum builds even through sells.
	_gain_heat_opponent(1)

	var legs_weak := int(opp_limbs["legs"]) <= 0
	var opp_dazed := opp_state == STATE_DAZED
	if opp_poise < OPP_MAX_POISE and not legs_weak and not opp_dazed:
		opp_poise = mini(OPP_MAX_POISE, opp_poise + POISE_REGEN_PER_TURN)
		_log("Opponent steadies — Poise %s" % _poise_label())
	elif opp_dazed and opp_poise < OPP_MAX_POISE:
		_log("[color=#e8c45e]Dazed — can't recover guard.[/color] Poise %s" % _poise_label())
	elif legs_weak and opp_poise < OPP_MAX_POISE:
		_log("[color=#e8c45e]Legs too weak to recover guard.[/color] Poise %s" % _poise_label())

	if opp_state == STATE_GROUNDED:
		opp_state = STATE_NEUTRAL
		opp_resilience = mini(opp_max_resilience, opp_resilience + 1)
		_log("They stand up to Neutral. HP → %d." % opp_resilience)
	elif opp_state == STATE_DAZED:
		opp_state = STATE_ADVANTAGE
		_log("They shake the cobwebs — stumble into Advantage.")

	if player_state == STATE_GROUNDED:
		await _opponent_try_pin("They go for the cover!", _opponent_pin_quality())
		if match_over:
			return

	var move: Dictionary = pending_intent
	if move.is_empty():
		move = opp_moves[0]

	## Head debuff: compromised head → 25% fumble chance
	if int(opp_limbs["head"]) <= 0 and randf() < HEAD_FUMBLE_CHANCE:
		_log("[color=#e8c45e]They're seeing stars — attack fumbled![/color]")
		_gain_heat(1)
		_roll_intent()
		_refresh_ui()
		return

	## Torso debuff: weakened torso reduces attack power by 1
	if int(opp_limbs["torso"]) <= 0:
		move = move.duplicate()
		move.res = maxi(1, int(move.res) - TORSO_ATTACK_PENALTY)
		_log("[color=#e8c45e]Weakened torso — attack power reduced by %d.[/color]" % TORSO_ATTACK_PENALTY)

	_log("They're coming with [b]%s[/b]..." % move.name)
	var reaction := await _offer_defense_reaction(move)
	if match_over:
		return
	_apply_opponent_attack(move, reaction)
	if match_over:
		return

	var did_submission := false
	if bool(move.get("submission", false)) and reaction != "reverse":
		var sub_limb: String = str(move.get("limb", ""))
		if sub_limb != "" and sub_limb in player_limbs and int(player_limbs[sub_limb]) <= 0:
			did_submission = true
			await _opponent_submission_hold(move, sub_limb)
			if match_over:
				return

	if not did_submission and player_state == STATE_GROUNDED and not match_over:
		await _opponent_try_pin("They drape an arm over you!", _opponent_follow_pin_quality())


func _end_match(player_won: bool, banner: String) -> void:
	match_over = true
	last_match_won = player_won
	if player_won:
		if banner == "submission":
			_log("[color=#7CFC9A][b]TAP OUT! SUBMISSION VICTORY![/b][/color]")
		else:
			_log("[color=#7CFC9A][b]THREE! PINFALL![/b][/color]")
		result_label.modulate = Color("7CFC9A")
	else:
		if banner == "submission":
			_log("[color=#ff8a8a][b]TAP OUT![/b] You submitted.[/color]")
		else:
			_log("[color=#ff8a8a][b]THREE![/b][/color] They steal it.")
		result_label.modulate = Color("ff8a8a")

	var rating: Dictionary = _compute_match_rating(player_won)
	last_match_stars = int(rating.stars)
	last_match_score = int(rating.score)
	var star_glyphs := ""
	for i in 5:
		star_glyphs += "★" if i < last_match_stars else "☆"
	rating_label.text = "%s  %d★ MATCH" % [star_glyphs, last_match_stars]
	rating_label.modulate = Color(1.0, 0.86, 0.42) if last_match_stars >= 4 else Color(0.95, 0.9, 0.8)
	rating_label.visible = true

	_log(
		"Match over — Heat peak %d · Near falls %d (%d× 2.9) · Turns %d"
		% [peak_heat, near_fall_count, close_near_fall_count, turns_elapsed]
	)
	_log("[color=#ffd36a][b]MATCH RATING: %s (%d★)[/b][/color] · Score %d" % [
		star_glyphs, last_match_stars, last_match_score])
	var breakdown: Array = rating.breakdown
	for line in breakdown:
		_log("[color=#c8b89a]%s[/color]" % str(line))

	result_label.text = banner
	result_label.visible = true
	_disable_input()
	if _career_match:
		CareerRun.record_match_end(
			player_won, last_match_stars, last_match_score, player_resilience, opp_moves_landed
		)
		if continue_button:
			continue_button.visible = true
			continue_button.disabled = false
			end_turn_button.visible = false
		_log("[color=#7ec8ff]Press CONTINUE to return to the circuit map.[/color]")


func _compute_match_rating(player_won: bool) -> Dictionary:
	var score := 0
	var breakdown: Array[String] = []

	var turn_pts := mini(10, turns_elapsed)
	score += turn_pts
	breakdown.append("Turns %d → +%d" % [turns_elapsed, turn_pts])
	if turns_elapsed < 4:
		score -= 8
		breakdown.append("Quick squash (<4 turns) → −8")

	var kick2 := maxi(0, near_fall_count - close_near_fall_count)
	if kick2 > 0:
		var pts := kick2 * 2
		score += pts
		breakdown.append("Near falls (2-count) ×%d → +%d" % [kick2, pts])
	if close_near_fall_count > 0:
		var pts29 := close_near_fall_count * 5
		score += pts29
		breakdown.append("Close near falls (2.9) ×%d → +%d" % [close_near_fall_count, pts29])

	if peak_heat > 0:
		score += peak_heat
		breakdown.append("Peak Heat %d → +%d" % [peak_heat, peak_heat])

	if sell_count > 0:
		var pts := sell_count * 2
		score += pts
		breakdown.append("Sells ×%d → +%d" % [sell_count, pts])
	if reversal_count > 0:
		var pts := reversal_count * 3
		score += pts
		breakdown.append("Reversals ×%d → +%d" % [reversal_count, pts])
	if hope_count > 0:
		var pts := hope_count * 1
		score += pts
		breakdown.append("Hope Spots ×%d → +%d" % [hope_count, pts])
	if signature_plays > 0:
		var pts := signature_plays * 3
		score += pts
		breakdown.append("Signatures ×%d → +%d" % [signature_plays, pts])
	if finisher_plays > 0:
		var pts := finisher_plays * 5
		score += pts
		breakdown.append("Finishers ×%d → +%d" % [finisher_plays, pts])
	if big_move_auto_covers > 0:
		var pts := big_move_auto_covers * 4
		score += pts
		breakdown.append("Sig/Fin auto-covers ×%d → +%d" % [big_move_auto_covers, pts])
	if big_move_kickouts > 0:
		var pts := big_move_kickouts * 6
		score += pts
		breakdown.append("Kickouts after big moves ×%d → +%d" % [big_move_kickouts, pts])
	if brink_holds > 0:
		var pts := brink_holds * 3
		score += pts
		breakdown.append("Brink holds (≥70%%) ×%d → +%d" % [brink_holds, pts])
	if clean_escapes > 0:
		var pts := clean_escapes * 3
		score += pts
		breakdown.append("Clean escapes ×%d → +%d" % [clean_escapes, pts])

	if player_won and turns_elapsed >= 6:
		score += 2
		breakdown.append("Earned finish (turn 6+) → +2")

	score = maxi(0, score)
	var stars := 1
	if score >= 55:
		stars = 5
	elif score >= 42:
		stars = 4
	elif score >= 28:
		stars = 3
	elif score >= 15:
		stars = 2
	else:
		stars = 1

	## Keep breakdown readable — top contributors only if long.
	if breakdown.size() > 6:
		breakdown = breakdown.slice(0, 6)
		breakdown.append("…")

	return {"stars": stars, "score": score, "breakdown": breakdown}


func _tag_label(tag: String) -> String:
	match tag:
		"strike":
			return "Strike"
		"setup":
			return "Setup"
		"impact":
			return "Impact"
		"ground":
			return "Ground"
		"pin":
			return "Pin"
		"taunt":
			return "Taunt"
		"rest":
			return "Rest"
		"signature":
			return "Sig"
		"finisher":
			return "Finisher"
		"sell":
			return "Sell"
		"take":
			return "Take"
		"reversal":
			return "Reverse"
		"hope":
			return "Hope"
		"submission":
			return "Submit"
		_:
			return tag.capitalize()


func _card_type_label(card: Dictionary) -> String:
	match str(card.tag):
		"strike":
			return "Strike"
		"setup":
			return "Setup"
		"impact":
			return "Grapple"
		"ground":
			return "Ground"
		"pin":
			return "Pin"
		"taunt":
			return "Taunt"
		"rest":
			return "Rest"
		"signature":
			return "Signature"
		"finisher":
			return "Finisher"
		"sell":
			return "Sell"
		"take":
			return "Take"
		"reversal":
			return "Reversal"
		"hope":
			return "Hope Spot"
		"submission":
			var bm := CardFactory.big_move_label(card)
			if bm != "":
				return "%s Sub" % bm
			return "Submission"
		_:
			return str(card.tag).capitalize()


func _card_cost_label(card: Dictionary) -> String:
	return str(int(card.cost))


func _card_effects_text(card: Dictionary) -> String:
	var tag := str(card.tag)
	var parts: Array[String] = []
	var req: Array = card.get("requires", [])
	if not req.is_empty():
		parts.append("Need %s" % _state_label(str(req[0])))
	match tag:
		"take":
			return "Take full damage"
		"sell":
			return "Extra damage · +%d Heat · Finale" % SELL_HEAT
		"reversal":
			return "Cancel attack · Counter %d · Finale" % REVERSAL_COUNTER_DAMAGE
		"hope":
			return "+15%% kickout this turn"
		"taunt":
			return "+2 Heat"
		"rest":
			return "+2 AP"
		"pin":
			parts.append("Quality %.0f%%" % (float(card.pin_quality) * 100.0))
			return " · ".join(parts)
		"signature":
			if int(card.res) > 0:
				parts.append("-%d HP" % int(card.res))
			parts.append("Costs %d Heat" % int(card.heat_cost))
		"finisher":
			if int(card.res) > 0:
				parts.append("-%d HP" % int(card.res))
			parts.append("Costs %d Heat" % int(card.heat_cost))
			if bool(card.get("pin_after", false)):
				parts.append("Auto cover")
		"submission":
			var limb_t: String = str(card.get("limb", ""))
			if limb_t != "":
				parts.append("Target: %s" % limb_t.capitalize())
			var sub_base: int = int(card.get("sub_base_pressure", 0))
			if sub_base > 0:
				parts.append("+%d pressure" % sub_base)
			parts.append("Hold if weak")
		_:
			if int(card.res) > 0:
				parts.append("-%d HP" % int(card.res))
			var pb := int(card.get("poise_break", 0))
			if pb > 0:
				parts.append("-%d Poise" % pb)
			var limb_t2: String = str(card.get("limb", ""))
			if limb_t2 != "":
				parts.append("-1 %s" % limb_t2.capitalize())
			var sets: String = str(card.get("sets", ""))
			if sets != "":
				parts.append("→ %s" % _state_label(sets))
	if bool(card.get("illegal", false)):
		parts.append("Illegal · ignore Poise")
	return " · ".join(parts)


func _populate_card_face(button: Button, card: Dictionary) -> void:
	button.text = ""
	for child in button.get_children():
		button.remove_child(child)
		child.queue_free()

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 6)
	margin.add_theme_constant_override("margin_right", 6)
	margin.add_theme_constant_override("margin_top", 5)
	margin.add_theme_constant_override("margin_bottom", 4)
	button.add_child(margin)

	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 2)
	margin.add_child(col)

	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(top)

	var name_lbl := Label.new()
	name_lbl.text = str(card.name)
	name_lbl.clip_text = true
	name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.add_theme_font_size_override("font_size", 14)
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(name_lbl)

	var cost_lbl := Label.new()
	cost_lbl.text = _card_cost_label(card)
	cost_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cost_lbl.add_theme_font_size_override("font_size", 15)
	cost_lbl.add_theme_color_override("font_color", Color(0.98, 0.86, 0.42))
	cost_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(cost_lbl)

	var type_lbl := Label.new()
	type_lbl.text = _card_type_label(card)
	type_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	type_lbl.add_theme_font_size_override("font_size", 13)
	type_lbl.add_theme_color_override("font_color", Color(0.78, 0.74, 0.68))
	type_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(type_lbl)

	var fx_lbl := Label.new()
	fx_lbl.text = _card_effects_text(card)
	fx_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fx_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fx_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fx_lbl.add_theme_font_size_override("font_size", 12)
	fx_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(fx_lbl)


func _make_hand_card(card: Dictionary, index: int, locked: bool) -> Button:
	var button := Button.new()
	button.custom_minimum_size = CARD_SIZE
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_populate_card_face(button, card)
	button.pressed.connect(func() -> void: _play_card(index))
	button.disabled = locked
	_style_hand_card(button, card, not locked)
	return button


func _flat_panel(bg: Color, border: Color, radius: int = 10, pad: int = 12) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad
	sb.content_margin_right = pad
	sb.content_margin_top = pad
	sb.content_margin_bottom = pad
	return sb


func _style_progress(bar: ProgressBar, fill: Color, bg: Color) -> void:
	var fill_sb := StyleBoxFlat.new()
	fill_sb.bg_color = fill
	fill_sb.set_corner_radius_all(6)
	var bg_sb := StyleBoxFlat.new()
	bg_sb.bg_color = bg
	bg_sb.set_corner_radius_all(6)
	bar.add_theme_stylebox_override("fill", fill_sb)
	bar.add_theme_stylebox_override("background", bg_sb)


func _style_button(btn: Button, bg: Color, border: Color, hover: Color) -> void:
	var normal := _flat_panel(bg, border, 8, 10)
	var hov := _flat_panel(hover, border, 8, 10)
	var dis := _flat_panel(Color(bg.r, bg.g, bg.b, 0.45), Color(border.r, border.g, border.b, 0.35), 8, 10)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", hov)
	btn.add_theme_stylebox_override("disabled", dis)
	btn.add_theme_color_override("font_color", Color(0.98, 0.94, 0.88))
	btn.add_theme_color_override("font_hover_color", Color(1, 1, 1))
	btn.add_theme_color_override("font_disabled_color", Color(0.55, 0.5, 0.45))


func _setup_ui_styles() -> void:
	var panel_bg := Color(0.14, 0.11, 0.09, 0.94)
	var panel_border := Color(0.45, 0.34, 0.2, 1)
	var gold := Color(0.78, 0.58, 0.22, 1)
	var intent_bg := Color(0.28, 0.12, 0.1, 0.95)
	var intent_border := Color(0.85, 0.35, 0.28, 1)

	opponent_panel.add_theme_stylebox_override("panel", _flat_panel(panel_bg, panel_border))
	player_panel.add_theme_stylebox_override("panel", _flat_panel(panel_bg, Color(0.25, 0.45, 0.42, 1)))
	commentary_panel.add_theme_stylebox_override(
		"panel", _flat_panel(Color(0.1, 0.09, 0.08, 0.9), Color(0.32, 0.28, 0.22, 1), 8, 10)
	)
	heat_block.add_theme_stylebox_override("panel", _flat_panel(Color(0.18, 0.13, 0.08, 0.95), gold, 8, 10))
	intent_panel.add_theme_stylebox_override("panel", _flat_panel(intent_bg, intent_border, 8, 10))
	draw_pile.add_theme_stylebox_override(
		"panel", _flat_panel(Color(0.12, 0.16, 0.22, 0.95), Color(0.4, 0.62, 0.82, 1), 10, 10)
	)
	discard_pile.add_theme_stylebox_override(
		"panel", _flat_panel(Color(0.2, 0.14, 0.08, 0.95), Color(0.85, 0.55, 0.28, 1), 10, 10)
	)
	defense_draw_pile.add_theme_stylebox_override(
		"panel", _flat_panel(Color(0.2, 0.1, 0.1, 0.95), Color(0.9, 0.45, 0.38, 1), 10, 10)
	)
	defense_discard_pile.add_theme_stylebox_override(
		"panel", _flat_panel(Color(0.22, 0.12, 0.08, 0.95), Color(0.95, 0.55, 0.35, 1), 10, 10)
	)
	defense_panel.add_theme_stylebox_override(
		"panel", _flat_panel(Color(0.16, 0.1, 0.09, 0.98), Color(0.9, 0.4, 0.32, 1), 12, 16)
	)
	timing_panel.add_theme_stylebox_override(
		"panel", _flat_panel(Color(0.12, 0.1, 0.08, 0.98), gold, 10, 14)
	)

	_style_progress(opp_hp_bar, Color(0.86, 0.32, 0.28), Color(0.22, 0.12, 0.1))
	_style_progress(player_hp_bar, Color(0.35, 0.72, 0.62), Color(0.12, 0.18, 0.16))
	_style_progress(heat_bar, Color(0.95, 0.72, 0.28), Color(0.22, 0.16, 0.08))
	_style_button(end_turn_button, Color(0.32, 0.22, 0.12), gold, Color(0.42, 0.3, 0.16))
	_style_button(timing_hit_button, Color(0.55, 0.18, 0.14), Color(0.95, 0.45, 0.35), Color(0.7, 0.25, 0.18))

	opp_hp_bar.max_value = opp_max_resilience
	player_hp_bar.max_value = player_max_resilience
	heat_bar.max_value = MAX_HEAT


func _card_tag_colors(tag: String) -> Dictionary:
	match tag:
		"setup":
			return {"bg": Color(0.16, 0.28, 0.38), "border": Color(0.45, 0.72, 0.92)}
		"impact", "ground", "strike":
			return {"bg": Color(0.32, 0.18, 0.1), "border": Color(0.92, 0.55, 0.32)}
		"pin":
			return {"bg": Color(0.12, 0.28, 0.18), "border": Color(0.45, 0.9, 0.55)}
		"taunt":
			return {"bg": Color(0.28, 0.16, 0.22), "border": Color(0.92, 0.55, 0.7)}
		"rest":
			return {"bg": Color(0.15, 0.22, 0.28), "border": Color(0.45, 0.75, 0.92)}
		"signature":
			return {"bg": Color(0.28, 0.22, 0.1), "border": Color(0.95, 0.78, 0.35)}
		"finisher":
			return {"bg": Color(0.35, 0.12, 0.1), "border": Color(0.95, 0.42, 0.32)}
		"sell":
			return {"bg": Color(0.28, 0.2, 0.1), "border": Color(0.95, 0.72, 0.35)}
		"take":
			return {"bg": Color(0.2, 0.18, 0.16), "border": Color(0.65, 0.58, 0.5)}
		"submission":
			return {"bg": Color(0.22, 0.14, 0.28), "border": Color(0.72, 0.45, 0.92)}
		"reversal", "hope":
			return {"bg": Color(0.14, 0.22, 0.24), "border": Color(0.45, 0.78, 0.78)}
		_:
			return {"bg": Color(0.18, 0.16, 0.14), "border": Color(0.55, 0.5, 0.42)}


func _style_hand_card(button: Button, card: Dictionary, playable: bool) -> void:
	var colors: Dictionary = _card_tag_colors(str(card.tag))
	var bg: Color = colors.bg
	var border: Color = colors.border
	if not playable:
		bg = Color(bg.r * 0.55, bg.g * 0.55, bg.b * 0.55, 0.75)
		border = Color(border.r, border.g, border.b, 0.35)
	var normal := _flat_panel(bg, border, 8, 6)
	var hover := _flat_panel(Color(bg.r + 0.08, bg.g + 0.08, bg.b + 0.08), border, 8, 6)
	var dis := _flat_panel(Color(bg.r, bg.g, bg.b, 0.45), Color(border.r, border.g, border.b, 0.35), 8, 6)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	button.add_theme_stylebox_override("disabled", dis)
	button.add_theme_color_override("font_color", Color(0.98, 0.94, 0.88))
	button.add_theme_color_override("font_hover_color", Color(1, 1, 1))
	button.add_theme_color_override("font_disabled_color", Color(0.55, 0.5, 0.45))
	button.custom_minimum_size = CARD_SIZE
	button.size = CARD_SIZE


func _ap_pips(amount: int) -> String:
	var out := ""
	for i in MAX_AP:
		out += "◆" if i < amount else "◇"
	return out


func _state_badge_color(state: String) -> Color:
	match state:
		STATE_GROUNDED:
			return Color(0.45, 0.92, 0.55)
		STATE_ADVANTAGE:
			return Color(1.0, 0.72, 0.35)
		STATE_DAZED:
			return Color(0.85, 0.7, 0.95)
		_:
			return Color(0.75, 0.72, 0.68)


func _refresh_ui() -> void:
	var hp_pct := roundi(_hp_pct(opp_resilience, opp_max_resilience) * 100.0)
	var ko := roundi(_base_kickout_from_hp(opp_resilience, opp_max_resilience) * 100.0)
	opp_resilience_label.text = "%d / %d" % [opp_resilience, opp_max_resilience]
	opp_hp_bar.max_value = opp_max_resilience
	opp_hp_bar.value = opp_resilience
	player_resilience_label.text = "%d / %d" % [player_resilience, player_max_resilience]
	player_hp_bar.max_value = player_max_resilience
	player_hp_bar.value = player_resilience
	opp_meta_label.text = "KO %d%% · Poise %s · Heat %d · %s" % [
		ko,
		_poise_label(),
		opp_heat,
		_limb_summary(),
	]
	opp_state_label.text = "%s · %s" % [opp_display_name.to_upper(), _state_label(opp_state).to_upper()]
	opp_state_label.modulate = _state_badge_color(opp_state)
	if submission_active:
		var filled := roundi(float(submission_pressure) / float(PRESSURE_TAP_OUT) * 20.0)
		var bar := ""
		for i in 20:
			bar += "█" if i < filled else "░"
		var your_ap := offensive_ap if _sub_player_attacking else _sub_defense_ap
		var role := "ATTACKING" if _sub_player_attacking else "DEFENDING"
		var pool := "Offensive" if _sub_player_attacking else "Hold DEF"
		var ap_info := "%s AP: %d" % [pool, your_ap]
		intent_label.text = "%s: %s [%s] %d/%d · %s · %s" % [
			submission_card_name.to_upper(), role, bar, submission_pressure, PRESSURE_TAP_OUT,
			ap_info, submission_limb.capitalize(),
		]
	else:
		intent_label.text = _intent_text().to_upper()

	var you_ko := roundi(_player_kickout_chance_raw() * 100.0)
	var bonus_txt := ""
	if player_kickout_bonus > 0.0:
		bonus_txt = " · Buff +%d%%" % roundi(player_kickout_bonus * 100.0)
	player_state_label.text = "%s · KO %d%%%s · %s" % [
		_state_label(player_state).to_upper(),
		you_ko,
		bonus_txt,
		_player_limb_summary(),
	]
	player_state_label.modulate = (
		Color(1.0, 0.55, 0.5) if player_state == STATE_GROUNDED else _state_badge_color(player_state)
	)

	if submission_active and not _sub_player_attacking:
		ap_label.text = "ATK %s · HOLD DEF %s" % [_ap_pips(offensive_ap), _ap_pips(_sub_defense_ap)]
	else:
		ap_label.text = "ATK %s · DEF %s" % [_ap_pips(offensive_ap), _ap_pips(defensive_ap)]

	heat_bar.value = heat
	heat_label.text = "%d / %d" % [heat, MAX_HEAT]
	heat_meta_label.text = "Sig %d · Fin %d · Peak %d" % [SIG_HEAT_COST, FINISHER_HEAT_COST, peak_heat]
	if heat >= FINISHER_HEAT_COST:
		heat_label.modulate = Color(1.0, 0.85, 0.35)
	elif heat >= SIG_HEAT_COST:
		heat_label.modulate = Color(0.75, 0.9, 1.0)
	else:
		heat_label.modulate = Color(0.95, 0.92, 0.85)

	if defense_open and not _pending_defense_move.is_empty():
		var m: Dictionary = _pending_defense_move
		chain_label.text = "INCOMING: %s (-%d HP%s) · DEF AP %d · Hope now · Sell/Reversal end window" % [
			m.name,
			m.res,
			" → Grounded" if m.ground else "",
			defensive_ap,
		]
		chain_label.modulate = Color(1.0, 0.65, 0.55)
		hand_title.text = "DEFENSE HAND"
		hand_title.modulate = Color(1.0, 0.72, 0.55)
	else:
		chain_label.text = "Setup → Advantage → Impact → Grounded → Pin   ·   Near falls: %d (%d× 2.9)" % [
			near_fall_count, close_near_fall_count
		]
		chain_label.modulate = Color(0.68, 0.62, 0.54)
		hand_title.text = "OFFENSE HAND"
		hand_title.modulate = Color(0.72, 0.66, 0.58)

	draw_pile_label.text = str(deck.size())
	discard_pile_label.text = str(discard.size())
	if discard.is_empty():
		discard_top_label.text = "empty"
		discard_top_label.modulate = Color(0.55, 0.5, 0.45)
	else:
		discard_top_label.text = str(discard.back().name)
		discard_top_label.modulate = Color(1.0, 0.78, 0.42)

	defense_draw_pile_label.text = str(defense_deck.size())
	defense_discard_pile_label.text = str(defense_discard.size())
	if defense_discard.is_empty():
		defense_discard_top_label.text = "empty"
		defense_discard_top_label.modulate = Color(0.55, 0.5, 0.45)
	else:
		defense_discard_top_label.text = str(defense_discard.back().name)
		defense_discard_top_label.modulate = Color(1.0, 0.7, 0.5)

	if submission_active:
		end_turn_button.text = "HOLD"
		end_turn_button.disabled = true
	elif defense_open:
		end_turn_button.text = "END DEFENSE"
		end_turn_button.disabled = match_over or _ui_busy
	else:
		end_turn_button.text = "END TURN"
		end_turn_button.disabled = match_over or pin_in_progress or _ui_busy

	if submission_active:
		return

	_clear_hand_buttons()
	for i in hand.size():
		var card: Dictionary = hand[i]
		var locked := (
			match_over
			or pin_in_progress
			or (_ui_busy and not defense_open)
			or not _can_play_card(card)
		)
		## Defense window: only lock while trim/deal anim is running.
		if defense_open and _ui_busy:
			locked = true
		var button := _make_hand_card(card, i, locked)
		if _hide_hand_for_anim:
			button.modulate.a = 0.0
		hand_box.add_child(button)
	_center_hand_row()


func _center_hand_row() -> void:
	## Center cards in the hand strip (and allow scroll if they overflow).
	hand_box.alignment = BoxContainer.ALIGNMENT_CENTER
	var need := 0.0
	for child in hand_box.get_children():
		need += (child as Control).custom_minimum_size.x
	need += float(hand_box.get_theme_constant("separation")) * maxf(0.0, float(hand_box.get_child_count() - 1))
	var avail := hand_scroll.size.x if hand_scroll.size.x > 1.0 else need
	hand_box.custom_minimum_size = Vector2(maxf(need, avail), CARD_SIZE.y)


func _clear_hand_buttons() -> void:
	for child in hand_box.get_children():
		hand_box.remove_child(child)
		child.queue_free()


func _pile_center(pile: Control) -> Vector2:
	return pile.get_global_rect().get_center()


func _spawn_card_ghost(card: Dictionary) -> Button:
	var ghost := Button.new()
	ghost.custom_minimum_size = CARD_SIZE
	ghost.size = CARD_SIZE
	ghost.disabled = true
	ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_populate_card_face(ghost, card)
	_style_hand_card(ghost, card, true)
	ghost.pivot_offset = ghost.size * 0.5
	add_child(ghost)
	return ghost


func _animate_card_to_discard(hand_index: int, card: Dictionary) -> void:
	var from := _pile_center(hand_box)
	if hand_index >= 0 and hand_index < hand_box.get_child_count():
		var btn := hand_box.get_child(hand_index) as Control
		from = btn.get_global_rect().get_center()
		btn.modulate.a = 0.0
	var ghost := _spawn_card_ghost(card)
	ghost.global_position = from - ghost.size * 0.5
	var to := _pile_center(defense_discard_pile if defense_open else discard_pile)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(ghost, "global_position", to - ghost.size * 0.5, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_property(ghost, "scale", Vector2(0.55, 0.55), 0.22)
	tw.tween_property(ghost, "modulate:a", 0.25, 0.22)
	await tw.finished
	ghost.queue_free()
	## Nudge discard count visually mid-flight feel.
	var bump := 0 if bool(card.get("ephemeral", false)) else 1
	if defense_open:
		defense_discard_pile_label.text = str(defense_discard.size() + bump)
	else:
		discard_pile_label.text = str(discard.size() + bump)


func _animate_card_from_pile(hand_index: int, card: Dictionary, from_draw: bool) -> void:
	await get_tree().process_frame
	if hand_index < 0 or hand_index >= hand_box.get_child_count():
		return
	var btn := hand_box.get_child(hand_index) as Control
	btn.modulate.a = 0.0
	btn.pivot_offset = btn.size * 0.5
	btn.scale = Vector2(0.65, 0.65)
	var from_pile: Control = draw_pile
	if from_draw:
		from_pile = defense_draw_pile if defense_open else draw_pile
	else:
		from_pile = defense_discard_pile if defense_open else discard_pile
	var from := _pile_center(from_pile)
	if not from_draw:
		## Take the Hit slides in from above the hand.
		from = hand_box.get_global_rect().get_center() + Vector2(0, -80)
	var to := btn.get_global_rect().get_center()
	var ghost := _spawn_card_ghost(card)
	ghost.global_position = from - ghost.size * 0.5
	ghost.scale = Vector2(0.7, 0.7)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(ghost, "global_position", to - ghost.size * 0.5, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(ghost, "scale", Vector2.ONE, 0.2)
	await tw.finished
	ghost.queue_free()
	var tw2 := create_tween().set_parallel(true)
	tw2.tween_property(btn, "modulate:a", 1.0, 0.1)
	tw2.tween_property(btn, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tw2.finished


func _animate_draw_into_hand() -> void:
	## Lightweight fade/scale-in so we never leave the UI locked on a stuck tween.
	if hand.is_empty() or hand_box.get_child_count() == 0:
		return
	await get_tree().process_frame
	_center_hand_row()
	await get_tree().process_frame
	for child in hand_box.get_children():
		var btn := child as Control
		btn.modulate.a = 0.0
		btn.pivot_offset = btn.size * 0.5
		btn.scale = Vector2(0.85, 0.85)
	for i in hand_box.get_child_count():
		var btn2 := hand_box.get_child(i) as Control
		var tw := create_tween().set_parallel(true)
		tw.tween_property(btn2, "modulate:a", 1.0, 0.1)
		tw.tween_property(btn2, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		await get_tree().create_timer(0.035).timeout
	await get_tree().create_timer(0.12).timeout


func _disable_input() -> void:
	end_turn_button.disabled = true
	_clear_hand_buttons()
	## Career continue stays usable after match end.
	if continue_button and _career_match and match_over:
		continue_button.visible = true
		continue_button.disabled = false
		end_turn_button.visible = false


func _log(msg: String) -> void:
	log_box.append_text(msg + "\n")


func _shuffle(arr: Array[Dictionary]) -> void:
	arr.shuffle()
