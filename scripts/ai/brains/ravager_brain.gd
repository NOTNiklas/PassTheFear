class_name RavagerBrain
extends KnightBrain
## Blood Ravager (FP-09d, Region II). A fast blood beast: no shield, but a telegraphed leap when the
## target is LEAP_MIN..LEAP_MAX away. The leap reuses KnightBrain's charge (line telegraph, windup,
## dash that ends on contact or against a wall) with a shorter windup and makes the target bleed
## instead of stunning it. Plays the "Charge" clip (Meshy "Jump Attack") while airborne.

const LEAP_MIN := 6.0
const LEAP_MAX := 10.0
const LEAP_COOLDOWN := 6.0
const LEAP_WINDUP := 0.55
const LEAP_SPEED := 17.0
const LEAP_MULT := 1.35
const LEAP_BLEED := 4.0


func attach(e: Enemy) -> EnemyBrain:
	super.attach(e)
	can_guard = false
	charge_min = LEAP_MIN
	charge_max = LEAP_MAX
	charge_cooldown = LEAP_COOLDOWN
	charge_windup = LEAP_WINDUP
	charge_speed = LEAP_SPEED
	charge_mult = LEAP_MULT
	charge_status = "bleed"
	charge_status_time = LEAP_BLEED
	return self
