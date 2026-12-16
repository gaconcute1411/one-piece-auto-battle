extends Node
## Run with: godot --headless --path . res://tests/progression_update_test.tscn

const JOURNEY_DATA := preload("res://scripts/data/journey_data.gd")

var _failures: int = 0


func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	# Không ghi đĩa: test bị tắt ngang cũng không làm hỏng save của người chơi.
	GameState.disk_save_enabled = false

	_test_chapter_star_chests()
	_test_patrol_rewards()
	_test_journey_milestones()
	_test_upgrade_suggestions()
	_test_event_boss_weekly_and_exchange()
	_test_arena_codex_reset_autoform_wishlist()
	_test_weekly_reset_keeps_permanent_progress()
	_test_sp_choice_only_has_sp()
	_test_arena_context()
	_test_attempts_spent_only_on_win()
	_test_references()
	_test_audio_library()
	await _smoke_test_journey_scene()

	if _failures == 0:
		print("Progression update tests passed.")
		get_tree().quit(0)
	else:
		push_error("%d progression update test(s) failed." % _failures)
		get_tree().quit(1)


## Mọi tiếng và bản nhạc khai báo phải có file; nhân vật khai báo kiểu đánh phải tồn tại.
func _test_audio_library() -> void:
	var audio: Node = load("res://scripts/autoload/audio_manager.gd").new()
	for key in audio.SFX:
		for variant in audio.SFX[key]:
			_check(ResourceLoader.exists(audio.SFX_DIR + String(variant[0]) + ".ogg"), "Missing sound: %s" % variant[0])
	for key in audio.MUSIC:
		_check(ResourceLoader.exists(audio.MUSIC_DIR + String(audio.MUSIC[key]["file"])), "Missing music: %s" % key)
	for id in audio.BLADE_USERS + audio.HEAVY_USERS:
		_check(GameData.CHARACTERS.has(id), "Unknown character in hit sounds: %s" % id)
	_check(audio.hit_sound("zoro", "atk") == "blade", "Zoro must sound like a blade")
	_check(audio.hit_sound("ace", "mag") == "magic", "Magic users must sound like magic")
	audio.free()


func _test_chapter_star_chests() -> void:
	GameState.chapter_star_chests_claimed = {}
	GameState.campaign_stage_stars = {}
	GameState.campaign_star_masks = {}
	_check(not GameState.can_claim_chapter_star_chest(0, 10), "0 stars must not claim 10-star chest")
	for s in range(1, 5):
		GameState.campaign_stage_stars[str(s)] = 3
	_check(GameState.chapter_stars(0) == 12, "Chapter 0 should have 12 stars")
	_check(GameState.can_claim_chapter_star_chest(0, 10), "12 stars should unlock 10-star chest")
	_check(not GameState.can_claim_chapter_star_chest(0, 20), "12 stars must not unlock 20-star chest")
	var reward := GameState.claim_chapter_star_chest(0, 10)
	_check(not reward.is_empty() and int(reward.get("coins", 0)) > 0, "10-star chest must grant coins")
	_check(GameState.claim_chapter_star_chest(0, 10).is_empty(), "10-star chest must not be claimable twice")


func _test_patrol_rewards() -> void:
	var r0 := JOURNEY_DATA.patrol_hourly_rates(0)
	var r20 := JOURNEY_DATA.patrol_hourly_rates(20)
	_check(int(r20["beri"]) > int(r0["beri"]) and int(r20["wood"]) > int(r0["wood"]), "Higher campaign progress must increase patrol rates")
	var too_short := JOURNEY_DATA.patrol_rewards_for_seconds(10, 60)
	_check(too_short.is_empty(), "Patrol below minimum minutes must be empty")
	var capped12 := JOURNEY_DATA.patrol_rewards_for_seconds(10, 12 * 3600)
	var capped24 := JOURNEY_DATA.patrol_rewards_for_seconds(10, 24 * 3600)
	_check(int(capped12["beri"]) == int(capped24["beri"]), "Patrol must cap at 12 hours")
	GameState.patrol_last_ts = int(Time.get_unix_time_from_system()) - 3600
	var gained := GameState.claim_patrol()
	_check(not gained.is_empty() and int(gained["beri"]) > 0, "Claiming 1h patrol must grant beri")
	_check(GameState.patrol_pending_rewards().is_empty(), "Patrol must reset after claiming")


