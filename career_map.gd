extends Control
## Act 1 Independent Circuit — weekly booking calendar + show card.

@onready var title_label: Label = %TitleLabel
@onready var subtitle_label: Label = %SubtitleLabel
@onready var cash_label: Label = %CashLabel
@onready var hp_label: Label = %HpLabel
@onready var align_label: Label = %AlignLabel
@onready var rivalry_label: Label = %RivalryLabel
@onready var status_label: Label = %StatusLabel
@onready var path_title: Label = %PathTitle
@onready var map_board: Control = %MapBoard
@onready var overlay: Control = %Overlay
@onready var overlay_panel: PanelContainer = %OverlayPanel
@onready var overlay_title: Label = %OverlayTitle
@onready var overlay_body: RichTextLabel = %OverlayBody
@onready var overlay_actions: VBoxContainer = %OverlayActions
@onready var clear_banner: Label = %ClearBanner

var _inspect_popup: PopupPanel
var _inspect_body: RichTextLabel
var _crowd_label: Label
var _rank_label: Label


func _ready() -> void:
	if not CareerRun.active:
		CareerRun.start_new_run()
	overlay.visible = false
	clear_banner.visible = CareerRun.act1_cleared
	path_title.text = "THIS WEEK'S BOOKINGS — pick a show or prep day"
	_ensure_meter_labels()
	_refresh_hud()
	if CareerRun.awaiting_rewards:
		_show_rewards()
	elif CareerRun.awaiting_coach_scene:
		_show_coach_cutscene()
	elif CareerRun.has_pending_placement():
		_show_big_move_placement()
	elif CareerRun.awaiting_promo and not CareerRun.pending_promo.is_empty():
		_show_promo(CareerRun.pending_promo)
	else:
		_rebuild_calendar()
	_add_menu_button()


func _ensure_meter_labels() -> void:
	var hud: Node = cash_label.get_parent()
	if hud == null:
		return
	if hud.has_node("CrowdLabel"):
		_crowd_label = hud.get_node("CrowdLabel") as Label
	else:
		_crowd_label = Label.new()
		_crowd_label.name = "CrowdLabel"
		_crowd_label.add_theme_font_size_override("font_size", 15)
		_crowd_label.add_theme_color_override("font_color", Color(0.95, 0.75, 0.45))
		hud.add_child(_crowd_label)
		hud.move_child(_crowd_label, mini(4, hud.get_child_count() - 1))
	if hud.has_node("RankLabel"):
		_rank_label = hud.get_node("RankLabel") as Label
	else:
		_rank_label = Label.new()
		_rank_label.name = "RankLabel"
		_rank_label.add_theme_font_size_override("font_size", 15)
		_rank_label.add_theme_color_override("font_color", Color(0.7, 0.85, 1.0))
		hud.add_child(_rank_label)
		hud.move_child(_rank_label, mini(5, hud.get_child_count() - 1))


func _add_menu_button() -> void:
	if has_node("Margin/VBox/HudRow/MenuButton"):
		return
	var btn := Button.new()
	btn.name = "MenuButton"
	btn.text = "MENU"
	btn.custom_minimum_size = Vector2(90, 32)
	btn.pressed.connect(func() -> void:
		get_tree().change_scene_to_file("res://main_menu.tscn")
	)
	var hud: Node = cash_label.get_parent()
	if hud:
		hud.add_child(btn)
		hud.move_child(btn, 0)


