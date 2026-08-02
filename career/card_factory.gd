extends RefCounted
class_name CardFactory
## Shared card Dictionary factory used by match + career.


static func make(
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
	sub_base_pressure: int = 0,
	illegal: bool = false,
	rarity: String = "common",
	big_move: String = ""
) -> Dictionary:
	## big_move: "" | "signature" | "finisher" — submissions can be either.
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
		"illegal": illegal,
		"rarity": rarity,
		"big_move": big_move,
	}


static func duplicate_card(card: Dictionary) -> Dictionary:
	return card.duplicate(true)


static func starter_offense() -> Array[Dictionary]:
	## 12-card Young Lion engine (~2.4 turns per cycle at draw 5).
	## Flow: strikes/setups → impacts → ground → pin/sub. No sig/finisher yet.
	const ADV := "advantage"
	const GRD := "grounded"
	var out: Array[Dictionary] = [
		## Strikes / setups (position & poise)
		make("Knife-Edge Chop", 1, 2, "strike", [], "", 0, 0.0, false, false, 1, "torso"),
		make("Knife-Edge Chop", 1, 2, "strike", [], "", 0, 0.0, false, false, 1, "torso"),
		make("Dropkick", 1, 3, "strike", [], "", 0, 0.0, false, false, 1, "head"),
		make("Collar & Elbow", 1, 1, "setup", [], ADV, 0, 0.0, false, false, 1),
		make("Arm Drag", 1, 2, "setup", [], ADV, 0, 0.0, false, false, 2, "arms"),
		## Impacts
		make("Hip Toss", 2, 3, "impact", [ADV], GRD, 0, 0.0, false, false, 0, "torso"),
		make("Body Slam", 2, 3, "impact", [ADV], GRD, 0, 0.0, false, false, 0, "torso"),
		## Ground
		make("Grounded Elbows", 1, 2, "ground", [GRD], GRD, 0, 0.0, false, false, 0, "head"),
		## Breath
		make("Catch Breath", 1, 0, "rest", [], ""),
		## Covers
		make("Hook the Leg", 0, 0, "pin", [GRD], "", 0, 0.08),
		make("Bridge Cover", 1, 0, "pin", [GRD], "", 0, 0.10),
		## Submission path
		make("Boston Crab", 2, 1, "submission", [GRD], "", 0, 0.0, false, false, 0, "legs", 25),
	]
	return out


static func starter_defense() -> Array[Dictionary]:
	## One of each — spent cards stay gone until offense reshuffles.
	## Hope is costly so it isn't a free buff every window.
	var out: Array[Dictionary] = [
		make("Sell the Blow", 0, 0, "sell", [], ""),
		make("Hope Spot", 2, 0, "hope", [], ""),
		make("Reversal", 2, 0, "reversal", [], ""),
	]
	return out


## Unlocked at Crowd 30 — personal archetype tools (not in the opening kit).
static func young_lion_signature() -> Dictionary:
	const ADV := "advantage"
	const GRD := "grounded"
	const DAZ := "dazed"
	return make(
		"Dojo Diving Elbow", 2, 5, "signature", [ADV, DAZ, GRD], GRD, 5, 0.0, false, false, 0, "head", 0, false, "rare", "signature"
	)


static func young_lion_finisher() -> Dictionary:
	const ADV := "advantage"
	const GRD := "grounded"
	const DAZ := "dazed"
	return make(
		"Lion's Finish", 2, 6, "finisher", [ADV, DAZ, GRD], GRD, 8, 0.14, true, false, 0, "", 0, false, "rare", "finisher"
	)


static func is_signature_card(card: Dictionary) -> bool:
	if str(card.get("big_move", "")) == "signature":
		return true
	return str(card.get("tag", "")) == "signature"


static func is_finisher_card(card: Dictionary) -> bool:
	if str(card.get("big_move", "")) == "finisher":
		return true
	return str(card.get("tag", "")) == "finisher"


static func big_move_label(card: Dictionary) -> String:
	if is_signature_card(card):
		return "Signature"
	if is_finisher_card(card):
		return "Finisher"
	return ""


static func describe_card(card: Dictionary) -> String:
	var tag := str(card.get("tag", ""))
	var lines: PackedStringArray = []
	lines.append("[b]%s[/b]" % str(card.get("name", "?")))
	var rare := str(card.get("rarity", ""))
	var flags: PackedStringArray = []
	if rare == "rare":
		flags.append("RARE")
	if bool(card.get("illegal", false)):
		flags.append("ILLEGAL")
	var bm := big_move_label(card)
	if bm != "" and tag == "submission":
		flags.append("%s SUB" % bm.to_upper())
	elif bm != "" and tag not in ["signature", "finisher"]:
		flags.append(bm.to_upper())
	if not flags.is_empty():
		lines.append(" · ".join(flags))
	lines.append("Type: %s" % tag.capitalize())
	if bm != "":
		lines.append("Big-move category: %s (slot)" % bm)
	var cost := int(card.get("cost", 0))
	var heat_cost := int(card.get("heat_cost", 0))
	if tag in ["sell", "hope", "reversal"]:
		lines.append("Defensive AP: %d" % cost)
	else:
		lines.append("Offensive AP: %d" % cost)
	if heat_cost > 0:
		lines.append("Heat cost: %d" % heat_cost)
	var res := int(card.get("res", 0))
	if res > 0:
		lines.append("Damage: %d HP" % res)
	match tag:
		"sell":
			lines.append("Finale — take extra damage, gain Heat, close Active Defense.")
		"hope":
			lines.append("Buff your kickout %% this turn (stackable to a cap). Does not end defense.")
		"reversal":
			lines.append("Finale — reverse the move, deal counter damage, close Active Defense.")
		"rest":
			lines.append("Recover +2 Offensive AP.")
		"taunt":
			lines.append("Play to the crowd for Heat.")
		"pin":
			var pq := float(card.get("pin_quality", 0.0))
			lines.append("Cover attempt · Pin Quality +%.0f%%" % (pq * 100.0))
		"submission":
			var limb := str(card.get("limb", ""))
			var base_p := int(card.get("sub_base_pressure", 0))
			lines.append("Submission on compromised %s (base pressure %d)." % [
				limb.capitalize() if limb != "" else "limb", base_p
			])
			if is_signature_card(card):
				lines.append("Signature submission — uses a Signature slot.")
			elif is_finisher_card(card):
				lines.append("Finisher submission — uses a Finisher slot.")
		"signature":
			lines.append("Signature spot — builds match rating. Heat cost applies.")
		"finisher":
			lines.append("Finisher — big rating pop. Often follows into a cover.")
		_:
			var req: Array = card.get("requires", [])
			if not req.is_empty():
				var req_names: PackedStringArray = []
				for r in req:
					req_names.append(str(r))
				lines.append("Requires: %s" % ", ".join(req_names))
			var sets := str(card.get("sets", ""))
			if sets != "":
				lines.append("Sets state → %s" % sets.capitalize())
			var pb := int(card.get("poise_break", 0))
			if pb > 0:
				lines.append("Breaks %d Poise" % pb)
			var limb2 := str(card.get("limb", ""))
			if limb2 != "":
				lines.append("Targets %s limb" % limb2.capitalize())
			if bool(card.get("pin_after", false)):
				lines.append("Follows into a cover.")
	return "\n".join(lines)
