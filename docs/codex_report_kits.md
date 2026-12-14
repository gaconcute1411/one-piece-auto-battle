# Báo cáo thay đổi cho Codex: vai trò, đội hình 6v6 và khung kỹ năng riêng (kit)

Toàn bộ thay đổi kể từ commit `c28d6ae` **chưa được commit**. Tài liệu chi tiết từng bước nằm ở `docs/role_redesign_6v6.md` (mục 6–13).

## 1. Vai trò và đội hình

- `scripts/data/character_data.gd`:
  - `BATTLE_ROLES` gồm vanguard, warrior, assassin, mage, controller, support, healer.
  - `FRONT_ROLES = ["vanguard", "warrior"]`.
  - Trường mới `@export battle_role`; cả 33 file `data/characters/*.tres` đều đã có trường này.
- Đổi vai trò: Big Mom → mage; Buggy và Akainu → assassin. Basic, s2 và ult của hai người này có `pierce`.
- **Hàng trước là ô 3–5, hàng sau là ô 0–2**: `battle.gd` có `static func is_front_slot(slot) = slot >= 3`.
  - Đội 1–3 người đứng ô 0–2, nên không có che chắn.
  - Hàng sau được giảm 20% sát thương (`BACKROW_COVER`) khi hàng trước còn người, trừ đòn có `pierce`.
- `scripts/autoload/game_data.gd`, hàm `auto_formation(ids)`: trả về ô cho từng người.
  - Vai trò hàng trước xếp vào ô [4, 3, 5] theo độ trâu (HP × (1 + DEF/1000)); các vai trò khác xếp vào [1, 0, 2].
  - Đội B và simulator luôn xếp tự động.
  - Đội A dùng vị trí người chơi đã lưu, không có thì xếp tự động.
- `scenes/formation.gd` hiển thị nhãn HÀNG TRƯỚC/HÀNG SAU và tên vai trò dưới mỗi ô.

## 2. Khung kit (logic riêng của từng nhân vật)

- Lớp gốc `scripts/kits/character_kit.gd`.
  - `CharacterKit.for_character(id)` nạp `res://scripts/kits/<id>.gd` nếu có, nếu không thì dùng kit mặc định (không làm gì).
  - Trong battle: `kit(u)`.
- **Kit không giữ trạng thái**: mọi trạng thái lưu trên dict của unit (ví dụ `u["paw_pad"]`, `u["jozu_facets"]`).
- Các móc kit và nơi engine gọi chúng:
  - **Vòng đời:**
    - `setup_unit`: cuối `make_unit`.
    - `on_battle_start`: đầu `apply_start_passives`.
    - `on_round_start`: đầu mỗi hiệp.
    - `on_passive_check`: trong `passive_checks`.
    - `on_turn_end`: trong `end_turn`.
    - `on_death`.
    - `on_shield_layer_end(layer_id, reason, source_uid)`, với reason là `broken`, `expired`, `removed` hoặc `replaced`.
  - **Chỉ số:**
    - `stat_bonus(stat)`: cộng vào % chỉ số trong `get_stat`.
    - `taken_bonus`: cộng vào hệ số sát thương nhận vào trong `deal_damage` và `protector_factor`.
  - **Nhận đòn**, theo đúng thứ tự trong `deal_damage`:
    1. `redirect_damage`: Chặn đòn rồi Hộ vệ.
    2. `modify_ally_incoming` của từng đồng đội còn sống.
    3. `modify_incoming` của mục tiêu.
    4. `apply_damage`.
    5. `after_hit_taken`.
  - **Mất máu:** `before_hp_loss` và `after_hp_loss` (trong `apply_damage`).
  - **Khác:** `on_hit_by` (trong `react_to_hit`) và `on_cast(key, sk, targets)` (cuối `cast`).
- `deal_damage` luôn truyền `opts.stat` ("atk" là vật lý, "mag" là phép).
  - Đòn có `opts.extra` (đòn phụ, phản công) không được tính là hành động tấn công.
  - Phần sát thương nhận thay có `opts.redirected`.
