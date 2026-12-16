extends CharacterKit
## Whitebeard — Quake Bruiser / Last Stand DPS (UR).
## Thresholds strengthen his own attacks; he does not redirect or guard allied damage.

const MAX_WILL := 2
const WILL_ATK := 0.10
const COUNTER_DAMAGE := 0.35
const LAST_STAND_SHIELD := 0.15
const LAST_STAND_ENERGY := 20


func setup_unit(_b: Node, u: Dictionary) -> void:
	# Apply the max-HP passive after roster upgrades have already been applied.
	u["max_hp"] = int(round(float(u["max_hp"]) * 1.10))
	u["hp"] = u["max_hp"]
	u["whitebeard_saved"] = false
	u["whitebeard_thresholds"] = []


func stat_bonus(_b: Node, u: Dictionary, stat: String) -> float:
	if stat == "def":
		return 0.15
	if stat == "atk":
		return WILL_ATK * mini(MAX_WILL, int(u["stacks"].get("quake_counter", 0)))
	return 0.0


func on_passive_check(b: Node, u: Dictionary) -> void:
	if not u["alive"]:
		return
	var crossed: int = 0
	for threshold in [0.70, 0.35]:
		var threshold_key: String = str(threshold)
		if b.hp_frac(u) <= float(threshold) and not u["whitebeard_thresholds"].has(threshold_key):
			u["whitebeard_thresholds"].append(threshold_key)
			crossed += 1
	if crossed <= 0:
		return
	# One action can cross both thresholds: grant both Will stacks, but only one quake.
	u["stacks"]["quake_counter"] = mini(MAX_WILL, int(u["stacks"].get("quake_counter", 0)) + crossed)
	var counter_atk: float = b.attack_power(u, "atk")
	for enemy in b.alive_units(1 - int(u["team"])):
		b.deal_damage(u, enemy, "atk", COUNTER_DAMAGE, 0.0, {"extra": true})
	b.float_text(b.popup_pos(u), "Ý Chí Bất Khuất x%d" % int(u["stacks"]["quake_counter"]), Color(1.0, 0.72, 0.28), 20)
	b.add_log("Whitebeard giải phóng Chấn Động Phản Kích (%d ATK)!" % int(round(counter_atk * COUNTER_DAMAGE)))


func before_hp_loss(b: Node, u: Dictionary, amount: int, _source_uid: int) -> int:
	if amount < int(u["hp"]) or bool(u.get("whitebeard_saved", false)):
		return amount
	u["whitebeard_saved"] = true
	var saved_damage: int = maxi(0, int(u["hp"]) - 1)
	b.add_shield_layer(u, "whitebeard_unyielding", int(round(float(u["max_hp"]) * LAST_STAND_SHIELD)), 1, false)
	u["energy"] = mini(100, int(u["energy"]) + LAST_STAND_ENERGY)
	b.refresh_unit(u)
	b.float_text(b.popup_pos(u), "BẤT KHUẤT!", Color(1.0, 0.78, 0.28), 24)
	b.add_log("Whitebeard kích hoạt Bất Khuất, giữ lại 1 HP!")
	return saved_damage