func _refresh_hud() -> void:
	var route: Dictionary = CareerRun.route
	title_label.text = str(route.get("title", "SINGLES CIRCUIT"))
	subtitle_label.text = "Week %d  ·  %s" % [CareerRun.week_index, str(route.get("subtitle", ""))]
	cash_label.text = "$%d" % CareerRun.cash
	hp_label.text = "HP %d/%d" % [CareerRun.player_hp, CareerRun.player_max_hp]
	align_label.text = "%s (%+d)" % [CareerRun.alignment_label(), CareerRun.alignment]
	rivalry_label.text = "Rivalry %d%%" % CareerRun.rivalry
	if _crowd_label:
		_crowd_label.text = "Crowd %d · %s" % [CareerRun.crowd, CareerRun.crowd_label()]
	if _rank_label:
		_rank_label.text = "Rank %d · %s" % [CareerRun.contender_rank, CareerRun.rank_label()]
	clear_banner.visible = CareerRun.act1_cleared
	if CareerRun.act1_cleared:
		status_label.text = "Regional Champion — Act 2 locked"
	elif CareerRun.title_eligible():
		status_label.text = "Title shot available — Crowd + #1 Contender unlocked"
	elif CareerRun.contender_eligible():
		status_label.text = "#1 Contender match available — beat the Gatekeeper"
	elif CareerRun.pending_ambush or CareerRun.rivalry >= 100:
		status_label.text = "Rival heat is boiling — ambush week"
	else:
		var need_c: int = int(route.get("crowd_title_need", 70))
		var need_r: int = int(route.get("rank_contender_need", 40))
		status_label.text = "Chase Crowd %d+ and Rank %d for contendership / title" % [need_c, need_r]


func _rebuild_calendar() -> void:
	for c in map_board.get_children():
		map_board.remove_child(c)
		c.queue_free()
	if map_board.has_method("set_graph"):
		map_board.call("set_graph", [], {})

	map_board.custom_minimum_size = Vector2(720, 480)
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.add_theme_constant_override("separation", 10)
	map_board.add_child(col)

	var week_hdr := Label.new()
	week_hdr.text = "WEEK %d — choose one booking" % CareerRun.week_index
	week_hdr.add_theme_font_size_override("font_size", 18)
	week_hdr.add_theme_color_override("font_color", Color(0.98, 0.86, 0.42))
	col.add_child(week_hdr)

	if CareerRun.week_offers.is_empty():
		CareerRun.refresh_week_offers()

	for offer in CareerRun.week_offers:
		var o: Dictionary = offer
		var btn := _make_offer_button(o)
		btn.pressed.connect(_on_offer_pressed.bind(str(o.get("id", ""))))
		col.add_child(btn)

	_refresh_hud()


func _make_offer_button(offer: Dictionary) -> Button:
	var kind := str(offer.get("kind", ""))
	var type_s := str(offer.get("type", ""))
	var name_s := str(offer.get("name", "Booking"))
	var desc := str(offer.get("desc", ""))
	var line2 := ""
	if kind == "show":
		var billing := str(offer.get("billing", "")).capitalize()
		var opp: Dictionary = offer.get("opponent", {})
		var promo := " · Promo after" if bool(offer.get("promo_after", false)) else ""
		line2 = "%s  ·  %s vs %s%s" % [billing, type_s.capitalize(), str(opp.get("name", "?")), promo]
	else:
		line2 = "Prep day · %s" % type_s.capitalize()

	var btn := Button.new()
	btn.focus_mode = Control.FOCUS_NONE
	btn.text = "%s\n%s\n%s" % [name_s, line2, desc]
	btn.custom_minimum_size = Vector2(680, 88)
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_style_offer_button(btn, kind, type_s)
	return btn


func _style_offer_button(btn: Button, kind: String, type_s: String) -> void:
	var bg := Color(0.16, 0.14, 0.11)
	var border := Color(0.78, 0.58, 0.22)
	if kind == "prep":
		bg = Color(0.12, 0.16, 0.18)
		border = Color(0.45, 0.75, 0.85)
	else:
		match type_s:
			"marquee", "boss":
				bg = Color(0.26, 0.18, 0.08)
				border = Color(1.0, 0.82, 0.35)
			"contender":
				bg = Color(0.18, 0.16, 0.28)
				border = Color(0.75, 0.65, 1.0)
			"ambush":
				bg = Color(0.28, 0.1, 0.1)
				border = Color(0.95, 0.4, 0.35)
			_:
				bg = Color(0.14, 0.18, 0.14)
				border = Color(0.5, 0.85, 0.55)
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	var hov := sb.duplicate()
	hov.bg_color = Color(mini(1.0, bg.r + 0.08), mini(1.0, bg.g + 0.08), mini(1.0, bg.b + 0.08))
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", hov)
	btn.add_theme_color_override("font_color", Color(0.96, 0.92, 0.86))
	btn.add_theme_font_size_override("font_size", 13)


