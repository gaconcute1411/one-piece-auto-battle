extends Node
## Báo cáo cân bằng nhân vật bằng BattleSimulator (chỉ số gốc, không trang bị/sao).
##
## Chạy:  godot --headless --path . res://tools/balance_report.tscn
## Kết quả in ra màn hình và ghi vào tools/reports/balance_report.md.
##
## - Đấu 1v1: mỗi cặp nhân vật đấu nhau SEEDS_1V1 lần mỗi bên (đổi bên để công bằng).
## - Đấu 3v3: TEAM_BATTLES trận với đội hình ngẫu nhiên; tỉ lệ thắng của một nhân vật
##   là tỉ lệ thắng của các đội có nhân vật đó.
## Tỉ lệ quanh 50% là cân bằng; quá xa 50% là ứng viên cần chỉnh.

const SEEDS_1V1 := 3
const TEAM_BATTLES := 3000
const TEAM_SIZE := 3
const REPORT_PATH := "res://tools/reports/balance_report.md"


func _ready() -> void:
	var started := Time.get_ticks_msec()
	var ids: Array = GameData.CHARACTER_IDS
	var stats := {}
	for id in ids:
		stats[id] = {"duel_w": 0, "duel_n": 0, "team_w": 0, "team_n": 0, "dmg": 0, "heal": 0, "alive": 0}
	var battles := 0

	for i in ids.size():
		for j in ids.size():
			if i == j:
				continue
			for s in SEEDS_1V1:
				var r := BattleSimulator.simulate([ids[i]], [ids[j]], s * 1000 + i * 31 + j)
				battles += 1
				stats[ids[i]]["duel_n"] += 1
				if int(r["winner"]) == 0:
					stats[ids[i]]["duel_w"] += 1
				elif int(r["winner"]) == 2:
					stats[ids[i]]["duel_w"] += 0.5

	var pick := RandomNumberGenerator.new()
	pick.seed = 20261211
	for n in TEAM_BATTLES:
		var pool: Array = ids.duplicate()
		var team_a: Array = []
		var team_b: Array = []
		for k in TEAM_SIZE * 2:
			var id = pool.pop_at(pick.randi_range(0, pool.size() - 1))
			(team_a if k % 2 == 0 else team_b).append(id)
		var r := BattleSimulator.simulate(team_a, team_b, n)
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
			if bool(unit["alive"]):
				entry["alive"] += 1

	var rows: Array = []
	for id in ids:
		var e: Dictionary = stats[id]
		rows.append({
			"id": id, "name": GameData.char_name(id), "tier": GameData.char_tier(id),
			"role": String(GameData.CHARACTERS[id]["cp_role"]),
			"duel": 100.0 * float(e["duel_w"]) / maxf(1.0, float(e["duel_n"])),
			"team": 100.0 * float(e["team_w"]) / maxf(1.0, float(e["team_n"])),
			"dmg": int(float(e["dmg"]) / maxf(1.0, float(e["team_n"]))),
			"heal": int(float(e["heal"]) / maxf(1.0, float(e["team_n"]))),
			"alive": 100.0 * float(e["alive"]) / maxf(1.0, float(e["team_n"])),
		})
	rows.sort_custom(func(a, b): return a["team"] > b["team"])

	var lines := PackedStringArray()
	lines.append("# Báo cáo cân bằng nhân vật")
	lines.append("")
	lines.append("%d trận mô phỏng trong %.1f giây. Chỉ số gốc cấp 1, không trang bị, không sao." % [battles, (Time.get_ticks_msec() - started) / 1000.0])
	lines.append("Sắp xếp theo tỉ lệ thắng 3v3. Cảnh báo khi lệch quá 10 điểm so với 50%.")
	lines.append("")
	lines.append("| # | Nhân vật | Bậc | Vai trò | Thắng 3v3 | Thắng 1v1 | ST gây ra/trận | Hồi máu/trận | Sống sót | |")
	lines.append("|---|---|---|---|---:|---:|---:|---:|---:|---|")
	for i in rows.size():
		var row: Dictionary = rows[i]
		var flag := ""
		if row["team"] >= 60.0:
			flag = "⬆ mạnh"
		elif row["team"] <= 40.0:
			flag = "⬇ yếu"
		lines.append("| %d | %s | %s | %s | %.1f%% | %.1f%% | %d | %d | %.0f%% | %s |" % [i + 1, row["name"], row["tier"], row["role"], row["team"], row["duel"], row["dmg"], row["heal"], row["alive"], flag])
	var text := "\n".join(lines) + "\n"
	print(text)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tools/reports"))
	var f := FileAccess.open(REPORT_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(text)
		f.close()
		print("Đã ghi ", ProjectSettings.globalize_path(REPORT_PATH))
	get_tree().quit(0)