- Theo dõi theo hành động:
  - `action_id`: tăng sau mỗi hành động.
  - `action_targets`: mục tiêu của hành động hiện tại.
  - `action_blocks`: ghi ai đã chặn đòn cho ai.
  - `cast_hit_index`: chỉ số hit hiện tại trong `cast`.
  - Các luật kiểu "một lần cho cả hành động" so sánh với `b.action_id`.

## 3. Khối dùng chung trong battle.gd (mục "KỸ NĂNG RIÊNG (KIT) VÀ GÁNH SÁT THƯƠNG")

- **Khiêu khích:** fx `taunt` kèm `source_uid`. Ép mọi target trong `SINGLE_ENEMY_TARGETS` và `enemy_low_two` đánh vào người khiêu khích.
- **Hộ vệ:** khối kỹ năng `guard`, hoặc gọi `add_guard(protector, ally, g)`.
  - Tùy chọn: `pct`, `per_round`, `pool`, `single_only`, `raw`, `hidden`, `undispellable`.
  - `once_per_action`: một lần kích hoạt che cả hành động trên một mục tiêu.
  - `aoe_pick_lowest`: với đòn nhiều mục tiêu, chỉ che người có tỷ lệ HP thấp nhất.
  - Tổng phần chuyển sang người bảo vệ tối đa `REDIRECT_CAP` = 0,6.
- **Chặn đòn:** khối kỹ năng `block`, áp bằng `apply_block_block`.
  - Tùy chọn: `charges`, `turns`, `single_only` (mặc định true), `raw`, `reduce`.
  - `scope`: `back` hoặc `allies`.
  - `per_round`.
  - `once_per_action`: nhận cả chuỗi hit, chỉ tốn 1 lượt.
  - `no_hard_cc`: không chặn được khi bị choáng, đóng băng, hóa đá hoặc tê liệt.
  - Hiệu ứng `on_hit` của đòn bị chặn áp lên người chặn.
  - Người chặn gục giữa chuỗi hit thì các hit còn lại trả 0, không về lại người được che.
- **Kho tích trữ:** `store`, `store_pct`, `store_cap_pct`, hàm `add_store`.
  - Kỹ năng có `store_bonus: true` chia kho cho số mục tiêu còn sống, cộng vào hit đầu qua `opts.flat_bonus`, rồi đưa kho về 0.
  - Các khóa cũ `release_store` và `store_from_heal` vẫn còn trong engine nhưng hiện không nhân vật nào dùng.
- **Lá Chắn theo lớp:** `add_shield_layer(t, id, amount, turns)`.
  - Lớp tạo trong lượt của chính mình được +1 lượt.
  - Các hàm liên quan: `consume_shield_layers`, `trim_shield_layers` (gọi sau mỗi đoạn code xóa hoặc giảm shield), `tick_shield_layers` (trong `end_turn`).
- **Khóa kỹ năng và hiệu ứng mới:**
  - Target `ally_back`.
  - Target `enemy_high_power`: Công cao nhất theo chỉ số chính, bỏ qua chặn hàng trước nhưng vẫn chịu giảm hàng sau.
  - `bonus_stat.per_hit`: mảng hệ số cộng thêm cho từng hit.
  - Hiệu ứng `energy_down`: dùng `amount`, có `chance`.
  - `opts.flat_bonus` trong `deal_damage`: không nhân chí mạng, vẫn chịu DEF và các hệ số dealt/taken.
- **Tiện ích:**
  - `cleanse_ordered(t, n)`: xóa theo ưu tiên khống chế cứng > câm lặng/hỗn loạn/khiêu khích > giảm hồi phục > DoT > còn lại. Hàm `cleanse` cũ bỏ qua khống chế cứng.
  - `dispel` bỏ qua fx có `undispellable`.
  - `back_row_allies`, `find_unit`, `taunt_source`, `guard_pick`.

## 4. Nhân vật đã nhập bộ kỹ năng mới (chỉ số mặc định, CHƯA cân bằng)

Mỗi nhân vật có kit `scripts/kits/<id>.gd`, và `skills`/`profile` trong `.tres` đã viết lại theo bản thiết kế của người dùng.

