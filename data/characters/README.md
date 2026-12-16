# Dữ liệu nhân vật

Mỗi nhân vật là **một file** `<id>.tres` trong thư mục này. Đây là nơi duy nhất chứa
dữ liệu của nhân vật; `GameData`, `battle.gd` và các màn hình đều đọc từ đây.

| Nhóm | Trường | Ý nghĩa |
|---|---|---|
| Thông tin | `display_name`, `tier` (UR/SP/SSR), `tier_variant` (ví dụ "Tier 2", có thể để trống), `role`, `cp_role` (Tank/DPS/Healer) | Hiển thị, gacha, công thức lực chiến |
| Chỉ số gốc | `hp`, `atk`, `mag`, `def`, `spd`, `crit`, `crit_dmg`, `accuracy`, `evasion`, `effect_res` | Chỉ số cấp 1, chưa tính trang bị/sao/cấp |
| Trong trận | `battle_color`, `faces_right`, `pixel`, `art_scale` | Màu hiệu ứng, hướng nhìn, tỉ lệ kích thước hình |
| Kỹ năng | `skills` = `basic`, `s1`, `s2`, `ult` | Hệ số sát thương, hồi chiêu, hiệu ứng mà trận đấu dùng |
| Mô tả | `profile` = `passive`, `basic`, `s1`, `s2`, `ult` | Chữ hiển thị ở màn hình nhân vật |

## Sửa chỉ số hoặc kỹ năng

- **Trong Godot:** bấm đúp file `.tres`, sửa trong Inspector, rồi `Ctrl+S`.
- **Bằng trình soạn thảo:** mở file như văn bản. Giữ đúng kiểu số: `2` là số nguyên
  (hồi chiêu, số lượt), `2.0` hoặc `0.75` là số thực (hệ số, tỉ lệ).

Nhớ sửa cả phần `profile` nếu con số trong mô tả thay đổi.

## Thêm nhân vật mới

1. Nhân bản một file có sẵn (ví dụ `zoro.tres`) thành `<id_moi>.tres`.
2. Đổi `id` trong file thành `<id_moi>` và sửa các trường còn lại.
3. Thêm `<id_moi>` vào `CHARACTER_IDS` trong `scripts/autoload/game_data.gd`.
   Nhân vật viết theo khung cơ chế mới thì đặt `new_rules = true`, kit nằm ở `scripts/kits/<id_moi>.gd`.
4. Thêm hoạt ảnh trong `animations/<id_moi>/` (xem `README_ANIMATIONS.md`).
   và khai báo chiều cao thân trong `BODY_REFERENCE_PX` (`scripts/character_animations.gd`).
5. Chạy test: `godot --headless --path . res://tests/skill_alignment_test.tscn`.
   Test sẽ báo lỗi nếu file thiếu tên, kỹ năng, hồi chiêu hay mô tả.

Khi game khởi động, mọi lỗi dữ liệu cũng được in ra bảng Output của Godot với
dòng `Dữ liệu nhân vật lỗi: ...`.