func _on_offer_pressed(offer_id: String) -> void:
	var offer := CareerRun.get_offer(offer_id)
	if offer.is_empty():
		return
	if str(offer.get("kind", "")) == "prep":
		match str(offer.get("type", "")):
			"gym":
				_show_gym(offer)
			"shop":
				_show_shop(offer)
			_:
				CareerRun.complete_prep_offer(offer)
				_rebuild_calendar()
	else:
		_show_show_card(offer)


func _show_show_card(offer: Dictionary) -> void:
	var opp: Dictionary = offer.get("opponent", {})
	var body := "%s\n\n" % str(offer.get("desc", ""))
	body += "[b]YOUR SPOT:[/b] %s\n" % str(offer.get("billing", "")).capitalize()
	body += "[b]MATCH:[/b] vs %s (%s)\n\n" % [str(opp.get("name", "?")), str(offer.get("type", "")).capitalize()]
	body += "[b]TONIGHT'S CARD[/b]\n"
	var card: Array = offer.get("card", [])
	for bout in card:
		var b: Dictionary = bout
		var slot := str(b.get("slot", "")).capitalize()
		var label := str(b.get("label", ""))
		if bool(b.get("you", false)):
			body += "→ [color=#ffd36a]%s — %s[/color]\n" % [slot, label]
		else:
			body += "· %s — %s\n" % [slot, label]
	if bool(offer.get("promo_after", false)):
		body += "\n[color=#7ec8ff]Promo booked after your match.[/color]"
	else:
		body += "\nNo promo booked after this match."
	if not CareerRun.is_number_one and str(offer.get("type", "")) != "contender":
		body += "\n\nCrowd %d · Rank %d (need %d Crowd + #1 for title)" % [
			CareerRun.crowd, CareerRun.contender_rank, int(CareerRun.route.get("crowd_title_need", 70))
		]
	_show_overlay(str(offer.get("name", "Show")), body)
	_add_action("Enter the ring", func() -> void:
		CareerRun.launch_match_for_offer(offer)
	)
	_add_action("Back to calendar", func() -> void:
		_close_overlay()
	)


func _clear_overlay_actions() -> void:
	for c in overlay_actions.get_children():
		overlay_actions.remove_child(c)
		c.queue_free()


func _show_overlay(title: String, body: String) -> void:
	overlay.visible = true
	overlay_title.text = title
	overlay_body.text = body
	_clear_overlay_actions()


func _add_action(label: String, cb: Callable) -> void:
	var btn := Button.new()
	btn.text = label
	btn.custom_minimum_size = Vector2(0, 40)
	btn.pressed.connect(cb)
	overlay_actions.add_child(btn)


func _close_overlay() -> void:
	_hide_card_inspect_popup()
	overlay.visible = false
	_clear_overlay_actions()
	if CareerRun.awaiting_coach_scene:
		_show_coach_cutscene()
	elif CareerRun.has_pending_placement():
		_show_big_move_placement()
	elif CareerRun.awaiting_promo and not CareerRun.pending_promo.is_empty():
		_show_promo(CareerRun.pending_promo)
	else:
		_rebuild_calendar()


