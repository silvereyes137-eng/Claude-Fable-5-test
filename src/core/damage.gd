extends RefCounted
## DamagePacket + the single damage formula used by everything.

var amount := 0
var school := "physical"
var is_crit := false
var knock := Vector2.ZERO
var statuses := {}        # name -> duration
var status_chance := 1.0
var source: Node = null
var source_atk := 0       # for DoT scaling
var tags := {}            # free-form: {"pet": true, "dot": true, ...}


static func create(raw: float, p_school: String, p_source: Node = null) -> RefCounted:
	var pk = new()
	pk.amount = int(maxf(1.0, raw))
	pk.school = p_school
	pk.source = p_source
	return pk


## Player/pet outgoing damage with crit + variance.
static func roll(base: float, p_school: String, crit_pct: float, crit_mul: float,
		p_source: Node = null, force_crit: bool = false) -> RefCounted:
	var pk = new()
	var dmg := base * randf_range(0.92, 1.08)
	pk.is_crit = force_crit or randf() * 100.0 < crit_pct
	if pk.is_crit:
		dmg *= crit_mul
	pk.amount = int(maxf(1.0, dmg))
	pk.school = p_school
	pk.source = p_source
	return pk


## Mitigation on the defender side. armor only affects physical.
static func mitigate(pk: RefCounted, armor: float, resists: Dictionary) -> int:
	var dmg := float(pk.amount)
	if pk.school == "physical":
		dmg *= 100.0 / (100.0 + maxf(0.0, armor))
	var mult := 1.0
	if resists.has(pk.school):
		mult = float(resists[pk.school])  # monster style: direct multiplier
	dmg *= mult
	return int(dmg)


## Player-style resists are fractions reduced (0.25 = -25% damage).
static func mitigate_player(pk: RefCounted, armor: float, resists: Dictionary) -> int:
	var dmg := float(pk.amount)
	if pk.school == "physical":
		dmg *= 100.0 / (100.0 + maxf(0.0, armor))
	else:
		dmg *= 100.0 / (100.0 + maxf(0.0, armor) * 0.35)
	dmg *= 1.0 - clampf(float(resists.get(pk.school, 0.0)), 0.0, 0.8)
	return int(maxf(1.0, dmg))
