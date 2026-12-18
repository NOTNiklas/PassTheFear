class_name LoadingTips
extends RefCounted
## QA-02: gameplay tips the loading screen rotates through. Keep each one true to the current game and
## under ~120 characters (two lines at the loading screen's width).

const TIPS: Array[String] = [
	"A ground warning fills from its centre to its edge. When the fill reaches the rim, the blow lands – dodge out before it does.",
	"Warnings take the colour of their damage: red for physical, orange for fire, blue for cold, yellow for lightning, violet for chaos.",
	"A dodge roll makes you briefly untouchable. Roll through a charge instead of running from it.",
	"Volatile elites explode in flames shortly after death. Step away from the corpse.",
	"Hasted elites move faster and their warnings fill faster too.",
	"Fire on a bleeding foe sets off a Blood Blaze that burns the enemies beside it.",
	"Strike a frozen foe with a physical blow to Shatter it and leave its neighbours brittle.",
	"Lightning through a soaked foe electrifies the ground beneath it.",
	"Fire boils the water off a soaked foe in a scalding Steam Burst.",
	"A critical hit detonates a Shadow Mark, tearing the marked foe and those around it.",
	"Waypoints you have found let you travel between areas from any other waypoint.",
	"Fallen heroes wake at their region's camp, ready to march back in.",
	"The smith can reforge, hone and temper your gear.",
	"Flasks are your lifeline: life on one key, mana on the other.",
	"Bosses change their patterns as they weaken. Watch for new warnings in each phase.",
	"Fortified elites carry heavy armour and higher resistances. Pick your fights.",
	"Vampiric elites heal from the damage they deal. Do not trade hits with them.",
	"Allied warnings are drawn in green: your minions' attacks will not hurt you.",
]


## A tip index different from `last` (or any when there is only one).
static func pick(rng: RandomNumberGenerator, last: int = -1) -> int:
	if TIPS.size() <= 1:
		return 0
	var i := rng.randi_range(0, TIPS.size() - 2)
	return i + 1 if i >= last and last >= 0 else i
