extends RefCounted
## Who this player helped, and what each of them says when it matters (docs/story/00_STORY_GUIDE.md, "Who holds him").
## [name on the page, what is heard through the stone, where they stand at the stair, which figure, what they say there]

const ALL := [
	["SEFA", "Your left! Your LEFT, you idiot!", true, "sefa"],
	["JORIC", "Twelve pairs! I'm not doing thirteen!", true, "joric"],
	["BEXA", "I put a good edge on that! Use it!", true, "bexa"],
	["KETTER", "The beacon's lit, lad! You can see it from here!", {"flag": "npc.ketter.done"}, "ketter"],
	["AMA", "Granny says mind your feet!", {"flag": "npc.aune.gatherer_done"}, "ama"],
	["TOBIN", "Hold on. We're all here. All nine.", {"any": [{"flag": "vareth.debt.shared"}, {"flag": "vareth.river_folk.welcome"}]}, "tobin"],
	["NERA", "Don't cut the living one!", {"flag": "npc.nera.shrine_done"}, "nera"],
	["WREN", "I've drawn you on the map! You have to come back!", {"flag": "npc.nera.map_delivered"}, "wren"],
	["PERRIN", "Your name is on the list. I wrote it. Go on.", {"flag": "npc.perrin.done"}, "perrin"],
	["CASS", "The line's holding! It's holding!", {"flag": "npc.cass.done"}, "cass"],
	["ORIN", "I can see right to the bottom from here!", {"flag": "npc.orin.done"}, "orin"],
	["SORN", "On your feet, soldier.", {"flag": "boss.tyrant.spared"}, "sorn_bare"],
	["TAM", "He carried me! That's him! He carried me!", {"any": [{"flag": "hearth.saved.tam"}, {"flag": "hearth.saved.cards"}, {"flag": "hearth.saved.runa"}, {"flag": "hearth.burned"}]}, "vh_child"],
	["RUNA", "The window's still in. You come and see it.", {"flag": "npc.runa.window"}, "runa"],
	["IONE", "I counted you. You're not a remainder.", {"flag": "ione.told"}, "ione"],
	["YLVA", "I remembered the song!", {"any": [{"flag": "name.told"}, {"flag": "name.kept"}]}, "ae_seamstress"]]

static func names() -> Array:
	var out := []
	for e in ALL:
		if e[2] is bool or ContentDB.check(e[2]): out.append(e)
	return out
static func count() -> int: return names().size()
static func enough() -> bool: return count() >= 6