func _show_coach_cutscene() -> void:
	var body := (
		"[b]DOJO — Your Coach[/b]\n\n"
		+ "\"Kid… listen up.\n\n"
		+ "Crowd's finally chanting your name. That means something in this business.\n\n"
		+ "You're cleared for a [color=#ffd36a]Signature[/color] and a [color=#ffd36a]Finisher[/color]. "
		+ "Dojo Diving Elbow when you need the pop. Lion's Finish when it's time to go home.\n\n"
		+ "Rules of the road: no more than [b]%d signatures[/b] and [b]%d finishers[/b] in the bag. "
		+ "Submissions can be Signature or Finisher category — they use those slots.\n\n"
		+ "Earn 'em. Place 'em. Make the people care.\""
		% [CareerRun.MAX_SIGNATURES, CareerRun.MAX_FINISHERS]
	)
	_show_overlay("COACH", body)
	_add_action("I won't waste them", func() -> void:
		CareerRun.begin_archetype_unlock_from_coach()
		_hide_card_inspect_popup()
		overlay.visible = false
		_clear_overlay_actions()
		_show_big_move_placement()
	)


func _show_big_move_placement() -> void:
	var card := CareerRun.current_placement_card()
	if card.is_empty():
		_rebuild_calendar()
		return
	var is_sig := CardFactory.is_signature_card(card)
	var kind := "Signature" if is_sig else "Finisher"
	if str(card.get("tag", "")) == "submission":
		kind = "%s Submission" % kind
	var owned: Array[Dictionary] = CareerRun.signature_cards() if is_sig else CareerRun.finisher_cards()
	var cap := CareerRun.MAX_SIGNATURES if is_sig else CareerRun.MAX_FINISHERS
	var body := "Place [b]%s[/b] (%s)\n%s\n\n" % [
		str(card.name), kind, CardFactory.describe_card(card).replace(str(card.name), "").strip_edges()
	]
	body += "[b]Your %ss (%d / %d)[/b]\nClick a card to replace it, or an empty slot to add.\n" % [
		kind, owned.size(), cap
	]
	_show_overlay("BIG MOVE SLOT", body)

	## Map owned cards to offense_deck indices for replace.
	for i in CareerRun.offense_deck.size():
		var c: Dictionary = CareerRun.offense_deck[i]
		var match_slot := (is_sig and CardFactory.is_signature_card(c)) or ((not is_sig) and CardFactory.is_finisher_card(c))
		if not match_slot:
			continue
		var idx := i
		var label := "Replace: %s" % str(c.name)
		_add_hover_inspect_action(label, CardFactory.describe_card(c), func() -> void:
			if CareerRun.place_big_move_replace(idx):
				status_label.text = "Replaced with %s." % str(card.name)
				_after_placement_step()
			else:
				status_label.text = "Can't replace that slot."
		)

	if owned.size() < cap:
		_add_action("+ Empty slot — add %s" % str(card.name), func() -> void:
			if CareerRun.place_big_move_in_empty():
				status_label.text = "Added %s." % str(card.name)
				_after_placement_step()
			else:
				status_label.text = "No empty slots left."
		)
	else:
		body += "\n[color=#e8c45e]Slots full — you must replace one.[/color]"
		overlay_body.text = body

	_add_action("Skip this card", func() -> void:
		CareerRun.skip_pending_placement()
		status_label.text = "Skipped %s." % str(card.name)
		_after_placement_step()
	)


func _after_placement_step() -> void:
	_hide_card_inspect_popup()
	overlay.visible = false
	_clear_overlay_actions()
	if CareerRun.has_pending_placement():
		_show_big_move_placement()
	elif CareerRun.awaiting_promo and not CareerRun.pending_promo.is_empty():
		_show_promo(CareerRun.pending_promo)
	else:
		_rebuild_calendar()


