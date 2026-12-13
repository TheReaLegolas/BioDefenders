class_name UnitTags
## SHARED CONTRACT #2 - unit tags.
## Every combat entity (unit, commander, body cell, immune cell) carries:
##   team         - which side it fights for (a runtime value: defense mode flips it)
##   microbe_type - what kind of thing it is (comes from its UnitStats)
##   form         - its specific form, e.g. &"normal", &"mutant" (comes from its UnitStats)
## These live on the Combatant component (core/combatant.gd).
## Change this file only with both owners' agreement.

enum Team {
	RED,     ## Pathogen side
	BLUE,    ## Immune side (and the body's barriers)
	NEUTRAL, ## Healthy body cells: not fighting, can be captured
}

enum MicrobeType {
	VIRUS,
	BACTERIA,
	PARASITE,
	IMMUNE,    ## Immune cells (macrophage, neutrophil, B cell, T cell...)
	HOST_CELL, ## The body's own cells (healthy, or infected = a virus factory)
}


## Scene-tree group that every Combatant of this team is in, e.g. &"team_red".
static func team_group(team: Team) -> StringName:
	return StringName("team_" + String(Team.keys()[team]).to_lower())


## True if units of team `a` should attack units of team `b`.
## NEUTRAL cells are never "enemies": capturing them is a separate action (step 2).
static func are_hostile(a: Team, b: Team) -> bool:
	return (a == Team.RED and b == Team.BLUE) or (a == Team.BLUE and b == Team.RED)


## Teams that `team` attacks.
static func hostile_teams(team: Team) -> Array[Team]:
	match team:
		Team.RED:
			return [Team.BLUE]
		Team.BLUE:
			return [Team.RED]
	return []
