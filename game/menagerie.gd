extends RefCounted

# Die Startklinge kann jeden Nachzügler der Vorkrypta mit einem Hieb fällen.
const CRYPT := [
	"dark_wolf", "giant_rat", "giant_rat", "thorn_widow", "shaft_bat",
	"dark_wolf", "ore_beetle", "giant_rat", "frost_serpent", "thorn_widow",
	"shaft_bat", "dark_wolf", "bog_toad", "giant_rat", "coin_eater",
]
const MINES := [
	"bridge_troll", "giant_rat", "ore_beetle", "bog_toad", "salt_scorpion",
	"shaft_bat", "thorn_widow", "plague_reeve", "chain_penitent", "coin_eater",
]
const DEPTHS := [
	"dark_wolf", "black_knight", "frost_serpent", "root_elder", "wick_mother",
	"slag_boar", "shard_witch", "deep_kraken", "bell_golem", "ash_drake",
]
const KINDS := MINES + DEPTHS
const FIRST_RESERVE := 30
const DEEP_RESERVE := 30
const GROUP_LIMIT := 14
const EARLY_LIMIT := 11
const BATCH := 4


static func group_size(previous: int) -> int:
	return roundi(previous * 0.6)


static func reinforced(total: int) -> int:
	return roundi(total * 1.5)


static func reinforcement(leader: String, slot: int) -> String:
	# Je zwei Kreaturen zwischen den alten Wachen. Die Zählung hängt weder
	# vom Zeitpunkt eines Hinterhalts noch von bereits besiegten Gegnern ab.
	match leader:
		"gnome", "vampire":
			if slot % 3 == 0:
				if leader == "gnome":
					return "archer" if slot < DEEP_RESERVE and slot % 9 == 0 else "gnome"
				return "vampire" if slot % 6 == 0 else "hound"
			var group := MINES if leader == "gnome" else DEPTHS
			return group[(slot - floori(slot / 3.0) - 1) % group.size()]
		"troll":
			return "archer" if slot % 7 == 2 else "gnome"
	if slot % 6 == 0:
		return "skeleton_pike" if slot == 6 else "skeleton_sword"
	return CRYPT[(slot - floori(slot / 6.0) - 1) % CRYPT.size()]