func _test_journey_milestones() -> void:
	GameState.journey_claimed = {}
	GameState.campaign_stage = 2
	var m1: Dictionary = JOURNEY_DATA.MILESTONES[0]
	_check(GameState.can_claim_journey(m1), "Stage 2 should complete j_stage_1")
	var reward := GameState.claim_journey("j_stage_1")
	_check(not reward.is_empty(), "j_stage_1 claim must return reward")
	_check(GameState.claim_journey("j_stage_1").is_empty(), "j_stage_1 must not be claimable twice")
	var nxt := GameState.next_journey_milestone()
	_check(not nxt.is_empty() and String(nxt["id"]) != "j_stage_1", "Next journey milestone must advance")


func _test_upgrade_suggestions() -> void:
	var tips := GameState.suggest_power_upgrades()
	_check(tips.size() >= 1 and tips.size() <= 3, "Upgrade suggestions should return 1..3 items")


func _test_event_boss_weekly_and_exchange() -> void:
	GameState.event_boss_date = GameState.today()
	GameState.event_boss_attempts = 0
	GameState.event_boss_wins_today = 0
	GameState.event_boss_milestones_claimed = {}
	GameState.weekly_progress = {}
	GameState.weekly_claimed = {}
	GameState.weekly_points = 0
	GameState.weekly_point_claimed = {}
	GameState.exchange_bought = {}
	GameState.items["event_badge"] = 0

	# Giả lập thắng 1 trận Boss Sự Kiện
	GameState.pending_battle = {"mode": "event_boss", "event_boss_id": "boss_buggy"}
	var boss_reward := GameState.finish_battle("win", 6, 3)
	_check(not boss_reward.is_empty() and GameState.event_boss_wins_today == 1, "Event boss win should grant reward and increment wins")
	_check(GameState.can_claim_event_boss_milestone(1), "1 boss win should unlock 1-win daily milestone")
	var m_reward := GameState.claim_event_boss_milestone(1)
	_check(not m_reward.is_empty() and GameState.claim_event_boss_milestone(1).is_empty(), "Boss milestone should be claimable once")

	# Thử Thách Tuần & Chợ Đổi Quà
	GameState.track("level_up", 5)
	var wq_reward := GameState.claim_weekly_quest("wk_level_5")
	_check(not wq_reward.is_empty() and GameState.weekly_points == 15, "Weekly quest claim should grant points")
	_check(int(GameState.items.get("event_badge", 0)) >= 25, "Badges earned from boss + weekly should afford exchange")
	var ex_reward := GameState.buy_exchange_offer("ex_wood")
	_check(not ex_reward.is_empty() and GameState.exchange_bought_count("ex_wood") == 1, "Exchange offer purchase should succeed")


