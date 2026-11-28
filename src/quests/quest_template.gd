class_name QuestTemplate
extends RefCounted
## Base class for quest types. To add a quest type:
##   1. Create src/quests/templates/<name>_quest.gd that `extends QuestTemplate`.
##   2. Override generate() and whichever hooks you need.
##   3. Add an entry to data/quests.json with "script" pointing at it, a "weight" and "params".
## See docs/ADDING_CONTENT.md.
##
## A quest is a plain Dictionary (so it saves as JSON):
##   uid, template, town_id (giver), title, reward_gold, duration_hours,
##   accepted_hour, deadline_hour, state ("offer", "active"), data: {template-specific}

var def: Dictionary = {}  ## this template's entry from data/quests.json


func param(name: String, default_value: Variant) -> Variant:
	return def.get("params", {}).get(name, default_value)


## Build an offer for a town, or return {} if this town can't offer this quest right now.
## ctx: {"town": Dictionary, "market": Market, "world": WorldModel, "rng": RandomNumberGenerator}
## Must set at least: title, reward_gold, duration_hours, data.
func generate(_ctx: Dictionary) -> Dictionary:
	return {}


## Called when the player accepts. Return "" to allow, or a reason to refuse.
func on_accept(_q: Dictionary) -> String:
	return ""


## Can the player hand this quest in while standing in town_id?
func can_complete(_q: Dictionary, _town_id: String) -> bool:
	return false


## Remove whatever the quest consumes. The reward is paid by QuestSystem.
func complete(_q: Dictionary) -> void:
	pass


## Clean up when the quest fails or is abandoned.
func on_fail(_q: Dictionary) -> void:
	pass


## Game events forwarded by QuestSystem.broadcast(): "player_died", "mob_killed",
## "entered_town", "trade". Use for kill counts, escort checks, etc.
func on_event(_q: Dictionary, _event: String, _args: Dictionary) -> void:
	pass


## One-line description for the notice board and journal.
func describe(q: Dictionary) -> String:
	return str(q.get("title", ""))
