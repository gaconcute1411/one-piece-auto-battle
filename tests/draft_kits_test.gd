extends Node
## Run with: godot --headless --path . res://tests/draft_kits_test.tscn
## Optional: --save-baseline=<path> | --verify-baseline=<path>

const BATTLE_SCRIPT := preload("res://battle.gd")
const ALL_DRAFT := ["kaido", "sengoku", "jozu", "jinbei", "kuma", "whitebeard", "garp", "oden", "zoro", "shanks", "mihawk", "rayleigh", "buggy", "akainu", "kizaru", "big_mom", "ace", "sabo", "enel", "magellan", "reiju", "mansherry", "marco", "chopper", "vivi", "sanji", "uta", "gaban", "aokiji", "boa_hancock", "shirahoshi", "doflamingo", "dragon", "katakuri", "beckman", "ivankov", "law", "teach", "luffy_gear5", "robin", "perona", "xebec", "roger", "yamato", "bullet", "shiki", "nami", "kid"]

var failures := 0
var checks := 0


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--save-baseline="):
			var out_path := arg.get_slice("=", 1)
			var data := _run_baseline_200()
			var f := FileAccess.open(out_path, FileAccess.WRITE)
			if f == null:
				push_error("Cannot open " + out_path)
				get_tree().quit(1)
				return
			f.store_string(JSON.stringify(data))
			f.close()
			print("Saved 200-battle baseline to %s (%d battles)." % [out_path, data.size()])
			get_tree().quit(0)
			return
		elif arg.begins_with("--verify-baseline="):
			var in_path := arg.get_slice("=", 1)
			var ok := _verify_baseline_200(in_path)
			get_tree().quit(0 if ok else 1)
			return

	_test_cache_isolation()
	_test_attack_power()
	_test_zoro()
	_test_shanks()
	_test_mihawk()
	_test_rayleigh()
	_test_buggy()
	_test_akainu()
	_test_kizaru()
	_test_kaido()
	_test_sengoku()
	_test_jozu()
	_test_jinbei()
	_test_kuma()
	_test_whitebeard()
	_test_garp()
	_test_oden()
	_test_cross_4_3()
	_test_q9_fixes()
	_test_big_mom()
	_test_ace()
	_test_sabo()
	_test_enel()
	_test_magellan()
	_test_reiju()
	_test_cross_4_3_dot()
	_test_q10_fixes()
	_test_mansherry()
	_test_marco()
	_test_chopper()
	_test_vivi()
	_test_sanji()
	_test_uta()
	_test_gaban()
	_test_cross_4_3_heal()
	_test_q11_fixes()
	_test_aokiji()
	_test_boa_hancock()
	_test_shirahoshi()
	_test_doflamingo()
	_test_dragon()
	_test_katakuri()
	_test_beckman()
	_test_cross_4_3_cc()
	_test_q12_fixes()
	_test_ivankov()
	_test_law()
	_test_teach()
	_test_luffy_gear5()
	_test_robin()
	_test_perona()
	_test_cross_4_3_group5()
	_test_q13_viec1()
	_test_xebec()
	_test_roger()
	_test_yamato()
	_test_bullet()
	_test_shiki()
	_test_nami()
	_test_kid()
	_test_cross_4_3_group6()

	if failures == 0:
		print("Draft kits tests passed (%d checks)." % checks)
		get_tree().quit(0)
	else:
		push_error("%d draft kits test check(s) failed." % failures)
		get_tree().quit(1)