func _test_arena_codex_reset_autoform_wishlist() -> void:
	GameState.arena_rank = 500
	GameState.arena_best_rank = 500
	GameState.arena_attempts_used = 0
	GameState.arena_daily_claimed_date = ""
	GameState.arena_milestones_claimed = {}
	GameState.codex_claimed = {}
	GameState.codex_milestones_claimed = {}
	GameState.gacha_wishlist = {}
	var starter := String(GameData.STARTER_TEAM[0])
	GameState.character_levels[starter] = 1
	# 1. Đấu Trường: đối thủ, nhận quà ngày, khiêu chiến và leo hạng
	var opps := GameState.arena_opponents()
	_check(opps.size() == 3, "Arena should generate 3 opponents")
	_check(GameState.arena_opponent_cp(opps[0]) > 0, "Arena opponent CP should be positive")
	var daily := GameState.claim_arena_daily()
	_check(not daily.is_empty() and not GameState.can_claim_arena_daily(), "Arena daily reward should be claimable once")
	var target_opp: Dictionary = opps[0]
	var target_rank := int(target_opp["rank"])
	_check(GameState.begin_arena_battle(target_opp), "Should start arena battle")
	var win_res := GameState.finish_battle("win", 3, 4)
	_check(GameState.arena_rank == target_rank and GameState.arena_best_rank == target_rank, "Winning arena should update rank & best rank")
	_check(int(win_res.get("arena_new_rank", 0)) == target_rank, "Arena reward should record new rank")

	# 2. Đồ Giám: kích hoạt & nhận tất cả
	_check(GameState.can_claim_codex(starter), "Owned starter should be claimable in Codex")
	var c_all := GameState.claim_all_codex()
	_check(int(c_all.get("count", 0)) == GameState.owned.size(), "Claim all codex should claim all owned heroes")
	_check(not GameState.can_claim_codex(starter), "Claimed hero should not be claimable again")

	# 3. Tẩy Cấp hoàn 100% Beri
	GameState.add_beri(50000)
	var beri_before := GameState.beri
	_check(GameState.level_up_character(starter) and GameState.level_up_character(starter), "Level up twice should succeed")
	var spent := beri_before - GameState.beri
	var refunded := GameState.reset_character_level(starter)
	_check(refunded == spent and GameState.level_of(starter) == 1 and GameState.beri == beri_before, "Hero level reset should refund 100% Beri")

	# 4. Tự Xếp Đội Mạnh Nhất
	GameState.add_character("kaido")
	var auto_team := GameState.auto_assign_best_team()
	_check(auto_team.has("kaido"), "Auto-assign team should include strongest owned Tank Kaido")
	var kaido_slot := GameState.team_positions.find("kaido")
	_check(kaido_slot >= 3 and kaido_slot <= 5, "Tank Kaido should be placed in front row (slots 3-5)")

	# 5. Ước Nguyện Chiêu Mộ (Wishlist)
	_check(GameState.set_gacha_wishlist("UR", "shanks") and GameState.gacha_wishlist_id("UR") == "shanks", "Should set UR wishlist")
	_check(not GameState.set_gacha_wishlist("UR", "zoro"), "Should reject SP hero for UR wishlist")


func _test_weekly_reset_keeps_permanent_progress() -> void:
	GameState.codex_claimed = {"zoro": true}
	GameState.codex_milestones_claimed = {"6": true}
	GameState.arena_milestones_claimed = {"350": true}
	GameState.arena_rank = 120
	GameState.arena_best_rank = 120
	GameState.gacha_wishlist = {"UR": "shanks"}
	GameState.weekly_points = 80
	GameState.exchange_bought = {"ex_wood": 3}
	GameState.weekly_cycle_id = "old"
	GameState.refresh_weekly_cycle()
	_check(GameState.weekly_points == 0 and GameState.exchange_bought.is_empty(), "A new week resets weekly quests and the exchange")
	_check(GameState.codex_claimed.has("zoro") and GameState.codex_milestones_claimed.has("6"), "Codex rewards are paid once, not weekly")
	_check(GameState.arena_rank == 120 and GameState.arena_milestones_claimed.has("350"), "Arena rank and first-time milestones survive the week")
	_check(GameState.gacha_wishlist_id("UR") == "shanks", "The wishlist survives the week")


func _test_attempts_spent_only_on_win() -> void:
	GameState.arena_attempts_used = 0
	for outcome in ["lose", "draw", "win"]:
		_check(GameState.begin_arena_battle(GameState.arena_opponents()[0]), "Arena battle should start")
		_check(GameState.arena_attempts_used == 0, "Starting an arena battle must not spend an attempt")
		GameState.finish_battle(outcome, 3, 4)
	_check(GameState.arena_attempts_used == 1, "Only the arena win spends an attempt")
	GameState.event_boss_date = GameState.today()
	GameState.event_boss_attempts = 0
	for outcome in ["lose", "draw", "win"]:
		GameState.pending_battle = {"mode": "event_boss", "event_boss_id": "boss_buggy"}
		GameState.finish_battle(outcome, 3, 4)
	_check(GameState.event_boss_attempts == 1, "Only the event boss win spends an attempt")
	GameState.event_boss_attempts = EventData.BOSS_DAILY_LIMIT
	_check(not GameState.begin_event_boss("boss_buggy"), "No event boss fight without attempts left")
	GameState.pending_battle = {}


