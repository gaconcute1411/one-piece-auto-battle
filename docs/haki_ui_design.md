# Giao diện gỗ kiểu "Haki: The Lost Treasure" và hệ thống Tàu

Nguồn yêu cầu: `de_xuat_chinh_sua.docx` (kèm 9 ảnh mẫu). Ảnh trong game là tranh vẽ mới, không lấy từ game mẫu.

## Dùng lại giao diện

Mọi thứ nằm trong `scripts/ui/haki_ui.gd`; thẻ nhân vật kéo thả nằm trong `scripts/ui/hero_card.gd`.

| Cần | Gọi |
|---|---|
| Khung màn có tab treo | `HakiUI.screen(self, tabs, resources, on_close)` → trả về vùng nội dung |
| Khung màn có bánh lái và băng tiêu đề | `HakiUI.titled_screen(...)` |
| Nền | `HakiUI.background(self, "menu_wood")`, `"cabin"` |
| Nút | `HakiUI.button(chữ, "green" / "orange" / "red" / "blue" / "purple" / "grey")` |
| Khung | `HakiUI.panel("wood_panel" / "parchment" / "card" / "card_empty")`, `HakiUI.inset()` |
| Chữ | `HakiUI.text()` trên gỗ; trên giấy da truyền màu `INK` / `INK_SOFT` |
| Vật phẩm, trang bị, ngọc | `game_item(id)`, `gear_item(id)`, `gem_item(loại, cấp)` |
| Nhận thưởng | `HakiUI.congrats(self, [{"icon", "name"}])` |

`UIKit.button()` và `UIKit.panel()` đã đổi sang cùng bộ màu, nên các màn chưa viết lại (Cửa hàng, Sự kiện, Chiêu mộ…) vẫn đồng bộ. Nút thấp hơn 34 px giữ kiểu phẳng.

## Ảnh

- `assets/ui/`: khung, nút, tab, băng vải, mũi tên, khung 6 phẩm bậc (`frame_*`). `assets/ui/stats/`: biểu tượng chỉ số.
- `assets/items/`, `assets/fruits/`, `assets/treasures/`, `assets/ships/`, `assets/backgrounds/`.
- Icon mới không vẽ sẵn khung; icon đời đầu có sẵn khung thì liệt kê trong `HakiUI.has_own_frame()`.
- Thêm ảnh: vẽ nhiều món trên một tờ nền hồng tím `#FF00FF`, rồi cắt bằng `tools/slice_asset_sheet.gd`.

## Các màn theo file đề xuất

| Yêu cầu | Nơi làm |
|---|---|
| Bố trận 2×3, Cổ vũ 2×3 | `scenes/formation.gd`, `scenes/support_formation.gd` |
| Lực chiến nằm dưới tên trong tờ truy nã; Đổi mảnh là mục riêng | `scenes/roster.gd` |
| Trang bị: 6 ô + trái ác quỷ + pet, mũi tên theo lực chiến, tab phải | `scenes/equipment.gd` |
| Túi đồ: Túi đồ / Đá / Ngọc, bảng chúc mừng | `scenes/inventory.gd` |
| Tàu | `scenes/ship.gd`, số liệu `scripts/data/ship_data.gd` |

## Tàu

- 15 chỗ thuyền viên, mở sẵn 3. Mỗi chỗ tiếp theo cần đủ cấp tàu và 1 Bản vẽ tàu.
- Thuyền viên góp một phần chỉ số cho cả đội chính, từ 1% (tàu cấp 1) đến 4%. Người của đội chính không lên tàu được.
- Nâng cấp tốn gỗ. Cấp 11, 21, 31… tăng chỉ số mạnh hơn cấp thường.
- Lên sao tốn gỗ và coin: 1★ ATK, 2★ thêm MAG, 3★ thêm DEF, 4★ thêm HP, 5★ mở dòng đặc biệt mỗi 10 cấp.
- Gỗ: hải trình, quét, thử thách, boss, Impel Down. Bản vẽ: boss cuối chương (lần đầu) và mỗi 10 tầng Impel Down.

Các con số của tàu là bản nháp đầu, chưa cân bằng qua chơi thật.
