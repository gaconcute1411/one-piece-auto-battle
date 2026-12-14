# Quy tắc đồ họa idle: lấy Shanks làm mẫu

Ảnh mẫu: `animations/shanks/idle_loop/`. Dùng cho idle mới; kỹ thuật chung của clip kỹ năng vẫn theo `SPRITE_SPEC.md`.

## 1. Lấy gì từ Shanks, không lấy gì

| Lấy | Không lấy |
|---|---|
| Viền tối rõ, khối sáng tối chia mảng, cạnh pixel sắc | Thân gần như đứng yên (Shanks cũng thiếu nhịp thở) |
| Aura lõi tối, viền màu sáng, lưỡi liềm đuôi nhọn | Tông quá tối, dễ chìm trên nền trận |
| Sét ngắn, gãy góc, chỉ xuất hiện 2–3 frame | Aura chạm mép khung |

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

- Aura cháy **từ cơ thể đi lên**: gốc dày ở chân và lưng, lên cao thì xoắn, mảnh và đứt thành tàn.
- Ba lớp: lõi tối, thân màu bão hòa, viền sáng 1–2px. Mỗi lớp 2–3 màu phẳng.
- Mỗi ngọn lửa đi tiếp từ frame trước sang frame sau, không vẽ lại hình mới từng frame.
- Haki Bá Vương: lõi đen, viền đỏ hoặc tím, sét đen viền sáng.
- Cấm: quầng mờ, blur, bloom, chuyển màu mịn, vòng tròn hoàn hảo, bóng kính, vệt cong đều như vector.

## 4. Danh sách làm lại

| Đợt | Nhân vật | Lý do chính |
|---|---|---|
| 1 | Enel, Zoro, Reiju, Ace, Sabo, Teach, Law, Kuma | Hiệu ứng nhựa nặng |
| 2 | Aokiji, Sengoku, Chopper, Mansherry, Boa Hancock, Ivankov, Kizaru, Doflamingo, Vivi, Oden, Magellan | Hiệu ứng trơn nhẹ, thân đứng yên |
| 3 | Akainu, Whitebeard, Rayleigh, Dragon, Jinbei, Buggy, Kaido, Mihawk, Big Mom, Shirahoshi, Garp, Jozu, Marco, Shanks | Chất vẽ ổn, chủ yếu thêm nhịp thở |

Làm thử **Enel** trước, duyệt xong mới làm tiếp.

## 5. Câu lệnh mẫu cho ChatGPT

Đính kèm: `.ai/idle_refs/00_shanks_style_sheet.png` và `.ai/idle_refs/<id>_8frames.png` (đủ 8 frame gốc).
Không chỉ gửi f01: nhiều hiệu ứng đặc trưng chỉ hiện ở f03–f06 (chim điện và quả cầu lớn dần của Enel, quái độc của Magellan, vòng sáng của Sengoku). Trong câu lệnh phải tả từng hiệu ứng đặc trưng theo từng frame và yêu cầu giữ đủ.

```
Image 1 is the STYLE reference (pixel-art rendering and aura technique only).
Image 2 is the CHARACTER reference: keep this exact character, face, outfit, colours, pose and facing direction (right).

Create one 1536x1024 sprite sheet: 4 columns x 2 rows, 8 frames, each cell exactly 384x512, transparent background, no grid lines, no text.
It is a seamless 8-frame idle loop, read left to right, top row first.

BODY - must visibly breathe, not a still image with moving effects:
1 exhaled, shoulders low; 2 chest starts to rise; 3 chest expands, shoulders up; 4 head follows half a beat later, fists tighten;
5 peak inhale, shoulders highest (about 8px above frame 1); 6 starts to exhale; 7 chest sinks, arms lower; 8 almost back to frame 1.
Hips shift weight slightly, knees flex slightly, arms and hands move with the breath, hair and cloth follow one frame late.
Feet stay planted on the same pixels in every frame. Same body size and same face in every frame.

AURA - like the anime, in the same technique as image 1:
<mô tả aura riêng của nhân vật>
It burns upward from the feet and back, thick at the base, twisting, then breaking into sharp embers. Each tongue evolves from the previous frame.
Dark core, saturated mid tone, thin bright rim, flat colour steps. Grows frames 1-5, breaks apart frames 6-8.

PIXEL ART: crisp hard edges, visible pixel clusters, dark outline, limited palette (about 48 colours), no anti-aliasing.
FORBIDDEN: soft glow, blur, bloom, smooth gradients, glossy plastic shading, glass orbs, perfect circles, vector-like swooshes.
Leave at least 12px empty margin inside every cell; nothing may cross into another cell.
```

Aura riêng đợt 1:

| Nhân vật | Mô tả |
|---|---|
| Enel | Jagged blue-white lightning with near-black navy core, forking at hard angles and crawling over the arms and drums |
| Zoro | Near-black purple haki flames behind the body; the two Asura faces formed from that flame, no halo |
| Reiju | Dark magenta poison smoke curling from the hand and feet, butterflies as small crisp sprites |
| Ace | Layered fire, dark red core, orange body, thin yellow rim, rising from arm and back |
| Sabo | Fire curling from the raised hand and feet, with claw-shaped tips |
| Teach | Pitch-black darkness with violet rim swallowing inward on one hand; angular white cracks in the air on the other, no glass bubble |
| Law | Thin broken teal haki wisps with dark core; small angular ROOM sparks, no glowing orb |
| Kuma | Low dark violet pressure waves from the feet; paw shockwave as broken angular arcs, no perfect ring |

## 6. Kiểm tra trước khi nhận

- Đủ 8 frame, không cắt mép, nền trong suốt sạch.
- Chân dao động tối đa 2px. Vai chênh 5–8px giữa f01 và f05.
- Cùng mặt, trang phục, kích cỡ ở cả 8 frame; f08 nối mượt về f01.
- Điểm ảnh bán trong suốt dưới 5%.
- Bản thử để trong `.ai/idle_drafts/<id>/`, chỉ chép vào `animations/` sau khi người dùng duyệt.
