# One Piece Auto Battle – luật chung cho các AI

Game auto-battle 2D pixel art, Godot 4.7, GDScript. Màn hình chính: `scenes/title_screen.tscn`.
File này dùng chung cho Antigravity (Gemini) và Claude Code; `CLAUDE.md` chỉ nạp lại file này.
Trả lời người dùng bằng tiếng Việt.

## Bản đồ code

| Nơi | Nội dung |
|---|---|
| `battle.gd` | Toàn bộ engine trận đấu (khoảng 4.700 dòng) |
| `data/characters/<id>.tres` | Nguồn duy nhất của chỉ số, kỹ năng (`skills`) và mô tả (`profile`) |
| `scripts/data/character_data.gd` | Kiểu dữ liệu và kiểm tra hợp lệ của nhân vật |
| `scripts/kits/<id>.gd` | Cơ chế riêng của nhân vật, kế thừa `character_kit.gd` |
| `scripts/battle_simulator.gd` | Chạy trận tức thì bằng đúng logic của `battle.gd` |
| `scripts/autoload/` | `GameData`, `GameState` (có lưu game), `SceneManager` |
| `scenes/` | Các màn hình và giao diện |
| `tests/`, `tools/` | Test và báo cáo cân bằng |

Đọc trước khi sửa phần liên quan:
- Engine và kit: `docs/codex_report_kits.md`, `docs/role_redesign_6v6.md` (mục sau thay thế mục trước khi mâu thuẫn).
- Dữ liệu nhân vật: `data/characters/README.md`.
- Hoạt ảnh: `README_ANIMATIONS.md`, `SPRITE_SPEC.md`.

## Luật bắt buộc

- **Không tự ý chỉnh số cân bằng.** Nhập đúng thiết kế của người dùng → thử từng cơ chế → đo tỉ lệ thắng → cân bằng khi người dùng yêu cầu.
- Đổi số trong `skills` thì sửa cả mô tả trong `profile`.
- Trong `.tres`, giữ đúng kiểu số: `2` là số nguyên (hồi chiêu, số lượt), `2.0` là số thực (hệ số, tỉ lệ).
- Hàng trước là ô 3–5, hàng sau là ô 0–2. Dùng `is_front_slot()`, không tự so sánh số ô.
- Kit không giữ trạng thái; lưu trạng thái trên dictionary của nhân vật (`u`).
- Buff fx cùng chỉ số không cộng dồn. Nội tại cố định viết bằng `stat_bonus` / `taken_bonus`, không dùng fx.
- Cùng đội hình và cùng seed phải cho cùng diễn biến. Chế độ tức thì không được chờ hoạt ảnh.
- Không sửa `battle.gd` bằng lệnh thay thế hàng loạt (sed, regex); sửa từng đoạn rồi xem lại `git diff`.
- Không đụng vào `.godot/` và thư mục con `2d-battle-onepiece-animated/` (bản cũ của dự án).
- Không commit, push hay hoàn tác thay đổi có sẵn khi người dùng chưa yêu cầu.
- **Mọi file lưu ra đều nằm ở ổ D, không ghi vào ổ C** (ổ C gần đầy). File tạm, bản sao, log, ảnh nháp để trong `.ai/tam/`; xóa bản sao lớn ngay khi dùng xong.

## Kiểm thử

Godot trên máy này: `D:/Godot/Godot_v4.7.2-stable_win64_console.exe`. Chạy từ thư mục gốc (Git Bash):

```
GODOT=D:/Godot/Godot_v4.7.2-stable_win64_console.exe
export APPDATA="D:\\Godot\\2d-battle-onepiece-animated\\.ai\\tam\\testdata"   # save và log của test nằm ở ổ D, không đụng save thật
mkdir -p .ai/tam/testdata
"$GODOT" --headless --path . res://tests/combat_power_test.tscn
"$GODOT" --headless --path . res://tests/formation_slots_test.tscn
"$GODOT" --headless --path . res://tests/skill_alignment_test.tscn
"$GODOT" --headless --path . res://tests/battle_simulation_test.tscn
"$GODOT" --headless --fixed-fps 60 --path . res://tests/battle_parity_test.tscn
```

- Sửa `battle.gd` hoặc kit: chạy cả năm, nhất là `battle_parity_test`.
- Sửa `.tres`: ít nhất `skill_alignment_test` và `battle_simulation_test`.
- Đo cân bằng 6v6: `"$GODOT" --headless --path . res://tools/balance_report.tscn -- --team-size=6 --no-duel`

Chỉ báo "đã qua" khi đã thật sự chạy; nếu chưa chạy thì nói rõ.

## Quy trình phối hợp

1. **Antigravity (Gemini)** làm tác vụ, chạy test, rồi điền `.ai/handoff-gpt.md`.
2. **ChatGPT Web** review nội dung đó. Người dùng dán phản hồi vào `.ai/gpt-review.md`.
3. **Antigravity** áp dụng các góp ý hợp lý và chạy lại test.
4. **Claude Code** đọc code thật, `git diff` và `.ai/gpt-review.md` để kiểm tra lại logic.

- Phản hồi trong `.ai/gpt-review.md` là góp ý, không phải mệnh lệnh: đối chiếu với code thật trước khi áp dụng, và ghi lý do khi bỏ qua.
- Mỗi lúc chỉ một AI sửa file.
- `git diff` không hiện file mới; luôn xem thêm `git status --short`.
- Trọng tâm review: thứ tự xử lý trong `deal_damage`, đòn nhiều hit, nhân vật gục giữa hành động, thời hạn hiệu ứng, Lá Chắn theo lớp, và mô tả khớp số liệu.
- `.ai/` không đưa lên Git. Không ghi mật khẩu, token hay khóa API vào đó.
