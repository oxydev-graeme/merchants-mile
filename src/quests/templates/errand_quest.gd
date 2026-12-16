extends QuestTemplate
## "Errand": a small job a townsperson asks of you when you talk to them (never on the notice
## board; see Errands). Two kinds:
##   fetch:  bring them a few of something cheap (berries, fish, ale...) by a deadline.
##   letter: carry their letter to a named person in another town.
## Handed in by talking to the right person (Errands.hand_in), not at the board, so can_complete
## is false here. data: {kind, giver, giver_name, good, qty | to_town, to_idx, to_name, relation}.


func generate(_ctx: Dictionary) -> Dictionary:
	return {}  # offered by people, not the board (Errands.offer)


func on_accept(q: Dictionary) -> String:
	if str(q.data.kind) == "letter" and GameState.add_cargo("letter", 1) < 1:
		return "You have no room even for a letter."
	return ""


func can_complete(_q: Dictionary, _town_id: String) -> bool:
	return false


func complete(q: Dictionary) -> void:
	Errands.remember(q)
	if str(q.data.kind) == "letter":
		GameState.remove_cargo("letter", 1)
	else:
		GameState.remove_cargo(str(q.data.good), int(q.data.qty))


func on_fail(q: Dictionary) -> void:
	if str(q.data.kind) == "letter":
		GameState.remove_cargo("letter", 1)


func on_event(q: Dictionary, event: String, _args: Dictionary) -> void:
	if event == "player_died" and str(q.data.kind) == "letter":
		GameState.quests.fail(q, "the letter was lost")


func describe(q: Dictionary) -> String:
	var d: Dictionary = q.data
	if str(d.kind) == "letter":
		return "Take %s's letter to %s in %s. Look for the gold \"!\" over them in the streets (and on the map), and talk to them." % [d.giver_name, d.to_name, GameState.town_name(str(d.to_town))]
	var good := str(Content.get_entry("goods", str(d.good)).get("name", d.good)).to_lower()
	return "Bring %d %s to %s in %s. Look for the gold \"!\" over them in the streets (and on the map), and talk to them." % [int(d.qty), good, d.giver_name, GameState.town_name(str(q.town_id))]