func _show_promo(node: Dictionary) -> void:
	_show_overlay(str(node.name), str(node.desc) + "\n\nPick your angle:")
	var choices: Array = node.get("choices", [])
	for ch in choices:
		var choice: Dictionary = ch
		var crowd_bit := ""
		if choice.has("crowd"):
			crowd_bit = " · Crowd %+d" % int(choice.crowd)
		var txt := "%s  (Align %+d · $%d%s)" % [
			str(choice.label), int(choice.get("align", 0)), int(choice.get("cash", 0)), crowd_bit
		]
		_add_action(txt, func() -> void:
			CareerRun.apply_promo_choice(choice)
			CareerRun.finish_promo()
			_hide_card_inspect_popup()
			overlay.visible = false
			_clear_overlay_actions()
			if CareerRun.last_unlock_message != "":
				status_label.text = CareerRun.last_unlock_message.replace("[b]", "").replace("[/b]", "")
				CareerRun.last_unlock_message = ""
			_rebuild_calendar()
		)


func _show_gym(node: Dictionary) -> void:
	_show_overlay(str(node.name), str(node.desc) + "\n\nChoose one:")
	_add_action("Rest — heal 30% of missing HP", func() -> void:
		var g := CareerRun.heal_missing_pct(0.30)
		status_label.text = "Rested. +%d HP." % g
		CareerRun.complete_prep_offer(node)
		_close_overlay()
	)
	_add_action("Conditioning — +1 max HP to a limb (Legs)", func() -> void:
		CareerRun.limb_max_bonus["legs"] = int(CareerRun.limb_max_bonus.get("legs", 0)) + 1
		status_label.text = "Legs conditioned (+1 max)."
		CareerRun.complete_prep_offer(node)
		_close_overlay()
	)
	_add_action("Polish a card — open polish menu", func() -> void:
		_show_polish(node)
	)


func _show_polish(node: Dictionary) -> void:
	_show_overlay("Polish a Card", "Pick an offense card to upgrade (cost−1).")
	for i in CareerRun.offense_deck.size():
		var c: Dictionary = CareerRun.offense_deck[i]
		var idx := i
		_add_action("%s — cheaper cost" % str(c.name), func() -> void:
			CareerRun.polish_card(true, idx, "cost")
			CareerRun.complete_prep_offer(node)
			_close_overlay()
		)
		if idx >= 8:
			break
	_add_action("Cancel", func() -> void: _show_gym(node))


func _show_shop(node: Dictionary) -> void:
	var mult := CareerRun.shop_price_mult()
	_show_overlay(
		str(node.name),
		"%s\nPrices ×%.2f (%s)\nCash: $%d%s" % [
			str(node.desc),
			mult,
			CareerRun.alignment_label(),
			CareerRun.cash,
			"\n[color=#ffd36a]Crowd 30+ — signature & finisher stock unlocked.[/color]" if CareerRun.crowd >= 30 else "\nReach Crowd 30 to unlock signature/finisher shop stock.",
		]
	)
	var offers := CardPool.shop_offerings(CareerRun.alignment, CareerRun.crowd)
	for card in offers:
		var c: Dictionary = card
		var base := 30 if str(c.get("rarity", "common")) == "rare" else 18
		if bool(c.get("illegal", false)):
			base = 28
		var price := int(round(float(base) * mult))
		var rare := " [RARE]" if str(c.get("rarity", "")) == "rare" else ""
		var illegal := " [ILLEGAL]" if bool(c.get("illegal", false)) else ""
		_add_hover_inspect_action(
			"Buy %s%s%s ($%d)" % [str(c.name), rare, illegal, price],
			CardFactory.describe_card(c),
			func() -> void:
				if CareerRun.buy_card(c, base):
					status_label.text = "Bought %s." % str(c.name)
					_hide_card_inspect_popup()
					if CareerRun.has_pending_placement():
						overlay.visible = false
						_clear_overlay_actions()
						_show_big_move_placement()
					else:
						_show_shop(node)
				else:
					status_label.text = "Not enough cash."
		)
	_add_action("Recovery kit — heal 40%% missing ($%d)" % int(round(25.0 * mult)), func() -> void:
		if CareerRun.buy_recovery(25):
			status_label.text = "Recovered."
			_show_shop(node)
		else:
			status_label.text = "Not enough cash."
	)
	if not CareerRun.has_manager:
		_add_action("Hire Manager (+$ after wins) ($%d)" % int(round(60.0 * mult)), func() -> void:
			if CareerRun.hire_manager(60):
				status_label.text = "Manager hired."
				_show_shop(node)
			else:
				status_label.text = "Not enough cash."
		)
	if CareerRun.offense_deck.size() > 8:
		_add_action("Thin deck — remove a Knife-Edge Chop (free)", func() -> void:
			for i in CareerRun.offense_deck.size():
				if str(CareerRun.offense_deck[i].name) == "Knife-Edge Chop":
					CareerRun.remove_offense_at(i)
					status_label.text = "Removed Knife-Edge Chop."
					break
			_show_shop(node)
		)
	_add_action("Leave shop", func() -> void:
		CareerRun.complete_prep_offer(node)
		_close_overlay()
	)


