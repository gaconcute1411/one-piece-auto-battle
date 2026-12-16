extends Node
## Báo cáo cân bằng nhân vật bằng BattleSimulator (chỉ số gốc, không trang bị/sao).
##
## Chạy:  godot --headless --path . res://tools/balance_report.tscn [-- --team-size=6 --battles=3000 --no-duel]
## Thêm --off-share=0 để đo công thức cũ (chỉ dùng chỉ số chính).
## Thêm --standard-stats để mọi người dùng chỉ số quy chuẩn theo bậc và vai trò (scripts/data/standard_stats.gd):
## chênh lệch còn lại chủ yếu do bộ kỹ năng. Kết quả ghi vào file riêng có đuôi _chuan.
## Kết quả in ra màn hình và ghi vào tools/reports/balance_report.md.
##
## - Đấu 1v1: mỗi cặp nhân vật đấu nhau SEEDS_1V1 lần mỗi bên (đổi bên để công bằng).
## - Đấu đội (mặc định 3v3, đổi bằng --team-size): TEAM_BATTLES trận, đội và vị trí ngẫu nhiên
##   (6v6 dùng đủ hai hàng: ô 3–5 hàng trước, 0–2 hàng sau); tỉ lệ thắng của một nhân vật
##   là tỉ lệ thắng của các đội có nhân vật đó.
## Tỉ lệ quanh 50% là cân bằng; quá xa 50% là ứng viên cần chỉnh.

const SEEDS_1V1 := 3
const TEAM_BATTLES := 3000
const TEAM_SIZE_DEFAULT := 3
const REPORT_DIR := "res://tools/reports"
const StandardStatsTable := preload("res://scripts/data/standard_stats.gd")