func _check(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		push_error("FAIL: " + msg)


# off_share = 0: kiểm tra đúng hệ số kỹ năng trên chỉ số chính. Công thức 80/20 có test riêng (_test_attack_power).
func _make_battle(team_a: Array, team_b: Array, seed_val: int, draft_ids: Array, off_share: float = 0.0) -> Node2D:
	var b: Node2D = BATTLE_SCRIPT.new()
	b.simulating = true
	b.instant = true
	b.battle_context = {"seed": seed_val, "draft_kits": draft_ids.duplicate()}
	b.attack_off_share = off_share
	b.team_a_ids = team_a.duplicate()
	b.team_b_ids = team_b.duplicate()
	b.build_ui()
	b.setup_battle()
	b.current_round = 1
	return b


func _find_by_id(b: Node2D, id: String, team: int = -1) -> Dictionary:
	for u in b.units:
		if String(u["id"]) == id and (team < 0 or int(u["team"]) == team):
			return u
	return {}


func _set_no_rng_variance(u: Dictionary) -> void:
	u["crit"] = 0.0
	u["evasion"] = 0.0
	u["accuracy"] = 1.0


func _cast_and_end(b: Node2D, u: Dictionary, key: String) -> void:
	b.action_id += 1
	b.current_uid = int(u["uid"])
	var hp_before: Dictionary = {}
	for unit in b.units:
		hp_before[int(unit["uid"])] = int(unit["hp"])
	b.action_summary = {
		"action_id": b.action_id,
		"actor_uid": int(u["uid"]),
		"actor_team": int(u["team"]),
		"skill_key": key,
		"had_direct_hit": false,
		"hp_lost_by_uid": {},
		"redirected_hp_lost_by_uid": {},
		"guard_redirect_hp_lost": 0,
		"hp_before_by_uid": hp_before,
		"dodged_actor": false,
		"energy_drained_total": 0,
		"shield_dmg_total": 0,
		"dispelled_count": 0,
		"ally_count_at_start": b.alive_units(int(u["team"])).size(),
		"enemy_count_at_start": b.alive_units(1 - int(u["team"])).size(),
	}
	b.kit(u).on_action_start(b, u, key)
	b.cast(u, key)
	var finished_id: int = b.action_id
	var resolved_summary: Dictionary = b.action_summary.duplicate(true)
	for au in b.units:
		b.kit(au).on_action_end(b, au, finished_id)
	for au in b.units:
		b.kit(au).on_action_resolved(b, au, u, resolved_summary)
	b.action_summary = {}
	b.passive_checks()
	b.refresh_all()


# ---------------------------------------------------------------------------
# Cache isolation & 200-battle baseline
# ---------------------------------------------------------------------------

func _test_cache_isolation() -> void:
	var real_before := BattleSimulator.simulate(["zoro", "shanks", "mihawk"], ["rayleigh", "buggy", "akainu"], 777)
	var draft_run := BattleSimulator.simulate(["zoro", "shanks", "mihawk"], ["rayleigh", "buggy", "akainu"], 777, {"draft_kits": ALL_DRAFT})
	var real_after := BattleSimulator.simulate(["zoro", "shanks", "mihawk"], ["rayleigh", "buggy", "akainu"], 777)
	_check(bool(draft_run.get("finished", false)), "Draft 3v3 battle must finish")
	_check(real_before["log"] == real_after["log"], "Real battle log must be identical after running draft battle")
	_check(real_before["units"] == real_after["units"], "Real battle units must be identical after running draft battle")


func _run_baseline_200() -> Array:
	var ids: Array = GameData.CHARACTER_IDS
	var pick := RandomNumberGenerator.new()
	pick.seed = 20261214
	var records: Array = []
	for n in 200:
		var pool: Array = ids.duplicate()
		var team_a: Array = []
		var team_b: Array = []
		for k in 12:
			var id = pool.pop_at(pick.randi_range(0, pool.size() - 1))
			(team_a if k % 2 == 0 else team_b).append(id)
		var r := BattleSimulator.simulate(team_a, team_b, 10000 + n)
		var dmg_list: Array = []
		for u in r["units"]:
			dmg_list.append([String(u["id"]), int(u["team"]), int(u["slot"]), int(u["damage_dealt"])])
		records.append({
			"seed": 10000 + n,
			"winner": int(r["winner"]),
			"rounds": int(r["rounds"]),
			"units": dmg_list,
		})
	return records


func _verify_baseline_200(path: String) -> bool:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("Cannot read baseline file: " + path)
		return false
	var expected: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if not (expected is Array):
		push_error("Invalid baseline JSON")
		return false
	var actual := _run_baseline_200()
	if expected.size() != actual.size():
		push_error("Baseline count mismatch: %d vs %d" % [expected.size(), actual.size()])
		return false
	var diffs := 0
	for i in actual.size():
		var e: Dictionary = expected[i]
		var a: Dictionary = actual[i]
		if int(e["winner"]) != int(a["winner"]) or int(e["rounds"]) != int(a["rounds"]):
			diffs += 1
			push_error("Battle %d winner/rounds mismatch: exp=%s act=%s" % [i, str(e), str(a)])
			continue
		var eu: Array = e["units"]
		var au: Array = a["units"]
		if eu.size() != au.size():
			diffs += 1
			continue
		for j in au.size():
			if str(eu[j][0]) != str(au[j][0]) or int(eu[j][1]) != int(au[j][1]) or int(eu[j][2]) != int(au[j][2]) or int(eu[j][3]) != int(au[j][3]):
				diffs += 1
				push_error("Battle %d unit %d mismatch: exp=%s act=%s" % [i, j, str(eu[j]), str(au[j])])
				break
	if diffs == 0:
		print("200-battle real-game baseline EXACT MATCH (0 diffs / 200 battles).")
		return true
	push_error("200-battle baseline had %d diff(s)." % diffs)
	return false


# ---------------------------------------------------------------------------
# 1. ZORO (draft)
# ---------------------------------------------------------------------------

func _test_zoro() -> void:
	# Case 1: Start 1 stack, S1 (3 hits) +3 stacks, S2 (3 frontliners) capped at 3/action and 6 total, S2 crit mod.
	var b := _make_battle(["zoro"], ["kaido", "jozu", "jinbei", "ace", "sabo", "vivi"], 101, ["zoro"])
	var zoro := _find_by_id(b, "zoro", 0)
	_set_no_rng_variance(zoro)
	for u in b.units:
		if int(u["team"]) == 1:
			u["hp"] = 50000
			u["max_hp"] = 50000
			u["evasion"] = 0.0
	_check(int(zoro["stacks"].get("sword_intent", 0)) == 1, "Zoro starts with 1 Sword Intent stack")
	_check(int(zoro["stacks"].get("ashura", 0)) == 0, "Draft Zoro must not have legacy ashura stack")
	_cast_and_end(b, zoro, "s1")
	_check(int(zoro["stacks"].get("sword_intent", 0)) == 4, "Zoro S1 (3 hits) must grant 3 stacks (1->4)")
	var s2_mod: Dictionary = b.kit(zoro).modify_outgoing(b, zoro, b.units[1], {"skill_key": "s2"})
	_check(is_equal_approx(float(s2_mod.get("crit", 0.0)), 0.20) and is_equal_approx(float(s2_mod.get("crit_dmg", 0.0)), 0.30), "Zoro S2 must add +20%% crit and +30%% crit_dmg")
	_cast_and_end(b, zoro, "s2")
	_check(int(zoro["stacks"].get("sword_intent", 0)) == 6, "Zoro S2 hitting 3 frontliners must cap at 6 stacks")
	b.free()

	# Case 2: Ult consumes stacks (+5%/stack), does NOT generate stacks, Taunt redirects Ult.
	var b0 := _make_battle(["zoro"], ["kaido", "jozu", "jinbei", "ace"], 102, ["zoro"])
	var z0 := _find_by_id(b0, "zoro", 0)
	var k0 := _find_by_id(b0, "kaido", 1)
	_set_no_rng_variance(z0)
	k0["hp"] = 50000
	k0["max_hp"] = 50000
	k0["evasion"] = 0.0
	z0["stacks"]["sword_intent"] = 0
	b0.add_fx(z0, {"t": "taunt", "turns": 2, "source_uid": int(k0["uid"]), "label": "Khiêu khích"})
	var hp_before_0: int = int(k0["hp"])
	_cast_and_end(b0, z0, "ult")
	var dmg_0: int = hp_before_0 - int(k0["hp"])
	_check(dmg_0 > 0, "Taunt must force Zoro Ult onto taunter")
	_check(int(z0["stacks"].get("sword_intent", 0)) == 0, "Zoro Ult must not generate Sword Intent stacks")
	b0.free()

	var b6 := _make_battle(["zoro"], ["kaido", "jozu", "jinbei", "ace"], 102, ["zoro"])
	var z6 := _find_by_id(b6, "zoro", 0)
	var k6 := _find_by_id(b6, "kaido", 1)
	_set_no_rng_variance(z6)
	k6["hp"] = 50000
	k6["max_hp"] = 50000
	k6["evasion"] = 0.0
	z6["stacks"]["sword_intent"] = 6
	b6.add_fx(z6, {"t": "taunt", "turns": 2, "source_uid": int(k6["uid"]), "label": "Khiêu khích"})
	var hp_before_6: int = int(k6["hp"])
	_cast_and_end(b6, z6, "ult")
	var dmg_6: int = hp_before_6 - int(k6["hp"])
	var ratio: float = float(dmg_6) / maxf(1.0, float(dmg_0))
	_check(ratio > 1.24 and ratio < 1.36, "Zoro Ult with 6 stacks must deal ~+30%% damage (ratio=%.3f)" % ratio)
	_check(int(z6["stacks"].get("sword_intent", 0)) == 0, "Zoro Ult must consume all 6 stacks")
	b6.free()

	# Case 3: Target dies mid-combo on Ult -> triggers 6-hit follow-up at 30% once only (separate action_id).
	var bf := _make_battle(["zoro"], ["jozu", "jinbei", "kuma", "ace", "sabo", "vivi"], 103, ["zoro"])
	var zf := _find_by_id(bf, "zoro", 0)
	_set_no_rng_variance(zf)
	var front_enemies: Array = bf.frontline(bf.alive_units(1))
	for fe in front_enemies:
		fe["evasion"] = 0.0
		fe["shield"] = 0
		fe["shield_layers"] = []
		fe["paw_pad"] = 0
	front_enemies[0]["hp"] = 100   # dies on hit 1 of 6
	front_enemies[1]["hp"] = 100   # dies during follow-up
	front_enemies[2]["hp"] = 50000 # must NOT be touched (follow-up happens once only)
	var aid_before: int = bf.action_id
	_cast_and_end(bf, zf, "ult")
	_check(not front_enemies[0]["alive"], "First Ult target must die mid-combo")
	_check(not front_enemies[1]["alive"], "Second target must be hit by Ashura follow-up")
	_check(int(front_enemies[2]["hp"]) == 50000, "Ashura follow-up must trigger only once (3rd target untouched)")
	_check(bf.action_id == aid_before + 2, "Ashura follow-up must increment action_id as separate action")
	bf.free()

	# Case 4: Death-save leaves 1 HP, cleanses debuffs, +30 energy (once per battle).
	var bd := _make_battle(["zoro"], ["kaido"], 104, ["zoro"])
	var zd := _find_by_id(bd, "zoro", 0)
	zd["energy"] = 10
	bd.add_fx(zd, {"t": "burn", "turns": 2, "dmg": 100, "source_uid": -1, "label": "Thiêu đốt"})
	bd.apply_damage(zd, 99999, true, -1)
	_check(zd["alive"] and int(zd["hp"]) == 1, "Zoro death-save must leave 1 HP")
	_check(int(zd["energy"]) == 45, "Zoro death-save must grant +35 energy (10->45, got %d)" % int(zd["energy"]))
	_check(not bd.has_fx(zd, "burn"), "Zoro death-save must cleanse all debuffs")
	bd.apply_damage(zd, 99999, true, -1)
	_check(not zd["alive"], "Second lethal hit must kill Zoro")
	bd.free()


# ---------------------------------------------------------------------------
# 2. SHANKS (draft)
# ---------------------------------------------------------------------------

func _test_shanks() -> void:
	# Case 1: Battle start Uy Áp (-8% ATK/MAG), non-stacking refresh, cleansable in 1 cleanse.
	var b := _make_battle(["shanks"], ["kaido", "ace"], 201, ["shanks"])
	var shanks := _find_by_id(b, "shanks", 0)
	var kaido := _find_by_id(b, "kaido", 1)
	var ace := _find_by_id(b, "ace", 1)
	# Force Uy Áp onto kaido deterministically to test stat penalty & refresh & cleanse.
	kaido["fx"].clear()
	b.add_fx(kaido, {"t": "mod", "stat": "atk_mag", "pct": -0.08, "turns": 2, "label": "Uy Áp"})
	_check(is_equal_approx(b.get_stat(kaido, "atk"), float(kaido["atk"]) * 0.92), "Uy Áp must reduce ATK by 8%")
	_check(is_equal_approx(b.get_stat(kaido, "mag"), float(kaido["mag"]) * 0.92), "Uy Áp must reduce MAG by 8%")
	b.add_fx(kaido, {"t": "mod", "stat": "atk_mag", "pct": -0.08, "turns": 2, "label": "Uy Áp"})
	_check(is_equal_approx(b.get_stat(kaido, "atk"), float(kaido["atk"]) * 0.92), "Reapplying Uy Áp must not stack")
	b.cleanse(kaido, 1)
	_check(is_equal_approx(b.get_stat(kaido, "atk"), float(kaido["atk"])), "Cleanse(1) must remove Uy Áp completely")
	# Case 2: +10% dealt damage vs Uy Áp target.
	var mod_no: Dictionary = b.kit(shanks).modify_outgoing(b, shanks, kaido, {"skill_key": "basic"})
	b.add_fx(kaido, {"t": "mod", "stat": "atk_mag", "pct": -0.08, "turns": 2, "label": "Uy Áp"})
	var mod_yes: Dictionary = b.kit(shanks).modify_outgoing(b, shanks, kaido, {"skill_key": "basic"})
	_check(is_equal_approx(float(mod_no.get("dealt", 0.0)), 0.0), "Shanks gets +0% dealt without Uy Áp")
	_check(is_equal_approx(float(mod_yes.get("dealt", 0.0)), 0.10), "Shanks gets +10% dealt with Uy Áp")
	# Case 3a: S1 picks highest power (MAG mage Ace > lower ATK Kaido).
	ace["mag"] = 3000
	kaido["atk"] = 1000
	var s1_t: Array = b.kit(shanks).pick_targets(b, shanks, "s1", shanks["skills"]["s1"])
	_check(s1_t.size() == 1 and int(s1_t[0]["uid"]) == int(ace["uid"]), "Shanks S1 must pick highest main power including MAG")
	# Case 5: Taunt overrides S1.
	b.add_fx(shanks, {"t": "taunt", "turns": 2, "source_uid": int(kaido["uid"]), "label": "Khiêu khích"})
	_set_no_rng_variance(shanks)
	kaido["evasion"] = 0.0
	var k_hp_before: int = int(kaido["hp"])
	var a_hp_before: int = int(ace["hp"])
	_cast_and_end(b, shanks, "s1")
	_check(int(kaido["hp"]) < k_hp_before and int(ace["hp"]) == a_hp_before, "Taunt must redirect Shanks S1 to taunter")
	b.free()

	# Case 3b: S2 column tie-break (most Uy Áp -> fuller column -> smallest col index).
	var bc := _make_battle(["shanks"], ["kaido", "jozu", "jinbei", "ace", "sabo", "vivi"], 202, ["shanks"])
	var sc := _find_by_id(bc, "shanks", 0)
	for u in bc.units:
		if int(u["team"]) == 1:
			u["fx"].clear()
	# Put Uy Áp on 1 unit in col 2 (slot 2) and 1 unit in col 1 (slot 1); kill slot 5 so col 2 has 1 unit, col 1 has 2 units -> must pick col 1.
	for u in bc.units:
		if int(u["team"]) == 1:
			if int(u["slot"]) == 5:
				u["alive"] = false
				u["hp"] = 0
			elif int(u["slot"]) in [1, 2]:
				bc.add_fx(u, {"t": "mod", "stat": "atk_mag", "pct": -0.08, "turns": 2, "label": "Uy Áp"})
	var s2_t: Array = bc.kit(sc).pick_targets(bc, sc, "s2", sc["skills"]["s2"])
	_check(s2_t.size() == 2 and int(s2_t[0]["slot"]) % 3 == 1, "Shanks S2 tie-break must pick fuller column (col 1)")
	bc.free()

	# Case 4: Ult kill triggers shockwave; death-save prevents shockwave.
	var bu := _make_battle(["shanks"], ["whitebeard", "kaido"], 203, ["shanks"])
	var su := _find_by_id(bu, "shanks", 0)
	var wb := _find_by_id(bu, "whitebeard", 1)
	var ku := _find_by_id(bu, "kaido", 1)
	_set_no_rng_variance(su)
	wb["hp"] = 100
	wb["evasion"] = 0.0
	ku["hp"] = 50000
	ku["max_hp"] = 50000
	ku["evasion"] = 0.0
	_cast_and_end(bu, su, "ult")
	_check(wb["alive"] and int(wb["hp"]) == 1, "Whitebeard survives Shanks Ult via death-save")
	_check(int(ku["hp"]) == 50000, "Shanks Ult must NOT fire shockwave when target survives via death-save")
	# Now kill wb (death-save used) -> shockwave MUST fire!
	_cast_and_end(bu, su, "ult")
	_check(not wb["alive"], "Whitebeard dies on second Shanks Ult")
	_check(int(ku["hp"]) < 50000, "Shanks Ult must fire shockwave on actual kill")
	bu.free()


# ---------------------------------------------------------------------------
# 3. MIHAWK (draft)
# ---------------------------------------------------------------------------

func _test_mihawk() -> void:
	# Case 1: Rival = highest power (not cleansable), stack gained AFTER action (cap 3), +8%/stack on Rival.
	var b := _make_battle(["mihawk", "kaido"], ["ace", "jozu"], 301, ["mihawk"])
	var mihawk := _find_by_id(b, "mihawk", 0)
	var ally := _find_by_id(b, "kaido", 0)
	var ace := _find_by_id(b, "ace", 1)
	var jozu := _find_by_id(b, "jozu", 1)
	_set_no_rng_variance(mihawk)
	ace["hp"] = 50000
	ace["max_hp"] = 50000
	ace["evasion"] = 0.0
	jozu["hp"] = 50000
	jozu["max_hp"] = 50000
	jozu["evasion"] = 0.0
	_check(int(mihawk["mihawk_rival_uid"]) == int(ace["uid"]), "Mihawk Rival must be highest power enemy (Ace MAG > Jozu ATK)")
	b.cleanse(ace, 99)
	_check(int(mihawk["mihawk_rival_uid"]) == int(ace["uid"]), "Mihawk Rival must not be cleansable")
	_check(int(mihawk["stacks"].get("duel", 0)) == 0, "Mihawk starts with 0 Duel stacks")
	_cast_and_end(b, mihawk, "basic")
	_check(int(mihawk["stacks"].get("duel", 0)) == 1, "Mihawk gains 1 Duel stack after hitting Rival")
	_cast_and_end(b, mihawk, "basic")
	_cast_and_end(b, mihawk, "basic")
	_cast_and_end(b, mihawk, "basic")
	_check(int(mihawk["stacks"].get("duel", 0)) == 3, "Mihawk Duel stacks must cap at 3")
	var m_rival: Dictionary = b.kit(mihawk).modify_outgoing(b, mihawk, ace, {"skill_key": "basic"})
	var m_other: Dictionary = b.kit(mihawk).modify_outgoing(b, mihawk, jozu, {"skill_key": "basic"})
	_check(is_equal_approx(float(m_rival.get("dealt", 0.0)), 0.24), "Mihawk 3 stacks must grant +24% dealt vs Rival")
	_check(is_equal_approx(float(m_other.get("dealt", 0.0)), 0.0), "Mihawk must grant +0% dealt vs non-Rival")

	# Case 4: Taunt -> no stack gain, no +8%, keeps existing stacks.
	mihawk["stacks"]["duel"] = 2
	b.add_fx(mihawk, {"t": "taunt", "turns": 2, "source_uid": int(jozu["uid"]), "label": "Khiêu khích"})
	_cast_and_end(b, mihawk, "basic")
	_check(int(mihawk["stacks"].get("duel", 0)) == 2, "Taunted Mihawk must keep existing stacks without gaining")
	mihawk["fx"].clear()

	# Case 4b: Block (Chặn đòn) on Rival -> no stack gain, no +8%, keeps existing stacks.
	b.add_fx(jozu, {"t": "block", "turns": 2, "charges": 1, "pct": 0.0, "scope": "all", "single_only": true, "label": "Chặn đòn"})
	var m_blocked: Dictionary = b.kit(mihawk).modify_outgoing(b, mihawk, ace, {"skill_key": "basic", "single_target_action": true})
	_check(is_equal_approx(float(m_blocked.get("dealt", 0.0)), 0.0), "Blocked Mihawk must not get Duel bonus")
	_cast_and_end(b, mihawk, "basic")
	_check(int(mihawk["stacks"].get("duel", 0)) == 2, "Blocked Mihawk must not gain Duel stack")

	# Case 3: Teammate kills Rival -> resets stacks to 0, picks new Rival (Method A).
	ace["hp"] = 1
	_set_no_rng_variance(ally)
	_cast_and_end(b, ally, "basic")
	_check(not ace["alive"], "Teammate kills Mihawk's Rival")
	_check(int(mihawk["stacks"].get("duel", 0)) == 0, "Teammate kill must reset Mihawk Duel stacks to 0 (Method A)")
	_check(int(mihawk["mihawk_rival_uid"]) == int(jozu["uid"]), "Mihawk must select new Rival after teammate kill")

	# Case 2: Self-kill Rival -> keeps 1 stack, +25 energy (max 1x/round).
	mihawk["stacks"]["duel"] = 3
	mihawk["energy"] = 0
	jozu["hp"] = 1
	_cast_and_end(b, mihawk, "basic")
	_check(not jozu["alive"], "Mihawk kills Rival himself")
	_check(int(mihawk["stacks"].get("duel", 0)) == 1, "Mihawk self-kill must keep 1 Duel stack")
	_check(int(mihawk["energy"]) >= 20, "Mihawk self-kill must grant +20 energy")
	b.free()

	# Case 5: S1 +50% damage to Shield.
	var bs := _make_battle(["mihawk"], ["jozu"], 302, ["mihawk"])
	var ms := _find_by_id(bs, "mihawk", 0)
	var js := _find_by_id(bs, "jozu", 1)
	_set_no_rng_variance(ms)
	js["evasion"] = 0.0
	js["hp"] = 50000
	js["max_hp"] = 50000
	bs.add_shield(js, 20000)
	var sh_before: int = int(js["shield"])
	_cast_and_end(bs, ms, "s1")
	var sh_dmg: int = sh_before - int(js["shield"])
	js["shield"] = 0
	js["shield_layers"] = []
	ms["stacks"]["duel"] = 0
	var hp_before: int = int(js["hp"])
	_cast_and_end(bs, ms, "s1")
	var hp_dmg: int = hp_before - int(js["hp"])
	var sh_ratio: float = float(sh_dmg) / maxf(1.0, float(hp_dmg))
	_check(sh_ratio > 1.35 and sh_ratio < 1.65, "Mihawk S1 must deal ~1.5x to Shield (ratio=%.2f)" % sh_ratio)
	bs.free()


# ---------------------------------------------------------------------------
# 4. RAYLEIGH (draft)
# ---------------------------------------------------------------------------

func _test_rayleigh() -> void:
	# Case 1: Ignore DEF 15% on basic/S1/S2, total 30% on Ult; S1 gains obs_haki (cap 2).
	var b := _make_battle(["rayleigh"], ["kaido", "ace"], 401, ["rayleigh"])
	var ray := _find_by_id(b, "rayleigh", 0)
	var kaido := _find_by_id(b, "kaido", 1)
	var ace := _find_by_id(b, "ace", 1)
	_set_no_rng_variance(ray)
	kaido["hp"] = 50000
	kaido["max_hp"] = 50000
	kaido["evasion"] = 0.0
	ace["hp"] = 50000
	ace["max_hp"] = 50000
	ace["evasion"] = 0.0
	_check(int(ray["stacks"].get("obs_haki", 0)) == 1, "Rayleigh starts with 1 Observation Haki stack")
	_check(is_equal_approx(float(b.kit(ray).modify_outgoing(b, ray, kaido, {"skill_key": "basic"}).get("ignore_def", 0.0)), 0.15), "Rayleigh basic ignores 15% DEF")
	_check(is_equal_approx(float(b.kit(ray).modify_outgoing(b, ray, kaido, {"skill_key": "ult"}).get("ignore_def", 0.0)), 0.0), "Rayleigh Ult uses total 30% DEF from .tres (no extra 15%)")
	_cast_and_end(b, ray, "s1")
	_check(int(ray["stacks"].get("obs_haki", 0)) == 2, "Rayleigh S1 hit grants +1 Observation Haki (1->2)")
	_cast_and_end(b, ray, "s1")
	_check(int(ray["stacks"].get("obs_haki", 0)) == 2, "Rayleigh Observation Haki caps at 2")
	# Taunt overrides S1.
	b.add_fx(ray, {"t": "taunt", "turns": 2, "source_uid": int(kaido["uid"]), "label": "Khiêu khích"})
	var k_hp: int = int(kaido["hp"])
	var a_hp: int = int(ace["hp"])
	_cast_and_end(b, ray, "s1")
	_check(int(kaido["hp"]) < k_hp and int(ace["hp"]) == a_hp, "Taunt must redirect Rayleigh S1 to taunter")
	b.free()

	# Case 2: Observation Haki reduces 50% of entire multi-hit single-target (Zoro Ult), then counters 65% ATK, 1x/round.
	var bm1 := _make_battle(["zoro"], ["rayleigh"], 402, ["zoro", "rayleigh"])
	var zm1 := _find_by_id(bm1, "zoro", 0)
	var rm1 := _find_by_id(bm1, "rayleigh", 1)
	_set_no_rng_variance(zm1)
	rm1["hp"] = 50000
	rm1["max_hp"] = 50000
	rm1["evasion"] = 0.0
	rm1["stacks"]["obs_haki"] = 0
	_cast_and_end(bm1, zm1, "ult")
	var dmg_no_obs: int = 50000 - int(rm1["hp"])
	bm1.free()

	var bm2 := _make_battle(["zoro"], ["rayleigh"], 402, ["zoro", "rayleigh"])
	var zm2 := _find_by_id(bm2, "zoro", 0)
	var rm2 := _find_by_id(bm2, "rayleigh", 1)
	_set_no_rng_variance(zm2)
	rm2["hp"] = 50000
	rm2["max_hp"] = 50000
	rm2["evasion"] = 0.0
	rm2["stacks"]["obs_haki"] = 2
	var z_hp_before: int = int(zm2["hp"])
	_cast_and_end(bm2, zm2, "ult")
	var dmg_with_obs: int = 50000 - int(rm2["hp"])
	var obs_ratio: float = float(dmg_with_obs) / maxf(1.0, float(dmg_no_obs))
	_check(obs_ratio > 0.45 and obs_ratio < 0.55, "Observation Haki must halve entire Zoro 6-hit Ult (ratio=%.2f)" % obs_ratio)
	_check(int(rm2["stacks"].get("obs_haki", 0)) == 1, "Observation Haki consumes 1 stack for entire multi-hit action")
	_check(int(zm2["hp"]) < z_hp_before, "Rayleigh must counter-attack after enemy action ends")
	# Second single-target in same round must NOT trigger Observation Haki (1x/round).
	var r_hp_2: int = int(rm2["hp"])
	_cast_and_end(bm2, zm2, "basic")
	_check(int(rm2["stacks"].get("obs_haki", 0)) == 1, "Observation Haki must be limited to 1x/round")
	_check(int(rm2["hp"]) < r_hp_2, "Rayleigh still takes damage on 2nd attack in same round")
	bm2.free()

	# Case 3 & 4: Dodge / AoE / Stun do NOT consume stack; dying prevents counter.
	var be := _make_battle(["akainu"], ["rayleigh"], 403, ["akainu", "rayleigh"])
	var ak := _find_by_id(be, "akainu", 0)
	var re := _find_by_id(be, "rayleigh", 1)
	re["hp"] = 50000
	re["max_hp"] = 50000
	# AoE Ult does NOT consume Observation Haki.
	_cast_and_end(be, ak, "ult")
	_check(int(re["stacks"].get("obs_haki", 0)) == 1, "AoE must not consume Rayleigh Observation Haki")
	# Stunned Rayleigh does NOT trigger Observation Haki.
	be.add_fx(re, {"t": "stun", "turns": 1, "label": "Choáng"})
	_cast_and_end(be, ak, "basic")
	_check(int(re["stacks"].get("obs_haki", 0)) == 1, "Stunned Rayleigh must not consume Observation Haki")
	re["fx"].clear()
	# Dodge does NOT consume stack.
	re["evasion"] = 1.0
	ak["accuracy"] = 0.0
	_cast_and_end(be, ak, "basic")
	_check(int(re["stacks"].get("obs_haki", 0)) == 1, "Dodging must not consume Rayleigh Observation Haki")
	# Dying during action prevents counter.
	re["evasion"] = 0.0
	re["hp"] = 1
	var ak_hp: int = int(ak["hp"])
	_cast_and_end(be, ak, "basic")
	_check(not re["alive"] and int(ak["hp"]) == ak_hp, "Dead Rayleigh must not counter-attack")
	be.free()


# ---------------------------------------------------------------------------
# 5. BUGGY (draft)
# ---------------------------------------------------------------------------

func _test_buggy() -> void:
	# Case 1: +20% evasion via stat_bonus (not legacy +22%); Split reduces 1st single-target ATK by 20% (1x/round).
	var b := _make_battle(["zoro", "ace"], ["buggy"], 501, ["buggy"])
	var zoro := _find_by_id(b, "zoro", 0)
	var ace := _find_by_id(b, "ace", 0)
	var buggy := _find_by_id(b, "buggy", 1)
	_check(is_equal_approx(b.get_stat(buggy, "evasion"), 0.32), "Draft Buggy evasion must be 0.12 + 0.20 = 0.32")
	_set_no_rng_variance(zoro)
	_set_no_rng_variance(ace)
	buggy["hp"] = 50000
	buggy["max_hp"] = 50000
	buggy["evasion"] = -1.0 # disable dodge for Split test
	# Case 2a: MAG attack does NOT consume Split.
	_cast_and_end(b, ace, "basic")
	_check(int(buggy.get("buggy_split_round", -1)) != b.current_round, "MAG attack must not trigger/consume Buggy Split")
	# Case 2b: AoE does NOT consume Split.
	_cast_and_end(b, zoro, "s2")
	_check(int(buggy.get("buggy_split_round", -1)) != b.current_round, "AoE attack must not trigger/consume Buggy Split")
	zoro["fx"].clear()
	# Single-target ATK triggers Split (20% reduction) and consumes for this round.
	var hp_a: int = int(buggy["hp"])
	_cast_and_end(b, zoro, "basic")
	var dmg_split: int = hp_a - int(buggy["hp"])
	_check(int(buggy.get("buggy_split_round", -1)) == b.current_round, "First single-target ATK must trigger Buggy Split")
	var hp_b: int = int(buggy["hp"])
	_cast_and_end(b, zoro, "basic")
	var dmg_full: int = hp_b - int(buggy["hp"])
	var split_ratio: float = float(dmg_split) / maxf(1.0, float(dmg_full))
	_check(split_ratio > 0.72 and split_ratio < 0.88, "Buggy Split must reduce 1st single-target ATK by ~20%% (ratio=%.2f)" % split_ratio)
	b.free()

	# Case 3: Dodge does NOT consume Split; Dodge on AoE triggers 80% ATK counter (1x/round, Method A).
	var bd := _make_battle(["akainu"], ["buggy"], 502, ["buggy"])
	var ak := _find_by_id(bd, "akainu", 0)
	var bg := _find_by_id(bd, "buggy", 1)
	bg["evasion"] = 1.0
	ak["accuracy"] = 0.0
	var ak_hp_0: int = int(ak["hp"])
	_cast_and_end(bd, ak, "ult") # AoE dodged -> Method A counters!
	_check(int(ak["hp"]) < ak_hp_0, "Buggy must counter on dodging AoE (Method A)")
	_check(int(bg.get("buggy_split_round", -1)) != bd.current_round, "Dodging must not consume Buggy Split")
	var ak_hp_1: int = int(ak["hp"])
	_cast_and_end(bd, ak, "basic") # 2nd dodge in same round -> no counter
	_check(int(ak["hp"]) == ak_hp_1, "Buggy dodge counter must be limited to 1x/round")
	bd.free()

	# Case 4: S1 does not double-hit single remaining enemy; S2 splashes adjacent same-row only; Taunt overrides basic.
	var bs := _make_battle(["buggy"], ["kaido"], 503, ["buggy"])
	var bgs := _find_by_id(bs, "buggy", 0)
	var ks := _find_by_id(bs, "kaido", 1)
	var s1_single: Array = bs.kit(bgs).pick_targets(bs, bgs, "s1", bgs["skills"]["s1"])
	_check(s1_single.size() == 1 and int(s1_single[0]["uid"]) == int(ks["uid"]), "Buggy S1 must not hit same enemy twice when only 1 enemy alive")
	bs.free()

	var ba := _make_battle(["buggy"], ["jozu", "jinbei", "kuma", "ace", "sabo", "vivi"], 504, ["buggy"])
	var bga := _find_by_id(ba, "buggy", 0)
	_set_no_rng_variance(bga)
	var front: Array = []
	var back: Array = []
	for u in ba.units:
		if int(u["team"]) == 1:
			u["hp"] = 50000
			u["max_hp"] = 50000
			u["evasion"] = 0.0
			u["shield"] = 0
			u["shield_layers"] = []
			if ba.is_front_slot(int(u["slot"])):
				front.append(u)
			else:
				back.append(u)
	# Make middle front slot (slot 4) lowest HP -> S2 splashes slots 3 and 5, NOT back row!
	for f in front:
		if int(f["slot"]) == 4:
			f["hp"] = 10000
	_cast_and_end(ba, bga, "s2")
	for f in front:
		_check(int(f["hp"]) < (10000 if int(f["slot"]) == 4 else 50000), "Buggy S2 must hit middle front and both adjacent front slots")
	for bk in back:
		_check(int(bk["hp"]) == 50000, "Buggy S2 must not splash back row")
	ba.free()


# ---------------------------------------------------------------------------
# 6. AKAINU (draft)
# ---------------------------------------------------------------------------

func _test_akainu() -> void:
	# Case 1: Method A — Magma Scorch reduces DEF 15%; draft Akainu is NOT immune to Burn.
	var b := _make_battle(["akainu"], ["ace", "jozu"], 601, ["akainu"])
	var ak := _find_by_id(b, "akainu", 0)
	var ace := _find_by_id(b, "ace", 1)
	var kaido := _find_by_id(b, "jozu", 1)
	b.apply_status(ace, ak, {"t": "burn", "turns": 2, "chance": 1.0, "guaranteed": true})
	_check(b.has_fx(ak, "burn"), "Draft Akainu must NOT be immune to Burn (Method A)")
	var def_before: float = b.get_stat(kaido, "def")
	b.apply_status(ak, kaido, {"t": "magma_scorch", "turns": 2, "chance": 1.0, "guaranteed": true})
	_check(is_equal_approx(def_before - b.get_stat(kaido, "def"), float(kaido["def"]) * 0.15), "Magma Scorch must keep -15% DEF (Method A)")

	# Case 2: Execution <= 10% HP with Magma Scorch ignores Shield; Burn alone does NOT execute; AoE S1 does NOT execute.
	_set_no_rng_variance(ak)
	ak["mag"] = 10 # tiny hit so main hit itself won't kill; tests Execution specifically!
	ace["evasion"] = 0.0
	kaido["evasion"] = 0.0
	ace["max_hp"] = 10000
	ace["hp"] = 800 # 8% HP
	b.add_fx(ace, {"t": "burn", "turns": 2, "dmg": 100, "source_uid": -1, "label": "Thiêu đốt"})
	kaido["max_hp"] = 10000
	kaido["hp"] = 900 # 9% HP, has magma_scorch + huge Shield
	b.add_shield(kaido, 99999)
	# S1 (row AoE) must NOT execute kaido.
	_cast_and_end(b, ak, "s1")
	_check(kaido["alive"], "Akainu AoE S1 must NOT trigger Execution")
	# S2 (no magma_scorch on_hit) on Ace (Burn only, lowest ratio 8%) must NOT execute Ace.
	ace["fx"].clear()
	b.add_fx(ace, {"t": "burn", "turns": 2, "dmg": 100, "source_uid": -1, "label": "Thiêu đốt"})
	_cast_and_end(b, ak, "s2")
	_check(ace["alive"], "Burn alone must NOT trigger Akainu Execution")
	# Basic on Kaido (Magma Scorch + <=10% HP + huge Shield) MUST execute Kaido ignoring Shield!
	ace["hp"] = 5000
	_cast_and_end(b, ak, "basic")
	_check(not kaido["alive"], "Akainu Execution must kill <=10% HP Magma Scorch target ignoring Shield")
	b.free()

	# Case 3: Execution respects death-save; if main hit triggered death-save, Execution does NOT kill in same action.
	var bw := _make_battle(["akainu"], ["whitebeard"], 602, ["akainu"])
	var akw := _find_by_id(bw, "akainu", 0)
	var wb := _find_by_id(bw, "whitebeard", 1)
	_set_no_rng_variance(akw)
	wb["evasion"] = 0.0
	wb["hp"] = 500 # main hit will be lethal -> triggers Whitebeard death-save -> Execution must NOT kill in same action!
	bw.apply_status(akw, wb, {"t": "magma_scorch", "turns": 2, "chance": 1.0, "guaranteed": true})
	_cast_and_end(bw, akw, "s2")
	_check(wb["alive"] and int(wb["hp"]) == 1, "Execution must not kill Whitebeard in same action main hit triggered death-save")
	bw.free()

	# Case 4: S2 targets burning/scorched enemy with +25% ignore DEF; Taunt overrides S2.
	var bs := _make_battle(["akainu"], ["jozu", "ace"], 603, ["akainu"])
	var aks := _find_by_id(bs, "akainu", 0)
	var ks := _find_by_id(bs, "jozu", 1)
	var aces := _find_by_id(bs, "ace", 1)
	ks["hp"] = 2000 # lower HP%
	aces["hp"] = 8000 # higher HP% but burning
	bs.add_fx(aces, {"t": "burn", "turns": 2, "dmg": 100, "source_uid": -1, "label": "Thiêu đốt"})
	var s2_pick: Array = bs.kit(aks).pick_targets(bs, aks, "s2", aks["skills"]["s2"])
	_check(s2_pick.size() == 1 and int(s2_pick[0]["uid"]) == int(aces["uid"]), "Akainu S2 must prioritize Burning/Scorched enemy")
	var s2_mod: Dictionary = bs.kit(aks).modify_outgoing(bs, aks, aces, {"skill_key": "s2"})
	_check(is_equal_approx(float(s2_mod.get("ignore_def", 0.0)), 0.25), "Akainu S2 must ignore 25% DEF vs Burning/Scorched target")
	# Taunt overrides S2.
	bs.add_fx(aks, {"t": "taunt", "turns": 2, "source_uid": int(ks["uid"]), "label": "Khiêu khích"})
	_set_no_rng_variance(aks)
	ks["evasion"] = 0.0
	var k_hp_before: int = int(ks["hp"])
	var a_hp_before: int = int(aces["hp"])
	_cast_and_end(bs, aks, "s2")
	_check(int(ks["hp"]) < k_hp_before and int(aces["hp"]) == a_hp_before, "Taunt must redirect Akainu S2 to taunter")
	bs.free()


# ---------------------------------------------------------------------------
# 7. KIZARU (draft)
# ---------------------------------------------------------------------------

func _test_kizaru() -> void:
	# Case 1: +12% SPD; SPD diff +4% crit / +8% crit_dmg per 10 SPD (cap +20/+40); slower = 0 penalty.
	var b := _make_battle(["kizaru"], ["kaido", "jozu", "jinbei", "ace", "sabo", "vivi"], 701, ["kizaru"])
	var kiz := _find_by_id(b, "kizaru", 0)
	var kaido := _find_by_id(b, "kaido", 1)
	_check(is_equal_approx(b.get_stat(kiz, "spd"), 120.0 * 1.15), "Kizaru SPD must be 120 * 1.15 = 138.0")
	kaido["spd"] = 50 # diff > 50 -> capped at 5 edges
	var mod_fast: Dictionary = b.kit(kiz).modify_outgoing(b, kiz, kaido, {"skill_key": "basic"})
	_check(is_equal_approx(float(mod_fast.get("crit", 0.0)), 0.20) and is_equal_approx(float(mod_fast.get("crit_dmg", 0.0)), 0.40), "Kizaru SPD bonus must cap at +20% crit / +40% crit_dmg")
	kaido["spd"] = 200 # slower -> no penalty
	var mod_slow: Dictionary = b.kit(kiz).modify_outgoing(b, kiz, kaido, {"skill_key": "basic"})
	_check(is_equal_approx(float(mod_slow.get("crit", 0.0)), 0.0) and is_equal_approx(float(mod_slow.get("crit_dmg", 0.0)), 0.0), "Kizaru slower than target must have 0 penalty")

	# Case 2: Prey = back row lowest current HP at round start, fallback to front row, Taunt overrides.
	var back_units: Array = []
	var front_units: Array = []
	for u in b.units:
		if int(u["team"]) == 1:
			u["hp"] = 50000
			u["max_hp"] = 50000
			u["evasion"] = 0.0
			if b.is_front_slot(int(u["slot"])):
				front_units.append(u)
			else:
				back_units.append(u)
	back_units[1]["hp"] = 4000
	b.kit(kiz).on_round_start(b, kiz, 1)
	_check(int(kiz["kizaru_prey_uid"]) == int(back_units[1]["uid"]), "Kizaru must pick lowest HP back-row enemy as prey")
	# Kill all back-row -> fallback to front-row lowest HP.
	for bu in back_units:
		bu["alive"] = false
		bu["hp"] = 0
	front_units[2]["hp"] = 3000
	var fallback_pick: Array = b.kit(kiz).pick_targets(b, kiz, "basic", kiz["skills"]["basic"])
	_check(fallback_pick.size() == 1 and int(fallback_pick[0]["uid"]) == int(front_units[2]["uid"]), "Kizaru must fallback to front-row lowest HP when back row is dead")
	# Taunt overrides prey.
	b.add_fx(kiz, {"t": "taunt", "turns": 2, "source_uid": int(front_units[0]["uid"]), "label": "Khiêu khích"})
	_set_no_rng_variance(kiz)
	var f0_hp: int = int(front_units[0]["hp"])
	var f2_hp: int = int(front_units[2]["hp"])
	_cast_and_end(b, kiz, "basic")
	_check(int(front_units[0]["hp"]) < f0_hp and int(front_units[2]["hp"]) == f2_hp, "Taunt must redirect Kizaru basic to taunter")
	b.free()

	# Case 3: S2 2 hits: does NOT switch target if prey dies on hit 1; hit 2 gets +35% crit if target < 50% HP.
	var bs2 := _make_battle(["kizaru"], ["kaido", "jozu", "jinbei", "ace", "sabo", "vivi"], 702, ["kizaru"])
	var ks2 := _find_by_id(bs2, "kizaru", 0)
	_set_no_rng_variance(ks2)
	var back2: Array = []
	for u in bs2.units:
		if int(u["team"]) == 1:
			u["hp"] = 50000
			u["max_hp"] = 50000
			u["evasion"] = 0.0
			if not bs2.is_front_slot(int(u["slot"])):
				back2.append(u)
	back2[0]["hp"] = 100 # dies on hit 1 of S2
	back2[0]["spd"] = 200
	var mod_hit2: Dictionary = bs2.kit(ks2).modify_outgoing(bs2, ks2, back2[0], {"skill_key": "s2", "hit_index": 1})
	_check(is_equal_approx(float(mod_hit2.get("crit", 0.0)), 0.35), "Kizaru S2 hit 2 must add +35% crit when target < 50% HP")
	ks2["energy"] = 0
	bs2.kit(ks2).on_round_start(bs2, ks2, 1)
	_cast_and_end(bs2, ks2, "s2")
	_check(not back2[0]["alive"], "Prey dies on S2 hit 1")
	_check(int(back2[1]["hp"]) == 50000 and int(back2[2]["hp"]) == 50000, "Kizaru S2 must not switch targets between hit 1 and hit 2")
	_check(int(ks2["energy"]) >= 15, "Kizaru self-kill must grant +15 energy")
	bs2.free()

	# Case 4: Ult hits prey + same-row allies (up to 2), NOT other row; kill energy capped 1x/round.
	var bu := _make_battle(["kizaru"], ["kaido", "jozu", "jinbei", "ace", "sabo", "vivi"], 703, ["kizaru"])
	var ku := _find_by_id(bu, "kizaru", 0)
	_set_no_rng_variance(ku)
	var b_row: Array = []
	var f_row: Array = []
	for u in bu.units:
		if int(u["team"]) == 1:
			u["hp"] = 50000
			u["max_hp"] = 50000
			u["evasion"] = 0.0
			if bu.is_front_slot(int(u["slot"])):
				f_row.append(u)
			else:
				b_row.append(u)
	b_row[0]["hp"] = 100
	b_row[1]["hp"] = 100
	ku["energy"] = 0
	bu.kit(ku).on_round_start(bu, ku, 1)
	_cast_and_end(bu, ku, "ult")
	_check(not b_row[0]["alive"] and not b_row[1]["alive"] and int(b_row[2]["hp"]) < 50000, "Kizaru Ult must hit prey and both same-row allies")
	for fu in f_row:
		_check(int(fu["hp"]) == 50000, "Kizaru Ult must not hit front row when prey is in back row")
	_check(int(ku["energy"]) == 20, "Kizaru kill energy must trigger at most 1x/round (got %d)" % int(ku["energy"]))
	bu.free()


# ---------------------------------------------------------------------------
# 8. KAIDO (draft)
# ---------------------------------------------------------------------------

func _test_kaido() -> void:
	# Case 1: Combo nhiều hit bị khiên hấp thụ -> chỉ nhận 1 Túy Long (tối đa 4).
	var b := _make_battle(["zoro"], ["kaido"], 801, ["zoro", "kaido"])
	var zoro := _find_by_id(b, "zoro", 0)
	var kaido := _find_by_id(b, "kaido", 1)
	_set_no_rng_variance(zoro)
	kaido["evasion"] = 0.0
	b.add_shield(kaido, 50000)
	_cast_and_end(b, zoro, "s1") # 3 hits absorbed by shield
	_check(int(kaido["stacks"].get("drunken_dragon", 0)) == 1, "Kaido multi-hit absorbed by shield must grant only 1 Drunken Dragon stack")
	_check(is_equal_approx(b.kit(kaido).taken_bonus(b, zoro, kaido, {}), -0.13), "Kaido taken_bonus must be -0.10 - 0.03*1 = -0.13")
	b.free()

	# Case 2 & 3: Đòn Xuyên hàng gặp Khiêu khích -> vẫn đánh Kaido; khiên S2 bị phá nhưng khiên Ult còn -> Khiêu khích kết thúc và phản công 1 lần.
	var b2 := _make_battle(["shanks"], ["kaido", "ace"], 802, ["shanks", "kaido"])
	var shanks := _find_by_id(b2, "shanks", 0)
	var k2 := _find_by_id(b2, "kaido", 1)
	var ace := _find_by_id(b2, "ace", 1)
	_set_no_rng_variance(shanks)
	k2["evasion"] = 0.0
	k2["accuracy"] = 1.0
	shanks["effect_res"] = 0.0
	ace["evasion"] = 0.0
	ace["mag"] = 5000 # higher power so Shanks S1 (pierce) would pick Ace without Taunt
	_cast_and_end(b2, k2, "s2") # creates dragon_scales + taunts shanks
	_cast_and_end(b2, k2, "ult") # adds flame_dragon shield layer
	_check(b2.has_fx(shanks, "taunt"), "Kaido S2 must taunt Shanks")
	# Make dragon_scales shield small so Shanks S1 breaks S2 shield while Ult shield remains!
	for layer in k2["shield_layers"]:
		if String(layer["id"]) == "dragon_scales":
			layer["amount"] = 100
	k2["shield"] = b2.shield_layer_amount(k2, "dragon_scales") + b2.shield_layer_amount(k2, "flame_dragon")
	var sh_hp_before: int = int(shanks["hp"])
	var ace_hp_before: int = int(ace["hp"])
	_cast_and_end(b2, shanks, "s1") # pierce attack must hit Kaido due to Taunt, break dragon_scales
	_check(int(ace["hp"]) == ace_hp_before, "Pierce S1 must still hit Taunting Kaido, not Ace")
	_check(not b2.has_fx(shanks, "taunt"), "Breaking Dragon Scales shield must end Taunt even while Ult shield remains")
	_check(b2.shield_layer_amount(k2, "flame_dragon") > 0, "Ult shield layer must remain after Dragon Scales breaks")
	_check(int(shanks["hp"]) < sh_hp_before, "Kaido must counter-attack once when Dragon Scales breaks")
	b2.free()

	# Case 4: Kaido nhận đòn chí tử -> nội tại hồi phục không cứu sống; xuống dưới 30% còn sống -> hồi 22% HP + 35 nộ.
	var b3 := _make_battle(["mihawk"], ["kaido"], 803, ["mihawk", "kaido"])
	var k3 := _find_by_id(b3, "kaido", 1)
	b3.apply_damage(k3, int(k3["hp"]) + 5000, true, -1)
	_check(not k3["alive"], "Draft Kaido lethal hit must NOT be saved by rebirth passive")
	b3.free()

	var b4 := _make_battle(["mihawk"], ["kaido"], 804, ["mihawk", "kaido"])
	var k4 := _find_by_id(b4, "kaido", 1)
	k4["energy"] = 10
	b4.apply_damage(k4, int(round(float(k4["max_hp"]) * 0.75)), true, -1) # drops to 25% HP (alive)
	_check(k4["alive"] and int(k4["energy"]) == 45, "Draft Kaido surviving below 30%% HP must gain +35 energy (10->45, got %d)" % int(k4["energy"]))
	b4.free()


# ---------------------------------------------------------------------------
# 9. SENGOKU (draft)
# ---------------------------------------------------------------------------

func _test_sengoku() -> void:
	# Case 1: Fleet Command +8% DEF / +12% Kháng, mất khi Sengoku gục.
	var b := _make_battle(["akainu"], ["sengoku", "kaido", "jinbei", "ace", "sabo", "vivi"], 901, ["akainu", "sengoku"])
	var sg := _find_by_id(b, "sengoku", 1)
	var ace := _find_by_id(b, "ace", 1)
	var sabo := _find_by_id(b, "sabo", 1)
	var vivi := _find_by_id(b, "vivi", 1)
	_check(is_equal_approx(b.get_stat(ace, "def"), float(ace["def"]) * 1.08), "Sengoku Fleet Command must grant +8% DEF")
	_check(is_equal_approx(b.get_stat(ace, "effect_res"), float(ace["effect_res"]) + 0.12), "Sengoku Fleet Command must grant +12% effect_res")

	# Case 2: AoE đánh nhiều đồng đội hàng sau -> chỉ hộ vệ 1 người (HP% thấp nhất), 30% raw, không tính DEF Sengoku lần nữa nhưng khiên vẫn hấp thụ.
	var ak := _find_by_id(b, "akainu", 0)
	_set_no_rng_variance(ak)
	for u in b.units:
		if int(u["team"]) == 1:
			u["evasion"] = 0.0
			u["hp"] = 50000
			u["max_hp"] = 50000
	ace["hp"] = 20000 # lowest ratio among back row (40%)
	sabo["hp"] = 40000
	vivi["hp"] = 45000
	b.add_shield(sg, 30000)
	var sg_sh_before: int = int(sg["shield"])
	_cast_and_end(b, ak, "ult")
	_check(int(sg["shield"]) < sg_sh_before, "Sengoku shield must absorb redirected guard damage")
	_check(int(sg["redirect_counts"].get("fleet_guard", 0)) == 1, "Sengoku AoE guard must trigger only once for lowest-HP% backliner")

	# Case 3: Sengoku gục -> Fleet Command biến mất.
	var ace_def_before: float = b.get_stat(ace, "def")
	b.apply_damage(sg, 999999, true, -1)
	_check(not sg["alive"], "Sengoku dies")
	_check(is_equal_approx(ace_def_before - b.get_stat(ace, "def"), float(ace["def"]) * 0.08), "Fleet Command DEF must disappear when Sengoku dies")
	b.free()

	# Case 4: Đòn đã bị Jozu Chặn -> không tiếp tục Hộ vệ.
	var bj := _make_battle(["mihawk"], ["sengoku", "jozu", "jinbei", "ace", "sabo", "vivi"], 902, ["mihawk", "sengoku", "jozu"])
	var mh := _find_by_id(bj, "mihawk", 0)
	var sgj := _find_by_id(bj, "sengoku", 1)
	var jz := _find_by_id(bj, "jozu", 1)
	_set_no_rng_variance(mh)
	for u in bj.units:
		if int(u["team"]) == 1:
			u["evasion"] = 0.0
			u["hp"] = 50000
			u["max_hp"] = 50000
	_cast_and_end(bj, jz, "s2") # Diamond Protection active
	var sgj_hp_before: int = int(sgj["hp"])
	_cast_and_end(bj, mh, "basic") # blocked by Jozu
	_check(int(sgj["hp"]) == sgj_hp_before and int(sgj["redirect_counts"].get("fleet_guard", 0)) == 0, "Blocked hit must not trigger Sengoku guard")
	bj.free()


# ---------------------------------------------------------------------------
# 10. JOZU (draft)
# ---------------------------------------------------------------------------

func _test_jozu() -> void:
	# Case 1: +20% DEF, sát thương MAG -> tích Giáp Kim Cương nhưng không phản ST vật lý.
	var b := _make_battle(["akainu", "zoro"], ["jozu", "ace"], 1001, ["akainu", "zoro", "jozu"])
	var ak := _find_by_id(b, "akainu", 0)
	var zoro := _find_by_id(b, "zoro", 0)
	var jozu := _find_by_id(b, "jozu", 1)
	var ace := _find_by_id(b, "ace", 1)
	_check(is_equal_approx(b.get_stat(jozu, "def"), float(jozu["def"]) * 1.20), "Draft Jozu base DEF must be +20%")
	_set_no_rng_variance(ak)
	_set_no_rng_variance(zoro)
	jozu["evasion"] = 0.0
	jozu["hp"] = 50000
	jozu["max_hp"] = 50000
	ace["hp"] = 50000
	ace["max_hp"] = 50000
	var ak_hp_before: int = int(ak["hp"])
	b.add_fx(ak, {"t": "taunt", "turns": 2, "source_uid": int(jozu["uid"]), "label": "Khiêu khích"})
	_cast_and_end(b, ak, "basic") # MAG hit
	_check(int(jozu["stacks"].get("diamond_facet", 0)) == 1, "MAG hit must still grant 1 Diamond Facet")
	_check(int(ak["hp"]) == ak_hp_before, "MAG hit must not trigger Jozu physical reflect")

	# Case 2: Phản ST vật lý có trần 80% DEF hiện tại/hành động.
	jozu["hp"] = 500000
	jozu["max_hp"] = 500000
	jozu["jozu_facets"] = 4
	jozu["stacks"]["diamond_facet"] = 4
	zoro["atk"] = 100000 # huge physical hit to test reflect cap
	b.add_fx(zoro, {"t": "taunt", "turns": 2, "source_uid": int(jozu["uid"]), "label": "Khiêu khích"})
	var z_hp_before: int = int(zoro["hp"])
	_cast_and_end(b, zoro, "basic")
	var reflected: int = z_hp_before - int(zoro["hp"])
	var expected_cap: int = int(round(float(b.get_stat(jozu, "def")) * 0.8))
	_check(reflected > 0 and reflected <= expected_cap + 1, "Jozu physical reflect must be capped at 80%% current DEF (got %d, cap %d)" % [reflected, expected_cap])
	b.free()

	# Case 3: Jozu bị Choáng -> không Chặn đòn; bị Câm lặng -> vẫn Chặn; Jozu chết giữa combo -> hit còn lại không chuyển về đồng đội.
	var b2 := _make_battle(["zoro"], ["jozu", "ace"], 1002, ["zoro", "jozu"])
	var z2 := _find_by_id(b2, "zoro", 0)
	var j2 := _find_by_id(b2, "jozu", 1)
	var a2 := _find_by_id(b2, "ace", 1)
	_set_no_rng_variance(z2)
	j2["evasion"] = 0.0
	a2["evasion"] = 0.0
	a2["hp"] = 1000 # lowest HP so Zoro Ult targets Ace
	_cast_and_end(b2, j2, "s2") # Diamond Protection
	b2.add_fx(j2, {"t": "stun", "turns": 1, "label": "Choáng"})
	b2.add_fx(z2, {"t": "taunt", "turns": 2, "source_uid": int(a2["uid"]), "label": "Khiêu khích"})
	var a2_total_stun: int = int(a2["hp"]) + int(a2["shield"])
	_cast_and_end(b2, z2, "basic") # stunned Jozu cannot block
	_check(int(a2["hp"]) + int(a2["shield"]) < a2_total_stun, "Stunned Jozu must NOT block")
	j2["fx"].clear()
	_cast_and_end(b2, j2, "s2")
	b2.add_fx(j2, {"t": "silence", "turns": 1, "label": "Câm lặng"})
	j2["hp"] = 50 # dies on hit 1 of Zoro S1 (3 hits)
	j2["shield"] = 0
	j2["shield_layers"] = []
	a2["hp"] = 5000
	var a2_hp_sil: int = int(a2["hp"])
	_cast_and_end(b2, z2, "s1") # silenced Jozu MUST block (z2 targets a2), dies on hit 1, hits 2-3 must NOT go back to Ace!
	_check(not j2["alive"] and int(a2["hp"]) == a2_hp_sil, "Silenced Jozu must still block; dying mid-combo must not redirect remaining hits to ally")
	b2.free()


# ---------------------------------------------------------------------------
# 11. JINBEI (draft)
# ---------------------------------------------------------------------------

func _test_jinbei() -> void:
	# Case 1: Đồng đội trên 40% HP bị combo kéo xuống thấp -> không kích hoạt Hải Lưu Bảo Hộ giữa combo.
	var b := _make_battle(["zoro"], ["jinbei", "ace", "sabo"], 1101, ["zoro", "jinbei"])
	var zoro := _find_by_id(b, "zoro", 0)
	var jinbei := _find_by_id(b, "jinbei", 1)
	var ace := _find_by_id(b, "ace", 1)
	var sabo := _find_by_id(b, "sabo", 1)
	_set_no_rng_variance(zoro)
	ace["evasion"] = 0.0
	sabo["evasion"] = 0.0
	ace["max_hp"] = 10000
	ace["hp"] = 4500 # 45% > 40% before action!
	sabo["max_hp"] = 10000
	sabo["hp"] = 9000
	jinbei["hp"] = 5000
	_cast_and_end(b, zoro, "s1") # 3 hits drop Ace below 40% mid-combo
	_check(not bool(jinbei.get("jinbei_rescue_used", false)), "Jinbei rescue must NOT trigger mid-combo when ally started >= 40% HP")

	# Case 2: AoE đánh nhiều đồng đội trọng thương -> chỉ bảo vệ 1 người (HP% thấp nhất) + Jinbei hồi 4% HP, 1x/hiệp.
	ace["hp"] = 2000 # 20%
	sabo["hp"] = 3000 # 30%
	var j_hp_before: int = int(jinbei["hp"])
	_cast_and_end(b, zoro, "s2") # hits all (3-unit team = same row)
	_check(bool(jinbei.get("jinbei_rescue_used", false)), "Jinbei rescue must trigger for <40% HP ally")
	_check(int(jinbei.get("jinbei_pick_uid", -1)) == int(ace["uid"]), "Jinbei AoE rescue must pick lowest-HP% ally (Ace)")
	_check(int(jinbei["hp"]) > j_hp_before - 3000, "Jinbei heals 4% max HP on rescue")

	# Case 3: S2 creates 8% shield for team, 12% for lowest other ally; Ult Thủy Triều Hộ Thể -10% taken_direct, mất ngay khi dispel.
	_cast_and_end(b, jinbei, "ult")
	_check(is_equal_approx(b.fx_sum(ace, "taken_direct"), -0.10), "Jinbei Ult must grant -10% taken_direct")
	b.dispel(ace, 1)
	_check(is_equal_approx(b.fx_sum(ace, "taken_direct"), 0.0), "Dispel must immediately remove Thủy Triều Hộ Thể")
	b.free()


# ---------------------------------------------------------------------------
# 12. KUMA (draft)
# ---------------------------------------------------------------------------

func _test_kuma() -> void:
	# Case 1: Combo nhiều hit -> chỉ tiêu hao 1 Paw Pad; Pain Bubble đầy -> vẫn giảm 50% ST, phần dư mất.
	var b := _make_battle(["zoro"], ["kuma", "ace"], 1201, ["zoro", "kuma"])
	var zoro := _find_by_id(b, "zoro", 0)
	var kuma := _find_by_id(b, "kuma", 1)
	var ace := _find_by_id(b, "ace", 1)
	_set_no_rng_variance(zoro)
	kuma["evasion"] = 0.0
	kuma["paw_pad"] = 2
	kuma["hp"] = 50000
	kuma["max_hp"] = 50000
	b.add_fx(zoro, {"t": "taunt", "turns": 2, "source_uid": int(kuma["uid"]), "label": "Khiêu khích"})
	_cast_and_end(b, zoro, "s1") # 3 hits
	_check(int(kuma["paw_pad"]) == 1, "Kuma multi-hit combo must consume only 1 Paw Pad (2->1)")
	var cap: int = int(round(float(kuma["max_hp"]) * 0.30))
	kuma["store"] = cap
	var k_hp_before: int = int(kuma["hp"])
	_cast_and_end(b, zoro, "basic")
	_check(int(kuma["paw_pad"]) == 0 and int(kuma["store"]) == cap, "Full Pain Bubble must still consume Paw Pad & cap store at 30% max HP")
	_check(int(kuma["hp"]) < k_hp_before, "Kuma still takes remaining 50% damage")

	# Case 2: Pain Extraction hồi tràn HP -> chỉ tích từ HP thực tế hồi + debuff thực sự xóa.
	kuma["store"] = 0
	ace["hp"] = ace["max_hp"] - 200 # only 200 missing HP!
	b.add_fx(ace, {"t": "burn", "turns": 2, "dmg": 100, "source_uid": -1, "label": "Thiêu đốt"})
	_cast_and_end(b, kuma, "s2")
	var expected_store: int = int(round(200.0 * 0.5 + float(kuma["max_hp"]) * 0.02 * 1.0))
	_check(int(kuma["store"]) == expected_store, "Pain Extraction must store only actual healed HP + removed debuffs (got %d, exp %d)" % [int(kuma["store"]), expected_store])

	# Case 3: Ultimate giảm 20 nộ; mục tiêu né -> mất phần Pain Bubble phân bổ.
	kuma["accuracy"] = 1.0
	zoro["effect_res"] = 0.0
	var reduced_ok := false
	for _try in 5:
		zoro["energy"] = 50
		_cast_and_end(b, kuma, "ult")
		if int(zoro["energy"]) == 40:
			reduced_ok = true
			break
	# Zoro gets +10 energy from taking hit (50->60), then -20 from Ursus Shock -> 40!
	_check(reduced_ok, "Kuma Ult must reduce energy by 20 after hit gain (50+10-20=40)")
	_check(int(kuma["store"]) == 0, "Kuma Ult must empty Pain Bubble")
	b.free()


# ---------------------------------------------------------------------------
# 13. WHITEBEARD (draft)
# ---------------------------------------------------------------------------

func _test_whitebeard() -> void:
	# Case 1: +8% HP, +15% DEF; 1 hành động vượt cả 2 mốc 70% và 35% -> 2 tầng nhưng chỉ phản kích 1 lần.
	var b := _make_battle(["whitebeard"], ["kaido"], 1301, ["whitebeard", "kaido"])
	var wb := _find_by_id(b, "whitebeard", 0)
	var kaido := _find_by_id(b, "kaido", 1)
	_check(int(wb["max_hp"]) == int(round(13800.0 * 1.08)), "Draft Whitebeard must have +8% max HP")
	_check(is_equal_approx(b.get_stat(wb, "def"), 700.0 * 1.15), "Draft Whitebeard must have +15% DEF")
	kaido["hp"] = 50000
	kaido["max_hp"] = 50000
	wb["hp"] = int(round(float(wb["max_hp"]) * 0.25)) # crossed both 70% and 35%
	b.kit(wb).on_passive_check(b, wb)
	_check(int(wb["stacks"].get("quake_counter", 0)) == 2, "Crossing both 70% and 35% grants 2 Will stacks")
	var dmg_once: int = 50000 - int(kaido["hp"])
	_check(dmg_once > 0 and dmg_once < 2000, "Crossing both thresholds fires only 1 quake counter (dmg=%d)" % dmg_once)

	# Case 2: Chống chí tử ở hit đầu -> hit sau vẫn giết được.
	wb["hp"] = 100
	b.apply_damage(wb, 5000, true, -1)
	_check(wb["alive"] and int(wb["hp"]) == 1 and int(wb["shield"]) > 0, "Whitebeard death-save leaves 1 HP + 15% shield")
	b.apply_damage(wb, 50000, true, -1)
	_check(not wb["alive"], "Subsequent lethal hit kills Whitebeard after death-save used")
	b.free()

	# Case 3: S2 phá khiên (+50% lên khiên) -> phần tăng thêm không tràn sang HP; Ult chốt HP/ATK trước thi triển.
	var b2 := _make_battle(["whitebeard"], ["jozu"], 1302, ["whitebeard", "jozu"])
	var wb2 := _find_by_id(b2, "whitebeard", 0)
	var jz := _find_by_id(b2, "jozu", 1)
	_set_no_rng_variance(wb2)
	jz["evasion"] = 0.0
	wb2["hp"] = int(round(float(wb2["max_hp"]) * 0.30)) # 70% lost -> 23 steps -> +230% dealt & +25% ignore_def
	b2.kit(wb2).pick_targets(b2, wb2, "ult", wb2["skills"]["ult"])
	wb2["hp"] = wb2["max_hp"] # healed AFTER cast started -> snapshot must NOT change!
	var mod: Dictionary = b2.kit(wb2).modify_outgoing(b2, wb2, jz, {"skill_key": "ult"})
	_check(float(mod.get("dealt", 0.0)) >= 2.29 and is_equal_approx(float(mod.get("ignore_def", 0.0)), 0.25), "Whitebeard Ult must keep snapshotted HP/ATK even if healed mid-cast")
	b2.free()


# ---------------------------------------------------------------------------
# 14. GARP (draft)
# ---------------------------------------------------------------------------

func _test_garp() -> void:
	# Case 1: Phá khiên + hạ địch trong cùng 1 đòn -> chỉ nhận 1 Haki Anh Hùng (+15 nộ); đầy 3 tầng không nhận nộ.
	var b := _make_battle(["garp"], ["jozu", "ace"], 1401, ["garp", "jozu"])
	var garp := _find_by_id(b, "garp", 0)
	var jozu := _find_by_id(b, "jozu", 1)
	var ace := _find_by_id(b, "ace", 1)
	_set_no_rng_variance(garp)
	jozu["evasion"] = 0.0
	ace["evasion"] = 0.0
	b.add_shield(jozu, 100)
	b.add_shield(ace, 100)
	jozu["hp"] = 50
	garp["energy"] = 0
	_cast_and_end(b, garp, "s1") # breaks multiple shields AND kills Jozu -> must grant only 1 stack!
	_check(int(garp["stacks"].get("heroic_haki", 0)) == 1 and int(garp["energy"]) == 15, "Garp breaking multiple shields & killing in 1 action grants only 1 Haki + 15 energy")

	# Case 2: Đạt tầng 3 từ chính Ult -> lần Ult đó chưa được cường hóa +25%; đầy 3 tầng không nhận thêm nộ.
	garp["stacks"]["heroic_haki"] = 2
	b.kit(garp).pick_targets(b, garp, "ult", garp["skills"]["ult"])
	var mod2: Dictionary = b.kit(garp).modify_outgoing(b, garp, ace, {"skill_key": "ult"})
	_check(is_equal_approx(float(mod2.get("mult_scale", 0.0)), 1.0), "Garp Ult with 2 Haki at cast start must NOT get 1.25x bonus")
	garp["stacks"]["heroic_haki"] = 3
	b.kit(garp).pick_targets(b, garp, "ult", garp["skills"]["ult"])
	var mod3: Dictionary = b.kit(garp).modify_outgoing(b, garp, ace, {"skill_key": "ult"})
	_check(is_equal_approx(float(mod3.get("mult_scale", 0.0)), 1.25), "Garp Ult with 3 Haki at cast start MUST get 1.25x bonus")
	_check(is_equal_approx(float(mod3.get("ignore_def", 0.0)), 0.40) and bool(mod3.get("force_crit", false)), "Garp Ult main target ignores 40% DEF and forces Crit")
	garp["energy"] = 0
	ace["hp"] = 50
	_cast_and_end(b, garp, "basic")
	_check(int(garp["energy"]) == 0, "Garp at max 3 Haki must not gain +15 passive energy")
	b.free()


# ---------------------------------------------------------------------------
# 15. ODEN (draft)
# ---------------------------------------------------------------------------

func _test_oden() -> void:
	# Case 1: +8% ATK đầu trận; còn 1 HP dùng S1 -> không mất thêm HP, không tích tầng từ chi phí.
	var b := _make_battle(["oden"], ["jozu", "jinbei", "kuma", "ace", "sabo", "vivi"], 1501, ["oden", "jozu"])
	var oden := _find_by_id(b, "oden", 0)
	_check(is_equal_approx(b.get_stat(oden, "atk"), 1700.0 * 1.08), "Draft Oden must start with +8% ATK")
	_set_no_rng_variance(oden)
	oden["hp"] = 1
	_cast_and_end(b, oden, "s1")
	_check(int(oden["hp"]) == 1 and int(oden["stacks"].get("boiled_resolve", 0)) == 0, "Oden at 1 HP using S1 must not pay HP or gain Boiled Resolve")

	# Case 2: S1 trả 4% HP -> tích 1 tầng; hit đầu giết địch -> không gây Bleed.
	oden["hp"] = oden["max_hp"]
	var front: Array = b.frontline(b.alive_units(1))
	front[0]["hp"] = 50 # dies on hit 1
	front[0]["evasion"] = 0.0
	_cast_and_end(b, oden, "s1")
	_check(int(oden["stacks"].get("boiled_resolve", 0)) == 1, "Oden paying 4% HP on S1 must gain 1 Boiled Resolve")
	_check(not front[0]["alive"], "Oden S1 hit 1 kills target cleanly without crash")

	# Case 3: Ô sau mục tiêu S2 trống -> không tự tìm địch khác.
	var s2_targets: Array = b.kit(oden).pick_targets(b, oden, "s2", oden["skills"]["s2"])
	var rear_slot: int = int(s2_targets[0]["slot"]) - 3
	for u in b.units:
		if int(u["team"]) == 1 and int(u["slot"]) == rear_slot:
			u["alive"] = false
			u["hp"] = 0
	var s2_empty_rear: Array = b.kit(oden).pick_targets(b, oden, "s2", oden["skills"]["s2"])
	_check(s2_empty_rear.size() == 1, "Oden S2 with empty rear slot must hit only 1 target")

	# Case 4: Ult đánh vào Lá Chắn không mất HP -> không hút máu; Vết Sẹo giảm 30% hồi phục.
	for u in b.units:
		if int(u["team"]) == 1 and u["alive"]:
			b.add_shield(u, 99999)
			u["evasion"] = 0.0
	oden["hp"] = 5000
	_cast_and_end(b, oden, "ult")
	_check(int(oden["hp"]) == 5000, "Oden Ult dealing 0 HP loss (blocked by Shield) must heal 0 HP")
	var scarred: Dictionary = b.find_unit(int(oden["oden_primary_uid"]))
	_check(b.has_fx(scarred, "oden_scar_draft"), "Oden Ult must apply Vết Sẹo (oden_scar_draft)")
	scarred["hp"] = 1000
	var healed: int = b.heal_unit(scarred, scarred, 1000.0)
	_check(healed == 700, "Oden Vết Sẹo must reduce healing by 30%% (got %d)" % healed)
	b.free()

	# Case 5: Oden gặp Oden phe địch -> HP gây mất chỉ được tính một lần.
	var bm := _make_battle(["oden"], ["oden"], 1502, ["oden"])
	var src := _find_by_id(bm, "oden", 0)
	var foe := _find_by_id(bm, "oden", 1)
	_set_no_rng_variance(src)
	_set_no_rng_variance(foe)
	foe["max_hp"] = 100000000
	foe["hp"] = 50000000
	var foe_hp := int(foe["hp"])
	_cast_and_end(bm, src, "basic")
	var foe_lost := foe_hp - int(foe["hp"])
	_check(foe_lost > 0 and int(src["oden_action_hp_loss"]) == foe_lost, "Oden vs Oden must count HP loss once (counted %d, lost %d)" % [int(src["oden_action_hp_loss"]), foe_lost])
	bm.free()


# ---------------------------------------------------------------------------
# 16. MỤC 4.3 CROSS-CHARACTER EDGE CASES + SHANKS SPLASH_IGNORE_DEF
# ---------------------------------------------------------------------------

func _test_cross_4_3() -> void:
	# 4.3a: Shanks Ult splash_ignore_def = 0.0 (sóng lan không bỏ qua 30% DEF).
	var bs := _make_battle(["shanks"], ["ace", "jozu"], 1601, ["shanks", "jozu"])
	var sh := _find_by_id(bs, "shanks", 0)
	_check(is_equal_approx(float(sh["skills"]["ult"].get("splash_ignore_def", -1.0)), 0.0), "Draft Shanks Ult must set splash_ignore_def = 0.0")
	bs.free()

	# 4.3b: Akainu Hành Quyết Whitebeard chưa dùng Chống chí tử -> Whitebeard còn 1 HP và có Lá Chắn.
	var ba := _make_battle(["akainu"], ["whitebeard"], 1602, ["akainu", "whitebeard"])
	var ak := _find_by_id(ba, "akainu", 0)
	var wb := _find_by_id(ba, "whitebeard", 1)
	_set_no_rng_variance(ak)
	ak["mag"] = 10 # main hit won't kill; Execution triggers!
	wb["evasion"] = 0.0
	wb["hp"] = int(round(float(wb["max_hp"]) * 0.08))
	ba.apply_status(ak, wb, {"t": "magma_scorch", "turns": 2, "chance": 1.0, "guaranteed": true})
	_cast_and_end(ba, ak, "s2")
	_check(wb["alive"] and int(wb["hp"]) == 1 and int(wb["shield"]) > 0, "4.3: Akainu Execution on fresh Whitebeard must trigger death-save (1 HP + Shield)")
	ba.free()

	# 4.3c: Đồng đội hàng sau <40% HP trúng đòn, có cả Jinbei và Sengoku -> Jinbei giảm 30% trước, Sengoku gánh 30% phần còn lại.
	var bjs := _make_battle(["mihawk"], ["sengoku", "jinbei", "kuma", "ace", "sabo", "vivi"], 1603, ["mihawk", "sengoku", "jinbei"])
	var mh := _find_by_id(bjs, "mihawk", 0)
	var sg := _find_by_id(bjs, "sengoku", 1)
	var jb := _find_by_id(bjs, "jinbei", 1)
	var ace := _find_by_id(bjs, "ace", 1)
	_set_no_rng_variance(mh)
	ace["evasion"] = 0.0
	ace["max_hp"] = 50000
	ace["hp"] = 10000 # 20% < 40%, back row, highest power so Mihawk targets Ace
	ace["mag"] = 5000
	mh["mihawk_rival_uid"] = int(ace["uid"])
	sg["hp"] = 50000
	sg["max_hp"] = 50000
	var ace_before: int = int(ace["hp"])
	var sg_before: int = int(sg["hp"])
	_cast_and_end(bjs, mh, "basic")
	var ace_lost: int = ace_before - int(ace["hp"])
	var sg_lost: int = sg_before - int(sg["hp"])
	# After Jinbei -30% -> 0.70*D; Sengoku guards 30% of that -> sg_lost = 0.21*D, ace_lost = 0.49*D => sg_lost / ace_lost == 3/7 (~0.4286).
	# If Sengoku ran first: sg_lost = 0.30*D, ace_lost = 0.49*D => ratio 0.6122!
	var ratio: float = float(sg_lost) / maxf(1.0, float(ace_lost))
	_check(bool(jb.get("jinbei_rescue_used", false)) and ratio > 0.38 and ratio < 0.48, "4.3: Jinbei must reduce before Sengoku guards (sg/ace ratio=%.3f, exp ~0.429)" % ratio)
	bjs.free()

	# 4.3d: Kaido Khiêu khích, đồng đội có Lá Chắn lớn hơn, Garp dùng S2 -> vẫn đánh Kaido.
	var bkg := _make_battle(["garp"], ["kaido", "jozu"], 1604, ["garp", "kaido", "jozu"])
	var gp := _find_by_id(bkg, "garp", 0)
	var kd := _find_by_id(bkg, "kaido", 1)
	var jz := _find_by_id(bkg, "jozu", 1)
	_set_no_rng_variance(gp)
	kd["evasion"] = 0.0
	jz["evasion"] = 0.0
	bkg.add_shield(jz, 50000) # Jozu has huge shield
	bkg.add_fx(gp, {"t": "taunt", "turns": 2, "source_uid": int(kd["uid"]), "label": "Khiêu khích · Kaido"})
	var kd_hp: int = int(kd["hp"])
	var jz_sh: int = int(jz["shield"])
	_cast_and_end(bkg, gp, "s2")
	_check(int(kd["hp"]) < kd_hp and int(jz["shield"]) == jz_sh, "4.3: Kaido Taunt must force Garp S2 onto Kaido despite Jozu having larger Shield")
	bkg.free()

	# 4.3e: Kuma có cả Paw Pad và Lá Chắn -> Paw Pad xử lý trước Lá Chắn, Pain Bubble tính theo phần đã hóa giải.
	var bk := _make_battle(["mihawk"], ["kuma"], 1605, ["mihawk", "kuma"])
	var mhk := _find_by_id(bk, "mihawk", 0)
	var km := _find_by_id(bk, "kuma", 1)
	_set_no_rng_variance(mhk)
	km["evasion"] = 0.0
	km["paw_pad"] = 1
	km["store"] = 0
	bk.add_shield(km, 50000)
	var sh_before: int = int(km["shield"])
	_cast_and_end(bk, mhk, "basic")
	var sh_lost: int = sh_before - int(km["shield"])
	_check(int(km["paw_pad"]) == 0 and int(km["store"]) > 0 and absi(int(km["store"]) - sh_lost) <= 2, "4.3: Kuma Paw Pad must reduce BEFORE Shield and store 50%% (store=%d, shield_lost=%d)" % [int(km["store"]), sh_lost])
	bk.free()

	# 4.3f: Zoro truy kích sang Rayleigh -> chuỗi truy kích là hành động riêng, tốn 1 Haki Quan Sát.
	var bzr := _make_battle(["zoro"], ["jozu", "rayleigh"], 1606, ["zoro", "jozu", "rayleigh"])
	var zr := _find_by_id(bzr, "zoro", 0)
	var jzr := _find_by_id(bzr, "jozu", 1)
	var ray := _find_by_id(bzr, "rayleigh", 1)
	_set_no_rng_variance(zr)
	jzr["evasion"] = 0.0
	ray["evasion"] = 0.0
	jzr["hp"] = 100 # dies on Zoro Ult primary -> triggers Ashura follow-up onto Rayleigh
	ray["hp"] = 50000
	ray["max_hp"] = 50000
	ray["stacks"]["obs_haki"] = 1
	_cast_and_end(bzr, zr, "ult")
	_check(not jzr["alive"] and int(ray["stacks"].get("obs_haki", 0)) == 0, "4.3: Zoro Ashura follow-up onto Rayleigh must be separate action and consume 1 Observation Haki")
	bzr.free()


# ---------------------------------------------------------------------------
# 17. QUEUE 9 FIXES (Garp/Oden cap exemption + Block debuff transfer)
# ---------------------------------------------------------------------------

func _test_q9_fixes() -> void:
	# Fix 1: Garp S2 (2.2 * 1.22 = 2.684) and Oden S1 (0.9 * 1.22 = 1.098 per hit) are NOT capped!
	var b := _make_battle(["garp", "oden"], ["kaido"], 1701, ["garp", "oden", "kaido"])
	var garp := _find_by_id(b, "garp", 0)
	var oden := _find_by_id(b, "oden", 0)
	var kaido := _find_by_id(b, "kaido", 1)
	var g_s2: Dictionary = garp["skills"]["s2"]
	g_s2["_key"] = "s2"
	g_s2["_runtime_damage_scale"] = 1.0
	var g_mult: float = b.skill_mult(garp, kaido, g_s2, float(g_s2["hits"][0]))
	_check(absf(g_mult - 2.2 * 1.22) < 0.01, "Draft Garp S2 must be exempt from 2.1 cap (got %.3f, exp ~2.684)" % g_mult)
	var o_s1: Dictionary = oden["skills"]["s1"]
	o_s1["_key"] = "s1"
	o_s1["_runtime_damage_scale"] = 1.0
	var o_mult: float = b.skill_mult(oden, kaido, o_s1, float(o_s1["hits"][0]))
	_check(absf(o_mult - 0.9 * 1.22) < 0.01, "Draft Oden S1 per-hit must be exempt from 1.5 cap (got %.3f, exp ~1.098)" % o_mult)
	b.free()

	# Fix 2: Oden S1 hit 2 Bleed transfers to Jozu when blocked (NOT to Sengoku when guarded).
	var bb := _make_battle(["oden"], ["jozu", "ace"], 1702, ["oden", "jozu"])
	var od := _find_by_id(bb, "oden", 0)
	var jz := _find_by_id(bb, "jozu", 1)
	var ac := _find_by_id(bb, "ace", 1)
	_set_no_rng_variance(od)
	jz["evasion"] = 0.0
	jz["effect_res"] = 0.0
	jz["hp"] = 50000
	jz["max_hp"] = 50000
	ac["evasion"] = 0.0
	ac["hp"] = 50000
	ac["max_hp"] = 50000
	bb.add_fx(od, {"t": "taunt", "turns": 2, "source_uid": int(ac["uid"]), "label": "Khiêu khích"})
	var jozu_bled := false
	for _try in 8:
		jz["fx"].clear()
		ac["fx"].clear()
		_cast_and_end(bb, jz, "s2") # Diamond Protection
		bb.current_round += 1
		_cast_and_end(bb, od, "s1") # blocked by Jozu -> Bleed must go to Jozu!
		if bb.has_fx(jz, "bleed") and not bb.has_fx(ac, "bleed"):
			jozu_bled = true
			break
	_check(jozu_bled, "Oden S1 blocked by Jozu must transfer hit-2 Bleed to Jozu (not Ace)")
	bb.free()

	# Sengoku Guard must NOT receive Oden S1 Bleed.
	var bg := _make_battle(["oden"], ["sengoku", "jozu", "jinbei", "ace", "sabo", "vivi"], 1703, ["oden", "sengoku"])
	var odg := _find_by_id(bg, "oden", 0)
	var sgg := _find_by_id(bg, "sengoku", 1)
	var acg := _find_by_id(bg, "ace", 1)
	_set_no_rng_variance(odg)
	sgg["effect_res"] = 0.0
	acg["effect_res"] = 0.0
	acg["evasion"] = 0.0
	acg["hp"] = 50000
	acg["max_hp"] = 50000
	bg.add_fx(odg, {"t": "taunt", "turns": 2, "source_uid": int(acg["uid"]), "label": "Khiêu khích"})
	_cast_and_end(bg, odg, "s1") # Sengoku guards back-row Ace
	_check(not bg.has_fx(sgg, "bleed"), "Sengoku Guard must NOT receive Oden S1 Bleed")
	bg.free()


# ---------------------------------------------------------------------------
# 18. BIG MOM (draft)
# ---------------------------------------------------------------------------

func _test_big_mom() -> void:
	# Case 1: S1 gặp địch có Lá Chắn hấp thụ toàn bộ -> không hồi HP; địch hàng sau thấp máu -> S1 không vượt hàng trước.
	var b := _make_battle(["big_mom"], ["jozu", "jinbei", "kuma", "ace", "sabo", "vivi"], 1801, ["big_mom", "jozu"])
	var bm := _find_by_id(b, "big_mom", 0)
	_set_no_rng_variance(bm)
	var front: Array = b.frontline(b.alive_units(1))
	var back: Array = b.alive_units(1).filter(func(e: Dictionary) -> bool: return not b.is_front_slot(int(e["slot"])))
	for u in b.alive_units(1):
		u["evasion"] = 0.0
		u["hp"] = 50000
		u["max_hp"] = 50000
	back[0]["hp"] = 500 # back row lowest HP% -> S1 must NOT pierce!
	front[1]["hp"] = 20000 # front row lowest HP%
	var s1_pick: Array = b.kit(bm).pick_targets(b, bm, "s1", bm["skills"]["s1"])
	_check(s1_pick.size() == 1 and int(s1_pick[0]["uid"]) == int(front[1]["uid"]), "Big Mom S1 must not pierce frontline")
	b.add_shield(front[1], 99999)
	bm["hp"] = 5000
	_cast_and_end(b, bm, "s1")
	_check(int(bm["hp"]) == 5000, "Big Mom S1 absorbed completely by Shield must heal 0 HP")

	# Case 2: HP < 40% còn sống -> Soul Rage (+15% MAG, S1 hồi 200% MAG), chỉ kích 1 lần; bị giảm hồi phục -> hồi ít hơn.
	front[1]["shield"] = 0
	front[1]["shield_layers"] = []
	bm["hp"] = 10000
	b.apply_damage(bm, 4000, true, -1) # drops to 6000 / 17200 = 34.8% < 40%
	_check(bool(bm.get("bm_soul_rage", false)), "Big Mom below 40% HP must trigger Soul Rage")
	_check(is_equal_approx(b.get_stat(bm, "mag"), float(bm["mag"]) * 1.15), "Soul Rage must grant +15% MAG")
	var hp_before_heal: int = int(bm["hp"])
	_cast_and_end(b, bm, "s1")
	var heal_rage: int = int(bm["hp"]) - hp_before_heal
	var exp_heal: int = int(round(b.get_stat(bm, "mag") * 2.0))
	_check(absi(heal_rage - exp_heal) <= 2, "Big Mom Soul Rage S1 must heal 200%% MAG (got %d, exp %d)" % [heal_rage, exp_heal])
	# Heal reduction lowers Soul Pocus heal.
	bm["hp"] = 5000
	b.add_fx(bm, {"t": "mod", "stat": "heal_in", "pct": -0.40, "turns": 2, "label": "Hồi phục-40%"})
	_cast_and_end(b, bm, "s1")
	var heal_reduced: int = int(bm["hp"]) - 5000
	_check(heal_reduced < heal_rage, "Heal reduction must lower Big Mom Soul Pocus heal")
	b.free()


# ---------------------------------------------------------------------------
# 19. ACE (draft)
# ---------------------------------------------------------------------------

func _test_ace() -> void:
	# Case 1: Miễn nhiễm Burn, bắt đầu 1 Flame Ember; không có Burn -> S1 không tiêu Flame Ember.
	var b := _make_battle(["ace"], ["jozu", "sabo"], 1901, ["ace", "sabo"])
	var ace := _find_by_id(b, "ace", 0)
	var jozu := _find_by_id(b, "jozu", 1)
	var sabo := _find_by_id(b, "sabo", 1)
	_set_no_rng_variance(ace)
	jozu["evasion"] = 0.0
	jozu["hp"] = 50000
	jozu["max_hp"] = 50000
	sabo["evasion"] = 0.0
	sabo["hp"] = 50000
	sabo["max_hp"] = 50000
	b.apply_status(sabo, ace, {"t": "burn", "turns": 2, "chance": 1.0, "guaranteed": true})
	_check(not b.has_fx(ace, "burn"), "Draft Ace must be immune to Burn")
	_check(int(ace["stacks"].get("flame_ember", 0)) == 1, "Draft Ace starts with 1 Flame Ember")
	_cast_and_end(b, ace, "s1") # no Burn on targets -> must NOT consume Flame Ember
	_check(int(ace["stacks"].get("flame_ember", 0)) == 1, "Ace S1 without Burn target must not consume Flame Ember")

	# Case 2: Kích nổ Burn còn 1 lượt -> gây tick cuối rồi xóa Burn; đánh trúng địch Burn từ trước -> +1 tầng sau hành động (cap 2).
	b.add_fx(jozu, {"t": "burn", "turns": 1, "dmg": 1000, "source_uid": int(ace["uid"]), "label": "Thiêu đốt"})
	_cast_and_end(b, ace, "s1") # consumes 1 (1->0), detonates 1-turn Burn (removes it!), then on_action_end gains +1 (0->1)
	_check(not b.has_fx(jozu, "burn"), "Detonating 1-turn Burn must remove Burn")
	_check(int(ace["stacks"].get("flame_ember", 0)) == 1, "Ace hitting pre-burned target gains +1 Flame Ember after action")

	# Case 3: Địch có cả Burn và Magma Scorch -> chỉ kích nổ Burn, giữ Magma Scorch!
	b.add_fx(jozu, {"t": "burn", "turns": 1, "dmg": 800, "source_uid": int(ace["uid"]), "label": "Thiêu đốt"})
	b.add_fx(jozu, {"t": "magma_scorch", "turns": 2, "dmg": 1000, "source_uid": -1, "label": "Dung nham thiêu đốt"})
	_cast_and_end(b, ace, "s1")
	_check(b.has_fx(jozu, "magma_scorch"), "Ace detonation must NOT consume Magma Scorch")
	var has_plain_burn := false
	for f in jozu["fx"]:
		if String(f.get("t", "")) == "burn":
			has_plain_burn = true
	_check(not has_plain_burn, "Ace detonation must consume plain Burn")

	# Case 4: Ult tiêu tối đa 2 Flame Ember kích nổ tối đa 2 mục tiêu đang Burn, ưu tiên HP% thấp nhất.
	ace["stacks"]["flame_ember"] = 2
	b.add_fx(jozu, {"t": "burn", "turns": 1, "dmg": 500, "source_uid": int(ace["uid"]), "label": "Thiêu đốt"})
	b.add_fx(sabo, {"t": "burn", "turns": 1, "dmg": 500, "source_uid": int(ace["uid"]), "label": "Thiêu đốt"})
	_cast_and_end(b, ace, "ult")
	_check(int(ace["stacks"].get("flame_ember", 0)) == 1, "Ace Ult consumes 2 embers then gains +1 from hitting pre-burned targets (2-2+1=1)")
	b.free()


# ---------------------------------------------------------------------------
# 20. SABO (draft)
# ---------------------------------------------------------------------------

func _test_sabo() -> void:
	# Case 1: Miễn nhiễm Burn; địch chịu Magma Scorch -> hưởng 25% xuyên DEF (Ult: 40%, không cộng 25+40).
	var b := _make_battle(["sabo"], ["jozu", "ace"], 2001, ["sabo", "jozu"])
	var sabo := _find_by_id(b, "sabo", 0)
	var jozu := _find_by_id(b, "jozu", 1)
	var ace := _find_by_id(b, "ace", 1)
	b.apply_status(ace, sabo, {"t": "burn", "turns": 2, "chance": 1.0, "guaranteed": true})
	_check(not b.has_fx(sabo, "burn"), "Draft Sabo must be immune to Burn")
	b.add_fx(jozu, {"t": "magma_scorch", "turns": 2, "dmg": 500, "source_uid": -1, "label": "Dung nham thiêu đốt"})
	var mod_basic: Dictionary = b.kit(sabo).modify_outgoing(b, sabo, jozu, {"skill_key": "basic"})
	var mod_ult: Dictionary = b.kit(sabo).modify_outgoing(b, sabo, jozu, {"skill_key": "ult"})
	_check(is_equal_approx(float(mod_basic.get("ignore_def", 0.0)), 0.25), "Sabo passive ignores 25% DEF vs Magma Scorch target")
	_check(is_equal_approx(float(mod_ult.get("ignore_def", 0.0)), 0.40), "Sabo Ult ignores 40% DEF (replaces 25%, not 65%)")
	# Cleanse removes ignore_def bonus.
	b.cleanse(jozu, 99)
	var mod_clean: Dictionary = b.kit(sabo).modify_outgoing(b, sabo, jozu, {"skill_key": "basic"})
	_check(is_equal_approx(float(mod_clean.get("ignore_def", 0.0)), 0.0), "Cleansed target loses Sabo ignore DEF bonus")

	# Case 2: S2 giảm 15% DEF cho mục tiêu đã chịu Burn/Magma Scorch trước hit (xét riêng từng người).
	_set_no_rng_variance(sabo)
	jozu["evasion"] = 0.0
	jozu["effect_res"] = 0.0
	ace["evasion"] = 0.0
	ace["effect_res"] = 0.0
	b.add_fx(jozu, {"t": "burn", "turns": 2, "dmg": 500, "source_uid": int(sabo["uid"]), "label": "Thiêu đốt"})
	var def_j_before: float = b.get_stat(jozu, "def")
	var def_a_before: float = b.get_stat(ace, "def")
	for _try in 5:
		_cast_and_end(b, sabo, "s2")
		if b.get_stat(jozu, "def") < def_j_before:
			break
	_check(b.get_stat(jozu, "def") < def_j_before and is_equal_approx(b.get_stat(ace, "def"), def_a_before), "Sabo S2 must reduce DEF only on pre-burned target")
	b.free()


# ---------------------------------------------------------------------------
# 21. ENEL (draft)
# ---------------------------------------------------------------------------

func _test_enel() -> void:
	# Case 1: +12% Né tránh thường trực; S1 El Thor đánh cả 2 người trong cột đông nhất.
	var b := _make_battle(["enel"], ["jozu", "jinbei", "kuma", "ace", "sabo", "vivi"], 2101, ["enel"])
	var enel := _find_by_id(b, "enel", 0)
	_check(is_equal_approx(b.get_stat(enel, "evasion"), 0.08 + 0.12), "Draft Enel evasion must be 0.08 + 0.12 = 0.20")
	var s1_t: Array = b.kit(enel).pick_targets(b, enel, "s1", enel["skills"]["s1"])
	_check(s1_t.size() == 2, "Enel S1 El Thor must hit both units in crowded column")

	# Case 2: Đánh trúng nhiều địch Shock -> chỉ nhận +20 nộ 1 lần/hiệp; S2 +20% dealt lên mục tiêu Shock.
	_set_no_rng_variance(enel)
	for u in b.alive_units(1):
		u["evasion"] = 0.0
		u["hp"] = 50000
		u["max_hp"] = 50000
		b.add_fx(u, {"t": "shock", "turns": 2, "dmg": 300, "source_uid": int(enel["uid"]), "label": "Điện giật"})
	var mod_s2: Dictionary = b.kit(enel).modify_outgoing(b, enel, b.alive_units(1)[0], {"skill_key": "s2"})
	_check(is_equal_approx(float(mod_s2.get("dealt", 0.0)), 0.20), "Enel S2 must grant +20% dealt vs Shocked target")
	enel["energy"] = 0
	_cast_and_end(b, enel, "s2") # hits 3 shocked enemies -> +20 energy once!
	_check(int(enel["energy"]) == 20, "Enel hitting multiple Shocked enemies grants +20 energy once/round (got %d)" % int(enel["energy"]))
	_cast_and_end(b, enel, "basic") # 2nd attack same round -> no extra energy
	_check(int(enel["energy"]) == 20, "Enel energy passive must be limited to 1x/round")
	b.free()


# ---------------------------------------------------------------------------
# 22. MAGELLAN (draft)
# ---------------------------------------------------------------------------

func _test_magellan() -> void:
	# Case 1: Miễn nhiễm Poison; Poison của Magellan tick trên nhiều địch -> chỉ +1 Venom Core/hiệp (cap 3, +5%/tầng); độc của Reiju không tích Venom Core.
	var b := _make_battle(["magellan", "reiju"], ["jozu", "ace"], 2201, ["magellan", "reiju"])
	var mag := _find_by_id(b, "magellan", 0)
	var rei := _find_by_id(b, "reiju", 0)
	var jozu := _find_by_id(b, "jozu", 1)
	var ace := _find_by_id(b, "ace", 1)
	b.apply_status(rei, mag, {"t": "poison", "stacks": 1, "turns": 2, "chance": 1.0, "guaranteed": true})
	_check(not b.has_fx(mag, "poison"), "Draft Magellan must be immune to Poison")
	# Reiju's poison tick must NOT grant Venom Core to Magellan.
	b.apply_status(rei, jozu, {"t": "poison", "stacks": 1, "turns": 2, "chance": 1.0, "guaranteed": true})
	b.tick_dots(jozu)
	_check(int(mag["stacks"].get("venom_core", 0)) == 0, "Reiju's Poison tick must NOT grant Venom Core to Magellan")
	# Magellan's poison ticking on 2 enemies in same round -> only +1 Venom Core/round!
	jozu["fx"].clear()
	b.apply_status(mag, jozu, {"t": "poison", "stacks": 1, "turns": 2, "chance": 1.0, "guaranteed": true})
	b.apply_status(mag, ace, {"t": "poison", "stacks": 1, "turns": 2, "chance": 1.0, "guaranteed": true})
	b.tick_dots(jozu)
	b.tick_dots(ace)
	_check(int(mag["stacks"].get("venom_core", 0)) == 1, "Magellan Poison ticking on 2 enemies grants only 1 Venom Core/round")
	_check(b.kit(mag).modify_dot_damage(b, mag, jozu, "poison", 1000) == 1050, "1 Venom Core must scale Poison damage by +5% (1000->1050)")

	# Case 2: Ult không gây sát thương trực tiếp, áp 2 tầng Poison (cap 3) + giảm 40% hồi phục (còn sau khi thanh tẩy Poison).
	jozu["fx"].clear()
	jozu["hp"] = 50000
	jozu["max_hp"] = 50000
	jozu["effect_res"] = 0.0
	mag["accuracy"] = 1.0
	var j_hp_before: int = int(jozu["hp"])
	_cast_and_end(b, mag, "ult")
	_check(int(jozu["hp"]) == j_hp_before, "Magellan Ult must deal 0 direct damage")
	_check(b.has_fx(jozu, "poison"), "Magellan Ult must apply Poison")
	# Cap at 3 stacks when reapplied.
	_cast_and_end(b, mag, "ult")
	var p_stacks := 0
	for f in jozu["fx"]:
		if String(f.get("t", "")) == "poison":
			p_stacks = int(f.get("stacks", 0))
	_check(p_stacks == 3, "Magellan Poison must cap at 3 stacks (got %d)" % p_stacks)
	b.free()


# ---------------------------------------------------------------------------
# 23. REIJU (draft)
# ---------------------------------------------------------------------------

func _test_reiju() -> void:
	# Case 1: Không có DoT -> on_round_start không tích Poison Absorption; S1 bị AI bỏ qua khi cả đội đầy HP và không có DoT.
	var b := _make_battle(["reiju", "ace"], ["zoro"], 2301, ["reiju", "zoro"])
	var rei := _find_by_id(b, "reiju", 0)
	var ace := _find_by_id(b, "ace", 0)
	var zoro := _find_by_id(b, "zoro", 1)
	b.kit(rei).on_round_start(b, rei, 1)
	_check(int(rei["stacks"].get("poison_absorption", 0)) == 0, "Reiju must not gain Poison Absorption without ally DoT")
	_check(not b.kit(rei).can_cast(b, rei, "s1", rei["skills"]["s1"]), "Reiju S1 must be skipped by AI when no ally has DoT or missing HP")

	# Case 2: S2 chọn Công cao nhất và yếu nhất không trùng nhau; Gương Độc nhận combo nhiều hit -> chỉ kiểm tra Poison 1 lần/hiệp.
	ace["hp"] = 5000 # Ace is BOTH highest power AND lowest HP% -> S2 must still pick Reiju as 2nd distinct ally!
	_cast_and_end(b, rei, "s2")
	_check(b.has_fx(ace, "poison_mirror") and b.has_fx(rei, "poison_mirror"), "Reiju S2 must not duplicate shield/mirror on same ally when criteria overlap")
	_set_no_rng_variance(zoro)
	zoro["effect_res"] = 0.0
	rei["accuracy"] = 1.0
	ace["evasion"] = 0.0
	b.add_fx(zoro, {"t": "taunt", "turns": 2, "source_uid": int(ace["uid"]), "label": "Khiêu khích"})
	_cast_and_end(b, zoro, "s1") # 3-hit combo -> mirror must trigger at most 1x/round (1 poison stack, not 3!)
	var z_p_stacks := 0
	for f in zoro["fx"]:
		if String(f.get("t", "")) == "poison":
			z_p_stacks = int(f.get("stacks", 0))
	_check(z_p_stacks <= 1, "Reiju Poison Mirror vs 3-hit combo must trigger at most once/round (got %d stacks)" % z_p_stacks)

	# Case 3: Ult với 0 tầng Poison Absorption -> vẫn áp Poison lên địch nhưng không thanh tẩy DoT đồng đội.
	rei["stacks"]["poison_absorption"] = 0
	b.add_fx(ace, {"t": "burn", "turns": 2, "dmg": 100, "source_uid": -1, "label": "Thiêu đốt"})
	zoro["fx"].clear()
	_cast_and_end(b, rei, "ult")
	_check(b.has_fx(zoro, "poison") and b.has_fx(ace, "burn"), "Reiju Ult with 0 absorption stacks applies Poison to enemy without cleansing ally")
	b.free()


# ---------------------------------------------------------------------------
# 24. MỤC 4.3 CROSS-CHARACTER DoT EDGE CASES
# ---------------------------------------------------------------------------

func _test_cross_4_3_dot() -> void:
	# 4.3g: Reiju hấp thụ tầng Poison cuối trước khi phát tác -> 0 sát thương, Magellan không nhận Venom Core từ tầng đó.
	var b := _make_battle(["reiju", "ace"], ["magellan"], 2401, ["reiju", "magellan"])
	var rei := _find_by_id(b, "reiju", 0)
	var ace := _find_by_id(b, "ace", 0)
	var mag := _find_by_id(b, "magellan", 1)
	b.apply_status(mag, ace, {"t": "poison", "stacks": 1, "turns": 2, "chance": 1.0, "guaranteed": true})
	_check(b.has_fx(ace, "poison"), "Ace has 1 Poison stack from Magellan")
	var ace_hp_before: int = int(ace["hp"])
	# Start of round: Reiju on_round_start runs BEFORE Ace's tick_dots!
	b.current_round = 2
	b.kit(rei).on_round_start(b, rei, 2)
	b.tick_dots(ace)
	_check(not b.has_fx(ace, "poison"), "Reiju absorbs last Poison stack before DoT ticks")
	_check(int(ace["hp"]) == ace_hp_before, "No Poison tick damage after Reiju absorbs last stack")
	_check(int(mag["stacks"].get("venom_core", 0)) == 0, "Magellan must NOT gain Venom Core when Reiju absorbs last stack before tick")
	_check(int(rei["stacks"].get("poison_absorption", 0)) == 1, "Reiju gains 1 Poison Absorption stack")
	b.free()

	# 4.3h: Big Mom và Sabo cùng gây Burn một địch -> Engine chỉ giữ một Burn (số lớn hơn), Ace kích nổ đúng một lượt.
	var b2 := _make_battle(["big_mom", "sabo", "ace"], ["jozu"], 2402, ["big_mom", "sabo", "ace", "jozu"])
	var bm := _find_by_id(b2, "big_mom", 0)
	var sabo := _find_by_id(b2, "sabo", 0)
	var ace2 := _find_by_id(b2, "ace", 0)
	var jozu := _find_by_id(b2, "jozu", 1)
	jozu["hp"] = 50000
	jozu["max_hp"] = 50000
	bm["mag"] = 2000
	sabo["mag"] = 1000
	b2.apply_status(sabo, jozu, {"t": "burn", "turns": 2, "chance": 1.0, "guaranteed": true})
	b2.apply_status(bm, jozu, {"t": "burn", "turns": 2, "chance": 1.0, "guaranteed": true})
	var burn_count := 0
	var burn_dmg := 0
	for f in jozu["fx"]:
		if String(f.get("t", "")) == "burn":
			burn_count += 1
			burn_dmg = int(f["dmg"])
	var exp_bm_burn: int = int(minf(50000.0 * 0.04, 2000.0 * 0.60)) # 1200 > Sabo's 600
	_check(burn_count == 1 and burn_dmg == exp_bm_burn, "Big Mom + Sabo Burn must keep 1 Burn with larger dmg (count=%d, dmg=%d, exp=%d)" % [burn_count, burn_dmg, exp_bm_burn])
	var burst: int = b2.detonate_dot(jozu, "burn", "Kích nổ Burn", Color(1.0, 0.55, 0.2))
	_check(burst == exp_bm_burn, "Ace detonation must deal exact 1-turn Burn dmg (%d)" % burst)
	b2.free()


# ---------------------------------------------------------------------------
# 25. QUEUE 10 FIXES & DRAFT-ONLY ISOLATION
# ---------------------------------------------------------------------------

func _test_q10_fixes() -> void:
	# Fix 1: Draft units (Big Mom, Reiju) credit actual healing to u["combat_stats"]["healing"].
	var b := _make_battle(["big_mom", "reiju"], ["jozu"], 2501, ["big_mom", "reiju", "jozu"])
	var bm := _find_by_id(b, "big_mom", 0)
	var rei := _find_by_id(b, "reiju", 0)
	bm["hp"] = int(bm["max_hp"]) - 2000
	rei["hp"] = int(rei["max_hp"]) - 2000
	var bm_healed: int = b.heal_unit(bm, bm, 800.0)
	var rei_healed: int = b.heal_unit(rei, rei, 700.0)
	_check(bm_healed > 0 and int(bm["combat_stats"]["healing"]) == bm_healed, "Draft Big Mom healing must be credited to combat_stats['healing'] (%d)" % int(bm["combat_stats"]["healing"]))
	_check(rei_healed > 0 and int(rei["combat_stats"]["healing"]) == rei_healed, "Draft Reiju healing must be credited to combat_stats['healing'] (%d)" % int(rei["combat_stats"]["healing"]))
	b.free()

	# Fix 2: Reiju _remove_one_dot updates source_uid to last remaining element in sources.
	var b2 := _make_battle(["reiju", "ace"], ["magellan", "reiju"], 2502, ["reiju", "magellan"])
	var ally_rei := _find_by_id(b2, "reiju", 0)
	var ace := _find_by_id(b2, "ace", 0)
	var mag := _find_by_id(b2, "magellan", 1)
	var enemy_rei := _find_by_id(b2, "reiju", 1)
	b2.apply_status(mag, ace, {"t": "poison", "stacks": 1, "turns": 2, "chance": 1.0, "guaranteed": true})
	b2.apply_status(enemy_rei, ace, {"t": "poison", "stacks": 1, "turns": 2, "chance": 1.0, "guaranteed": true})
	b2.current_round = 2
	b2.kit(ally_rei).on_round_start(b2, ally_rei, 2)
	var rem_source_uid := -1
	var rem_stacks := 0
	for f in ace["fx"]:
		if f["t"] == "poison":
			rem_source_uid = int(f.get("source_uid", -1))
			rem_stacks = int(f.get("stacks", 0))
	_check(rem_stacks == 1 and rem_source_uid == int(mag["uid"]), "Reiju absorbing 1 Poison stack must update source_uid to Magellan (stacks=%d, src=%d, mag=%d)" % [rem_stacks, rem_source_uid, int(mag["uid"])])
	b2.free()

	# Nhân vật mới đã vào game và luôn dùng luật mới.
	for new_id in ["sanji", "uta", "gaban"]:
		_check(GameData.uses_new_rules(new_id), "'%s' must be live with the new rules" % new_id)
	var sim := BattleSimulator.simulate(["sanji", "uta", "gaban"], ["jozu", "zoro", "ace"], 2503, {"draft_kits": ["sanji", "uta", "gaban", "jozu", "zoro", "ace"]})
	_check(bool(sim.get("finished", false)), "New trio (sanji, uta, gaban) must simulate to completion cleanly")


# ---------------------------------------------------------------------------
# 26. MANSHERRY (draft)
# ---------------------------------------------------------------------------

func _test_mansherry() -> void:
	# Case 1: Basic heals weakest 50% MAG and grants Giọt Lệ Tiên; at full HP (gained == 0) does NOT grant Giọt Lệ Tiên.
	var b := _make_battle(["mansherry", "jozu"], ["zoro"], 2601, ["mansherry", "jozu", "zoro"])
	var man := _find_by_id(b, "mansherry", 0)
	var jozu := _find_by_id(b, "jozu", 0)
	_cast_and_end(b, man, "basic")
	_check(not b.has_fx(jozu, "heal_over_time") and not b.has_fx(man, "heal_over_time"), "Mansherry basic at full HP must NOT grant Giọt Lệ Tiên")
	jozu["hp"] = 5000
	_cast_and_end(b, man, "basic")
	var exp_basic: int = int(b.get_stat(man, "mag") * 0.50)
	_check(int(jozu["hp"]) == 5000 + exp_basic and b.has_fx(jozu, "heal_over_time"), "Mansherry basic heals weakest ally 50%% MAG and grants Giọt Lệ Tiên")

	# Case 2: Giọt Lệ Tiên HoT still heals snapshotted MAG after Mansherry dies, and does NOT re-trigger another tear.
	man["alive"] = false
	man["hp"] = 0
	var hp_before_tick: int = int(jozu["hp"])
	b.tick_dots(jozu)
	_check(int(jozu["hp"]) == hp_before_tick + exp_basic, "Giọt Lệ Tiên HoT heals snapshotted 50%% MAG even after Mansherry dies")
	b.end_turn(jozu)
	_check(not b.has_fx(jozu, "heal_over_time"), "Giọt Lệ Tiên expires after 1 turn and does not self-retrigger")
	b.free()

	# Case 3: S1 team HoT 20% MAG (2 turns); Ult stronger team HoT 35% MAG replaces S1 HoT + applies Kiệt sức (1 turn) to Mansherry.
	var b2 := _make_battle(["mansherry", "jozu"], ["zoro"], 2602, ["mansherry", "jozu", "zoro"])
	var man2 := _find_by_id(b2, "mansherry", 0)
	var jz2 := _find_by_id(b2, "jozu", 0)
	_cast_and_end(b2, man2, "s1")
	var s1_hot := 0.0
	for f in jz2["fx"]:
		if String(f.get("t", "")) == "heal_over_time":
			s1_hot = float(f.get("fixed_amount", 0.0))
	_check(is_equal_approx(s1_hot, b2.get_stat(man2, "mag") * 0.20), "Mansherry S1 applies 20%% MAG team HoT")
	_cast_and_end(b2, man2, "ult")
	var ult_hot := 0.0
	var hot_count := 0
	for f in jz2["fx"]:
		if String(f.get("t", "")) == "heal_over_time":
			hot_count += 1
			ult_hot = float(f.get("fixed_amount", 0.0))
	_check(hot_count == 1 and is_equal_approx(ult_hot, b2.get_stat(man2, "mag") * 0.35), "Mansherry Ult replaces S1 HoT with 35%% MAG team HoT (count=%d)" % hot_count)
	_check(b2.has_fx(man2, "exhaustion"), "Mansherry Ult applies Kiệt sức (exhaustion) to Mansherry")
	b2.free()

	# Case 4: S2 heals weakest 200% MAG + cleanses 1 debuff prioritizing hard CC then heal_in.
	var b3 := _make_battle(["mansherry", "jozu"], ["zoro"], 2603, ["mansherry", "jozu", "zoro"])
	var man3 := _find_by_id(b3, "mansherry", 0)
	var jz3 := _find_by_id(b3, "jozu", 0)
	b3.add_fx(jz3, {"t": "burn", "turns": 2, "dmg": 100, "source_uid": -1, "label": "Thiêu đốt"})
	b3.add_fx(jz3, {"t": "stun", "turns": 1, "label": "Choáng"})
	jz3["hp"] = 2000
	_cast_and_end(b3, man3, "s2")
	var exp_s2: int = int(b3.get_stat(man3, "mag") * 2.00)
	_check(int(jz3["hp"]) == 2000 + exp_s2 and not b3.has_fx(jz3, "stun") and b3.has_fx(jz3, "burn"), "Mansherry S2 heals 200%% MAG and cleanses hard CC first")
	b3.free()


# ---------------------------------------------------------------------------
# 27. MARCO (draft)
# ---------------------------------------------------------------------------

func _test_marco() -> void:
	# Case 1: Immune to Burn; starts with 1 Phoenix Flame reducing direct hit damage by 30% (1x/round).
	var b := _make_battle(["marco", "jozu"], ["ace", "zoro"], 2701, ["marco", "jozu", "ace", "zoro"])
	var mar := _find_by_id(b, "marco", 0)
	var jz := _find_by_id(b, "jozu", 0)
	var ace := _find_by_id(b, "ace", 1)
	_check(b.kit(mar).is_immune_to(b, mar, "burn"), "Draft Marco must be immune to Burn")
	_check(int(mar.get("phoenix_flames", 0)) == 1, "Draft Marco starts with 1 Phoenix Flame")
	b.action_id = 10
	var red1: int = b.kit(mar).modify_incoming(b, ace, mar, 1000, {"extra": false, "redirected": false})
	_check(red1 == 700 and int(mar.get("phoenix_flames", 0)) == 0, "Marco Phoenix Flame reduces direct damage by 30%% and consumes flame (got %d)" % red1)
	b.action_id = 11
	var red2: int = b.kit(mar).modify_incoming(b, ace, mar, 1000, {"extra": false, "redirected": false})
	_check(red2 == 1000, "Marco without Phoenix Flame takes full damage")

	# Case 2: Basic heals weakest 50% MAG; S1 heals all alive allies 80% MAG.
	jz["hp"] = 3000
	_cast_and_end(b, mar, "basic")
	var exp_basic: int = int(b.get_stat(mar, "mag") * 0.50)
	_check(int(jz["hp"]) == 3000 + exp_basic, "Marco basic heals weakest ally 50%% MAG")
	jz["hp"] = 3000
	mar["hp"] = 3000
	_cast_and_end(b, mar, "s1")
	var exp_s1: int = int(b.get_stat(mar, "mag") * 0.80)
	_check(int(jz["hp"]) == 3000 + exp_s1 and int(mar["hp"]) == 3000 + exp_s1, "Marco S1 heals all alive allies 80%% MAG")

	# Case 3: S2 heals weakest 200% MAG and restores 1 Phoenix Flame (capped at 1).
	jz["hp"] = 2000
	_cast_and_end(b, mar, "s2")
	var exp_s2: int = int(b.get_stat(mar, "mag") * 2.00)
	_check(int(jz["hp"]) == 2000 + exp_s2 and int(mar.get("phoenix_flames", 0)) == 1, "Marco S2 heals 200%% MAG and restores 1 Phoenix Flame")

	# Case 4: Ult revives fallen ally with 200% MAG (single-use, mutually exclusive with team heal); else heals team 200% MAG.
	jz["alive"] = false
	jz["hp"] = 0
	mar["hp"] = 5000
	_cast_and_end(b, mar, "ult")
	var exp_ult: int = int(b.get_stat(mar, "mag") * 2.00)
	_check(jz["alive"] and int(jz["hp"]) == mini(int(jz["max_hp"]), exp_ult) and int(mar["hp"]) == 5000, "Marco Ult revives fallen ally at 200%% MAG without team-healing alive allies in same cast")
	# Revive already used -> next Ult heals all alive allies 200% MAG even if someone dies again.
	jz["alive"] = false
	jz["hp"] = 0
	_cast_and_end(b, mar, "ult")
	_check(not jz["alive"] and int(mar["hp"]) == 5000 + exp_ult, "Marco Ult after revive used cannot revive again and heals alive team 200%% MAG")
	b.free()


# ---------------------------------------------------------------------------
# 28. CHOPPER (draft)
# ---------------------------------------------------------------------------

func _test_chopper() -> void:
	# Case 1: Passive Rumble Ball triggers once/battle when another ally crosses below 40% HP from enemy direct attack -> 130% MAG shield.
	var b := _make_battle(["jozu", "chopper"], ["zoro"], 2801, ["chopper", "jozu", "zoro"])
	var cho := _find_by_id(b, "chopper", 0)
	var jz := _find_by_id(b, "jozu", 0)
	var zoro := _find_by_id(b, "zoro", 1)
	_set_no_rng_variance(zoro)
	jz["evasion"] = 0.0
	jz["shield_layers"].clear()
	jz["shield"] = 0
	jz["hp"] = int(round(float(jz["max_hp"]) * 0.41))
	_cast_and_end(b, zoro, "basic")
	_check(bool(cho.get("chopper_guard_used", false)) and int(jz["shield"]) == int(round(b.get_stat(cho, "mag") * 1.30)), "Chopper Rumble Ball grants 130%% MAG shield when ally crosses below 40%% HP")

	# Case 2: Basic heals weakest 50% MAG; S1 heals 2 weakest allies 110% MAG + cleanses 1 debuff each.
	jz["hp"] = 3000
	_cast_and_end(b, cho, "basic")
	var exp_basic: int = int(b.get_stat(cho, "mag") * 0.50)
	_check(int(jz["hp"]) == 3000 + exp_basic, "Chopper basic heals weakest ally 50%% MAG")
	b.add_fx(jz, {"t": "burn", "turns": 2, "dmg": 100, "source_uid": -1, "label": "Thiêu đốt"})
	jz["hp"] = 3000
	_cast_and_end(b, cho, "s1")
	var exp_s1: int = int(b.get_stat(cho, "mag") * 1.10)
	_check(int(jz["hp"]) == 3000 + exp_s1 and not b.has_fx(jz, "burn"), "Chopper S1 heals 110%% MAG and cleanses 1 debuff")

	# Case 3: S2 grants 130% MAG shield (2 turns) to 2 weakest allies.
	jz["shield_layers"].clear()
	jz["shield"] = 0
	cho["shield_layers"].clear()
	cho["shield"] = 0
	_cast_and_end(b, cho, "s2")
	var exp_s2_sh: int = int(round(b.get_stat(cho, "mag") * 1.30))
	_check(int(jz["shield"]) == exp_s2_sh and int(cho["shield"]) == exp_s2_sh, "Chopper S2 grants 130%% MAG shield to 2 weakest allies")

	# Case 4: Ult heals all alive allies 80% MAG + grants 100% MAG shield to weakest ally AFTER healing.
	jz["shield_layers"].clear()
	jz["shield"] = 0
	cho["shield_layers"].clear()
	cho["shield"] = 0
	jz["hp"] = 3000
	cho["hp"] = cho["max_hp"]
	_cast_and_end(b, cho, "ult")
	var exp_ult_h: int = int(b.get_stat(cho, "mag") * 0.80)
	var exp_ult_sh: int = int(round(b.get_stat(cho, "mag") * 1.00))
	_check(int(jz["hp"]) == 3000 + exp_ult_h and int(jz["shield"]) == exp_ult_sh and int(cho["shield"]) == 0, "Chopper Ult heals team 80%% MAG and shields weakest ally after healing")
	b.free()


# ---------------------------------------------------------------------------
# 29. VIVI (draft)
# ---------------------------------------------------------------------------

func _test_vivi() -> void:
	# Case 1: Basic heals weakest 50% MAG; Passive grants 60% MAG shield when another ally crosses below 40% HP.
	var b := _make_battle(["jozu", "vivi"], ["zoro"], 2901, ["vivi", "jozu", "zoro"])
	var vivi := _find_by_id(b, "vivi", 0)
	var jz := _find_by_id(b, "jozu", 0)
	var zoro := _find_by_id(b, "zoro", 1)
	_set_no_rng_variance(vivi)
	_set_no_rng_variance(zoro)
	jz["evasion"] = 0.0
	jz["hp"] = 5000
	_cast_and_end(b, vivi, "basic")
	var exp_basic: int = int(b.get_stat(vivi, "mag") * 0.50)
	_check(int(jz["hp"]) == 5000 + exp_basic, "Vivi basic heals weakest ally 50%% MAG")
	jz["shield_layers"].clear()
	jz["shield"] = 0
	jz["hp"] = int(round(float(jz["max_hp"]) * 0.41))
	_cast_and_end(b, zoro, "basic")
	_check(int(vivi.get("vivi_passive_round", -1)) == int(b.current_round) and int(jz["shield"]) > 0, "Vivi passive grants 60%% MAG shield when ally crosses below 40%% HP")

	# Case 2: S1 grants 100% MAG shield + 8% SPD to 2 weakest allies.
	jz["shield_layers"].clear()
	jz["shield"] = 0
	var spd_before: float = b.get_stat(jz, "spd")
	_cast_and_end(b, vivi, "s1")
	_check(int(jz["shield"]) == int(round(b.get_stat(vivi, "mag") * 1.00)) and b.get_stat(jz, "spd") > spd_before, "Vivi S1 grants 100%% MAG shield and +8%% SPD")

	# Case 3: S2 transfers +20 energy to up to 2 other allies with highest energy < 100; skipped if all at 100.
	jz["energy"] = 100
	_check(not b.kit(vivi).can_cast(b, vivi, "s2", vivi["skills"]["s2"]), "Vivi S2 skipped when all other allies have 100 energy")
	jz["energy"] = 60
	vivi["energy"] = 10
	_cast_and_end(b, vivi, "s2")
	_check(int(jz["energy"]) == 80 and int(vivi["energy"]) == 10, "Vivi S2 transfers +20 energy to other ally without giving to self")

	# Case 4: Ult grants 100% MAG shield + 20% effect_res to all alive allies.
	jz["shield_layers"].clear()
	jz["shield"] = 0
	var res_before: float = b.get_stat(jz, "effect_res")
	_cast_and_end(b, vivi, "ult")
	_check(int(jz["shield"]) == int(round(b.get_stat(vivi, "mag") * 1.00)) and b.get_stat(jz, "effect_res") > res_before + 0.19, "Vivi Ult grants 100%% MAG shield and +20%% effect_res to team")
	b.free()


# ---------------------------------------------------------------------------
# 30. SANJI (draft-only)
# ---------------------------------------------------------------------------

func _test_sanji() -> void:
	# Case 1: S1 grants Attack Cuisine to up to 2 weakest allies without it; skipped when all have it.
	var b := _make_battle(["sanji", "zoro"], ["ace"], 3001, ["sanji", "zoro", "ace"])
	var san := _find_by_id(b, "sanji", 0)
	var zoro := _find_by_id(b, "zoro", 0)
	var ace := _find_by_id(b, "ace", 1)
	_set_no_rng_variance(san)
	_set_no_rng_variance(zoro)
	ace["evasion"] = 0.0
	ace["hp"] = 50000
	ace["max_hp"] = 50000
	_check(b.kit(san).can_cast(b, san, "s1", san["skills"]["s1"]), "Sanji S1 castable when allies lack Attack Cuisine")
	_cast_and_end(b, san, "s1")
	_check(b.has_fx(san, "attack_cuisine") and b.has_fx(zoro, "attack_cuisine"), "Sanji S1 grants Attack Cuisine to 2 allies")
	_check(not b.kit(san).can_cast(b, san, "s1", san["skills"]["s1"]), "Sanji S1 skipped when all allies already have Attack Cuisine")
	_check(not b.kit(san).can_cast(b, san, "ult", san["skills"]["ult"]), "Sanji Ult skipped when all allies full HP and have Attack Cuisine")

	# Case 2: Full HP ally attacking does NOT consume Attack Cuisine; injured ally attacking consumes it once and heals 110% MAG.
	zoro["hp"] = zoro["max_hp"]
	_cast_and_end(b, zoro, "basic")
	_check(b.has_fx(zoro, "attack_cuisine"), "Attack Cuisine NOT consumed when ally is at full HP")
	zoro["hp"] = 5000
	var exp_cuisine: int = int(b.get_stat(san, "mag") * 1.10)
	_cast_and_end(b, zoro, "s2") # 3-hit combo -> must consume once and heal 110% MAG
	_check(not b.has_fx(zoro, "attack_cuisine") and int(zoro["hp"]) == 5000 + exp_cuisine, "Attack Cuisine consumed once after multi-hit attack and heals 110%% MAG (got %d, exp %d)" % [int(zoro["hp"]) - 5000, exp_cuisine])

	# Case 3: Attack Cuisine still triggers after Sanji dies; S2 heals weakest ally 50% MAG.
	zoro["hp"] = 5000
	_cast_and_end(b, san, "s2")
	var exp_s2: int = int(b.get_stat(san, "mag") * 0.50)
	_check(int(zoro["hp"]) == 5000 + exp_s2, "Sanji S2 heals weakest ally 50%% MAG")
	_cast_and_end(b, san, "s1")
	_check(b.has_fx(zoro, "attack_cuisine"), "Zoro re-granted Attack Cuisine")
	san["alive"] = false
	san["hp"] = 0
	zoro["hp"] = 4000
	_cast_and_end(b, zoro, "basic")
	_check(not b.has_fx(zoro, "attack_cuisine") and int(zoro["hp"]) == 4000 + exp_cuisine, "Attack Cuisine still triggers and heals snapshotted MAG after Sanji dies")

	# Case 4: Ult heals all alive allies 35% MAG + grants Attack Cuisine to up to 3 weakest allies.
	san["alive"] = true
	san["hp"] = 5000
	zoro["hp"] = 5000
	_cast_and_end(b, san, "ult")
	var exp_ult: int = int(b.get_stat(san, "mag") * 0.35)
	_check(int(zoro["hp"]) == 5000 + exp_ult and b.has_fx(zoro, "attack_cuisine"), "Sanji Ult heals team 35%% MAG and grants Attack Cuisine")
	b.free()


# ---------------------------------------------------------------------------
# 31. UTA (draft-only)
# ---------------------------------------------------------------------------

func _test_uta() -> void:
	# Case 1: Basic deals 0 dmg and heals weakest 50% MAG; S1/S2/Ult can_cast gating.
	var b := _make_battle(["uta", "jozu", "ace"], ["whitebeard"], 3101, ["uta", "jozu", "ace", "whitebeard"])
	var uta := _find_by_id(b, "uta", 0)
	var jz := _find_by_id(b, "jozu", 0)
	var ace := _find_by_id(b, "ace", 0)
	var wb := _find_by_id(b, "whitebeard", 1)
	_set_no_rng_variance(wb)
	jz["evasion"] = 0.0
	ace["evasion"] = 0.0
	uta["evasion"] = 0.0
	_check(not b.kit(uta).can_cast(b, uta, "s1", uta["skills"]["s1"]), "Uta S1 skipped when all allies full HP")
	jz["hp"] = 5000
	var wb_hp_before: int = int(wb["hp"])
	_cast_and_end(b, uta, "basic")
	var exp_basic: int = int(b.get_stat(uta, "mag") * 0.50)
	_check(int(wb["hp"]) == wb_hp_before and int(jz["hp"]) == 5000 + exp_basic, "Uta basic deals 0 dmg and heals weakest ally 50%% MAG")

	# Case 2: S2 grants Encore to 2 weakest allies; AoE enemy attack triggers Encore on ONLY 1 ally (lowest HP%).
	jz["hp"] = 6000
	ace["hp"] = 7000
	_cast_and_end(b, uta, "s2")
	_check(b.has_fx(jz, "encore") and b.has_fx(ace, "encore"), "Uta S2 grants Encore to 2 weakest allies")
	_cast_and_end(b, wb, "s1") # AoE hits both Jozu and Ace
	var encore_remaining := (1 if b.has_fx(jz, "encore") else 0) + (1 if b.has_fx(ace, "encore") else 0)
	_check(encore_remaining == 1 and int(uta.get("uta_encore_count", 0)) == 1, "Encore triggers on at most 1 ally per enemy AoE action (remaining=%d, count=%d)" % [encore_remaining, int(uta.get("uta_encore_count", 0))])

	# Case 3: Encore does NOT trigger if Shield blocks all damage (0 HP lost); DOES trigger after Uta dies.
	var carrier: Dictionary = jz if b.has_fx(jz, "encore") else ace
	b.add_shield(carrier, 99999)
	_cast_and_end(b, wb, "s1")
	_check(b.has_fx(carrier, "encore"), "Encore does NOT trigger when Shield absorbs all damage (0 HP lost)")
	carrier["shield_layers"].clear()
	carrier["shield"] = 0
	uta["alive"] = false
	uta["hp"] = 0
	_cast_and_end(b, wb, "s1")
	_check(not b.has_fx(carrier, "encore") and int(uta.get("uta_encore_count", 0)) == 2, "Encore still triggers after Uta dies (up to 2/round)")

	# Case 4: Ult heals all alive allies 80% MAG + grants Encore to 2 weakest; skipped when all full HP and have Encore.
	uta["alive"] = true
	uta["hp"] = 5000
	jz["hp"] = 5000
	ace["hp"] = 5000
	_cast_and_end(b, uta, "ult")
	var exp_ult: int = int(b.get_stat(uta, "mag") * 0.80)
	_check(int(jz["hp"]) == 5000 + exp_ult and (b.has_fx(jz, "encore") or b.has_fx(ace, "encore")), "Uta Ult heals team 80%% MAG and grants Encore")
	b.free()


# ---------------------------------------------------------------------------
# 32. GABAN (draft-only)
# ---------------------------------------------------------------------------

func _test_gaban() -> void:
	# Case 1: Passive Veteran's Guidance grants +20% accuracy (2 turns) when another ally's direct attack is dodged (1x/round, not self).
	var b := _make_battle(["gaban", "zoro", "ace"], ["kizaru", "jozu"], 3201, ["gaban", "zoro", "ace", "kizaru", "jozu"])
	var gab := _find_by_id(b, "gaban", 0)
	var zoro := _find_by_id(b, "zoro", 0)
	var ace := _find_by_id(b, "ace", 0)
	var kiz := _find_by_id(b, "kizaru", 1)
	var jz := _find_by_id(b, "jozu", 1)
	kiz["evasion"] = 1.0
	jz["evasion"] = 1.0
	zoro["accuracy"] = 0.0
	gab["accuracy"] = 0.0
	ace["accuracy"] = 0.0
	var gab_acc_before: float = b.get_stat(gab, "accuracy")
	_cast_and_end(b, gab, "basic")
	_check(is_equal_approx(b.get_stat(gab, "accuracy"), gab_acc_before), "Gaban passive must NOT trigger for Gaban himself")
	var zoro_acc_before: float = b.get_stat(zoro, "accuracy")
	# Zoro S2 has 3 hits against 80% dodge cap -> practically guaranteed dodge; retry once if unlucky.
	_cast_and_end(b, zoro, "s2")
	_check(b.get_stat(zoro, "accuracy") > zoro_acc_before + 0.19, "Gaban passive grants +20%% accuracy when another ally is dodged")
	_cast_and_end(b, ace, "basic")
	_check(is_equal_approx(b.get_stat(ace, "accuracy"), 0.0), "Gaban passive triggers at most 1x/round across team")

	# Case 2: S1 grants +12% accuracy to up to 2 other allies with highest main_power (not self).
	zoro["fx"].clear()
	ace["fx"].clear()
	gab["fx"].clear()
	_cast_and_end(b, gab, "s1")
	_check(b.get_stat(zoro, "accuracy") > 0.11 and b.get_stat(ace, "accuracy") > 0.11 and is_equal_approx(b.get_stat(gab, "accuracy"), 0.0), "Gaban S1 grants +12%% accuracy to 2 other allies, not self")

	# Case 3: S2 targets frontline enemy with highest evasion and prioritizes dispelling evasion buff.
	kiz["evasion"] = 0.25
	jz["evasion"] = 0.05
	var s2_tgts: Array = b.kit(gab).pick_targets(b, gab, "s2", gab["skills"]["s2"])
	_check(s2_tgts.size() == 1 and int(s2_tgts[0]["uid"]) == int(kiz["uid"]), "Gaban S2 picks frontline enemy with highest evasion")
	b.add_fx(kiz, {"t": "mod", "stat": "atk", "pct": 0.20, "turns": 2, "label": "ATK+20%"})
	b.add_fx(kiz, {"t": "mod", "stat": "evasion", "pct": 0.20, "turns": 2, "label": "Né+20%"})
	kiz["evasion"] = 0.0
	kiz["effect_res"] = 0.0
	gab["accuracy"] = 1.0
	b.rng.seed = 42
	_cast_and_end(b, gab, "s2")
	var has_eva_buff := false
	for f in kiz["fx"]:
		if f.get("t", "") == "mod" and String(f.get("stat", "")) == "evasion" and float(f.get("pct", 0.0)) > 0.0:
			has_eva_buff = true
	_check(not has_eva_buff, "Gaban S2 prioritizes dispelling evasion buff on hit")

	# Case 4: Ult grants +20% accuracy and +8% crit to all alive allies.
	zoro["fx"].clear()
	var z_crit_before: float = b.get_stat(zoro, "crit")
	_cast_and_end(b, gab, "ult")
	_check(b.get_stat(zoro, "accuracy") > 0.19 and b.get_stat(zoro, "crit") > z_crit_before + 0.07, "Gaban Ult grants +20%% accuracy and +8%% crit to all alive allies")
	b.free()


# ---------------------------------------------------------------------------
# 33. MỤC 4.3 CROSS-CHARACTER HEAL / REVIVE EDGE CASES
# ---------------------------------------------------------------------------

func _test_cross_4_3_heal() -> void:
	# 4.3a: Oden S1 self-HP cost drops Oden below 40% HP -> must NOT trigger Vivi or Chopper passive.
	var b := _make_battle(["oden", "vivi", "chopper"], ["jozu"], 3301, ["oden", "vivi", "chopper", "jozu"])
	var oden := _find_by_id(b, "oden", 0)
	var vivi := _find_by_id(b, "vivi", 0)
	var cho := _find_by_id(b, "chopper", 0)
	var jz := _find_by_id(b, "jozu", 1)
	_set_no_rng_variance(oden)
	jz["evasion"] = 0.0
	oden["hp"] = int(round(float(oden["max_hp"]) * 0.41))
	_cast_and_end(b, oden, "s1") # pays 4% max_hp -> drops to ~37% HP
	_check(b.hp_frac(oden) < 0.40, "Oden self-HP cost drops Oden below 40%% HP")
	_check(int(oden["shield"]) == 0 and int(vivi.get("vivi_passive_round", -1)) != int(b.current_round), "Vivi passive must NOT trigger from Oden self-HP cost")
	_check(not bool(cho.get("chopper_guard_used", false)), "Chopper passive must NOT trigger from Oden self-HP cost")
	b.free()

	# 4.3b: Giọt Lệ Tiên HoT reduced by Magellan's -40% heal_in debuff.
	var b2 := _make_battle(["mansherry", "jozu"], ["magellan"], 3302, ["mansherry", "jozu", "magellan"])
	var man := _find_by_id(b2, "mansherry", 0)
	var jz2 := _find_by_id(b2, "jozu", 0)
	jz2["hp"] = 3000
	_cast_and_end(b2, man, "basic") # grants Giọt Lệ Tiên (50% MAG)
	b2.add_fx(jz2, {"t": "mod", "stat": "heal_in", "pct": -0.40, "turns": 2, "label": "Giảm hồi máu 40%"})
	var hp_before: int = int(jz2["hp"])
	b2.tick_dots(jz2)
	var exp_reduced: int = int(b2.get_stat(man, "mag") * 0.50 * 0.60)
	_check(int(jz2["hp"]) - hp_before == exp_reduced, "Giọt Lệ Tiên HoT must be reduced by Magellan -40%% heal_in (got %d, exp %d)" % [int(jz2["hp"]) - hp_before, exp_reduced])
	b2.free()

	# 4.3c: Marco revives Zoro who already used death-save -> Zoro's death-save must NOT be restored.
	var b3 := _make_battle(["marco", "zoro"], ["akainu"], 3303, ["marco", "zoro", "akainu"])
	var mar := _find_by_id(b3, "marco", 0)
	var zoro := _find_by_id(b3, "zoro", 0)
	zoro["zoro_death_save_used"] = true
	zoro["alive"] = false
	zoro["hp"] = 0
	_cast_and_end(b3, mar, "ult")
	_check(zoro["alive"] and bool(zoro.get("zoro_death_save_used", false)), "Reviving Zoro after death-save used must NOT restore Zoro's death-save")
	b3.free()


# ---------------------------------------------------------------------------
# 34. QUEUE 11 FIXES (VIỆC 1: GABAN / SANJI / UTA / MARCO / HAD_DIRECT_HIT)
# ---------------------------------------------------------------------------

func _test_q11_fixes() -> void:
	# 1.1 Gaban passive: ally with Gaban acc buff gets +10% direct dealt (even with stronger external acc buff), not Gaban himself, lost on dispel/expire.
	var b := _make_battle(["gaban", "zoro", "ace"], ["jozu"], 3401, ["gaban", "zoro", "ace", "jozu"])
	var gab := _find_by_id(b, "gaban", 0)
	var zoro := _find_by_id(b, "zoro", 0)
	var ace := _find_by_id(b, "ace", 0)
	var jz := _find_by_id(b, "jozu", 1)
	_cast_and_end(b, gab, "s1")
	var z_mod: Dictionary = b.kit(gab).modify_ally_outgoing(b, gab, zoro, jz, {"extra": false})
	var g_mod: Dictionary = b.kit(gab).modify_ally_outgoing(b, gab, gab, jz, {"extra": false})
	_check(is_equal_approx(float(z_mod.get("dealt", 0.0)), 0.10), "q11_gaban_passive_dealt: ally with Gaban acc buff gets +10%% direct dealt")
	_check(is_equal_approx(float(g_mod.get("dealt", 0.0)), 0.0), "q11_gaban_passive_dealt: Gaban himself does NOT get +10%% dealt")
	# Add stronger external accuracy buff (+30%) -> accuracy uses 30%, Gaban's +10% dealt still applies and does not stack.
	b.add_fx(zoro, {"t": "mod", "stat": "accuracy", "pct": 0.30, "turns": 2, "label": "Nguồn khác +30%"})
	var z_mod2: Dictionary = b.kit(gab).modify_ally_outgoing(b, gab, zoro, jz, {"extra": false})
	_check(b.get_stat(zoro, "accuracy") >= float(zoro["accuracy"]) + 0.29 and is_equal_approx(float(z_mod2.get("dealt", 0.0)), 0.10), "q11_gaban_passive_dealt: stronger external acc buff keeps Gaban +10%% dealt non-stacking")
	# Dispel Gaban's acc buff -> +10% dealt disappears.
	for i in range(zoro["fx"].size() - 1, -1, -1):
		if int(zoro["fx"][i].get("source_uid", -1)) == int(gab["uid"]):
			zoro["fx"].remove_at(i)
	var z_mod3: Dictionary = b.kit(gab).modify_ally_outgoing(b, gab, zoro, jz, {"extra": false})
	_check(is_equal_approx(float(z_mod3.get("dealt", 0.0)), 0.0), "q11_gaban_passive_dealt: losing Gaban acc buff removes +10%% dealt")

	# 1.2 Gaban can_cast: S1 skipped when all other allies already have Gaban acc >= 12% (2t); Ult skipped when all have both acc >= 20% and crit >= 8% (2t).
	_cast_and_end(b, gab, "ult")
	_check(not b.kit(gab).can_cast(b, gab, "s1", gab["skills"]["s1"]), "q11_gaban_can_cast: S1 skipped when no other ally needs Gaban acc buff")
	_check(not b.kit(gab).can_cast(b, gab, "ult", gab["skills"]["ult"]), "q11_gaban_can_cast: Ult skipped when all allies already have >=20%% acc and >=8%% crit (2t)")
	b.free()

	# 1.3 Sanji S1/Ult filter: skips Shirahoshi, Mansherry, Uta (no direct dmg skill); Ult prioritizes ally without Attack Cuisine.
	var b2 := _make_battle(["sanji", "shirahoshi", "mansherry", "uta"], ["jozu"], 3402, ["sanji", "shirahoshi", "mansherry", "uta", "jozu"])
	var san := _find_by_id(b2, "sanji", 0)
	var shira := _find_by_id(b2, "shirahoshi", 0)
	var man := _find_by_id(b2, "mansherry", 0)
	var uta := _find_by_id(b2, "uta", 0)
	_cast_and_end(b2, san, "s1")
	_check(b2.has_fx(san, "attack_cuisine") and not b2.has_fx(shira, "attack_cuisine") and not b2.has_fx(man, "attack_cuisine") and not b2.has_fx(uta, "attack_cuisine"), "q11_sanji_dmg_skill_filter: Sanji S1 skips Shirahoshi, Mansherry, Uta")
	_check(not b2.kit(san).can_cast(b2, san, "s1", san["skills"]["s1"]), "q11_sanji_dmg_skill_filter: Sanji S1 skipped when only non-damage healers lack Attack Cuisine")
	_check(not b2.kit(san).can_cast(b2, san, "ult", san["skills"]["ult"]), "q11_sanji_dmg_skill_filter: Sanji Ult skipped when full HP and no eligible ally lacks Attack Cuisine")
	b2.free()

	# 1.4 Uta Ult prioritizes ally without Encore over weaker ally who already has Encore.
	var b3 := _make_battle(["uta", "jozu", "ace", "zoro"], ["whitebeard"], 3403, ["uta", "jozu", "ace", "zoro", "whitebeard"])
	var uta3 := _find_by_id(b3, "uta", 0)
	var jz3 := _find_by_id(b3, "jozu", 0)
	var ace3 := _find_by_id(b3, "ace", 0)
	var zoro3 := _find_by_id(b3, "zoro", 0)
	jz3["hp"] = 3000
	ace3["hp"] = 3500
	zoro3["hp"] = 9000
	uta3["hp"] = 9000
	_cast_and_end(b3, uta3, "s2") # grants Encore to jz3 and ace3 (weakest)
	_cast_and_end(b3, uta3, "ult") # must prioritize zoro3 & uta3 who lack Encore
	_check(b3.has_fx(zoro3, "encore") and b3.has_fx(uta3, "encore"), "q11_uta_ult_priority: Uta Ult prioritizes allies without Encore")
	b3.free()

	# 1.5 Uta Encore ignores redirected HP loss (Jozu Block), while Vivi & Chopper still trigger from redirected HP loss.
	var b4 := _make_battle(["jozu", "ace", "uta", "vivi", "chopper"], ["katakuri"], 3404, ["jozu", "ace", "uta", "vivi", "chopper", "katakuri"])
	var jz4 := _find_by_id(b4, "jozu", 0)
	var ace4 := _find_by_id(b4, "ace", 0)
	var uta4 := _find_by_id(b4, "uta", 0)
	var vivi4 := _find_by_id(b4, "vivi", 0)
	var cho4 := _find_by_id(b4, "chopper", 0)
	var kata4 := _find_by_id(b4, "katakuri", 1)
	_set_no_rng_variance(kata4)
	jz4["evasion"] = 0.0
	ace4["evasion"] = 0.0
	jz4["shield_layers"].clear()
	jz4["shield"] = 0
	b4.add_fx(jz4, {"t": "block", "charges": 2, "turns": 2, "per_round": 1, "pool": "jozu_block", "label": "Diamond Protection"})
	b4.add_fx(jz4, {"t": "encore", "turns": 2, "fixed_amount": 1500.0, "source_uid": int(uta4["uid"]), "label": "Encore"})
	jz4["hp"] = int(round(float(jz4["max_hp"]) * 0.41))
	ace4["energy"] = 100
	jz4["energy"] = 0
	_cast_and_end(b4, kata4, "s1") # Katakuri S1 pierces to Ace (100 energy) -> Jozu blocks and takes redirected HP loss crossing <40%!
	_check(b4.has_fx(jz4, "encore"), "q11_uta_no_redirect_encore: Uta Encore does NOT trigger from Jozu redirected HP loss")
	_check(int(vivi4.get("vivi_passive_round", -1)) == int(b4.current_round) and bool(cho4.get("chopper_guard_used", false)), "q11_uta_no_redirect_encore: Vivi and Chopper STILL trigger from redirected HP loss crossing <40%%")
	b4.free()

	# 1.6 had_direct_hit: Jozu blocking and losing only Shield STILL triggers Attack Cuisine; Confused ally hitting teammate does NOT.
	var b5 := _make_battle(["sanji", "zoro", "ace"], ["jozu", "vivi"], 3405, ["sanji", "zoro", "ace", "jozu", "vivi"])
	var san5 := _find_by_id(b5, "sanji", 0)
	var zoro5 := _find_by_id(b5, "zoro", 0)
	var jz5 := _find_by_id(b5, "jozu", 1)
	var vivi5 := _find_by_id(b5, "vivi", 1)
	_set_no_rng_variance(zoro5)
	jz5["evasion"] = 0.0
	vivi5["evasion"] = 0.0
	b5.add_shield(jz5, 99999)
	b5.add_fx(jz5, {"t": "block", "charges": 2, "turns": 2, "per_round": 1, "pool": "jozu_block", "label": "Diamond Protection"})
	b5.add_fx(zoro5, {"t": "attack_cuisine", "turns": 2, "fixed_amount": 1500.0, "source_uid": int(san5["uid"]), "label": "Attack Cuisine"})
	zoro5["hp"] = 5000
	_cast_and_end(b5, zoro5, "s2") # targets Vivi -> Jozu blocks -> Jozu loses only Shield -> had_direct_hit MUST be true!
	_check(not b5.has_fx(zoro5, "attack_cuisine") and int(zoro5["hp"]) > 5000, "q11_had_direct_hit_block_and_confusion: Jozu block losing only Shield still triggers Attack Cuisine")
	# Confused Zoro hitting teammate -> had_direct_hit MUST be false!
	b5.add_fx(zoro5, {"t": "attack_cuisine", "turns": 2, "fixed_amount": 1500.0, "source_uid": int(san5["uid"]), "label": "Attack Cuisine"})
	b5.add_fx(zoro5, {"t": "confusion", "turns": 1, "basic_only": true, "label": "Hỗn Loạn"})
	zoro5["hp"] = 5000
	_cast_and_end(b5, zoro5, "basic")
	_check(b5.has_fx(zoro5, "attack_cuisine"), "q11_had_direct_hit_block_and_confusion: Confused hit on teammate must NOT trigger Attack Cuisine")
	b5.free()

	# 1.7 Marco revive: revived ally has 0 energy (even if died at 80), keeps cooldowns, keeps acted_this_round.
	var b6 := _make_battle(["marco", "zoro"], ["akainu"], 3406, ["marco", "zoro", "akainu"])
	var mar6 := _find_by_id(b6, "marco", 0)
	var zoro6 := _find_by_id(b6, "zoro", 0)
	zoro6["energy"] = 80
	zoro6["cd"]["s1"] = 2
	zoro6["acted_this_round"] = true
	zoro6["alive"] = false
	zoro6["hp"] = 0
	_cast_and_end(b6, mar6, "ult")
	_check(zoro6["alive"] and int(zoro6["energy"]) == 0 and int(zoro6["cd"]["s1"]) == 2 and bool(zoro6["acted_this_round"]), "q11_marco_revive_0_energy: Marco revive sets 0 energy, keeps CD and acted_this_round")
	b6.free()

	# Nhân vật mới đã vào game và luôn dùng luật mới.
	for id in ["katakuri", "beckman"]:
		_check(GameData.uses_new_rules(id), "q11_new_character: '%s' must be live with the new rules" % id)
	var sim := BattleSimulator.simulate(["katakuri", "beckman", "aokiji"], ["boa_hancock", "shirahoshi", "doflamingo"], 3407, {"draft_kits": ["katakuri", "beckman", "aokiji", "boa_hancock", "shirahoshi", "doflamingo"]})
	_check(bool(sim.get("finished", false)), "q11_draft_only_isolation: katakuri + beckman + CC draft battle simulates cleanly")


# ---------------------------------------------------------------------------
# 35. AOKIJI (draft)
# ---------------------------------------------------------------------------

func _test_aokiji() -> void:
	# Case 1: 1 Chill + 2 Chill -> Freeze immediately without second resistance check.
	var b := _make_battle(["aokiji"], ["jozu", "ace", "zoro", "sabo"], 3501, ["aokiji", "jozu", "ace", "zoro", "sabo"])
	var ao := _find_by_id(b, "aokiji", 0)
	var jz := _find_by_id(b, "jozu", 1)
	_set_no_rng_variance(ao)
	jz["evasion"] = 0.0
	jz["effect_res"] = 0.0
	ao["accuracy"] = 1.0
	b.kit(ao)._apply_chill_stacks(b, ao, jz, 1, true)
	_check(int(jz.get("chill_stacks", 0)) == 1, "aokiji_1_chill_plus_2_freezes: target starts with 1 Chill")
	_cast_and_end(b, ao, "s2") # targets jz (most Chill) -> +2 Chill -> Freeze!
	_check(int(jz.get("chill_stacks", 0)) == 0 and b.has_fx(jz, "stun"), "aokiji_1_chill_plus_2_freezes: 1 Chill + 2 Chill converts to Freeze with 0 Chill left")

	# Case 2: Resisted Chill -> does not increase Chill stacks.
	var ace := _find_by_id(b, "ace", 1)
	ace["evasion"] = 0.0
	ace["effect_res"] = 10.0 # clamps hit_chance to 0.05
	ao["accuracy"] = 0.0
	var resisted_ok := false
	for seed_try in range(1, 20):
		b.rng.seed = seed_try
		ace["chill_stacks"] = 0
		ace["fx"].clear()
		b.kit(ao).on_hit_dealt(b, ao, ace, 100, {"skill_key": "basic", "extra": false})
		if int(ace.get("chill_stacks", 0)) == 0:
			resisted_ok = true
			break
	_check(resisted_ok, "aokiji_resisted_chill_no_stack: resisted Chill check does not add Chill")

	# Case 3: Already Frozen target hit by Ice Age -> Freeze duration NOT extended.
	jz["fx"].clear()
	b.add_fx(jz, {"t": "stun", "turns": 1, "label": "Đóng Băng"})
	ao["accuracy"] = 1.0
	for e in b.alive_units(1):
		e["effect_res"] = 0.0
		if int(e["uid"]) != int(jz["uid"]):
			b.kit(ao)._apply_chill_stacks(b, ao, e, 2, true)
	_cast_and_end(b, ao, "ult")
	var jz_freeze_turns := 0
	for f in jz["fx"]:
		if f["t"] == "stun" and String(f.get("label", "")) == "Đóng Băng":
			jz_freeze_turns = int(f["turns"])
	_check(jz_freeze_turns == 1, "aokiji_frozen_target_ice_age_no_extend: Ice Age does not extend existing Freeze (turns=%d)" % jz_freeze_turns)

	# Case 4: Ice Age freezes at most 2 enemies in one cast; Aokiji immune to Freeze.
	var newly_frozen := 0
	for e in b.alive_units(1):
		if int(e["uid"]) != int(jz["uid"]) and b.has_fx(e, "stun"):
			newly_frozen += 1
	_check(newly_frozen <= 2, "aokiji_ult_max_2_freezes_and_immune: Ice Age freezes at most 2 targets per cast (got %d)" % newly_frozen)
	_check(b.kit(ao).is_immune_to(b, ao, "freeze") and not b.apply_hard_cc(jz, ao, "Đóng Băng", 1, true), "aokiji_ult_max_2_freezes_and_immune: draft Aokiji is immune to Freeze")
	b.free()


# ---------------------------------------------------------------------------
# 36. BOA HANCOCK (draft)
# ---------------------------------------------------------------------------

func _test_boa_hancock() -> void:
	# Case 1: Two consecutive failed Petrify actions -> 2 Petrification Mastery -> consumed on next valid Petrify action for +20% accuracy (capped at 0.95).
	var b := _make_battle(["boa_hancock"], ["jozu", "ace"], 3601, ["boa_hancock", "jozu", "ace"])
	var boa := _find_by_id(b, "boa_hancock", 0)
	var jz := _find_by_id(b, "jozu", 1)
	var ace := _find_by_id(b, "ace", 1)
	_set_no_rng_variance(boa)
	jz["evasion"] = 0.0
	ace["evasion"] = 0.0
	jz["effect_res"] = 10.0 # force fail (5% chance)
	boa["accuracy"] = 0.0
	for _i in range(2):
		var stacked := false
		for s in range(1, 20):
			b.rng.seed = s
			jz["fx"].clear()
			var prev: int = int(boa["stacks"].get("petrification_mastery", 0))
			_cast_and_end(b, boa, "basic")
			if int(boa["stacks"].get("petrification_mastery", 0)) == prev + 1:
				stacked = true
				break
		_check(stacked, "boa_two_fails_then_boost: failed Petrify action grants 1 Petrification Mastery")
	_check(int(boa["stacks"].get("petrification_mastery", 0)) == 2, "boa_two_fails_then_boost: 2 failed actions reach 2 Petrification Mastery")
	# Next valid Petrify action consumes 2 stacks for +20% accuracy bonus.
	jz["effect_res"] = 0.0
	boa["accuracy"] = 1.0
	_cast_and_end(b, boa, "s2")
	_check(int(boa["stacks"].get("petrification_mastery", 0)) == 0, "boa_two_fails_then_boost: 2 Petrification Mastery consumed on next valid Petrify action")

	# Case 2: Ult petrifying enemies -> does NOT gain Petrification Mastery.
	jz["fx"].clear()
	ace["fx"].clear()
	jz["cc_chain_count"] = 0
	ace["cc_chain_count"] = 0
	boa["stacks"]["petrification_mastery"] = 0
	boa["accuracy"] = 1.0
	_cast_and_end(b, boa, "ult")
	_check(int(boa["stacks"].get("petrification_mastery", 0)) == 0, "boa_ult_success_no_stack: successful Ult petrify does NOT gain Petrification Mastery")

	# Case 3: S2 while Taunted by Kaido -> hits Kaido.
	var b2 := _make_battle(["boa_hancock"], ["kaido", "ace"], 3602, ["boa_hancock", "kaido", "ace"])
	var boa2 := _find_by_id(b2, "boa_hancock", 0)
	var kai := _find_by_id(b2, "kaido", 1)
	var ace2 := _find_by_id(b2, "ace", 1)
	_set_no_rng_variance(boa2)
	kai["evasion"] = 0.0
	ace2["evasion"] = 0.0
	ace2["mag"] = 5000 # higher power than Kaido
	b2.add_fx(boa2, {"t": "taunt", "turns": 2, "source_uid": int(kai["uid"]), "label": "Khiêu khích"})
	var ace_hp_before: int = int(ace2["hp"])
	var kai_hp_before: int = int(kai["hp"])
	_cast_and_end(b2, boa2, "s2")
	_check(int(kai["hp"]) < kai_hp_before and int(ace2["hp"]) == ace_hp_before, "boa_s2_taunted: Boa S2 while Taunted hits Kaido instead of high-power Ace")

	# Case 4: Immune target (petrify_immune_turns > 0) does NOT grant Petrification Mastery.
	boa2["fx"].clear()
	boa2["stacks"]["petrification_mastery"] = 0
	kai["petrify_immune_turns"] = 2
	ace2["petrify_immune_turns"] = 2
	_cast_and_end(b2, boa2, "ult")
	_check(int(boa2["stacks"].get("petrification_mastery", 0)) == 0, "boa_immune_no_stack: Petrify on immune targets must NOT grant Petrification Mastery")
	b.free()
	b2.free()


# ---------------------------------------------------------------------------
# 37. SHIRAHOSHI (draft)
# ---------------------------------------------------------------------------

func _test_shirahoshi() -> void:
	# Case 1: Multiple allies hard-CC'd in same round -> only +1 Sea King's Oath per round.
	var b := _make_battle(["shirahoshi", "zoro", "ace"], ["boa_hancock"], 3701, ["shirahoshi", "zoro", "ace", "boa_hancock"])
	var shira := _find_by_id(b, "shirahoshi", 0)
	var zoro := _find_by_id(b, "zoro", 0)
	var ace := _find_by_id(b, "ace", 0)
	var boa := _find_by_id(b, "boa_hancock", 1)
	_check(int(shira["stacks"].get("sea_king_oath", 0)) == 1, "shirahoshi_multi_cc_1_stack_per_round: Shirahoshi starts with 1 Sea King's Oath")
	b.apply_hard_cc(boa, zoro, "Choáng", 1, false)
	b.apply_hard_cc(boa, ace, "Choáng", 1, false)
	_check(int(shira["stacks"].get("sea_king_oath", 0)) == 2, "shirahoshi_multi_cc_1_stack_per_round: multiple hard CCs in 1 round grant only 1 Oath")

	# Case 2: Reaching 3 stacks while Shirahoshi is Stunned -> holds 3 stacks until Stun ends, then cleanses highest-power afflicted ally.
	zoro["fx"].clear()
	ace["fx"].clear()
	b.add_fx(shira, {"t": "stun", "turns": 1, "label": "Choáng"})
	b.current_round = 2
	b.apply_hard_cc(boa, zoro, "Hóa đá", 1, false)
	_check(int(shira["stacks"].get("sea_king_oath", 0)) == 3 and b.has_fx(zoro, "stun"), "shirahoshi_3_stacks_while_stunned: holds 3 stacks while Shirahoshi is Stunned")
	b.end_turn(shira) # Shirahoshi Stun expires -> triggers passive check -> cleanses Zoro!
	_check(int(shira["stacks"].get("sea_king_oath", 0)) == 0 and not b.has_fx(zoro, "stun"), "shirahoshi_3_stacks_while_stunned: immediately cleanses ally when Shirahoshi Stun ends")

	# Case 3: At 3 stacks with no hard-CC'd ally -> does NOT consume stacks.
	shira["stacks"]["sea_king_oath"] = 3
	ace["fx"].clear()
	zoro["fx"].clear()
	b.current_round = 3
	b.kit(shira).on_passive_check(b, shira)
	_check(int(shira["stacks"].get("sea_king_oath", 0)) == 3, "shirahoshi_no_cc_no_consume: 3 stacks not consumed when no ally has hard CC")

	# Case 4: Ult cleanses hard CC (not Burn/Poison/Vết Sẹo) + heals 80% MAG; without hard CC heals 200% MAG.
	b.add_fx(zoro, {"t": "stun", "turns": 1, "label": "Choáng"})
	b.add_fx(zoro, {"t": "burn", "turns": 2, "dmg": 100, "source_uid": -1, "label": "Thiêu đốt"})
	b.add_fx(zoro, {"t": "oden_scar_draft", "turns": 2, "label": "Vết Sẹo"})
	zoro["hp"] = 2000
	_cast_and_end(b, shira, "ult")
	_check(not b.has_fx(zoro, "stun") and b.has_fx(zoro, "burn") and b.has_fx(zoro, "oden_scar_draft"), "shirahoshi_ult_only_hard_cc: Ult cleanses hard CC only, leaves Burn and Vết Sẹo")
	ace["hp"] = 2000
	ace["fx"].clear()
	zoro["fx"].clear()
	_cast_and_end(b, shira, "ult")
	var exp_full: int = int(b.get_stat(shira, "mag") * 2.00)
	_check(int(ace["hp"]) == 2000 + exp_full, "shirahoshi_ult_only_hard_cc: Ult without hard CC heals 200%% MAG")
	b.free()


# ---------------------------------------------------------------------------
# 38. DOFLAMINGO (draft)
# ---------------------------------------------------------------------------

func _test_doflamingo() -> void:
	# Case 1: Multiple DoT ticks in same round -> only +1 Awakening Thread/round (cap 2).
	var b := _make_battle(["doflamingo"], ["jozu", "ace"], 3801, ["doflamingo", "jozu", "ace"])
	var dof := _find_by_id(b, "doflamingo", 0)
	var jz := _find_by_id(b, "jozu", 1)
	var ace := _find_by_id(b, "ace", 1)
	_check(int(dof["stacks"].get("awakening_thread", 0)) == 1, "doffy_multi_dot_1_thread: Doflamingo starts with 1 Awakening Thread")
	b.add_fx(jz, {"t": "poison", "turns": 2, "dmg": 100, "stacks": 1, "sources": [int(dof["uid"])], "source_uid": int(dof["uid"]), "label": "Độc"})
	b.add_fx(ace, {"t": "bleed", "turns": 2, "dmg": 100, "source_uid": int(dof["uid"]), "label": "Chảy máu"})
	b.tick_dots(jz)
	b.tick_dots(ace)
	_check(int(dof["stacks"].get("awakening_thread", 0)) == 2, "doffy_multi_dot_1_thread: DoT tick grants 1 Thread (capped 1/round, max 2)")

	# Case 2: Parasite resisted -> STILL consumes 1 Awakening Thread.
	_set_no_rng_variance(dof)
	ace["evasion"] = 0.0
	jz["evasion"] = 0.0
	ace["effect_res"] = 10.0
	jz["effect_res"] = 10.0
	dof["accuracy"] = 0.0
	b.rng.seed = 3
	_cast_and_end(b, dof, "s1")
	_check(int(dof["stacks"].get("awakening_thread", 0)) == 1, "doffy_parasite_resisted_still_consumes: Parasite consumes 1 Thread even if resisted")

	# Case 3: Ult silences full-energy enemy -> choose_action returns basic without losing energy.
	ace["energy"] = 100
	ace["effect_res"] = 0.0
	dof["accuracy"] = 1.0
	_cast_and_end(b, dof, "ult")
	_check(b.has_fx(ace, "silence") and b.choose_action(ace) == "basic" and int(ace["energy"]) == 100, "doffy_ult_silence_full_energy: Silenced 100-energy enemy only uses basic and keeps energy")

	# Case 4: Confused enemy with 100 energy -> choose_action returns basic (no Ult / infinite chain) and hits ally.
	ace["fx"].clear()
	b.add_fx(ace, {"t": "confusion", "turns": 1, "basic_only": true, "label": "Hỗn Loạn"})
	ace["energy"] = 100
	_check(b.choose_action(ace) == "basic", "doffy_confusion_basic_only_no_ult: Confused enemy cannot use Ult (basic only)")
	var jz_hp_before: int = int(jz["hp"])
	jz["shield_layers"].clear()
	jz["shield"] = 0
	_set_no_rng_variance(ace)
	_cast_and_end(b, ace, "basic")
	_check(int(jz["hp"]) < jz_hp_before, "doffy_confusion_basic_only_no_ult: Confused enemy hits teammate with basic")
	b.free()


# ---------------------------------------------------------------------------
# 39. DRAGON (draft)
# ---------------------------------------------------------------------------

func _test_dragon() -> void:
	# Case 1: Highest-power ally full energy -> round-start passive transfers 20 energy to next eligible ally (works while Dragon stunned).
	var b := _make_battle(["dragon", "zoro", "ace"], ["jozu"], 3901, ["dragon", "zoro", "ace", "jozu"])
	var dra := _find_by_id(b, "dragon", 0)
	var zoro := _find_by_id(b, "zoro", 0)
	var ace := _find_by_id(b, "ace", 0)
	zoro["atk"] = 3000
	zoro["energy"] = 100
	ace["energy"] = 40
	b.add_fx(dra, {"t": "stun", "turns": 1, "label": "Choáng"})
	b.kit(dra).on_round_start(b, dra, 1)
	_check(int(ace["energy"]) == 60, "dragon_passive_skips_full_energy: Dragon passive skips 100-energy Zoro and gives +20 to Ace even while Stunned")

	# Case 2: Dragon death removes +8% SPD aura.
	var z_spd_alive: float = b.get_stat(zoro, "spd")
	_check(is_equal_approx(z_spd_alive, float(zoro["spd"]) * 1.08), "dragon_death_loses_aura: alive Dragon grants +8%% SPD aura to allies")
	dra["alive"] = false
	dra["hp"] = 0
	_check(is_equal_approx(b.get_stat(zoro, "spd"), float(zoro["spd"])), "dragon_death_loses_aura: dead Dragon immediately loses +8%% SPD aura")
	dra["alive"] = true
	dra["hp"] = dra["max_hp"]

	# Case 3: Temporary SPD buffs from Dragon S1 (+20%) and Vivi S1 (+8%) -> uses only max temporary (+20%) + aura (+8%).
	dra["fx"].clear()
	_cast_and_end(b, dra, "s1")
	b.add_fx(zoro, {"t": "mod", "stat": "spd", "pct": 0.08, "turns": 2, "label": "Vivi · SPD+8%"})
	_check(is_equal_approx(b.get_stat(zoro, "spd"), float(zoro["spd"]) * 1.28), "dragon_vivi_spd_buff_max_only: Dragon S1 (+20%%) + Vivi (+8%%) temp buffs take max +20%% plus +8%% aura")

	# Case 4: Silenced Dragon with 100 energy -> only uses basic (Wind Blade), not S1 or Ult.
	dra["energy"] = 100
	b.add_fx(dra, {"t": "silence", "turns": 1, "label": "Câm lặng"})
	_check(b.choose_action(dra) == "basic", "dragon_silenced_basic_only: Silenced Dragon only uses basic Wind Blade")
	b.free()


# ---------------------------------------------------------------------------
# 40. KATAKURI (draft-only)
# ---------------------------------------------------------------------------

func _test_katakuri() -> void:
	# Case 1: Unacted AND 100-energy enemy -> both +12% crit and +20% dealt.
	var b := _make_battle(["katakuri"], ["ace", "zoro"], 4001, ["katakuri", "ace", "zoro"])
	var kata := _find_by_id(b, "katakuri", 0)
	var ace := _find_by_id(b, "ace", 1)
	var zoro := _find_by_id(b, "zoro", 1)
	ace["acted_this_round"] = false
	ace["energy"] = 100
	zoro["acted_this_round"] = true
	zoro["energy"] = 100
	var picked: Array = b.kit(kata).pick_targets(b, kata, "basic", kata["skills"]["basic"])
	_check(picked.size() == 1 and int(picked[0]["uid"]) == int(ace["uid"]), "katakuri_unacted_and_full_energy: Future Sight picks unacted highest-energy Ace")
	b.action_id = 101
	var mod: Dictionary = b.kit(kata).modify_outgoing(b, kata, ace, {"skill_key": "basic", "extra": false})
	_check(is_equal_approx(float(mod.get("crit", 0.0)), 0.12) and is_equal_approx(float(mod.get("dealt", 0.0)), 0.20), "katakuri_unacted_and_full_energy: unacted + 100 energy grants both +12%% crit and +20%% dealt")

	# Case 2: S2 (2 hits) vs unacted target -> 0 hit energy gained across both hits.
	_set_no_rng_variance(kata)
	ace["evasion"] = 0.0
	ace["hp"] = 50000
	ace["max_hp"] = 50000
	ace["energy"] = 50
	ace["acted_this_round"] = false
	_cast_and_end(b, kata, "s2")
	_check(int(ace["energy"]) == 50, "katakuri_s2_unacted_no_hit_energy: S2 vs unacted target grants 0 hit energy across both hits (got %d)" % int(ace["energy"]))

	# Case 3: S2 vs already-acted target at 95 energy -> gains hit energy normally, hit 2 does NOT retroactively get +20% dealt.
	ace["acted_this_round"] = true
	ace["energy"] = 95
	zoro["acted_this_round"] = true
	zoro["energy"] = 10
	b.action_id += 1
	var mod_hit1: Dictionary = b.kit(kata).modify_outgoing(b, kata, ace, {"skill_key": "s2", "extra": false})
	ace["energy"] = 100 # simulate hit 1 pushing target to 100 energy
	var mod_hit2: Dictionary = b.kit(kata).modify_outgoing(b, kata, ace, {"skill_key": "s2", "extra": false})
	_check(not mod_hit1.has("no_hit_energy") and is_equal_approx(float(mod_hit2.get("dealt", 0.0)), 0.0), "katakuri_s2_acted_normal_energy_no_retro_boost: acted target gains energy normally and hit 2 gets no retroactive +20%% dealt")
	_cast_and_end(b, kata, "s2")
	_check(int(ace["energy"]) == 100, "katakuri_s2_acted_normal_energy_no_retro_boost: acted target still receives normal hit energy")

	# Case 4: Jozu Block -> Future Sight re-evaluates on Jozu (actual target) before snapshotting.
	var b2 := _make_battle(["katakuri"], ["jozu", "ace"], 4002, ["katakuri", "jozu", "ace"])
	var kata2 := _find_by_id(b2, "katakuri", 0)
	var jz2 := _find_by_id(b2, "jozu", 1)
	var ace2 := _find_by_id(b2, "ace", 1)
	ace2["acted_this_round"] = false
	ace2["energy"] = 100
	jz2["acted_this_round"] = true
	jz2["energy"] = 20
	b2.add_fx(jz2, {"t": "block", "charges": 2, "turns": 2, "per_round": 1, "pool": "jozu_block", "label": "Diamond Protection"})
	b2.action_id = 201
	var mod_blk: Dictionary = b2.kit(kata2).modify_outgoing(b2, kata2, ace2, {"skill_key": "s2", "extra": false, "single_target_action": true})
	_check(mod_blk.is_empty(), "katakuri_taunt_and_block_retarget: Jozu Block (acted, 20 energy) overrides unacted 100-energy Ace before snapshot")
	b.free()
	b2.free()


# ---------------------------------------------------------------------------
# 41. BEN BECKMAN (draft-only)
# ---------------------------------------------------------------------------

func _test_beckman() -> void:
	# Case 1: Enemy has less energy than drain amount -> passive transfers only actual drained amount.
	var b := _make_battle(["beckman", "zoro"], ["ace", "jozu"], 4101, ["beckman", "zoro", "ace", "jozu"])
	var beck := _find_by_id(b, "beckman", 0)
	var zoro := _find_by_id(b, "zoro", 0)
	var ace := _find_by_id(b, "ace", 1)
	var jz := _find_by_id(b, "jozu", 1)
	ace["energy"] = 7
	jz["energy"] = 0
	zoro["energy"] = 20
	ace["effect_res"] = 0.0
	jz["effect_res"] = 0.0
	beck["accuracy"] = 1.0
	# Use Ult (no hit energy) on Ace (7 energy) and Jozu (0 energy) -> actual drained = 7 -> Zoro gets +7!
	_cast_and_end(b, beck, "ult")
	_check(int(ace["energy"]) == 0 and int(zoro["energy"]) == 27, "beckman_partial_drain_transfer: partial drain of 7 transfers exactly 7 to Zoro (got %d)" % int(zoro["energy"]))

	# Case 2: Ult drains 2 enemies (35+35=70) -> passive transfers once capped at 20.
	b.current_round = 2
	ace["energy"] = 80
	jz["energy"] = 80
	zoro["energy"] = 10
	zoro["external_energy_round"] = 0
	zoro["external_energy_sources"] = []
	_cast_and_end(b, beck, "ult")
	_check(int(ace["energy"]) == 45 and int(jz["energy"]) == 45 and int(zoro["energy"]) == 30, "beckman_ult_two_targets_capped_20: Ult drains 35x2 and transfers capped 20 once to Zoro (got %d)" % int(zoro["energy"]))

	# Case 3: All other allies full energy -> Beckman does NOT transfer to himself.
	b.current_round = 3
	zoro["energy"] = 100
	beck["energy"] = 0
	ace["energy"] = 50
	_cast_and_end(b, beck, "ult")
	_check(int(beck["energy"]) == 0, "beckman_all_allies_full_no_self_transfer: Beckman does NOT transfer drained energy to himself")

	# Case 4: S1 drains AFTER hit energy (+10) on actual target (even if at 0 energy before hit); Ult skipped when all enemies 0 energy + SPD-down.
	_set_no_rng_variance(beck)
	ace["evasion"] = 0.0
	ace["energy"] = 0
	jz["energy"] = 0
	ace["hp"] = 50000
	ace["max_hp"] = 50000
	_cast_and_end(b, beck, "s1") # Ace gets +10 from hit, then S1 drains 10 -> Ace ends at 0!
	_check(int(ace["energy"]) == 0, "beckman_s1_taunt_block_after_hit_energy: S1 drains 10 AFTER hit energy on target")
	b.add_fx(ace, {"t": "mod", "stat": "spd", "pct": -0.08, "turns": 2, "label": "SPD-8%"})
	b.add_fx(jz, {"t": "mod", "stat": "spd", "pct": -0.08, "turns": 2, "label": "SPD-8%"})
	_check(not b.kit(beck).can_cast(b, beck, "ult", beck["skills"]["ult"]), "beckman_s1_taunt_block_after_hit_energy: Ult skipped when all enemies 0 energy and already SPD-down >= 8%%")
	b.free()


# ---------------------------------------------------------------------------
# 42. MỤC 4.3 CROSS-CHARACTER CC EDGE CASES
# ---------------------------------------------------------------------------

func _test_cross_4_3_cc() -> void:
	# 4.3i: Aokiji 3 Chill -> Freeze: Shirahoshi gains 1 Sea King's Oath at Freeze, NOT on Chill 1 or Chill 2.
	var b := _make_battle(["shirahoshi", "jozu"], ["aokiji"], 4201, ["shirahoshi", "jozu", "aokiji"])
	var shira := _find_by_id(b, "shirahoshi", 0)
	var jz := _find_by_id(b, "jozu", 0)
	var ao := _find_by_id(b, "aokiji", 1)
	b.kit(ao)._apply_chill_stacks(b, ao, jz, 1, true)
	b.kit(ao)._apply_chill_stacks(b, ao, jz, 1, true)
	_check(int(shira["stacks"].get("sea_king_oath", 0)) == 1, "cross_4_3_aokiji_3_chill_shirahoshi: Shirahoshi does NOT gain Oath from Chill 1 or 2")
	b.kit(ao)._apply_chill_stacks(b, ao, jz, 1, true) # 3rd Chill -> Freeze!
	_check(b.has_fx(jz, "stun") and int(shira["stacks"].get("sea_king_oath", 0)) == 2, "cross_4_3_aokiji_3_chill_shirahoshi: Shirahoshi gains 1 Oath at exact moment 3 Chill converts to Freeze")
	b.free()

	# 4.3j: Boa uses Petrify skill (S2) but attack is dodged -> Petrification Mastery must NOT increase.
	var b2 := _make_battle(["boa_hancock"], ["kizaru"], 4202, ["boa_hancock", "kizaru"])
	var boa := _find_by_id(b2, "boa_hancock", 0)
	var kiz := _find_by_id(b2, "kizaru", 1)
	kiz["evasion"] = 1.0 # clamped 0.80 dodge
	boa["accuracy"] = 0.0
	var dodged_checked := false
	for s in range(1, 20):
		b2.rng.seed = s
		boa["stacks"]["petrification_mastery"] = 0
		kiz["hp"] = kiz["max_hp"]
		kiz["fx"].clear()
		_cast_and_end(b2, boa, "s2")
		if int(kiz["hp"]) == int(kiz["max_hp"]): # confirmed dodge!
			_check(int(boa["stacks"].get("petrification_mastery", 0)) == 0, "cross_4_3_boa_dodged_no_mastery: dodged Petrify attack must NOT increase Petrification Mastery")
			dodged_checked = true
			break
	_check(dodged_checked, "cross_4_3_boa_dodged_no_mastery: confirmed dodged case ran")
	b2.free()


# ---------------------------------------------------------------------------
# 43. QUEUE 12 FIXES (VIỆC 1: DOFLAMINGO BLEED & KATAKURI BLOCK RESOLVER)
# ---------------------------------------------------------------------------

func _test_q12_fixes() -> void:
	# 1.1 Doflamingo Bleed tick must equal exact 30% MAG at application time (NOT 30% target max_hp!).
	var b := _make_battle(["doflamingo"], ["jozu"], 4301, ["doflamingo", "jozu"])
	var dof := _find_by_id(b, "doflamingo", 0)
	var jz := _find_by_id(b, "jozu", 1)
	jz["hp"] = 50000
	jz["max_hp"] = 50000
	jz["effect_res"] = 0.0
	dof["accuracy"] = 1.0
	b.kit(dof)._apply_bleed(b, dof, jz, 1.0)
	var exp_bleed: int = int(b.get_stat(dof, "mag") * 0.30)
	var hp_before: int = int(jz["hp"])
	b.tick_dots(jz)
	var actual_tick: int = hp_before - int(jz["hp"])
	_check(actual_tick == exp_bleed, "q12_doffy_bleed_exact_tick: Doflamingo Bleed tick must be exact 30%% MAG (%d, exp %d)" % [actual_tick, exp_bleed])
	b.free()

	# 1.2 Katakuri block resolver: when Jozu already used his 1 block/round, Katakuri snapshots original target Ace, NOT Jozu.
	var b2 := _make_battle(["katakuri"], ["jozu", "ace"], 4302, ["katakuri", "jozu", "ace"])
	var kata := _find_by_id(b2, "katakuri", 0)
	var jz2 := _find_by_id(b2, "jozu", 1)
	var ace2 := _find_by_id(b2, "ace", 1)
	ace2["acted_this_round"] = false
	ace2["energy"] = 100
	jz2["acted_this_round"] = true
	jz2["energy"] = 10
	b2.add_fx(jz2, {"t": "block", "charges": 2, "turns": 2, "per_round": 1, "scope": "all", "single_only": true, "label": "Diamond Protection"})
	jz2["redirect_counts"]["Diamond Protection@block"] = 1 # Jozu already blocked once this round!
	b2.action_id += 1
	var mod_after_limit: Dictionary = b2.kit(kata).modify_outgoing(b2, kata, ace2, {"skill_key": "s2", "extra": false, "single_target_action": true})
	_check(is_equal_approx(float(mod_after_limit.get("crit", 0.0)), 0.12) and is_equal_approx(float(mod_after_limit.get("dealt", 0.0)), 0.20) and bool(mod_after_limit.get("no_hit_energy", false)), "q12_katakuri_jozu_exhausted_block: exhausted Jozu block lets Katakuri snapshot Ace")
	b2.free()

	# Nhân vật mới đã vào game và luôn dùng luật mới.
	for id in ["luffy_gear5", "robin", "perona"]:
		_check(GameData.uses_new_rules(id), "q12_new_character: '%s' must be live with the new rules" % id)
	var sim := BattleSimulator.simulate(["luffy_gear5", "robin", "perona"], ["ivankov", "law", "teach"], 4303, {"draft_kits": ["luffy_gear5", "robin", "perona", "ivankov", "law", "teach"]})
	_check(bool(sim.get("finished", false)), "q12_draft_only_isolation: group-5 3v3 battle simulates to completion cleanly")


# ---------------------------------------------------------------------------
# 44. IVANKOV (draft)
# ---------------------------------------------------------------------------

func _test_ivankov() -> void:
	# Case 1: MAG ally receiving Hormone gets +5% MAG (NOT ATK); capping at 2 stacks refreshes duration to 2 turns.
	var b := _make_battle(["ivankov", "ace", "zoro"], ["jozu"], 4401, ["ivankov", "ace", "zoro", "jozu"])
	var iva := _find_by_id(b, "ivankov", 0)
	var ace := _find_by_id(b, "ace", 0)
	var zoro := _find_by_id(b, "zoro", 0)
	ace["mag"] = 2500
	var ace_atk_base: float = float(ace["atk"])
	var ace_mag_base: float = float(ace["mag"])
	_cast_and_end(b, iva, "basic")
	_check(is_equal_approx(b.get_stat(ace, "mag"), ace_mag_base * 1.05) and is_equal_approx(b.get_stat(ace, "atk"), ace_atk_base), "ivankov_mag_hormone_and_refresh: MAG ally gets +5%% MAG from 1 Hormone, ATK unchanged")
	_cast_and_end(b, iva, "basic")
	_check(is_equal_approx(b.get_stat(ace, "mag"), ace_mag_base * 1.10), "ivankov_mag_hormone_and_refresh: 2 Hormone stacks give +10%% MAG")
	for f in ace["fx"]:
		if String(f.get("label", "")) == "Hormone":
			f["turns"] = 1
	_cast_and_end(b, iva, "basic")
	var h_turns := 0
	for f in ace["fx"]:
		if String(f.get("label", "")) == "Hormone":
			h_turns = int(f["turns"])
	_check(is_equal_approx(b.get_stat(ace, "mag"), ace_mag_base * 1.10) and h_turns == 2, "ivankov_mag_hormone_and_refresh: re-applying at 2 stacks keeps +10%% and refreshes turns to 2")

	# Case 2: Hormone + Ivankov Ult (+20%) + Dragon Ult (+15%) -> takes strongest temporary buff (+20%), no stacking.
	b.add_fx(ace, {"t": "mod", "stat": "mag", "pct": 0.15, "turns": 2, "label": "Dragon · Công+15%"})
	_cast_and_end(b, iva, "ult")
	_check(is_equal_approx(b.get_stat(ace, "mag"), ace_mag_base * 1.20), "ivankov_ult_no_stack_temp_buff: Ivankov Ult (+20%%), Dragon (+15%%), Hormone (+10%%) take max +20%%")

	# Case 3: Dispelling Hormone removes ALL stacks at once.
	ace["fx"].clear()
	_cast_and_end(b, iva, "basic")
	_cast_and_end(b, iva, "basic")
	b.dispel_list(ace, 1)
	_check(is_equal_approx(b.get_stat(ace, "mag"), ace_mag_base), "ivankov_dispel_hormone_removes_all: dispelling Hormone removes all stacks")

	# Case 4: S2 Emporio Recovery skipped when team healthy & clean; cleanses hard CC first and heals exact 110% MAG.
	_check(not b.kit(iva).can_cast(b, iva, "s2", iva["skills"]["s2"]), "ivankov_s2_cleanse_and_exact_heal: S2 skipped when all allies full HP and clean")
	b.add_fx(zoro, {"t": "stun", "turns": 1, "label": "Choáng"})
	zoro["hp"] = 3000
	var exp_heal: int = int(b.get_stat(iva, "mag") * 1.10)
	_cast_and_end(b, iva, "s2")
	_check(not b.has_fx(zoro, "stun") and int(zoro["hp"]) == 3000 + exp_heal, "ivankov_s2_cleanse_and_exact_heal: S2 cleanses hard CC and heals exact 110%% MAG (%d, exp %d)" % [int(zoro["hp"]) - 3000, exp_heal])
	b.free()


# ---------------------------------------------------------------------------
# 45. LAW (draft)
# ---------------------------------------------------------------------------

func _test_law() -> void:
	# Case 1: Shambles with no cleansable debuff -> can_cast false, no shield or transfer.
	var b := _make_battle(["law", "zoro"], ["jozu", "ace"], 4501, ["law", "zoro", "jozu", "ace"])
	var law := _find_by_id(b, "law", 0)
	var zoro := _find_by_id(b, "zoro", 0)
	var ace := _find_by_id(b, "ace", 1)
	_check(not b.kit(law).can_cast(b, law, "s1", law["skills"]["s1"]), "law_shambles_no_debuff_skip: Shambles skipped when no ally has cleansable debuff")
	_cast_and_end(b, law, "s1")
	_check(int(zoro["shield"]) == 0 and int(law["shield"]) == 0, "law_shambles_no_debuff_skip: no ROOM shield when nothing cleansed")

	# Case 2: Shambles cleanses stat debuff, grants exact 60% MAG ROOM shield, and transfers stat debuff keeping pct and remaining turns (even if enemy resists, ally still cleansed).
	b.add_fx(zoro, {"t": "mod", "stat": "def", "pct": -0.25, "turns": 1, "label": "DEF-25%"})
	ace["mag"] = 3000
	ace["effect_res"] = 0.0
	law["accuracy"] = 1.0
	var exp_room: int = int(round(b.get_stat(law, "mag") * 0.60))
	_cast_and_end(b, law, "s1")
	var transferred_ok := false
	for f in ace["fx"]:
		if f.get("t", "") == "mod" and String(f.get("stat", "")) == "def" and is_equal_approx(float(f.get("pct", 0.0)), -0.25) and int(f.get("turns", 0)) == 1:
			transferred_ok = true
	_check(not b.has_fx(zoro, "mod") and int(zoro["shield"]) == exp_room and transferred_ok, "law_shambles_transfer_and_room_shield: Shambles cleanses, gives exact 60%% MAG ROOM shield (%d), transfers DEF-25%% 1t" % int(zoro["shield"]))

	# Case 3: Cleansing DoT or hard CC -> does NOT transfer them to enemy.
	ace["fx"].clear()
	b.add_fx(zoro, {"t": "burn", "turns": 2, "dmg": 100, "source_uid": -1, "label": "Thiêu đốt"})
	b.add_fx(law, {"t": "stun", "turns": 1, "label": "Choáng"})
	_cast_and_end(b, law, "s1")
	_check(not b.has_fx(zoro, "burn") and not b.has_fx(ace, "burn") and not b.has_fx(ace, "stun"), "law_shambles_no_dot_or_cc_transfer: DoT and hard CC are cleansed but NOT transferred to enemy")

	# Case 4: Silenced Law cannot use Shambles; Basic heals exact 50% MAG; Ult grants exact 100% MAG shield.
	b.add_fx(law, {"t": "silence", "turns": 1, "label": "Câm lặng"})
	_check(b.choose_action(law) == "basic", "law_silenced_and_exact_numbers: Silenced Law cannot use Shambles")
	zoro["hp"] = 3000
	var exp_basic: int = int(b.get_stat(law, "mag") * 0.50)
	_cast_and_end(b, law, "basic")
	_check(int(zoro["hp"]) == 3000 + exp_basic, "law_silenced_and_exact_numbers: Law basic heals exact 50%% MAG (%d, exp %d)" % [int(zoro["hp"]) - 3000, exp_basic])
	b.free()


# ---------------------------------------------------------------------------
# 46. BLACKBEARD / TEACH (draft)
# ---------------------------------------------------------------------------

func _test_teach() -> void:
	# Case 1: Kurouzu dispels buff AND hits shield in same action -> only +1 Darkness Core (from 1 to 2).
	var b := _make_battle(["teach"], ["jozu", "ace"], 4601, ["teach", "jozu", "ace"])
	var bb := _find_by_id(b, "teach", 0)
	var jz := _find_by_id(b, "jozu", 1)
	_set_no_rng_variance(bb)
	jz["evasion"] = 0.0
	jz["effect_res"] = 0.0
	bb["accuracy"] = 1.0
	_check(int(bb["stacks"].get("darkness_core", 0)) == 1, "teach_kurouzu_shield_and_dispel_1_core: Blackbeard starts with 1 Darkness Core")
	b.add_shield(jz, 5000)
	b.add_fx(jz, {"t": "mod", "stat": "def", "pct": 0.20, "turns": 2, "label": "DEF+20%"})
	_cast_and_end(b, bb, "s1")
	_check(int(bb["stacks"].get("darkness_core", 0)) == 2, "teach_kurouzu_shield_and_dispel_1_core: hitting shield + dispelling in 1 action grants only +1 Core")

	# Case 2: No dispellable buff & no shield -> Kurouzu grants 0 Darkness Core.
	bb["stacks"]["darkness_core"] = 0
	jz["shield_layers"].clear()
	jz["shield"] = 0
	jz["fx"].clear()
	_cast_and_end(b, bb, "s1")
	_check(int(bb["stacks"].get("darkness_core", 0)) == 0, "teach_kurouzu_no_buff_no_core: Kurouzu with no buff and no shield grants 0 Core")

	# Case 3: Ult consumes 2 Cores for 1.50x shield damage without HP overflow, and does NOT re-gain Darkness Core!
	bb["stacks"]["darkness_core"] = 2
	jz["shield_layers"].clear()
	jz["shield"] = 0
	b.add_shield(jz, 200) # small shield so hit breaks it and deals HP damage
	jz["hp"] = 30000
	jz["max_hp"] = 30000
	var hp_with_shield_before: int = int(jz["hp"])
	_cast_and_end(b, bb, "ult")
	var hp_lost_with_shield: int = hp_with_shield_before - int(jz["hp"])
	_check(int(bb["stacks"].get("darkness_core", 0)) == 0, "teach_ult_no_self_core_and_no_overflow: Ult consumes 2 Cores and does NOT re-gain Core from breaking shield")
	# Compare against Ult with 0 Cores and 0 Shield -> hp_lost_with_shield must be LESS than base HP damage (extra 50% shield damage did NOT spill to HP!).
	jz["shield_layers"].clear()
	jz["shield"] = 0
	var hp_no_shield_before: int = int(jz["hp"])
	_cast_and_end(b, bb, "ult")
	var hp_lost_no_shield: int = hp_no_shield_before - int(jz["hp"])
	_check(hp_lost_with_shield < hp_lost_no_shield, "teach_ult_no_self_core_and_no_overflow: bonus shield damage does not spill over into HP (%d < %d)" % [hp_lost_with_shield, hp_lost_no_shield])

	# Case 4: Ult breaking Kaido S2 Taunt shield -> Kaido counterattacks and Taunt ends normally.
	var b2 := _make_battle(["teach"], ["kaido"], 4602, ["teach", "kaido"])
	var bb2 := _find_by_id(b2, "teach", 0)
	var kai := _find_by_id(b2, "kaido", 1)
	_set_no_rng_variance(bb2)
	_set_no_rng_variance(kai)
	kai["evasion"] = 0.0
	bb2["evasion"] = 0.0
	_cast_and_end(b2, kai, "s2")
	# Shrink Kaido's taunt shield so Teach Ult breaks it cleanly.
	kai["shield"] = 100
	for l in kai["shield_layers"]:
		l["amount"] = 100
	var bb2_hp_before: int = int(bb2["hp"])
	_cast_and_end(b2, bb2, "ult")
	_check(int(bb2["hp"]) < bb2_hp_before and not b2.has_fx(bb2, "taunt"), "teach_ult_breaks_kaido_shield_counter: breaking Kaido S2 shield triggers counter and ends Taunt")
	b.free()
	b2.free()


# ---------------------------------------------------------------------------
# 47. LUFFY GEAR 5 (draft-only)
# ---------------------------------------------------------------------------

func _test_luffy_gear5() -> void:
	# Case 1: Burn + Poison + Negative -> single +20% direct dealt bonus (not 3x), cleanses only 1 debuff after action (prioritizing Negative over DoT).
	var b := _make_battle(["luffy_gear5"], ["jozu"], 4701, ["luffy_gear5", "jozu"])
	var luf := _find_by_id(b, "luffy_gear5", 0)
	var jz := _find_by_id(b, "jozu", 1)
	_set_no_rng_variance(luf)
	jz["evasion"] = 0.0
	jz["hp"] = 50000
	jz["max_hp"] = 50000
	jz["shield_layers"].clear()
	jz["shield"] = 0
	b.add_fx(luf, {"t": "burn", "turns": 2, "dmg": 100, "source_uid": -1, "label": "Thiêu đốt"})
	b.add_fx(luf, {"t": "poison", "turns": 2, "dmg": 100, "stacks": 1, "sources": [-1], "source_uid": -1, "label": "Độc"})
	b.add_fx(luf, {"t": "mod", "stat": "dealt_direct", "pct": -0.10, "turns": 2, "label": "Negative"})
	b.action_id += 1
	var mod_lib: Dictionary = b.kit(luf).modify_outgoing(b, luf, jz, {"skill_key": "basic", "extra": false})
	_check(is_equal_approx(float(mod_lib.get("dealt", 0.0)), 0.20), "luffy_single_bonus_and_cleanse_1: 3 debuffs grant single +20%% dealt bonus")
	_cast_and_end(b, luf, "basic")
	_check(not b.has_fx(luf, "mod") and b.has_fx(luf, "burn") and b.has_fx(luf, "poison"), "luffy_single_bonus_and_cleanse_1: cleanses exactly 1 debuff (Negative before Burn/Poison)")

	# Case 2: Silenced -> basic only, still activates passive and cleanses Silence!
	b.current_round = 2
	luf["fx"].clear()
	b.add_fx(luf, {"t": "silence", "turns": 1, "label": "Câm lặng"})
	_check(b.choose_action(luf) == "basic", "luffy_silenced_still_triggers: Silenced Luffy uses basic")
	_cast_and_end(b, luf, "basic")
	_check(not b.has_fx(luf, "silence"), "luffy_silenced_still_triggers: Luffy cleanses Silence after basic attack")

	# Case 3: Petrified (hard CC) -> NOT eligible for Warrior of Liberation and NOT self-cleansed.
	b.current_round = 3
	luf["fx"].clear()
	b.add_fx(luf, {"t": "stun", "turns": 1, "label": "Hóa đá"})
	b.action_id += 1
	var mod_cc: Dictionary = b.kit(luf).modify_outgoing(b, luf, jz, {"skill_key": "basic", "extra": false})
	_check(mod_cc.is_empty() and b.has_fx(luf, "stun"), "luffy_hard_cc_not_eligible: Petrify does not trigger Warrior of Liberation and is not self-cleansed")

	# Case 4: No debuff at action start, receives debuff mid-action -> NO retroactive bonus on subsequent hits in same action.
	luf["fx"].clear()
	b.action_id += 1
	var mod_start: Dictionary = b.kit(luf).modify_outgoing(b, luf, jz, {"skill_key": "ult", "extra": false})
	b.add_fx(luf, {"t": "burn", "turns": 2, "dmg": 100, "source_uid": -1, "label": "Thiêu đốt"})
	var mod_mid: Dictionary = b.kit(luf).modify_outgoing(b, luf, jz, {"skill_key": "ult", "extra": false})
	_check(mod_start.is_empty() and mod_mid.is_empty(), "luffy_no_retroactive_mid_action: debuff gained mid-action does NOT grant retroactive bonus")
	b.free()


# ---------------------------------------------------------------------------
# 48. ROBIN (draft-only)
# ---------------------------------------------------------------------------

func _test_robin() -> void:
	# Case 1: Mihawk with Restraint when Rival is in backrow behind frontline -> hits frontline, gains 0 Quyết Đấu.
	var b := _make_battle(["mihawk"], ["jozu", "jinbei", "kuma", "ace"], 4801, ["mihawk", "jozu", "jinbei", "kuma", "ace"])
	var mih := _find_by_id(b, "mihawk", 0)
	var ace := _find_by_id(b, "ace", 1)
	ace["mag"] = 5000 # Ace is Mihawk's backrow Rival
	b.kit(mih).on_battle_start(b, mih)
	_set_no_rng_variance(mih)
	for e in b.alive_units(1):
		e["evasion"] = 0.0
	b.add_fx(mih, {"t": "restraint", "turns": 2, "spd_pct": -0.08, "label": "Restraint"})
	var ace_hp_before: int = int(ace["hp"])
	_cast_and_end(b, mih, "basic")
	_check(int(ace["hp"]) == ace_hp_before and int(mih["stacks"].get("duel", 0)) == 0, "robin_restraint_locks_mihawk: Restrained Mihawk hits frontline instead of backrow Rival and gains 0 Duel")
	b.free()

	# Case 2: Shanks S2 (column) and Jozu S1 (cover-ignore, not pierce) are NOT locked by Restraint.
	var b2 := _make_battle(["shanks", "jozu"], ["kuma", "jinbei", "sengoku", "ace"], 4802, ["shanks", "jozu", "kuma", "jinbei", "sengoku", "ace"])
	var sha := _find_by_id(b2, "shanks", 0)
	var jz := _find_by_id(b2, "jozu", 0)
	b2.add_fx(sha, {"t": "restraint", "turns": 2, "spd_pct": -0.08, "label": "Restraint"})
	b2.add_fx(jz, {"t": "restraint", "turns": 2, "spd_pct": -0.08, "label": "Restraint"})
	_check(not b2.is_pierce_locked(sha, sha["skills"]["s2"]), "robin_restraint_allows_column_and_jozu_s1: Shanks S2 (column) is NOT locked by Restraint")
	_check(not b2.is_pierce_locked(jz, jz["skills"]["s1"]), "robin_restraint_allows_column_and_jozu_s1: Jozu S1 (not pierce) is NOT locked by Restraint")
	b2.free()

	# Case 3: Enemy team has no single-target piercer -> Robin Ult still applies Restraint (-8% SPD) and DEF-8% to fallback highest-power enemies.
	var b3 := _make_battle(["robin"], ["jozu", "jinbei"], 4803, ["robin", "jozu", "jinbei"])
	var rob := _find_by_id(b3, "robin", 0)
	var jz3 := _find_by_id(b3, "jozu", 1)
	jz3["effect_res"] = 0.0
	rob["accuracy"] = 1.0
	var spd_before: float = b3.get_stat(jz3, "spd")
	var def_before: float = b3.get_stat(jz3, "def")
	_cast_and_end(b3, rob, "ult")
	_check(b3.has_fx(jz3, "restraint") and is_equal_approx(b3.get_stat(jz3, "spd"), spd_before * 0.92) and b3.get_stat(jz3, "def") < def_before, "robin_ult_fallback_targets: Robin Ult applies Restraint (-8%% SPD) and DEF-8%% even with no piercer")

	# Case 4: Law cleansing Restraint simultaneously restores pierce AND removes -8% SPD.
	b3.cleanse_ordered_list(jz3, 1)
	_check(not b3.has_fx(jz3, "restraint") and is_equal_approx(b3.get_stat(jz3, "spd"), spd_before), "robin_cleanse_restores_spd_and_pierce: cleansing Restraint immediately restores SPD")
	b3.free()


# ---------------------------------------------------------------------------
# 49. PERONA (draft-only)
# ---------------------------------------------------------------------------

func _test_perona() -> void:
	# Case 1: Enemy with DEF/SPD/Res buff or Shield -> qualifies to upgrade Negative (-15% -> -20%); permanent passive (Mihawk) does NOT.
	var b := _make_battle(["perona"], ["mihawk", "jozu"], 4901, ["perona", "mihawk", "jozu"])
	var per := _find_by_id(b, "perona", 0)
	var mih := _find_by_id(b, "mihawk", 1)
	var jz := _find_by_id(b, "jozu", 1)
	_set_no_rng_variance(per)
	mih["evasion"] = 0.0
	jz["evasion"] = 0.0
	mih["effect_res"] = 0.0
	jz["effect_res"] = 0.0
	per["accuracy"] = 1.0
	# Mihawk has only permanent passive (not dispellable buff) and 0 shield -> Negative S1 stays at -15%.
	jz["shield_layers"].clear()
	jz["shield"] = 0
	mih["atk"] = 3000
	_cast_and_end(b, per, "s1")
	_check(is_equal_approx(b.fx_sum(mih, "dealt_direct"), -0.15), "perona_upgrade_conditions: Mihawk permanent passive does NOT upgrade Negative (stays -15%%)")
	# Give Jozu a Shield -> Negative S1 upgrades to -20%, and stays -20% even after Shield is removed!
	b.add_shield(jz, 1000)
	_cast_and_end(b, per, "s1")
	jz["shield_layers"].clear()
	jz["shield"] = 0
	_check(is_equal_approx(b.fx_sum(jz, "dealt_direct"), -0.20), "perona_upgrade_and_persist: Shield upgrades Negative to -20%% and persists after Shield disappears")

	# Case 2: Negative reduces direct damage by exact 20%, does NOT reduce DoT damage, and target still acts normally.
	var b2 := _make_battle(["perona", "jozu"], ["ace"], 4902, ["perona", "jozu", "ace"])
	var per2 := _find_by_id(b2, "perona", 0)
	var jz2 := _find_by_id(b2, "jozu", 0)
	var ace2 := _find_by_id(b2, "ace", 1)
	_set_no_rng_variance(ace2)
	jz2["evasion"] = 0.0
	jz2["shield_layers"].clear()
	jz2["shield"] = 0
	jz2["hp"] = 50000
	jz2["max_hp"] = 50000
	b2.rng.seed = 99
	var dmg_normal: int = b2.deal_damage(ace2, jz2, "mag", 1.0, 0.0, {"extra": false})
	b2.add_fx(ace2, {"t": "mod", "stat": "dealt_direct", "pct": -0.20, "turns": 2, "label": "Negative"})
	b2.rng.seed = 99
	var dmg_neg: int = b2.deal_damage(ace2, jz2, "mag", 1.0, 0.0, {"extra": false})
	_check(abs(dmg_neg - int(round(float(dmg_normal) * 0.80))) <= 2, "perona_negative_exact_direct_and_dot: Negative -20%% reduces direct damage by exact 20%% (%d vs %d)" % [dmg_neg, dmg_normal])
	# DoT damage unaffected by Negative!
	b2.apply_status(ace2, jz2, {"t": "burn", "turns": 2, "chance": 1.0, "guaranteed": true})
	var exp_burn: int = int(minf(50000.0 * 0.04, b2.get_stat(ace2, "mag") * 0.60))
	var hp_dot_before: int = int(jz2["hp"])
	b2.tick_dots(jz2)
	_check(hp_dot_before - int(jz2["hp"]) == exp_burn, "perona_negative_exact_direct_and_dot: Burn DoT damage is NOT reduced by Negative (%d vs %d)" % [hp_dot_before - int(jz2["hp"]), exp_burn])
	b.free()
	b2.free()


# ---------------------------------------------------------------------------
# 50. MỤC 4.3 CROSS-CHARACTER GROUP 5 EDGE CASES
# ---------------------------------------------------------------------------

func _test_cross_4_3_group5() -> void:
	# 4.3k: Law transfers debuff to immune enemy (legacy Dragon immune to SPD-down) -> ally STILL cleansed, enemy does NOT receive it.
	var b := _make_battle(["law", "zoro"], ["dragon"], 5001, ["law", "zoro"]) # dragon is REAL (legacy) -> immune to spd-down!
	var law := _find_by_id(b, "law", 0)
	var zoro := _find_by_id(b, "zoro", 0)
	var dra := _find_by_id(b, "dragon", 1)
	b.add_fx(zoro, {"t": "mod", "stat": "spd", "pct": -0.15, "turns": 2, "label": "SPD-15%"})
	law["accuracy"] = 1.0
	dra["effect_res"] = 0.0
	_cast_and_end(b, law, "s1")
	_check(not b.has_fx(zoro, "mod") and is_equal_approx(b.fx_sum(dra, "spd"), 0.08), "cross_4_3_law_transfer_immune: ally still cleansed while immune enemy does not receive SPD-down")
	b.free()

	# 4.3l: Sengoku creates shield for ally debuffed by Blackbeard S2 (-25% shield_value) -> reduced by exact 25% based on RECEIVER.
	var b2 := _make_battle(["sengoku", "jozu"], ["teach"], 5002, ["sengoku", "jozu", "teach"])
	var sen := _find_by_id(b2, "sengoku", 0)
	var jz := _find_by_id(b2, "jozu", 0)
	jz["shield_layers"].clear()
	jz["shield"] = 0
	b2.add_fx(jz, {"t": "mod", "stat": "shield_value", "pct": -0.25, "turns": 2, "label": "Giảm Lá Chắn 25%"})
	var base_sh: int = int(round(float(sen["max_hp"]) * 0.12))
	var exp_sh: int = int(round(float(base_sh) * 0.75))
	_cast_and_end(b2, sen, "s1")
	_check(int(jz["shield"]) == exp_sh, "cross_4_3_sengoku_shield_blackbeard: Sengoku shield reduced by exact 25%% on debuffed receiver (%d, exp %d)" % [int(jz["shield"]), exp_sh])
	b2.free()

	# 4.3m: Robin places Restraint on Katakuri while frontline alive -> Katakuri forced to hit frontline; after cleanse -> pierces backrow again!
	var b3 := _make_battle(["katakuri", "law"], ["jozu", "jinbei", "kuma", "robin"], 5003, ["katakuri", "law", "jozu", "jinbei", "kuma", "robin"])
	var kata := _find_by_id(b3, "katakuri", 0)
	var law3 := _find_by_id(b3, "law", 0)
	var rob := _find_by_id(b3, "robin", 1)
	_set_no_rng_variance(kata)
	for e in b3.alive_units(1):
		e["evasion"] = 0.0
	rob["energy"] = 100
	rob["acted_this_round"] = false
	b3.add_fx(kata, {"t": "restraint", "turns": 2, "spd_pct": -0.08, "label": "Restraint"})
	var rob_hp_before: int = int(rob["hp"])
	_cast_and_end(b3, kata, "s1")
	_check(int(rob["hp"]) == rob_hp_before, "cross_4_3_robin_restraint_katakuri: Restrained Katakuri cannot pierce to backrow Robin")
	_cast_and_end(b3, law3, "s1") # Law cleanses Restraint from Katakuri
	_check(not b3.has_fx(kata, "restraint"), "cross_4_3_robin_restraint_katakuri: Law cleanses Restraint from Katakuri")
	_cast_and_end(b3, kata, "s1")
	_check(int(rob["hp"]) < rob_hp_before, "cross_4_3_robin_restraint_katakuri: Katakuri pierces backrow Robin again after cleanse")
	b3.free()


# ---------------------------------------------------------------------------
# 51. QUEUE 13 VIỆC 1 FIXES
# ---------------------------------------------------------------------------

func _test_q13_viec1() -> void:
	# Oden lifesteal includes guard redirect HP loss (700 + 300 = 1000 -> heals 150) & Vết Sẹo guaranteed even vs high effect_res.
	var b := _make_battle(["oden"], ["sengoku", "jozu", "jinbei", "ace"], 5101, ["oden", "sengoku", "jozu", "jinbei", "ace"])
	var oden := _find_by_id(b, "oden", 0)
	var ace := _find_by_id(b, "ace", 1)
	oden["hp"] = 5000
	oden["oden_action_hp_loss"] = 700
	b.action_summary = {"guard_redirect_hp_lost": 300}
	b.kit(oden).on_cast(b, oden, "ult", oden["skills"]["ult"], [])
	_check(int(oden["hp"]) == 5150, "q13_oden_guard_lifesteal: Oden Ult heals 15%% of 700+300=1000 -> +150 HP (got %d)" % (int(oden["hp"]) - 5000))
	ace["effect_res"] = 10.0
	oden["oden_primary_uid"] = int(ace["uid"])
	b.kit(oden).on_hit_dealt(b, oden, ace, 500, {"skill_key": "ult", "extra": false})
	_check(b.has_fx(ace, "oden_scar_draft"), "q13_oden_scar_guaranteed: Oden Vết Sẹo applied directly without RNG resist")
	b.free()

	# Sengoku Fleet Command uses stat_bonus + ally_stat_bonus: stacks with temp DEF buff, drops on death, restores on revive.
	var b2 := _make_battle(["sengoku", "jozu"], ["zoro"], 5102, ["sengoku", "jozu", "zoro"])
	var sen := _find_by_id(b2, "sengoku", 0)
	var jz := _find_by_id(b2, "jozu", 0)
	b2.add_fx(jz, {"t": "mod", "stat": "def", "pct": 0.15, "turns": 2, "label": "DEF+15%"})
	var jz_def_base: float = float(jz["def"])
	# Jozu has +20% passive DEF + 8% Sengoku Fleet Command + 15% temp DEF = +43% DEF!
	_check(is_equal_approx(b2.get_stat(jz, "def"), jz_def_base * 1.43), "q13_sengoku_fleet_aura: Fleet Command (+8%%) stacks with temp DEF (+15%%) and Jozu passive (+20%%)")
	sen["alive"] = false
	_check(is_equal_approx(b2.get_stat(jz, "def"), jz_def_base * 1.35), "q13_sengoku_fleet_aura: Fleet Command drops immediately on Sengoku death")
	sen["alive"] = true
	_check(is_equal_approx(b2.get_stat(jz, "def"), jz_def_base * 1.43), "q13_sengoku_fleet_aura: Fleet Command restores immediately on Sengoku revive")
	b2.free()

	# pick_lowest_hp tiebreak: equal HP -> lower HP% wins over smaller slot.
	var b3 := _make_battle(["zoro"], ["jozu", "ace"], 5103, ["zoro", "jozu", "ace"])
	var zoro := _find_by_id(b3, "zoro", 0)
	var e1 := _find_by_id(b3, "jozu", 1)
	var e2 := _find_by_id(b3, "ace", 1)
	e1["slot"] = 3
	e1["max_hp"] = 400
	e1["hp"] = 200 # 50%
	e2["slot"] = 5
	e2["max_hp"] = 1000
	e2["hp"] = 200 # 20% -> MUST win despite larger slot!
	var picked: Dictionary = b3.kit(zoro).pick_lowest_hp(b3, [e1, e2])
	_check(int(picked["uid"]) == int(e2["uid"]), "q13_pick_lowest_hp_tiebreak: equal HP picks lower HP%% over smaller slot")
	b3.free()

	# Kuma S2 can_cast false when team full HP & clean; Law is_stat_debuff_effect rejects heal_in/shield_value/dealt_direct.
	var b4 := _make_battle(["kuma", "law"], ["jozu"], 5104, ["kuma", "law", "jozu"])
	var kuma := _find_by_id(b4, "kuma", 0)
	_check(not b4.kit(kuma).can_cast(b4, kuma, "s2", kuma["skills"]["s2"]), "q13_kuma_s2_can_cast: Kuma S2 skipped when all allies full HP and clean")
	_check(not b4.is_stat_debuff_effect({"t": "mod", "stat": "heal_in", "pct": -0.30, "turns": 2}), "q13_law_stat_debuff_filter: heal_in is NOT a transferable stat debuff")
	_check(not b4.is_stat_debuff_effect({"t": "mod", "stat": "shield_value", "pct": -0.25, "turns": 2}), "q13_law_stat_debuff_filter: shield_value is NOT a transferable stat debuff")
	_check(not b4.is_stat_debuff_effect({"t": "mod", "stat": "dealt_direct", "pct": -0.15, "turns": 2}), "q13_law_stat_debuff_filter: dealt_direct (Negative) is NOT a transferable stat debuff")
	_check(b4.is_stat_debuff_effect({"t": "mod", "stat": "def", "pct": -0.15, "turns": 2}), "q13_law_stat_debuff_filter: DEF-down IS a transferable stat debuff")
	b4.free()

	# Luffy Gear 5 & Blackbeard on_action_start: even if completely dodged, Luffy still cleanses and Teach still consumes Core.
	var b5 := _make_battle(["luffy_gear5", "teach"], ["kizaru"], 5105, ["luffy_gear5", "teach", "kizaru"])
	var luf := _find_by_id(b5, "luffy_gear5", 0)
	var bb := _find_by_id(b5, "teach", 0)
	var kiz := _find_by_id(b5, "kizaru", 1)
	kiz["evasion"] = 1.0
	luf["accuracy"] = 0.0
	bb["accuracy"] = 0.0
	b5.add_fx(luf, {"t": "burn", "turns": 2, "dmg": 100, "source_uid": -1, "label": "Thiêu đốt"})
	_cast_and_end(b5, luf, "basic")
	_check(not b5.has_fx(luf, "burn"), "q13_luffy_dodged_still_cleanses: Luffy cleanses Burn even if attack is dodged")
	bb["stacks"]["darkness_core"] = 2
	_cast_and_end(b5, bb, "ult")
	_check(int(bb["stacks"].get("darkness_core", 0)) == 0, "q13_teach_ult_consumes_core_on_start: Blackbeard Ult consumes Darkness Core in on_action_start")
	b5.free()


func _near(actual: int, expected: int, pct_tol: float = 0.05) -> bool:
	return abs(actual - expected) <= maxi(2, int(ceil(float(expected) * pct_tol)))


# ---------------------------------------------------------------------------
# 52. ROCKS D. XEBEC (draft-only, 5 cases)
# ---------------------------------------------------------------------------

func _test_xebec() -> void:
	# Xebec-1: 6v6 equal -> +10%, basic picks frontliner with highest current HP (not backrow).
	var b := _make_battle(["xebec", "jozu", "jinbei", "ace", "sabo", "vivi"], ["jozu", "jinbei", "kuma", "ace", "sabo", "vivi"], 5201, ["xebec", "jozu", "jinbei", "kuma", "ace", "sabo", "vivi"])
	var xeb := _find_by_id(b, "xebec", 0)
	_set_no_rng_variance(xeb)
	xeb["tier"] = "SSR" # tier_mult = 1.0 for exact numeric check
	xeb["atk"] = 1000
	var enemies: Array = b.alive_units(1)
	var front: Array = b.frontline(enemies)
	for e in enemies:
		e["evasion"] = 0.0
		e["def"] = 0
		e["fx"].clear()
		e["shield_layers"].clear()
		e["shield"] = 0
		e["paw_pad"] = 0
		e["max_hp"] = 6000
		e["hp"] = 6000
	front[0]["max_hp"] = 5000; front[0]["hp"] = 5000
	front[1]["max_hp"] = 5000; front[1]["hp"] = 4500
	front[2]["max_hp"] = 4000; front[2]["hp"] = 4000
	_cast_and_end(b, xeb, "basic")
	# Jozu has -0% taken? Wait: Jozu has no taken_bonus, Jinbei has -15% taken -> check dmg on front[0] (Jozu): 1000 * 0.90 * 1.10 = 990!
	var lost1: int = 5000 - int(front[0]["hp"])
	_check(_near(lost1, 990), "xebec_1_equal_6v6: 6v6 basic hits highest current HP frontliner for ~990 (got %d)" % lost1)

	# Xebec-2: 3v6 outnumbered -> +30% (not scaled by diff), S1 front row 1000*1.10*1.30 = 1430.
	var allies: Array = b.alive_units(0)
	var killed := 0
	for a in allies:
		if int(a["uid"]) != int(xeb["uid"]) and killed < 3:
			a["alive"] = false
			a["hp"] = 0
			killed += 1
	front[0]["hp"] = 3000; front[0]["max_hp"] = 3000
	_cast_and_end(b, xeb, "s1")
	var lost2: int = 3000 - int(front[0]["hp"])
	_check(_near(lost2, 1430), "xebec_2_outnumbered_3v6: 3v6 S1 deals ~1430 (+30%%) to frontliner (got %d)" % lost2)

	# Xebec-3: Ult 4v5 kills 2 enemies mid-action -> remaining enemies STILL take +30% (10000*2.1*0.62*1.30 = 16926).
	var b3 := _make_battle(["xebec", "jozu", "ace", "vivi"], ["jozu", "ace", "sabo", "vivi", "zoro"], 5203, ["xebec", "jozu", "ace", "sabo", "vivi", "zoro"])
	var xeb3 := _find_by_id(b3, "xebec", 0)
	_set_no_rng_variance(xeb3)
	xeb3["tier"] = "SSR"
	xeb3["atk"] = 10000
	var e3: Array = b3.alive_units(1)
	for e in e3:
		e["evasion"] = 0.0; e["def"] = 0; e["fx"].clear(); e["shield_layers"].clear(); e["shield"] = 0
		e["max_hp"] = 30000; e["hp"] = 30000
	e3[0]["slot"] = 3; e3[0]["hp"] = 10000
	e3[1]["slot"] = 4; e3[1]["hp"] = 10000
	e3[2]["slot"] = 5
	e3[3]["slot"] = 0
	e3[4]["slot"] = 1
	_cast_and_end(b3, xeb3, "ult")
	var rem_lost: int = 30000 - int(e3[2]["hp"])
	_check(not e3[0]["alive"] and not e3[1]["alive"] and _near(rem_lost, 16926), "xebec_3_ult_mid_kills_keep_bonus: 4v5 Ult keeps +30%% (~16926) after 2 enemies die (got %d)" % rem_lost)

	# Xebec-4: Marco revives ally -> 4v5 becomes 5v5 (+10%), S2 picks highest max_hp frontliner and applies -30% heal_in.
	var b4 := _make_battle(["xebec", "marco", "jozu", "ace", "vivi"], ["jozu", "ace", "sabo", "vivi", "zoro"], 5204, ["xebec", "marco", "jozu", "ace", "sabo", "vivi", "zoro"])
	var xeb4 := _find_by_id(b4, "xebec", 0)
	var mar4 := _find_by_id(b4, "marco", 0)
	var ace4 := _find_by_id(b4, "ace", 0)
	_set_no_rng_variance(xeb4)
	xeb4["tier"] = "SSR"; xeb4["atk"] = 1000; xeb4["accuracy"] = 1.0
	ace4["alive"] = false; ace4["hp"] = 0 # 4v5
	_cast_and_end(b4, mar4, "ult") # revives Ace -> 5v5!
	var f4: Array = b4.frontline(b4.alive_units(1))
	for e in b4.alive_units(1):
		e["evasion"] = 0.0; e["def"] = 0; e["effect_res"] = 0.0; e["fx"].clear(); e["shield_layers"].clear(); e["shield"] = 0
	f4[0]["max_hp"] = 6000; f4[0]["hp"] = 5000
	f4[1]["max_hp"] = 7000; f4[1]["hp"] = 4000 # highest max_hp -> S2 picks f4[1]!
	_cast_and_end(b4, xeb4, "s2")
	var lost4: int = 4000 - int(f4[1]["hp"])
	var healed4: int = b4.heal_unit(f4[1], f4[1], 1000.0)
	_check(_near(lost4, 1870) and healed4 == 700, "xebec_4_marco_revive_and_s2: 5v5 S2 deals ~1870 to highest max_hp and -30%% heal_in gives 700/1000 (lost=%d, heal=%d)" % [lost4, healed4])

	# Xebec-5: 6v5 outnumbering -> 0% bonus, Ult ignores 15% DEF (10000*2.1*0.62 = 13020).
	var b5 := _make_battle(["xebec", "jozu", "ace", "sabo", "vivi", "zoro"], ["jozu", "ace", "sabo", "vivi", "zoro"], 5205, ["xebec", "jozu", "ace", "sabo", "vivi", "zoro"])
	var xeb5 := _find_by_id(b5, "xebec", 0)
	_set_no_rng_variance(xeb5)
	xeb5["tier"] = "SSR"; xeb5["atk"] = 10000
	var e5: Array = b5.alive_units(1)
	for e in e5:
		e["evasion"] = 0.0; e["def"] = 0; e["fx"].clear(); e["shield_layers"].clear(); e["shield"] = 0
		e["max_hp"] = 30000; e["hp"] = 30000
	_cast_and_end(b5, xeb5, "ult")
	var lost5: int = 30000 - int(e5[0]["hp"])
	_check(_near(lost5, 13020), "xebec_5_outnumbering_6v5: 6v5 Ult gets 0%% bonus (~13020, got %d)" % lost5)
	b.free(); b3.free(); b4.free(); b5.free()


# ---------------------------------------------------------------------------
# 53. GOL D. ROGER (draft-only, 5 cases)
# ---------------------------------------------------------------------------

func _test_roger() -> void:
	# Roger-1: 70.0% HP gets +30% (1000*0.9*1.3 = 1170); 69.99% HP gets 0% (900).
	var b := _make_battle(["roger"], ["ace", "sabo"], 5301, ["roger", "ace", "sabo"])
	var rog := _find_by_id(b, "roger", 0)
	var e1 := _find_by_id(b, "ace", 1)
	var e2 := _find_by_id(b, "sabo", 1)
	_set_no_rng_variance(rog)
	rog["tier"] = "SSR"; rog["atk"] = 1000
	for e in [e1, e2]:
		e["evasion"] = 0.0; e["def"] = 0; e["max_hp"] = 10000
	e1["hp"] = 7000; e2["hp"] = 6000
	_cast_and_end(b, rog, "basic")
	_check(_near(7000 - int(e1["hp"]), 1170), "roger_1_70pct_threshold: 70%% HP takes ~1170 (got %d)" % (7000 - int(e1["hp"])))
	e1["hp"] = 6999
	_cast_and_end(b, rog, "basic")
	_check(_near(6999 - int(e1["hp"]), 900), "roger_1_70pct_threshold: 69.99%% HP takes ~900 (got %d)" % (6999 - int(e1["hp"])))

	# Roger-2: Jozu Block -> checks Jozu HP (50% < 70%) instead of target (90%) -> 1200 (not 1560).
	var b2 := _make_battle(["roger"], ["ace", "jozu"], 5302, ["roger", "ace", "jozu"])
	var rog2 := _find_by_id(b2, "roger", 0)
	var ace2 := _find_by_id(b2, "ace", 1)
	var jz2 := _find_by_id(b2, "jozu", 1)
	_set_no_rng_variance(rog2)
	rog2["tier"] = "SSR"; rog2["atk"] = 1000
	ace2["evasion"] = 0.0; ace2["def"] = 0; ace2["max_hp"] = 10000; ace2["hp"] = 9000
	jz2["evasion"] = 0.0; jz2["def"] = 0; jz2["max_hp"] = 10000; jz2["hp"] = 5000
	jz2["shield_layers"].clear(); jz2["shield"] = 0
	b2.add_fx(jz2, {"t": "block", "charges": 2, "turns": 2, "per_round": 1, "scope": "all", "single_only": true, "raw": true, "label": "Diamond Protection"})
	_cast_and_end(b2, rog2, "s1")
	_check(int(ace2["hp"]) == 9000 and _near(5000 - int(jz2["hp"]), 1200), "roger_2_jozu_block_recheck: Jozu at 50%% blocking 90%% Ace takes ~1200 (got %d)" % (5000 - int(jz2["hp"])))

	# Roger-3: S2 tied row avg HP% (70% vs 70%) picks front row; 80% takes ~1820, 60% takes ~1400; Crit +12% only after action.
	var b3 := _make_battle(["roger"], ["ace", "sabo", "vivi", "zoro"], 5303, ["roger", "ace", "sabo", "vivi", "zoro"])
	var rog3 := _find_by_id(b3, "roger", 0)
	_set_no_rng_variance(rog3)
	rog3["tier"] = "SSR"; rog3["atk"] = 1000
	var all_e3: Array = b3.alive_units(1)
	for e in all_e3:
		e["evasion"] = 0.0; e["def"] = 0; e["max_hp"] = 10000
	all_e3[0]["slot"] = 3; all_e3[0]["hp"] = 8000
	all_e3[1]["slot"] = 4; all_e3[1]["hp"] = 6000
	all_e3[2]["slot"] = 0; all_e3[2]["hp"] = 7000
	all_e3[3]["slot"] = 1; all_e3[3]["hp"] = 7000
	_cast_and_end(b3, rog3, "s2")
	_check(_near(8000 - int(all_e3[0]["hp"]), 1820) and _near(6000 - int(all_e3[1]["hp"]), 1400) and int(all_e3[2]["hp"]) == 7000 and is_equal_approx(b3.get_stat(rog3, "crit"), 0.12), "roger_3_s2_row_tie_and_post_crit: front wins tie, 80%%->1820, 60%%->1400, Crit +12%% after")

	# Roger-4 (UR x1.22 -> 3.4*1.22 = 4.148 < 4.20 cap, *1.30 = 5.3924; no splash/followup on kill) & Roger-5 (Kid -15% DEF + 40% ignore DEF + shield).
	var b4 := _make_battle(["roger"], ["ace", "sabo"], 5304, ["roger", "ace", "sabo"])
	var rog4 := _find_by_id(b4, "roger", 0)
	var a4 := _find_by_id(b4, "ace", 1)
	var s4 := _find_by_id(b4, "sabo", 1)
	_set_no_rng_variance(rog4)
	rog4["atk"] = 1000 # UR tier_mult = 1.22
	a4["evasion"] = 0.0; a4["def"] = 0; a4["max_hp"] = 5000; a4["hp"] = 4000
	s4["evasion"] = 0.0; s4["def"] = 0; s4["max_hp"] = 5000; s4["hp"] = 3000
	_cast_and_end(b4, rog4, "ult")
	_check(not a4["alive"] and int(s4["hp"]) == 3000, "roger_4_ult_no_splash_or_followup: Roger Ult kills Ace without splashing Sabo")
	# Roger-5: SSR (1.0x), 70% HP, Shield 1000, DEF 0 -> 4420 breaks 1000 shield + 3420 HP!
	rog4["tier"] = "SSR"
	s4["max_hp"] = 10000; s4["hp"] = 7000; s4["def"] = 0
	b4.add_shield(s4, 1000)
	_cast_and_end(b4, rog4, "ult")
	_check(int(s4["shield"]) == 0 and _near(1000 + (7000 - int(s4["hp"])), 4420), "roger_5_shield_and_def: Ult ~4420 breaks 1000 shield and deals ~3420 HP (hp_lost=%d)" % (7000 - int(s4["hp"])))
	b.free(); b2.free(); b3.free(); b4.free()


# ---------------------------------------------------------------------------
# 54. YAMATO (draft-only, 5 cases)
# ---------------------------------------------------------------------------

func _test_yamato() -> void:
	# Yamato-1 & Yamato-2: Frontline crit aura (-12% crit, -20% crit_dmg, floor 0% / 100%), not backrow, force_crit still crits with reduced crit_dmg.
	var b := _make_battle(["yamato", "ace", "sabo", "vivi"], ["mihawk"], 5401, ["yamato", "ace", "sabo", "vivi", "mihawk"])
	var yam := _find_by_id(b, "yamato", 0)
	var mih := _find_by_id(b, "mihawk", 1)
	var f_allies: Array = b.frontline(b.alive_units(0))
	var b_allies: Array = b.back_row_allies(0)
	var cm_front: Dictionary = b.kit(yam).modify_ally_incoming_crit(b, yam, mih, f_allies[0], {"extra": false})
	var cm_back: Dictionary = b.kit(yam).modify_ally_incoming_crit(b, yam, mih, b_allies[0], {"extra": false})
	_check(is_equal_approx(float(cm_front.get("crit", 0.0)), -0.12) and is_equal_approx(float(cm_front.get("crit_dmg", 0.0)), -0.20) and cm_back.is_empty(), "yamato_1_front_only_crit_aura: aura applies -12%% crit / -20%% crit_dmg to front row only")
	# Yamato-2: force_crit with crit_dmg 1.10 - 0.20 = 0.90 -> clamped to 1.00!
	mih["atk"] = 1000; mih["tier"] = "SSR"; mih["crit_dmg"] = 1.10; mih["accuracy"] = 1.0
	yam["def"] = 0; yam["evasion"] = 0.0; yam["max_hp"] = 10000; yam["hp"] = 10000
	var dmg_fc: int = b.deal_damage(mih, yam, "atk", 2.0, 0.0, {"extra": false, "force_crit": true})
	_check(_near(dmg_fc, 2000), "yamato_2_force_crit_floor_100: force_crit with 110%%-20%% crit_dmg floors at 100%% (~2000, got %d)" % dmg_fc)
	# Yamato-3: S1 12% max_hp shield + 8% DEF; S2 targets highest crit enemy and applies -12% crit.
	yam["def"] = 500; yam["shield_layers"].clear(); yam["shield"] = 0
	_cast_and_end(b, yam, "s1")
	_check(int(yam["shield"]) == 1200 and is_equal_approx(b.get_stat(yam, "def"), 540.0), "yamato_3_s1_and_s2: S1 gives 1200 shield and 540 DEF")
	mih["crit"] = 0.35; mih["effect_res"] = 0.0; yam["accuracy"] = 1.0; mih["evasion"] = 0.0
	_cast_and_end(b, yam, "s2")
	_check(is_equal_approx(b.get_stat(mih, "crit"), 0.23), "yamato_3_s1_and_s2: S2 reduces Mihawk crit from 35%% to 23%%")
	# Yamato-4 & Yamato-5: Moving Yamato to back row (slot 0) immediately disables aura and Ult only shields front row.
	yam["slot"] = 0
	var cm_moved: Dictionary = b.kit(yam).modify_ally_incoming_crit(b, yam, mih, f_allies[0], {"extra": false})
	_check(cm_moved.is_empty(), "yamato_5_moved_back_disables_aura: moving Yamato to backrow immediately disables aura")
	yam["shield_layers"].clear(); yam["shield"] = 0
	_cast_and_end(b, yam, "ult")
	_check(int(yam["shield"]) == 0, "yamato_4_ult_shields_front_only: Yamato in backrow receives 0 shield from Ult")
	b.free()


# ---------------------------------------------------------------------------
# 55. DOUGLAS BULLET (draft-only, 5 cases)
# ---------------------------------------------------------------------------

func _test_bullet() -> void:
	# Bullet-1: Row skill gets -15% (1400 -> 1190), single-target multi-hit gets 0% reduction (3x400 = 1200).
	var b := _make_battle(["bullet", "ace"], ["sabo", "zoro"], 5501, ["bullet", "ace", "sabo", "zoro"])
	var bul := _find_by_id(b, "bullet", 0)
	var ace := _find_by_id(b, "ace", 0)
	var sabo := _find_by_id(b, "sabo", 1)
	bul["slot"] = 3; ace["slot"] = 4
	var red_aoe: int = b.kit(bul).modify_ally_post_redirect(b, bul, sabo, ace, 1400, {"extra": false, "is_multi_target_skill": true})
	var red_single: int = b.kit(bul).modify_ally_post_redirect(b, bul, sabo, ace, 400, {"extra": false, "is_multi_target_skill": false})
	_check(red_aoe == 1190 and red_single == 400, "bullet_1_aoe_vs_single: Fortress Formation reduces AoE 1400->1190, single stays 400")

	# Bullet-2: Sengoku Guard splits 30% (420 raw, no Bullet aura) -> Ally takes 980 * 0.85 = 833.
	var b2 := _make_battle(["bullet", "ace", "sengoku", "vivi"], ["sabo"], 5502, ["bullet", "ace", "sengoku", "vivi", "sabo"])
	var bul2 := _find_by_id(b2, "bullet", 0)
	var sen2 := _find_by_id(b2, "sengoku", 0)
	var ace2 := _find_by_id(b2, "ace", 0)
	var sabo2 := _find_by_id(b2, "sabo", 1)
	_set_no_rng_variance(sabo2)
	sabo2["tier"] = "SSR"; sabo2["mag"] = 1000
	for u in [bul2, sen2, ace2]:
		u["evasion"] = 0.0; u["def"] = 0; u["max_hp"] = 10000; u["hp"] = 10000
	# Put guard on ace2 (in front row) from sen2
	ace2["slot"] = 4; bul2["slot"] = 3; sen2["slot"] = 0
	b2.add_guard(sen2, ace2, {"pct": 0.30, "turns": 999, "per_round": 2, "pool": "test_g", "once_per_action": true, "raw": true})
	b2.action_id += 1
	b2.deal_damage(sabo2, ace2, "mag", 1.40, 0.0, {"extra": false, "is_multi_target_skill": true, "area": true})
	var sen_lost: int = 10000 - int(sen2["hp"])
	var ace_lost: int = 10000 - int(ace2["hp"])
	# Sengoku has -15% own taken_bonus -> 420 * 0.85 = 357; Ally takes 980 * 0.85 = 833!
	_check(_near(ace_lost, 833), "bullet_2_sengoku_guard_order: Bullet aura applies after Sengoku guard split (ally lost %d, exp ~833, sen lost %d)" % [ace_lost, sen_lost])

	# Bullet-3: Bullet dies on hit 1 -> hit 2 loses aura immediately!
	bul2["hp"] = 0; bul2["alive"] = false
	var red_dead: int = b2.kit(bul2).modify_ally_post_redirect(b2, bul2, sabo2, ace2, 700, {"extra": false, "is_multi_target_skill": true})
	_check(red_dead == 700, "bullet_3_death_disables_aura: dead Bullet immediately disables aura (700)")

	# Bullet-4: S2 creates 15% max_hp shield + Taunt highest power enemy; breaking shield does NOT end Taunt or counter.
	bul["max_hp"] = 10000; bul["hp"] = 10000; bul["shield_layers"].clear(); bul["shield"] = 0; bul["accuracy"] = 1.0
	sabo["effect_res"] = 0.0; sabo["mag"] = 3000
	_cast_and_end(b, bul, "s2")
	_check(int(bul["shield"]) == 1500 and b.has_fx(sabo, "taunt"), "bullet_4_s2_shield_and_taunt: S2 gives 1500 shield and Taunts highest power enemy")
	b.apply_damage(bul, 1600, false, int(sabo["uid"]))
	_check(int(bul["shield"]) == 0 and int(bul["hp"]) == 9900 and b.has_fx(sabo, "taunt"), "bullet_4_s2_shield_and_taunt: breaking S2 shield keeps Taunt active and does not counter")

	# Bullet-5: Moving Bullet to backrow disables aura; Ult buffs DEF +15% to front row only.
	bul["slot"] = 0; ace["slot"] = 4; bul["def"] = 400; ace["def"] = 400
	_check(b.kit(bul).modify_ally_post_redirect(b, bul, sabo, ace, 1400, {"extra": false, "is_multi_target_skill": true}) == 1400, "bullet_5_backrow_and_ult: Bullet in backrow loses aura")
	_cast_and_end(b, bul, "ult")
	_check(is_equal_approx(b.get_stat(ace, "def"), 460.0) and is_equal_approx(b.get_stat(bul, "def"), 400.0), "bullet_5_backrow_and_ult: Ult grants +15%% DEF to front row only")
	b.free(); b2.free()


# ---------------------------------------------------------------------------
# 56. SHIKI (draft-only, 5 cases)
# ---------------------------------------------------------------------------

func _test_shiki() -> void:
	# Shiki-1: 3 full columns -> S1 picks col with lowest sum HP% then smallest col index (col 1), +20% (1320).
	var b := _make_battle(["shiki"], ["jozu", "ace", "sabo", "vivi", "zoro", "kuma"], 5601, ["shiki", "jozu", "ace", "sabo", "vivi", "zoro", "kuma"])
	var shi := _find_by_id(b, "shiki", 0)
	_set_no_rng_variance(shi)
	shi["tier"] = "SSR"; shi["mag"] = 1000
	var by_slot := {}
	for e in b.alive_units(1):
		e["evasion"] = 0.0; e["def"] = 0; e["fx"].clear(); e["shield_layers"].clear(); e["shield"] = 0; e["paw_pad"] = 0
		e["max_hp"] = 10000
		by_slot[int(e["slot"])] = e
	by_slot[0]["hp"] = 8000; by_slot[3]["hp"] = 8000 # col 0 = 160%
	by_slot[1]["hp"] = 5000; by_slot[4]["hp"] = 7000 # col 1 = 120% -> MUST WIN over col 2!
	by_slot[2]["hp"] = 6000; by_slot[5]["hp"] = 6000 # col 2 = 120%
	_cast_and_end(b, shi, "s1")
	_check(_near(5000 - int(by_slot[1]["hp"]), 1056) and _near(7000 - int(by_slot[4]["hp"]), 1320) and int(by_slot[2]["hp"]) == 6000, "shiki_1_s1_col_tie_and_bonus: S1 picks col 1 and deals ~1320 front / ~1056 back (cover)")

	# Shiki-2: Ult 5 targets (col 0 & 1 full, col 2 single): col 0 front dies mid-Ult -> col 0 back STILL gets +20% (15624 * 0.80 cover = 12499), col 2 front gets 0% (13020).
	shi["mag"] = 10000
	for s in by_slot.keys():
		by_slot[s]["max_hp"] = 30000; by_slot[s]["hp"] = 30000
	by_slot[2]["alive"] = false; by_slot[2]["hp"] = 0 # 5 enemies alive
	by_slot[3]["hp"] = 10000 # dies mid-Ult
	_cast_and_end(b, shi, "ult")
	_check(not by_slot[3]["alive"] and _near(30000 - int(by_slot[0]["hp"]), 12499) and _near(30000 - int(by_slot[5]["hp"]), 13020), "shiki_2_ult_snapshot_cols: col 0 back keeps +20%% (~12499 w/ cover) after front dies, col 2 gets ~13020")

	# Shiki-3: Only front row alive -> 0% bonus (1100); Shiki-4: S2 accuracy -12% lasts 1 turn.
	shi["mag"] = 1000
	for s in [0, 1, 2]:
		by_slot[s]["alive"] = false; by_slot[s]["hp"] = 0
	for s in [3, 4, 5]:
		by_slot[s]["alive"] = true; by_slot[s]["max_hp"] = 5000; by_slot[s]["hp"] = 5000
	_cast_and_end(b, shi, "s1")
	_check(_near(5000 - int(by_slot[3]["hp"]), 1100), "shiki_3_single_row_no_bonus: single row S1 gets 0%% bonus (~1100)")
	by_slot[3]["accuracy"] = 1.0; by_slot[3]["effect_res"] = 0.0; shi["accuracy"] = 1.0
	_cast_and_end(b, shi, "s2")
	_check(is_equal_approx(b.get_stat(by_slot[3], "accuracy"), 0.88), "shiki_4_s2_acc_1_turn: S2 lowers accuracy by 12%%")
	b.end_turn(by_slot[3])
	_check(is_equal_approx(b.get_stat(by_slot[3], "accuracy"), 1.0), "shiki_4_s2_acc_1_turn: accuracy debuff expires after 1 turn")

	# Shiki-5: Shiki S1 vs col 0 (back Ace + front Bullet): Ace takes ~1320, Bullet takes 1320*0.85 = ~1122.
	var b5 := _make_battle(["shiki"], ["bullet", "ace"], 5605, ["shiki", "bullet", "ace"])
	var shi5 := _find_by_id(b5, "shiki", 0)
	var bul5 := _find_by_id(b5, "bullet", 1)
	var ace5 := _find_by_id(b5, "ace", 1)
	_set_no_rng_variance(shi5)
	shi5["tier"] = "SSR"; shi5["mag"] = 1000
	bul5["slot"] = 3; ace5["slot"] = 0
	for e in [bul5, ace5]:
		e["evasion"] = 0.0; e["def"] = 0; e["max_hp"] = 5000; e["hp"] = 5000
	_cast_and_end(b5, shi5, "s1")
	_check(_near(5000 - int(ace5["hp"]), 1056) and _near(5000 - int(bul5["hp"]), 1122), "shiki_5_vs_bullet_aura: back takes ~1056 (1320 w/ cover), front Bullet takes ~1122 (1320*0.85)")
	b.free(); b5.free()


# ---------------------------------------------------------------------------
# 57. NAMI (draft-only, 5 cases)
# ---------------------------------------------------------------------------

func _test_nami() -> void:
	# Nami-1: S2 picks crowded back row (3 > 2), deals ~1050 (no +20%), places Forecast ignoring 100% resist.
	var b := _make_battle(["nami"], ["jozu", "ace", "sabo", "vivi", "zoro"], 5701, ["nami", "jozu", "ace", "sabo", "vivi", "zoro"])
	var nami := _find_by_id(b, "nami", 0)
	_set_no_rng_variance(nami)
	nami["tier"] = "SSR"; nami["mag"] = 1000
	var enemies: Array = b.alive_units(1)
	for e in enemies:
		e["evasion"] = 0.0; e["def"] = 0; e["effect_res"] = 1.0; e["fx"].clear(); e["shield_layers"].clear(); e["shield"] = 0
		e["max_hp"] = 5000; e["hp"] = 5000
	# Arrange 2 front, 3 back
	enemies[0]["slot"] = 3; enemies[1]["slot"] = 4
	enemies[2]["slot"] = 0; enemies[3]["slot"] = 1; enemies[4]["slot"] = 2
	_cast_and_end(b, nami, "s2")
	_check(_near(5000 - int(enemies[2]["hp"]), 840) and b.field_effects.has("nami_forecast_0") and int(b.field_effects["nami_forecast_0"]["row"]) == 0, "nami_1_s2_sets_forecast: S2 deals ~840 (1050 w/ cover) without bonus and sets Forecast on back row")

	# Nami-2: S1 hits forecast row with +20% (1320 * 0.80 cover = 1056) and does NOT consume Forecast.
	var hp_e2: int = int(enemies[2]["hp"])
	_cast_and_end(b, nami, "s1")
	_check(_near(hp_e2 - int(enemies[2]["hp"]), 1056) and b.field_effects.has("nami_forecast_0"), "nami_2_s1_bonus_keeps_forecast: S1 deals ~1056 (1320 w/ cover) and keeps Forecast")

	# Nami-3: Ult hits forecast row with +20% (2880 * 0.80 cover = 2304) and consumes Forecast.
	enemies[2]["hp"] = 5000
	_cast_and_end(b, nami, "ult")
	_check(_near(5000 - int(enemies[2]["hp"]), 2304) and not b.field_effects.has("nami_forecast_0"), "nami_3_ult_consumes_forecast: Ult deals ~2304 (2880 w/ cover) and consumes Forecast")

	# Nami-4: Forecast on empty front row -> Ult falls back to back row with 0% bonus (~2400) and does NOT consume Forecast.
	b.field_effects["nami_forecast_0"] = {"row": 1, "turns": 2, "owner_uid": int(nami["uid"])}
	enemies[0]["alive"] = false; enemies[0]["hp"] = 0
	enemies[1]["alive"] = false; enemies[1]["hp"] = 0
	enemies[2]["hp"] = 5000
	_cast_and_end(b, nami, "ult")
	_check(_near(5000 - int(enemies[2]["hp"]), 2400) and b.field_effects.has("nami_forecast_0"), "nami_4_empty_forecast_row: Ult falls back with ~2400 (0%% bonus) and does not consume Forecast")

	# Nami-5: Ult completely dodged on forecast row -> Forecast NOT consumed!
	b.field_effects["nami_forecast_0"] = {"row": 0, "turns": 2, "owner_uid": int(nami["uid"])}
	enemies[3]["alive"] = false; enemies[4]["alive"] = false
	enemies[2]["hp"] = 5000; enemies[2]["evasion"] = 1.0; nami["accuracy"] = 0.0
	var dodge_ok := false
	for s in range(1, 20):
		b.rng.seed = s
		b.field_effects["nami_forecast_0"] = {"row": 0, "turns": 2, "owner_uid": int(nami["uid"])}
		enemies[2]["hp"] = 5000
		_cast_and_end(b, nami, "ult")
		if int(enemies[2]["hp"]) == 5000:
			_check(b.field_effects.has("nami_forecast_0"), "nami_5_dodged_ult_keeps_forecast: completely dodged Ult does NOT consume Forecast")
			dodge_ok = true
			break
	_check(dodge_ok, "nami_5_dodged_ult_keeps_forecast: dodge branch verified")
	b.free()


# ---------------------------------------------------------------------------
# 58. EUSTASS KID (draft-only, 5 cases)
# ---------------------------------------------------------------------------

func _test_kid() -> void:
	# Kid-1: S2 swaps col 1 (back power 2000 > col 0 back 1800), Bullet moves to slot 1 (loses aura), back enemy moves to slot 4 keeping HP/energy/acted and gets -15% DEF without 2nd resist check!
	var b := _make_battle(["kid"], ["yamato", "bullet", "ace", "zoro"], 5801, ["kid", "yamato", "bullet", "ace", "zoro"])
	var kid := _find_by_id(b, "kid", 0)
	var yam := _find_by_id(b, "yamato", 1)
	var bul := _find_by_id(b, "bullet", 1)
	var ace := _find_by_id(b, "ace", 1)
	var zoro := _find_by_id(b, "zoro", 1)
	yam["slot"] = 3; ace["slot"] = 0; ace["mag"] = 1800
	bul["slot"] = 4; zoro["slot"] = 1; zoro["atk"] = 2000; zoro["hp"] = 7000; zoro["energy"] = 40; zoro["def"] = 400; zoro["acted_this_round"] = true
	zoro["effect_res"] = 0.0; kid["accuracy"] = 1.0
	_cast_and_end(b, kid, "s2")
	_check(int(bul["slot"]) == 1 and int(zoro["slot"]) == 4 and bool(kid["kid_swap_used"]), "kid_1_swap_and_passive_def: Bullet moved to slot 1, Zoro moved to slot 4, swap consumed")
	_check(int(zoro["hp"]) == 7000 and int(zoro["energy"]) == 40 and bool(zoro["acted_this_round"]) and is_equal_approx(b.get_stat(zoro, "def"), 340.0), "kid_1_swap_and_passive_def: Zoro keeps HP/energy/acted and gets -15%% DEF (400->340)")

	# Kid-2: Resisted swap -> positions unchanged, swap right KEPT.
	var b2 := _make_battle(["kid"], ["jozu", "zoro"], 5802, ["kid", "jozu", "zoro"])
	var kid2 := _find_by_id(b2, "kid", 0)
	var bul2 := _find_by_id(b2, "jozu", 1)
	var zoro2 := _find_by_id(b2, "zoro", 1)
	bul2["slot"] = 3; zoro2["slot"] = 0; zoro2["atk"] = 2000; zoro2["def"] = 300; zoro2["effect_res"] = 10.0; kid2["accuracy"] = 0.0
	var resisted_ok := false
	for s in range(1, 20):
		b2.rng.seed = s
		kid2["kid_swap_used"] = false; bul2["slot"] = 3; zoro2["slot"] = 0; zoro2["fx"].clear()
		_cast_and_end(b2, kid2, "s2")
		if not bool(kid2["kid_swap_used"]):
			_check(int(bul2["slot"]) == 3 and int(zoro2["slot"]) == 0 and is_equal_approx(b2.get_stat(zoro2, "def"), 300.0), "kid_2_resisted_keeps_right: resisted swap keeps slots, DEF, and swap right")
			resisted_ok = true
			break
	_check(resisted_ok, "kid_2_resisted_keeps_right: resisted branch verified")

	# Kid-3: Single row: before swap -> S2 skipped; after swap -> S2 deals alt damage (~1125) and -8% DEF (400->368).
	bul2["slot"] = 3; zoro2["slot"] = 4; bul2["atk"] = 1500; zoro2["atk"] = 1200; bul2["def"] = 400; bul2["max_hp"] = 5000; bul2["hp"] = 5000; bul2["evasion"] = 0.0; bul2["effect_res"] = 0.0
	kid2["kid_swap_used"] = false
	_check(not b2.kit(kid2).can_cast(b2, kid2, "s2", kid2["skills"]["s2"]), "kid_3_single_row_alt_branch: S2 skipped on single row before swap")
	kid2["kid_swap_used"] = true; kid2["tier"] = "SSR"; kid2["atk"] = 1000; _set_no_rng_variance(kid2); bul2["def"] = 0
	_check(b2.kit(kid2).can_cast(b2, kid2, "s2", kid2["skills"]["s2"]), "kid_3_single_row_alt_branch: S2 castable on single row after swap")
	_cast_and_end(b2, kid2, "s2")
	_check(_near(5000 - int(bul2["hp"]), 1125) and is_equal_approx(b2.fx_sum(bul2, "def"), -0.08), "kid_3_single_row_alt_branch: post-swap S2 deals ~1125 and -8%% DEF")

	# Kid-4 & Kid-5: S1 col tiebreak (~825, -8% SPD); Ult tiebreak by sum HP% (~1875, Silence 1t); Marco revive does NOT restore swap right.
	var b3 := _make_battle(["kid", "marco"], ["ace", "sabo", "vivi", "zoro"], 5803, ["kid", "marco", "ace", "sabo", "vivi", "zoro"])
	var kid3 := _find_by_id(b3, "kid", 0)
	var mar3 := _find_by_id(b3, "marco", 0)
	var e3: Array = b3.alive_units(1)
	_set_no_rng_variance(kid3); kid3["tier"] = "SSR"; kid3["atk"] = 1000
	e3[0]["slot"] = 0; e3[0]["atk"] = 1500; e3[0]["main"] = "atk"; e3[0]["max_hp"] = 10000; e3[0]["hp"] = 8000
	e3[1]["slot"] = 3; e3[1]["atk"] = 1000; e3[1]["main"] = "atk"; e3[1]["max_hp"] = 10000; e3[1]["hp"] = 8000 # col 0 sum 2500, 160%
	e3[2]["slot"] = 1; e3[2]["atk"] = 1300; e3[2]["main"] = "atk"; e3[2]["max_hp"] = 10000; e3[2]["hp"] = 5000
	e3[3]["slot"] = 4; e3[3]["atk"] = 1200; e3[3]["main"] = "atk"; e3[3]["max_hp"] = 10000; e3[3]["hp"] = 9000 # col 1 sum 2500, 140% -> WINS!
	for e in e3:
		e["evasion"] = 0.0; e["def"] = 0; e["effect_res"] = 0.0
	kid3["kid_swap_used"] = true
	kid3["alive"] = false; kid3["hp"] = 0
	_cast_and_end(b3, mar3, "ult") # revives Kid -> swap right must stay used!
	_check(kid3["alive"] and bool(kid3["kid_swap_used"]), "kid_5_revive_keeps_swap_used: Marco revive does NOT restore Kid swap right")
	_cast_and_end(b3, kid3, "ult")
	_check(_near(9000 - int(e3[3]["hp"]), 1875) and _near(5000 - int(e3[2]["hp"]), 1500) and b3.has_fx(e3[2], "silence"), "kid_5_ult_col_tie_and_silence: Ult picks col 1 (lower HP%%), deals ~1875 front / ~1500 back (cover) and Silences 1t")
	b.free(); b2.free(); b3.free()


# ---------------------------------------------------------------------------
# 59. MỤC 4.3 CROSS-CHARACTER GROUP 6 & DRAFT-ONLY ISOLATION
# ---------------------------------------------------------------------------

func _test_cross_4_3_group6() -> void:
	# Nhân vật mới đã vào game và luôn dùng luật mới.
	for id in ["xebec", "roger", "yamato", "bullet", "shiki", "nami", "kid"]:
		_check(GameData.uses_new_rules(id), "q13_new_character: '%s' must be live with the new rules" % id)
	var sim := BattleSimulator.simulate(["xebec", "roger", "yamato", "bullet", "shiki", "nami"], ["kid", "luffy_gear5", "katakuri", "beckman", "sanji", "uta"], 5901, {"draft_kits": ALL_DRAFT})
	_check(bool(sim.get("finished", false)), "q13_draft_only_isolation: 6v6 all-draft-only battle simulates cleanly")

	# Mục 4.3: Kid swaps Mihawk's Rival -> Rival stays bound to the unit (not slot)!
	var b := _make_battle(["mihawk", "kid"], ["bullet", "ace"], 5902, ["mihawk", "kid", "bullet", "ace"])
	var mih := _find_by_id(b, "mihawk", 0)
	var kid := _find_by_id(b, "kid", 0)
	var bul := _find_by_id(b, "bullet", 1)
	var ace := _find_by_id(b, "ace", 1)
	bul["slot"] = 3; ace["slot"] = 0; ace["mag"] = 3000; ace["effect_res"] = 0.0; kid["accuracy"] = 1.0
	b.kit(mih).on_battle_start(b, mih)
	_check(int(mih["mihawk_rival_uid"]) == int(ace["uid"]), "cross_4_3_kid_swaps_mihawk_rival: Mihawk locks Ace (slot 0) as Rival")
	_cast_and_end(b, kid, "s2")
	_check(int(ace["slot"]) == 3 and int(mih["mihawk_rival_uid"]) == int(ace["uid"]), "cross_4_3_kid_swaps_mihawk_rival: after Kid swaps Ace to slot 3, Mihawk Rival still tracks Ace by uid")
	b.free()


# Sức tấn công 80/20: cùng hệ số, khác chỉ số chính/phụ.
func _test_attack_power() -> void:
	var b := _make_battle(["zoro", "marco", "ace"], ["kaido", "jozu", "law"], 5, ALL_DRAFT, GameData.ATTACK_OFF_SHARE)
	var zoro := _find_by_id(b, "zoro")
	var marco := _find_by_id(b, "marco")
	var kaido := _find_by_id(b, "kaido")
	for u in b.units:
		u["fx"] = []
		u["stacks"] = {}
		_set_no_rng_variance(u)
	zoro["atk"] = 1000; zoro["mag"] = 200
	marco["mag"] = 1000; marco["atk"] = 200
	var atk_rate: float = b.get_stat(zoro, "atk") / 1000.0
	var mag_rate: float = b.get_stat(zoro, "mag") / 200.0
	_check(is_equal_approx(b.attack_power(zoro, "atk"), 800.0 * atk_rate + 40.0 * mag_rate), "80/20: ATK 1000 / MAG 200 -> 840")
	_check(is_equal_approx(b.attack_power(marco, "mag"), 0.8 * b.get_stat(marco, "mag") + 0.2 * b.get_stat(marco, "atk")), "80/20: người dùng MAG lấy 20% ATK")
	_check(is_equal_approx(b.attack_power(zoro, "def"), b.get_stat(zoro, "def")), "80/20 chỉ áp dụng cho ATK/MAG")

	# Sát thương trực tiếp: tăng riêng chỉ số phụ làm đòn mạnh lên đúng tỉ lệ.
	kaido["def"] = 0; kaido["hp"] = 900000; kaido["max_hp"] = 900000
	var seed_state: int = b.rng.state
	var low: int = b.deal_damage(zoro, kaido, "atk", 1.0, 0.0, {"extra": true})
	var low_power: float = b.attack_power(zoro, "atk")
	zoro["mag"] = 1200
	b.rng.state = seed_state
	var high: int = b.deal_damage(zoro, kaido, "atk", 1.0, 0.0, {"extra": true})
	var expected: float = float(low) * b.attack_power(zoro, "atk") / low_power
	_check(high > low and absf(float(high) - expected) <= 2.0, "80/20: MAG của nhân vật ATK làm tăng sát thương (%d -> %d, đúng %d)" % [low, high, int(expected)])


	# DoT: trần tính trên sức tấn công.
	kaido["fx"] = []
	b.apply_status(marco, kaido, {"t": "shock", "turns": 2, "pct": 0.25, "guaranteed": true, "chance": 1.0})
	var shock: Array = kaido["fx"].filter(func(f): return f["t"] == "shock")
	_check(shock.size() == 1 and int(shock[0]["dmg"]) == int(b.attack_power(marco, "mag") * 0.25), "80/20: Điện giật 25%% sức tấn công")

	# Phần cộng theo DEF không bị giảm theo 80/20.
	var added: Array = []
	for share in [0.0, GameData.ATTACK_OFF_SHARE]:
		b.attack_off_share = share
		var plain: float = b.skill_mult(zoro, kaido, {"_key": "s1"}, 0.5)
		var with_def: float = b.skill_mult(zoro, kaido, {"_key": "s1", "bonus_stat": {"stat": "def", "pct": 0.2}}, 0.5)
		added.append((with_def - plain) * b.attack_power(zoro, "atk"))
	_check(added[0] > 1.0 and absf(added[0] - added[1]) < 1.0, "80/20: phần cộng theo DEF giữ nguyên lượng (%.1f / %.1f)" % [added[0], added[1]])
	b.free()
