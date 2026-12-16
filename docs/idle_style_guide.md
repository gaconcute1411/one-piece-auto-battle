# Quy tắc đồ họa idle: giữ hiệu ứng gốc, thêm nhịp thở

Áp dụng cho idle mới; kỹ thuật chung của clip kỹ năng vẫn theo `SPRITE_SPEC.md`.

## 1. Nguyên tắc

Người dùng đã bác bản lấy aura Shanks làm mẫu: hiệu ứng không còn giống bản gốc về màu, hình aura và độ lớn dần.

| Giữ nguyên từ idle gốc | Chỉ đổi |
|---|---|
| Hình, số lượng, vị trí, kích thước từng hiệu ứng | Thân có nhịp thở |
| Màu và độ sáng của aura | Nét pixel gọn hơn, 4–5 mảng màu phẳng |
| Mức lớn dần rồi tan của từng frame | |

Không gửi ảnh Shanks làm mẫu cho nhân vật khác: ChatGPT sẽ kéo aura về tông tối.

## 2. Nhịp 8 frame (6 fps, lặp liền mạch)

Đo trên bộ hiện tại: đầu và ngực của đa số nhân vật chỉ xê dịch 0–2px qua cả 8 frame, nên nhìn như ảnh tĩnh có aura chạy phía sau.

| Frame | Thân | Tay, vũ khí | Tóc, áo choàng | Aura |
|---|---|---|---|---|
| f01 | Thở ra hết, vai thấp | Thả lỏng | Rũ | Nhỏ |
| f02 | Ngực bắt đầu nở | Nhích lên 1–2px | Bắt đầu đưa ra sau | Nhen lên từ chân |
| f03 | Ngực nở, vai lên 3–4px | Khuỷu mở nhẹ | Bay ra | Dâng tới hông |
| f04 | Vai lên 5–6px, đầu lên theo, trễ nửa nhịp | Siết nắm tay | Bay rộng | Dâng tới vai |
| f05 | Đỉnh hít vào, vai cao nhất 6–8px | Siết chặt nhất | Rộng nhất | Lớn nhất, có sét |
| f06 | Bắt đầu thở ra | Nới ra | Trễ 1 frame, vẫn bay | Đỉnh tách thành mảnh |
| f07 | Ngực xẹp, vai xuống | Hạ xuống | Rơi về | Tan dần phía trên |
| f08 | Gần giống f01 | Về chỗ | Gần về chỗ | Còn vài tàn |

- Bàn chân đứng yên tuyệt đối. Gối nhún 1–2px, hông chuyển trọng tâm 1–3px.
- Các phần chuyển động lệch nhịp nhau: hông → ngực → vai → đầu → tay → tóc và vải.
- Không đổi kích cỡ cơ thể, khuôn mặt, trang phục giữa các frame.

## 3. Aura / Haki

- Aura của bản gốc là chuẩn, kể cả khi có quả cầu, vòng sáng hay vệt gió cong.
- Đo trước khi vẽ: màu chính của aura và diện tích aura từng frame so với f05, rồi ghi số vào câu lệnh.
- Frame sau lớn hơn frame trước một chút tới f05, rồi tan dần. Không frame nào nhảy vọt.

Mức aura đo được (phần trăm so với f05):

| Nhân vật | f01 | f02 | f03 | f04 | f05 | f06 | f07 | f08 |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Zoro | 43 | 63 | 78 | 91 | 100 | 74 | 55 | 45 |
| Ace | 23 | 37 | 58 | 82 | 100 | 62 | 35 | 22 |
| Sabo | 33 | 42 | 55 | 76 | 100 | 64 | 47 | 37 |
| Reiju | 45 | 54 | 60 | 80 | 100 | 64 | 53 | 47 |
| Teach | 48 | 55 | 67 | 83 | 100 | 80 | 61 | 50 |
| Law | 38 | 46 | 57 | 71 | 100 | 61 | 44 | 37 |
| Kuma | 41 | 51 | 60 | 80 | 100 | 61 | 46 | 41 |
| Aokiji | 34 | 40 | 55 | 76 | 100 | 61 | 38 | 34 |
| Sengoku | 35 | 43 | 58 | 80 | 100 | 64 | 46 | 34 |
| Chopper | 33 | 43 | 52 | 76 | 100 | 67 | 42 | 30 |
| Mansherry | 42 | 52 | 65 | 86 | 100 | 65 | 52 | 42 |
| Boa Hancock | 33 | 43 | 58 | 85 | 100 | 67 | 42 | 33 |
| Ivankov | 20 | 30 | 45 | 65 | 100 | 50 | 33 | 22 |
| Kizaru | 38 | 41 | 53 | 74 | 100 | 60 | 41 | 40 |
| Doflamingo | 35 | 42 | 54 | 75 | 100 | 64 | 46 | 35 |
| Vivi | 35 | 44 | 60 | 93 | 100 | 54 | 40 | 30 |
| Oden | 34 | 46 | 58 | 84 | 100 | 65 | 47 | 35 |
| Magellan | 18 | 25 | 53 | 82 | 100 | 53 | 23 | 17 |