| Nhân vật | Điểm chính |
|---|---|
| Kaido | Túy Long 4 tầng theo hành động; hồi sinh dưới 30% HP; S2 tạo Lá Chắn lớp `dragon_scales` và khiêu khích toàn bộ địch trong thời gian Lá Chắn còn (vỡ vì đòn thì phản công); ult tạo lớp `flame_dragon` |
| Sengoku | Fleet Command (+DEF và Kháng cho cả đội); Hộ vệ hàng sau 25% (`once_per_action`, `aoe_pick_lowest`); Đại Phật dưới 35% HP tạo Lá Chắn và xóa toàn bộ debuff; S1 tạo Lá Chắn cho hàng trước; S2 Câm lặng hàng trước |
| Jozu | Giáp Kim Cương 4 tầng (giảm và phản sát thương vật lý, trần 80% DEF mỗi hành động); S1 `enemy_high_power` + khiêu khích; S2 Lá Chắn + Chặn đòn toàn đội (1 lần/hiệp, 2 lần/lần dùng); ult giảm ATK và chí mạng |
| Jinbei | Hải Lưu Bảo Hộ qua `modify_ally_incoming` (hóa giải 30% cho đồng đội dưới 40% HP, 1 lần/hiệp); S1 giảm 20% sát thương mục tiêu gây ra (`dealt`); S2 Lá Chắn cả đội; ult 3 hit có `per_hit` rồi giảm 12% sát thương nhận cho cả đội |
| Kuma | Paw Pad (1 lớp lúc đầu, +1 mỗi 2 lượt, tối đa 3; mỗi lớp triệt 50% một hành động, phần đó vào Pain Bubble, trần 30% HP); S2 thanh tẩy + hồi máu + tích Pain; ult `store_bonus` + `energy_down` 15 |
| Whitebeard | +10% HP tối đa, +15% DEF; ngưỡng 70%/35% cho Ý Chí (+10% ATK mỗi tầng) và một đợt phản chấn; Bất Khuất giữ 1 HP, Lá Chắn 15% và +20 nộ bản thân; S2 tăng hiệu quả sát thương lên Lá Chắn; ult chốt HP/ATK khi bắt đầu, tăng sát thương không trần theo HP đã mất và bỏ qua 20% DEF dưới 35% HP |
| Garp | Giảm 10% sát thương trực tiếp; 20% xuyên DEF và hệ số 1,30 chỉ lên Lá Chắn; Haki Anh Hùng tối đa 1 tầng/hành động; S1 ba đợt + phá buff phòng thủ ưu tiên; S2 chọn mục tiêu Lá Chắn/DEF cao nhất và Phá Thế; Galaxy Impact AOE có mục tiêu chính, chí mạng chắc chắn và cường hóa ở 3 tầng |
| Oden | Boiled Resolve +10% ATK nền, tối đa 5 tầng (+4% ATK và +2 điểm % Crit Damage); basic/ult hồi theo HP thực mất; Enma trả 4% HP không chí tử và đánh 2 hit; S2 đánh mục tiêu trước + đúng ô sau cùng cột; ult chọn HP ratio thấp nhất, đánh shockwave và để lại Scar |

25 nhân vật còn lại vẫn chạy code cũ viết thẳng trong `battle.gd` (các nhánh `if u["id"] == ...`).

**Cập nhật Whitebeard V1.0:** `scripts/kits/whitebeard.gd` và `data/characters/whitebeard.tres` đã được đồng bộ theo thiết kế cuối. `battle.gd` có nhắm mục tiêu có Lá Chắn cao nhất, sát thương Lá Chắn riêng cho Kabutowari, chốt chỉ số Ultimate và bỏ trần/hệ số giảm diện rộng riêng cho Hải Chấn để khớp công thức đã chốt.

**Cập nhật Garp V1.0:** `scripts/kits/garp.gd`, `data/characters/garp.tres` và các móc dùng chung trong `battle.gd` triển khai kit theo `07_Garp_Final_V1.0_Codex_Implementation_Guide.md`. Haki được ghi nhận theo `action_id` và thưởng sau hành động; Lá Chắn được nhân 1,30 riêng khi hấp thụ; Blue Hole và mục tiêu chính Ultimate dùng bộ chọn riêng, vẫn tôn trọng hàng trước/taunt; dispel S1 dùng xác suất kháng hiệu ứng chung và thứ tự ưu tiên buff phòng thủ. UI hiện tầng Haki và nhãn Toàn Lực. Không đổi chỉ số gốc hay asset hoạt ảnh. Đã chạy năm test có sẵn: `combat_power_test`, `formation_slots_test`, `skill_alignment_test`, `battle_simulation_test`, `battle_parity_test`; tất cả pass. Chưa chạy đủ 34 kịch bản acceptance của guide hoặc mô phỏng cân bằng Garp riêng. Lệnh editor scan có cảnh báo thư mục dự án Godot lồng nhau và bỏ qua thư mục con đó; scan vẫn hoàn tất.

