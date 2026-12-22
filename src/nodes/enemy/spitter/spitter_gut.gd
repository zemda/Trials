class_name SpitterGut
extends RefCounted
## what it has swallowed: it comes up the throat, is swallowed again and fills the belly

## share of the warning until a lump is in its crop, and how far up its throat that is
const CLIMBS := 0.5
const CROP := 0.56
## the shares of the whip in which it flies from there to the jaw
const FLUNG := Vector2(0.2, 0.66)
## while it waits one comes up that far in that time, and stays until then (s)
const GAGS := 0.64
const GAG_RISES := 0.36
const GAG_ENDS := 0.56
## share of the throat a second
const SINKS := 5.0
const FILLS := 3.0
## how much of the belly the lump in the throat is
const LUMP := 0.35
## the shares of the pause in which it eats, and how long a gulp takes at least (s)
const EATS := Vector2(0.3, 0.96)
const GULP := 0.78
const MOST := 3
## until this share of a gulp its beak jabs so often, it ends on the ground. then from here on it goes down
const PECKS := 0.54
const JABS := 2.5
const DOWN := Vector2(0.68, 0.96)
## share of a jab until its beak is there, and until it lifts it again
const HITS := 0.25
const LIFTS := 0.5

## 0 is in the belly, 1 under the jaw
var lump := 0.0
var full := 1.0
## seconds since one came up by itself
var gagged := INF
## share of the gulp it is at, below zero while it does not eat
var gulp := -1.0
## its beak finds ground ahead of it
var pecks := false

var _gulps := 1
var _eaten := 0


## what all of this does to its pose, empty most of the time
func mood() -> StringName:
	if gagged < GAG_ENDS:
		return &"GAG" if gagged < GAG_RISES else &"CHOKE"
	if gulp >= PECKS:
		return &"GULP"
	if gulp < 0.0 or not pecks:
		return &""
	return &"PECK" if fposmod(_jab(gulp), 1.0) < LIFTS else &"LIFT"


## true in the tick its beak is down again, was is the gulp a tick ago
func hits(was: float) -> bool:
	return pecks and gulp >= 0.0 and gulp < PECKS and floorf(_jab(gulp) - HITS) > floorf(_jab(maxf(was, 0.0)) - HITS)


func climb(warned: float) -> void:
	_rise(CROP * smoothstep(0.0, CLIMBS, warned))


func fling(whipped: float) -> void:
	lump = maxf(lump, lerpf(CROP, 1.0, pow(clampf(inverse_lerp(FLUNG.x, FLUNG.y, whipped), 0.0, 1.0), 1.5)))


func empty() -> void:
	full = 0.0
	_eaten = 0


## pause is how long all of it takes (s). true in the tick something lands in the belly
func eat(progress: float, pause: float) -> bool:
	var share := (progress - EATS.x) / (EATS.y - EATS.x)
	if share < 0.0:
		_gulps = clampi(int(pause * (EATS.y - EATS.x) / GULP), 1, MOST)
	gulp = fposmod(share * _gulps, 1.0) if share >= 0.0 and share < 1.0 else -1.0
	lump = clampf(inverse_lerp(DOWN.y, DOWN.x, gulp), 0.0, 1.0) if gulp >= DOWN.x else 0.0
	var eaten := clampi(int(share * _gulps + 1.0 - DOWN.y), 0, _gulps)
	if eaten <= _eaten:
		return false
	_eaten = eaten
	full = float(eaten) / _gulps
	return true


## true in the tick the lump is back in the belly
func gag(delta: float) -> bool:
	gagged += delta
	if gagged < GAG_ENDS:
		_rise(GAGS * smoothstep(0.0, GAG_RISES, gagged))
		return false
	var was := lump
	lump = maxf(lump - SINKS * delta, 0.0)
	full = move_toward(full, 1.0 - LUMP * lump, FILLS * delta)
	return was > 0.0 and lump <= 0.0


func _jab(at: float) -> float:
	return at / PECKS * JABS


func _rise(to: float) -> void:
	lump = maxf(lump, to)
	full = 1.0 - LUMP * lump
