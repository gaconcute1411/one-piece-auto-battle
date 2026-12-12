extends Node
## Báo cáo cân bằng nhân vật bằng BattleSimulator (chỉ số gốc, không trang bị/sao).
##
## Chạy:  godot --headless --path . res://tools/balance_report.tscn [-- --team-size=6 --battles=3000 --no-duel]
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


func _ready() -> void:
	var started := Time.get_ticks_msec()
	var team_size: int = TEAM_SIZE_DEFAULT
	var team_battles: int = TEAM_BATTLES
	var run_duels := true
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--team-size="):
			team_size = clampi(int(arg.get_slice("=", 1)), 1, GameData.TEAM_SIZE_MAX)
		elif arg.begins_with("--battles="):
			team_battles = maxi(1, int(arg.get_slice("=", 1)))
		elif arg == "--no-duel":
			run_duels = false
	var mode := "%dv%d" % [team_size, team_size]
	var report_path := "%s/balance_report%s.md" % [REPORT_DIR, "" if team_size == TEAM_SIZE_DEFAULT else "_" + mode]
	var ids: Array = GameData.CHARACTER_IDS
	var stats := {}
	for id in ids:
		stats[id] = {"duel_w": 0, "duel_n": 0, "team_w": 0, "team_n": 0, "dmg": 0, "heal": 0, "taken": 0, "alive": 0, "front_w": 0.0, "front_n": 0, "back_w": 0.0, "back_n": 0}
	var battles := 0

	for i in (ids.size() if run_duels else 0):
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
	for n in team_battles:
		var pool: Array = ids.duplicate()
		var team_a: Array = []
		var team_b: Array = []
		for k in team_size * 2:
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
			entry["taken"] += int(unit["damage_taken"])
			var row_key := "front" if int(unit["slot"]) >= 3 else "back"
			entry[row_key + "_n"] += 1
			entry[row_key + "_w"] += 1.0 if won else 0.5 if int(r["winner"]) == 2 else 0.0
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
			"taken": int(float(e["taken"]) / maxf(1.0, float(e["team_n"]))),
			"front": 100.0 * float(e["front_w"]) / maxf(1.0, float(e["front_n"])),
			"back": 100.0 * float(e["back_w"]) / maxf(1.0, float(e["back_n"])),
			"alive": 100.0 * float(e["alive"]) / maxf(1.0, float(e["team_n"])),
		})
	rows.sort_custom(func(a, b): return a["team"] > b["team"])

	var lines := PackedStringArray()
	lines.append("# Báo cáo cân bằng nhân vật")
	lines.append("")
	lines.append("%d trận mô phỏng trong %.1f giây. Chỉ số gốc cấp 1, không trang bị, không sao." % [battles, (Time.get_ticks_msec() - started) / 1000.0])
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