**Cập nhật Oden V1.0:** `scripts/kits/oden.gd` và `data/characters/oden.tres` hiện áp dụng `08_Oden_Final_V1.0_Codex_Implementation_Guide.md`: Resolve được ghi theo `action_id` và cộng sau hành động; sát thương/heal dùng HP thực mất, Enma tính cost một lần, Bleed chỉ từ hit 2, S2 khóa đúng cột trước/sau, Ultimate dùng mục tiêu chính HP ratio thấp nhất + đòn phụ và Scar gộp 2 thành phần để cùng hết hạn/được giải. `battle.gd` thêm hook hẹp cho direct HP loss/action end, snapshot chỉ số, và custom DEF/heal penalty; guard transfer không được tính vào Oden lifesteal. Chưa có sprite đòn đánh riêng trong `animations/oden` (chỉ idle), nên không thêm/đoán asset path. Đã chạy Godot editor scan cùng 5 test có sẵn, tất cả pass. Chưa chạy đủ 50 acceptance scenarios của guide hoặc balance report Oden.

## 5. Luật engine cần biết (không ghi trong mô tả kỹ năng)

- **fx cùng chỉ số không cộng dồn:** `fx_sum` chỉ lấy buff mạnh nhất, còn các penalty thì cộng lại.
  - Vì vậy **nội tại cố định phải viết bằng `stat_bonus`/`taken_bonus`, không dùng fx**.
  - Đã áp dụng cho Kaido, Sengoku, Jozu và Jinbei.
- Đòn `enemy_all` khi có từ 5 mục tiêu trở lên: hệ số nhân ×0,48 nếu kỹ năng có `on_hit`/`enemy_fx`, ×0,62 nếu không. Áp vào hệ số kỹ năng, không áp vào `flat_bonus`.
- `skill_mult` sau khi nhân hệ số bậc bị chặn trần: s1 1,5; s2 2,1; ult 4,2. Hệ số bậc: UR 1,22, SP 1,08.
- Tỷ lệ hiệu ứng = clamp(chance + accuracy − effect_res, 0,05, 0,95).
- `add_fx` trên chính mình trong lượt của mình được +1 lượt.
- Mỗi lượt +25 nộ; mỗi lần trúng đòn +10 nộ.

## 6. Kiểm thử và quy trình

- Godot: `/d/Godot/Godot_v4.7.2-stable_win64_console.exe --headless --path . res://tests/<test>.tscn`.
  - Năm test: `combat_power_test`, `formation_slots_test`, `skill_alignment_test`, `battle_simulation_test`, `battle_parity_test` (cần `--fixed-fps 60`).
  - Hiện tại cả 5 đều qua.
- Cân bằng: `tools/balance_report.tscn -- --team-size=6 --no-duel`, ghi ra `tools/reports/`.
- Thử cơ chế riêng bằng script tạm:
  - Tạo `load("res://battle.gd").new()`, đặt `simulating = true`, `instant = true`, `battle_context = {"seed": n}`, gán `team_a_ids`/`team_b_ids`, rồi gọi `build_ui()` và `setup_battle()`.
  - **Không `add_child`**, vì sẽ nhân đôi unit.
- Quy trình người dùng đã chốt:
  1. Người dùng gửi bản thiết kế từng nhân vật (viết cùng ChatGPT).
  2. Nhập đúng cơ chế, mô tả và số mặc định, rồi thử từng quy tắc.
  3. Sau khi nhập xong mới chạy thống kê tỷ lệ thắng.
  4. Sau đó mới cân bằng.
  - Không tự ý chỉnh số.
- Tài liệu gửi ChatGPT: `docs/huong_dan_vai_tro_va_co_che.md`.