func _ready() -> void:
	var started := Time.get_ticks_msec()
	var team_size: int = TEAM_SIZE_DEFAULT
	var team_battles: int = TEAM_BATTLES
	var run_duels := true
	var standard := false
	var draft_arg := ""
	var off_share: float = GameData.ATTACK_OFF_SHARE
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--team-size="):
			team_size = clampi(int(arg.get_slice("=", 1)), 1, GameData.TEAM_SIZE_MAX)
		elif arg.begins_with("--battles="):
			team_battles = maxi(1, int(arg.get_slice("=", 1)))
		elif arg == "--no-duel":
			run_duels = false
		elif arg == "--standard-stats":
			standard = true
		elif arg.begins_with("--off-share="):
			off_share = float(arg.get_slice("=", 1))
		elif arg.begins_with("--draft="):
			draft_arg = arg.get_slice("=", 1).strip_edges()
	var mode := "%dv%d" % [team_size, team_size]
	var report_path := "%s/balance_report%s.md" % [REPORT_DIR, "" if team_size == TEAM_SIZE_DEFAULT else "_" + mode]
	var base_ids: Array = GameData.CHARACTER_IDS
	var draft_ids: Array = _resolve_draft_ids(base_ids, draft_arg)
	var ids: Array = base_ids.duplicate()
	for did in draft_ids:
		if not ids.has(did):
			ids.append(did)
	if standard:
		report_path = report_path.replace(".md", "_chuan.md")
		_apply_standard_stats(base_ids, draft_ids)
	if not draft_ids.is_empty():
		report_path = report_path.replace(".md", "_nhap.md")
	var sim_options: Dictionary = {} if draft_ids.is_empty() else {"draft_kits": draft_ids}
	if not is_equal_approx(off_share, GameData.ATTACK_OFF_SHARE):
		sim_options["attack_off_share"] = off_share
		report_path = report_path.replace(".md", "_phu%d.md" % roundi(off_share * 100.0))
	var stats := {}
	for id in ids:
		stats[id] = {"duel_w": 0, "duel_n": 0, "team_w": 0, "team_n": 0, "dmg": 0, "heal": 0, "taken": 0, "alive": 0, "front_w": 0.0, "front_n": 0, "back_w": 0.0, "back_n": 0}
	var battles := 0
	var team_rounds := 0
	var draws := 0

	for i in (ids.size() if run_duels else 0):
		for j in ids.size():
			if i == j:
				continue
			for s in SEEDS_1V1:
				var r := BattleSimulator.simulate([ids[i]], [ids[j]], s * 1000 + i * 31 + j, sim_options)
				battles += 1
				stats[ids[i]]["duel_n"] += 1
				if int(r["winner"]) == 0:
					stats[ids[i]]["duel_w"] += 1
				elif int(r["winner"]) == 2:
					stats[ids[i]]["duel_w"] += 0.5

	var pick := RandomNumberGenerator.new()
	pick.seed = 20261211
	for n in team_battles:
		var pool: Array = ids.duplicate()
		var team_a: Array = []
		var team_b: Array = []
		for k in team_size * 2:
			var id = pool.pop_at(pick.randi_range(0, pool.size() - 1))
			(team_a if k % 2 == 0 else team_b).append(id)
		var r := BattleSimulator.simulate(team_a, team_b, n, sim_options)
		team_rounds += int(r["rounds"])
		draws += 1 if int(r["winner"]) == 2 else 0
		battles += 1
		for unit in r["units"]:
			var entry: Dictionary = stats[unit["id"]]
			entry["team_n"] += 1
			var won := int(r["winner"]) == int(unit["team"])
			if won:
				entry["team_w"] += 1
			elif int(r["winner"]) == 2:
				entry["team_w"] += 0.5
			entry["dmg"] += int(unit["damage_dealt"])
			entry["heal"] += int(unit["healing"])
			entry["taken"] += int(unit["damage_taken"])
			var row_key := "front" if int(unit["slot"]) >= 3 else "back"
			entry[row_key + "_n"] += 1
			entry[row_key + "_w"] += 1.0 if won else 0.5 if int(r["winner"]) == 2 else 0.0
			if bool(unit["alive"]):
				entry["alive"] += 1

	var rows: Array = []
	for id in ids:
		var e: Dictionary = stats[id]
		var meta := _char_meta(String(id), draft_ids)
		rows.append({
			"id": id, "name": meta["name"], "tier": meta["tier"],
			"role": meta["role"],
			"duel": 100.0 * float(e["duel_w"]) / maxf(1.0, float(e["duel_n"])),
			"team": 100.0 * float(e["team_w"]) / maxf(1.0, float(e["team_n"])),
			"dmg": int(float(e["dmg"]) / maxf(1.0, float(e["team_n"]))),
			"heal": int(float(e["heal"]) / maxf(1.0, float(e["team_n"]))),
			"taken": int(float(e["taken"]) / maxf(1.0, float(e["team_n"]))),
			"front": 100.0 * float(e["front_w"]) / maxf(1.0, float(e["front_n"])),
			"back": 100.0 * float(e["back_w"]) / maxf(1.0, float(e["back_n"])),
			"alive": 100.0 * float(e["alive"]) / maxf(1.0, float(e["team_n"])),
		})
	rows.sort_custom(func(a, b): return a["team"] > b["team"])

	var lines := PackedStringArray()
	lines.append("# Báo cáo cân bằng nhân vật")
	lines.append("")
	var draft_note := "" if draft_ids.is_empty() else " Bộ nháp: %s." % ", ".join(draft_ids)
	lines.append("%d trận mô phỏng trong %.1f giây. %s cấp 1, không trang bị, không sao.%s" % [battles, (Time.get_ticks_msec() - started) / 1000.0, "Chỉ số quy chuẩn theo bậc và vai trò," if standard else "Chỉ số gốc", draft_note])
	lines.append("Trung bình %.2f hiệp mỗi trận đội, %.1f%% trận hòa vì hết hiệp." % [float(team_rounds) / team_battles, 100.0 * draws / team_battles])
	lines.append("Sắp xếp theo tỉ lệ thắng %s. Cảnh báo khi lệch quá 10 điểm so với 50%%." % mode)
	lines.append("")
	lines.append("| # | Nhân vật | Bậc | Vai trò | Thắng %s | Hàng trước | Hàng sau | Thắng 1v1 | ST gây ra/trận | ST nhận/trận | Hồi máu/trận | Sống sót | |" % mode)
	lines.append("|---|---|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|")
	for i in rows.size():
		var row: Dictionary = rows[i]
		var flag := ""
		if row["team"] >= 60.0:
			flag = "⬆ mạnh"
		elif row["team"] <= 40.0:
			flag = "⬇ yếu"
		lines.append("| %d | %s | %s | %s | %.1f%% | %.1f%% | %.1f%% | %.1f%% | %d | %d | %d | %.0f%% | %s |" % [i + 1, row["name"], row["tier"], row["role"], row["team"], row["front"], row["back"], row["duel"], row["dmg"], row["taken"], row["heal"], row["alive"], flag])
	var text := "\n".join(lines) + "\n"
	print(text)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(REPORT_DIR))
	var f := FileAccess.open(report_path, FileAccess.WRITE)
	if f != null:
		f.store_string(text)
		f.close()
		print("Đã ghi ", ProjectSettings.globalize_path(report_path))
	get_tree().quit(0)