func _show_rewards() -> void:
	var res: Dictionary = CareerRun.last_result
	var won := bool(res.get("won", false))
	var title := "MATCH REWARD" if won else "YOU LOST"
	var body := "Cash +$%d\n" % CareerRun.reward_cash
	if CareerRun.last_crowd_delta != 0 or CareerRun.last_rank_delta != 0:
		body += "Crowd %+d → %d · Rank %+d → %d\n" % [
			CareerRun.last_crowd_delta, CareerRun.crowd,
			CareerRun.last_rank_delta, CareerRun.contender_rank,
		]
	if CareerRun.last_unlock_message != "":
		body += "\n[color=#ffd36a]%s[/color]\n" % CareerRun.last_unlock_message
		CareerRun.last_unlock_message = ""
	if CareerRun.is_number_one:
		body += "Status: [b]#1 CONTENDER[/b]\n"
	match CareerRun.reward_special:
		"belt":
			body += "\n[b]YOU ARE THE REGIONAL CHAMPION![/b]\nAct 2 is locked for now.\n"
		"number_one":
			body += "\n[b]You are the #1 Contender![/b]\nGet Crowd to %d for the title shot.\n" % int(CareerRun.route.get("crowd_title_need", 70))
		"rivalry_perk":
			body += "\nRivalry Perk unlocked: +$ after wins.\n"
		"rare_perk":
			body += "\nRare steal + Marquee Aura perk.\n"
		"rare":
			body += "\nMarquee steal — pick one move they used on you.\n"
		"loss":
			body += "\nNo card draft. Book a Gym or Shop next week.\n"
	if CareerRun.awaiting_promo:
		body += "\n[color=#7ec8ff]Promo is booked after this — mic time next.[/color]\n"
	if CareerRun.reward_draft.is_empty():
		if won:
			body += "\nThey didn't land any stealable moves. Continue when ready."
		else:
			body += "\nContinue when ready."
		_show_overlay(title, body)
		_add_action("Continue", func() -> void:
			CareerRun.finish_rewards()
			_hide_card_inspect_popup()
			overlay.visible = false
			_clear_overlay_actions()
			if CareerRun.awaiting_coach_scene:
				_show_coach_cutscene()
			elif CareerRun.has_pending_placement():
				_show_big_move_placement()
			elif CareerRun.awaiting_promo and not CareerRun.pending_promo.is_empty():
				_show_promo(CareerRun.pending_promo)
			else:
				_rebuild_calendar()
		)
		return
	body += "\nSteal a move they used on you.\n[i]Hover[/i] a card for details — click to take it."
	_show_overlay(title, body)
	for i in CareerRun.reward_draft.size():
		var c: Dictionary = CareerRun.reward_draft[i]
		var idx := i
		var rare := " [RARE]" if str(c.get("rarity", "")) == "rare" else ""
		var illegal := " [ILLEGAL]" if bool(c.get("illegal", false)) else ""
		var bonus := " [BONUS]" if bool(c.get("reward_bonus", false)) else ""
		var label := "%s%s%s%s" % [str(c.name), rare, illegal, bonus]
		_add_hover_inspect_action(
			label,
			CardFactory.describe_card(c),
			func() -> void:
				CareerRun.pick_reward_card(idx)
				_hide_card_inspect_popup()
				overlay.visible = false
				_clear_overlay_actions()
				if CareerRun.has_pending_placement():
					_show_big_move_placement()
				elif CareerRun.awaiting_coach_scene:
					_show_coach_cutscene()
				elif CareerRun.awaiting_promo and not CareerRun.pending_promo.is_empty():
					_show_promo(CareerRun.pending_promo)
				else:
					_rebuild_calendar()
		)
	_add_action("Skip card", func() -> void:
		CareerRun.finish_rewards()
		_hide_card_inspect_popup()
		overlay.visible = false
		_clear_overlay_actions()
		if CareerRun.awaiting_coach_scene:
			_show_coach_cutscene()
		elif CareerRun.has_pending_placement():
			_show_big_move_placement()
		elif CareerRun.awaiting_promo and not CareerRun.pending_promo.is_empty():
			_show_promo(CareerRun.pending_promo)
		else:
			_rebuild_calendar()
	)