## 4. Danh sách làm lại

| Đợt | Nhân vật | Lý do chính |
|---|---|---|
| 1 | Enel, Zoro, Reiju, Ace, Sabo, Teach, Law, Kuma | Hiệu ứng nhựa nặng |
| 2 | Aokiji, Sengoku, Chopper, Mansherry, Boa Hancock, Ivankov, Kizaru, Doflamingo, Vivi, Oden, Magellan | Hiệu ứng trơn nhẹ, thân đứng yên |
| 3 | Akainu, Whitebeard, Rayleigh, Dragon, Jinbei, Buggy, Kaido, Mihawk, Big Mom, Shirahoshi, Garp, Jozu, Marco, Shanks | Chất vẽ ổn, chủ yếu thêm nhịp thở |

Đợt 1 và đợt 2 đã xong và đã thay vào game (2026-12-14). Tiếp theo là đợt 3.

## 5. Câu lệnh mẫu cho ChatGPT

Mở cuộc trò chuyện mới, chỉ đính kèm `.ai/idle_refs/<id>_goc.png`: 8 frame gốc xếp 4×2 trên khổ 1536×1024.

```
Faithful EDIT of the attached 4x2 sprite sheet (1536x1024, 8 frames, each cell 384x512). Use it as a tracing guide: same character, face, outfit, pose, size and position in every cell.

KEEP ALL EFFECTS EXACTLY as in the attachment: same shapes, number, places, size and COLOURS.
<kể từng hiệu ứng: hình dạng, vị trí, xuất hiện ở frame nào>
Colour samples from the original: <mã màu đo được>. Keep it this bright.

SMOOTH GROWTH, copy the attachment: effect amount compared to frame 5 is f1 .. percent, f2 .., f3 .., f4 .., f5 100, f6 .., f7 .., f8 ...
Every effect grows a little longer and wider from one frame to the next, then breaks apart.

ONLY TWO CHANGES:
1) breathing: chest, shoulders and head rise 0,2,4,6,8,6,4,2 px in frames 1-8; feet stay on the same pixels.
2) cleaner crisp pixel rendering with 4-5 flat colour steps.

Real transparent background, no grid lines, no text, nothing crosses into another cell.
```

Màu lệch thì sửa tiếp trong cùng cuộc trò chuyện: yêu cầu giữ nguyên hình, chỉ đổi màu, kèm mã màu cho từng frame.

## 6. Kiểm tra trước khi nhận

- Đủ 8 frame, không cắt mép, nền trong suốt sạch.
- Đặt cạnh bản gốc: aura cùng hình, cùng màu, cùng chỗ, cùng mức lớn dần ở từng frame.
- Chân dao động tối đa 2px. Vai chênh 5–8px giữa f01 và f05.
- Cùng mặt, trang phục, kích cỡ ở cả 8 frame; f08 nối mượt về f01.
- Điểm ảnh bán trong suốt dưới 5%.
- Bản thử để trong `.ai/idle_drafts/<id>/`, chỉ chép vào `animations/` sau khi người dùng duyệt.

## 7. Sau khi tải ảnh về

ChatGPT thường vẽ nhịp thở không đều và làm lệch màu nhẹ, nên luôn đo lại:

1. So từng frame với f01 theo dải ngang để biết thân đã nhô bao nhiêu, rồi căn về 0, 3, 6, 9, 10, 8, 5, 2px. Chân giữ nguyên.
2. Đưa về khung 448×576 với tỉ lệ khoảng 1,125, khớp vị trí chân của idle cũ.
3. So màu trung bình của aura với bản gốc; lệch thì chỉnh riêng vùng aura.
4. Cắt alpha cứng, gom về 128 màu, làm GIF cũ/mới cho người dùng duyệt.

Script đã dùng cho đợt 2: `.ai/idle_drafts/xu_ly_dot2.ps1` (đọc số đo từ `reg_w2.txt`, `reg_ch.txt`). Khung cũ của mỗi nhân vật nằm trong `.ai/idle_drafts/<id>/khung_cu/`.