func _char_meta(id: String, draft_ids: Array) -> Dictionary:
	if GameData.CHARACTERS.has(id):
		return {
			"name": GameData.char_name(id),
			"tier": GameData.char_tier(id),
			"role": String(GameData.CHARACTERS[id]["cp_role"]),
		}
	var draft_path := "res://data/characters_draft/%s.tres" % id
	if draft_ids.has(id) and ResourceLoader.exists(draft_path):
		var d: CharacterData = load(draft_path) as CharacterData
		if d != null:
			return {"name": d.display_name, "tier": d.tier, "role": d.cp_role}
	return {"name": id, "tier": "SSR", "role": "DPS"}


func _resolve_draft_ids(ids: Array, draft_arg: String) -> Array:
	if draft_arg.is_empty():
		return []
	var result: Array = []
	if draft_arg == "all":
		for id in ids:
			if ResourceLoader.exists("res://data/characters_draft/%s.tres" % id):
				result.append(id)
		var dir := DirAccess.open("res://data/characters_draft")
		if dir != null:
			var extra_ids: Array = []
			dir.list_dir_begin()
			var fname := dir.get_next()
			while not fname.is_empty():
				if fname.ends_with(".tres"):
					var cid := fname.trim_suffix(".tres")
					if not result.has(cid):
						extra_ids.append(cid)
				fname = dir.get_next()
			dir.list_dir_end()
			extra_ids.sort()
			result.append_array(extra_ids)
		return result
	for part in draft_arg.split(",", false):
		var cid := part.strip_edges()
		if not cid.is_empty() and not result.has(cid):
			result.append(cid)
	return result


## Thay chỉ số trong bộ nhớ của lần chạy này, không ghi ra file dữ liệu.
## Trận đấu đọc qua GameData.battle_definition(), tức là thẳng từ CharacterData.
func _apply_standard_stats(ids: Array, draft_ids: Array = []) -> void:
	for id in ids:
		var data: CharacterData = GameData.character(id)
		var stats: Dictionary = StandardStatsTable.for_role(data.tier, data.battle_role, data.main_stat() == "mag")
		for key in stats:
			data.set(key, stats[key])
	for did in draft_ids:
		var draft_path := "res://data/characters_draft/%s.tres" % String(did)
		if ResourceLoader.exists(draft_path):
			var draft_data: CharacterData = load(draft_path) as CharacterData
			if draft_data != null:
				var dstats: Dictionary = StandardStatsTable.for_role(draft_data.tier, draft_data.battle_role, draft_data.main_stat() == "mag")
				for key in dstats:
					draft_data.set(key, dstats[key])