func _ensure_inspect_popup() -> void:
	if _inspect_popup != null and is_instance_valid(_inspect_popup):
		return
	_inspect_popup = PopupPanel.new()
	_inspect_popup.name = "CardInspectPopup"
	_inspect_popup.unresizable = true
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	_inspect_popup.add_child(margin)
	_inspect_body = RichTextLabel.new()
	_inspect_body.bbcode_enabled = true
	_inspect_body.fit_content = true
	_inspect_body.scroll_active = false
	_inspect_body.custom_minimum_size = Vector2(280, 0)
	_inspect_body.add_theme_font_size_override("normal_font_size", 14)
	margin.add_child(_inspect_body)
	add_child(_inspect_popup)


func _show_card_inspect_popup(detail: String, anchor: Control) -> void:
	_ensure_inspect_popup()
	_inspect_body.text = detail
	var rect := anchor.get_global_rect()
	var vp := get_viewport_rect().size
	var approx := Vector2(300, 220)
	var pos := Vector2(rect.position.x + rect.size.x + 8.0, rect.position.y)
	if pos.x + approx.x > vp.x:
		pos.x = rect.position.x - approx.x - 8.0
	if pos.y + approx.y > vp.y:
		pos.y = maxf(8.0, vp.y - approx.y - 8.0)
	_inspect_popup.popup(Rect2i(Vector2i(pos), Vector2i(approx)))
	var sz := _inspect_popup.get_contents_minimum_size()
	if sz.x < 200:
		sz.x = 300
	if sz.y < 80:
		sz.y = 160
	if pos.x + sz.x > vp.x:
		pos.x = rect.position.x - sz.x - 8.0
	if pos.y + sz.y > vp.y:
		pos.y = maxf(8.0, vp.y - sz.y - 8.0)
	_inspect_popup.position = Vector2i(pos)
	_inspect_popup.size = Vector2i(maxi(280, int(sz.x)), int(sz.y) + 8)


func _hide_card_inspect_popup() -> void:
	if _inspect_popup != null and is_instance_valid(_inspect_popup):
		_inspect_popup.hide()


func _add_hover_inspect_action(label: String, detail: String, on_take: Callable) -> void:
	var btn := Button.new()
	btn.text = label
	btn.custom_minimum_size = Vector2(0, 40)
	btn.mouse_entered.connect(func() -> void:
		_show_card_inspect_popup(detail, btn)
	)
	btn.mouse_exited.connect(func() -> void:
		_hide_card_inspect_popup()
	)
	btn.pressed.connect(func() -> void:
		_hide_card_inspect_popup()
		on_take.call()
	)
	overlay_actions.add_child(btn)
