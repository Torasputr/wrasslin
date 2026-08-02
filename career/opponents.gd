extends RefCounted
class_name OpponentKit
## Named Act 1 / premade opponents with distinct movesets.


static func move(n: String, res: int, ground: bool, flavor: String, limb: String = "", submission: bool = false, sub_base: int = 0) -> Dictionary:
	var m := {
		"name": n,
		"res": res,
		"ground": ground,
		"flavor": flavor,
		"limb": limb,
	}
	if submission:
		m["submission"] = true
		m["sub_base"] = sub_base
	return m


static func build(opp_name: String, tier: String, moves: Array, hp: int, poise: int, style: String = "") -> Dictionary:
	var out_moves: Array[Dictionary] = []
	for m in moves:
		out_moves.append((m as Dictionary).duplicate(true))
	return {
		"name": opp_name,
		"tier": tier,
		"style": style,
		"hp": hp,
		"poise": poise,
		"moves": out_moves,
	}


## --- Premade / generic young-lion peer ---
static func dojo_peer() -> Dictionary:
	return build("Dojo Partner Sato", "standard", [
		move("Shoulder Tackle", 2, false, "Dojo drill impact.", "torso"),
		move("Arm Drag", 2, false, "They whip you over.", "arms"),
		move("Dropkick", 3, false, "Textbook form.", "head"),
		move("Hip Toss", 3, true, "Basic but clean.", "torso"),
		move("Grounded Elbows", 2, false, "Working the head.", "head"),
	], 38, 2, "young_lion")


## --- Act 1 roster ---
static func local_jobber() -> Dictionary:
	## Armory opener — green, messy, no submissions.
	return build("Local Jobber Ken", "standard", [
		move("Weak Chop", 2, false, "Armory chops that barely land.", "torso"),
		move("Shin Kick", 2, false, "Aimed for the comedy bone.", "legs"),
		move("Awkward Slam", 3, true, "Form: optional. Impact: rude.", "torso"),
		move("Arm Twist", 2, false, "They yank and hope.", "arms"),
		move("Panic Cover", 1, true, "They flop an arm over you.", "torso"),
	], 34, 2, "jobber")


static func house_show_veteran() -> Dictionary:
	## Marquee — old-school mat guy who slows you down.
	return build("Veteran Ace Harlan", "marquee", [
		move("Collar & Elbow", 2, false, "He ties you up in the center.", "arms"),
		move("Headlock Takeover", 3, true, "Classic mat chain.", "head"),
		move("Abdominal Stretch", 2, false, "Squeezing the air out.", "torso"),
		move("Atomic Drop", 4, true, "Old reliable.", "torso"),
		move("Toe Hold", 2, true, "Working the ankle.", "legs", true, 35),
	], 42, 3, "technician")


static func high_school_athlete() -> Dictionary:
	## Peer young lion energy — athletic fundamentals.
	return build("High School Hero Danny", "standard", [
		move("Running Shoulder", 3, false, "Track-star charge.", "torso"),
		move("Arm Drag", 2, false, "Amateur wrestling base.", "arms"),
		move("Dropkick", 3, false, "Springs off both feet.", "head"),
		move("Snap Mare", 3, true, "Quick and clean.", "head"),
		move("Body Slam", 4, true, "Show-off slam for the gym.", "torso"),
	], 38, 2, "athlete")


static func fairgrounds_brawler() -> Dictionary:
	## Strikes first, asks questions never.
	return build("Brawler Cole", "standard", [
		move("Heavy Chop", 3, false, "Forearm that echoes.", "torso"),
		move("Clothesline", 4, false, "Clothesline that wants a fight.", "head"),
		move("Corner Forearms", 3, false, "Wailing in the corner.", "head"),
		move("Powerslam", 5, true, "Pick up and plant.", "torso"),
		move("Stomp", 3, false, "Boot to the midsection.", "torso"),
	], 40, 3, "brawler")


static func gatekeeper() -> Dictionary:
	## Contender showcase — polished midcard wall.
	return build("Gatekeeper Vance", "marquee", [
		move("European Uppercut", 3, false, "Crisp and mean.", "head"),
		move("Delayed Vertical Suplex", 5, true, "He holds you up to sell it.", "torso"),
		move("Power Slam", 5, true, "No wasted motion.", "torso"),
		move("Boston Crab", 2, true, "He hooks the legs!", "legs", true, 42),
		move("Lariat", 4, false, "Full commitment.", "head"),
	], 46, 3, "gatekeeper")


static func crusher_ambush() -> Dictionary:
	## Rival — dirty power, short fuse.
	return build("The Crusher", "ambush", [
		move("Sucker Punch", 5, false, "No warning, no honor.", "head"),
		move("Low Blow", 4, false, "Ref isn't looking.", "torso"),
		move("Dumpster Slam", 6, true, "Into the concrete vibe.", "torso"),
		move("Headbutt", 4, false, "Forehead first.", "head"),
		move("Camel Clutch", 2, true, "He locks it in mean!", "torso", true, 45),
	], 44, 2, "heel_power")


static func regional_champion() -> Dictionary:
	## PPV boss — complete indie ace.
	return build("Regional Champ 'Iron' Rex", "boss", [
		move("Champion Chop", 4, false, "Title-belt confidence.", "torso"),
		move("Diving Elbow", 5, true, "From the second rope.", "head"),
		move("German Suplex", 6, true, "Bridge and pop.", "torso"),
		move("Lariat", 5, false, "Finishing-grade clothesline.", "head"),
		move("Figure Four", 2, true, "He grabs your legs!", "legs", true, 48),
		move("Title Cover", 1, true, "Hooking the leg like a champ.", "torso"),
	], 52, 4, "champion")
