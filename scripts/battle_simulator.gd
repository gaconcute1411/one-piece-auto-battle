class_name BattleSimulator
extends RefCounted
## Chạy một trận đấu tức thì, không hình ảnh, dùng đúng logic của battle.gd.
## Không trao thưởng, không đổi GameState, không ghi save.
##
## Ví dụ:
##   var r := BattleSimulator.simulate(["zoro", "chopper", "ace"], ["kaido", "law", "enel"], 42)
##   print(r["winner"])   # 0 = đội trái thắng, 1 = đội phải thắng, 2 = hòa
##
## Cùng đội hình + cùng seed luôn cho cùng một diễn biến, nên dùng được cho test
## tự động và cho đo cân bằng (xem tools/balance_report.gd).

const BATTLE_SCRIPT := preload("res://battle.gd")


## team_a / team_b: danh sách id nhân vật (1–6 mỗi đội), theo thứ tự ô 0..5.
## options:
##   "enemy_scale": float – nhân chỉ số đội phải (như ải chiến dịch).
##   "weather", "boss_rule": luật riêng của trận, xem scripts/battle_rules.gd.
##   "relics", "hero_hp": cổ vật và HP mang theo của đội trái (Log Pose).
##   "attack_off_share": phần của chỉ số phụ trong sức tấn công (mặc định 0.2), chỉ để so sánh cân bằng.
## Trả về {seed, finished, winner, rounds, units: [...], log: PackedStringArray}.
static func simulate(team_a: Array, team_b: Array, seed: int, options: Dictionary = {}) -> Dictionary:
	var battle: Node2D = BATTLE_SCRIPT.new()
	battle.simulating = true
	battle.instant = true
	var context := {"seed": seed}
	if options.has("enemy_scale"):
		context["enemy_scale"] = float(options["enemy_scale"])
	for rule_key in ["weather", "boss_rule"]:
		if options.has(rule_key):
			context[rule_key] = String(options[rule_key])
	for carry_key in ["relics", "hero_hp"]:
		if options.has(carry_key):
			context[carry_key] = options[carry_key]
	if options.has("draft_kits"):
		context["draft_kits"] = Array(options["draft_kits"]).duplicate()
	battle.battle_context = context
	battle.attack_off_share = float(options.get("attack_off_share", GameData.ATTACK_OFF_SHARE))
	battle.team_a_ids = team_a.duplicate()
	battle.team_b_ids = team_b.duplicate()
	battle.build_ui()
	var result: Dictionary = {}
	if battle.setup_battle():
		# Ở chế độ tức thì run_battle() không bao giờ dừng chờ nên chạy xong ngay tại đây.
		battle.run_battle()
		result = battle.simulation_result()
		if not bool(result["finished"]):
			push_error("BattleSimulator: trận chưa kết thúc – có chỗ vẫn chờ hoạt ảnh trong chế độ tức thì.")
	battle.free()
	return result