func _test_arena_context() -> void:
	GameState.arena_attempts_used = 0
	GameState.ship_stars = ShipData.TIERS.size()
	GameState.ship_level = int(ShipData.tier(GameState.ship_stars)["max_level"])
	_check(GameState.begin_arena_battle(GameState.arena_opponents()[0]), "Arena battle should start")
	_check(GameState.pending_battle.get("team_a_positions", []) == GameState.team_positions, "Arena must keep the chosen formation")
	_check(GameState.pending_battle.has("enemy_heal_cut") == (float(ShipData.special_totals(GameState.ship_level, GameState.ship_stars).get("enemy_heal", 0.0)) > 0.0), "Arena must apply ship rules")
	GameState.pending_battle = {}


## Id trong dữ liệu sự kiện, đấu trường, lộ trình phải tồn tại: add_item lặng lẽ bỏ qua id lạ.
func _test_references() -> void:
	var entries: Array = []
	for list in [EventData.EVENT_BOSSES, EventData.BOSS_DAILY_MILESTONES, EventData.WEEKLY_QUESTS, EventData.WEEKLY_POINT_MILESTONES, EventData.EXCHANGE_OFFERS, ArenaData.BEST_RANK_MILESTONES, ArenaData.CODEX_MILESTONES, JOURNEY_DATA.MILESTONES]:
		entries.append_array(list)
	for entry in entries:
		for item_id in entry["reward"].get("items", {}):
			_check(GameData.ITEMS.has(item_id), "Unknown reward item %s" % item_id)
	var teams: Array = ArenaData.TEAM_TEMPLATES.duplicate()
	for boss in EventData.EVENT_BOSSES:
		teams.append(boss["enemies"])
		_check(BattleRules.BOSS_RULES.has(boss["boss_rule"]), "Unknown boss rule %s" % boss["boss_rule"])
		_check(boss["weather"] == "" or BattleRules.WEATHERS.has(boss["weather"]), "Unknown weather %s" % boss["weather"])
	for enemies in teams:
		for id in enemies:
			_check(GameData.BASE_STATS.has(id), "Unknown enemy %s" % id)


func _smoke_test_journey_scene() -> void:
	for scene_path in [GameData.SCENE_JOURNEY, GameData.SCENE_ARENA, "res://scenes/settings.tscn", GameData.SCENE_EVENTS, GameData.SCENE_LOG_POSE]:
		var packed := load(scene_path) as PackedScene
		_check(packed != null, "Could not load %s" % scene_path)
		if packed != null:
			var script_ok: bool = (load(scene_path.replace(".tscn", ".gd")) as GDScript).can_instantiate()
			_check(script_ok, "Broken script for %s" % scene_path)
		if packed != null:
			var inst := packed.instantiate()
			add_child(inst)
			await get_tree().process_frame
			inst.queue_free()
			await get_tree().process_frame


## Đổi bậc một nhân vật mà quên danh sách tự chọn SP thì rương SP sẽ tặng sai bậc.
func _test_sp_choice_only_has_sp() -> void:
	for id in GameData.SP_CHOICE_CHEST_IDS:
		_check(GameData.CHARACTER_IDS.has(id), "Danh sách chọn SP có nhân vật không tồn tại: %s" % id)
		_check(GameData.char_tier(id) == "SP", "Danh sách chọn SP có %s bậc %s" % [id, GameData.char_tier(id)])


func _check(condition: bool, message: String) -> void:
	if condition:
		return
	_failures += 1
	push_error(message)
