#!/usr/bin/env python3
"""Normalize 4x2 idle sheets from one_piece_idle_spritesheets.zip.

Frames are cropped left-to-right, top row first, cleaned only at connected
sheet-background pixels, then bottom/center aligned on the game's common canvas.
The source archive is not modified. `--output-root` supports QA staging before
copying the generated character folders into `animations/`.
"""
from __future__ import annotations

import argparse
import json
import math
import zipfile
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage


SHEET_TO_ID = {
    "rayleigh": "rayleigh", "mihawk": "mihawk", "garp": "garp",
    "whitebeard": "whitebeard", "akainu": "akainu", "aokiji": "aokiji",
    "kizaru": "kizaru", "dragon": "dragon", "big_mom": "big_mom",
    "buggy": "buggy", "sengoku": "sengoku", "blackbeard": "teach",
    "marco": "marco", "zoro_ashura": "zoro", "ace": "ace",
    "chopper": "chopper", "doflamingo": "doflamingo", "enel": "enel",
    "jinbei": "jinbei", "jozu": "jozu", "kaido": "kaido", "kuma": "kuma",
    "law": "law", "magellan": "magellan", "reiju": "reiju", "sabo": "sabo",
    "shirahoshi": "shirahoshi", "boa_hancock": "boa_hancock",
    "mansherry": "mansherry", "ivankov": "ivankov", "vivi": "vivi",
    "oden": "oden",
}

WHITE_BG_IDS = {"garp", "marco", "jozu"}
CANVAS = (448, 576)
PIVOT = (224, 520)
ALPHA_FLOOR = 16


def remove_connected_background(cell: np.ndarray) -> np.ndarray:
    """Conservatively key white sheet backgrounds without erasing inner whites."""
    rgb = cell[:, :, :3].astype(np.int16)
    h, w = rgb.shape[:2]
    band = max(1, min(3, h // 8, w // 8))
    border = np.concatenate((rgb[:band].reshape(-1, 3), rgb[-band:].reshape(-1, 3),
                             rgb[:, :band].reshape(-1, 3), rgb[:, -band:].reshape(-1, 3)))
    near_white = np.all(border >= 218, axis=1)
    if not np.any(near_white):
        return cell
    white = np.median(border[near_white], axis=0)
    distance = np.sqrt(np.sum((rgb.astype(np.float32) - white[None, None, :]) ** 2, axis=2))
    candidate = distance <= 34.0
    seeds = np.zeros((h, w), dtype=bool)
    seeds[:band, :] = candidate[:band, :]
    seeds[-band:, :] = candidate[-band:, :]
    seeds[:, :band] |= candidate[:, :band]
    seeds[:, -band:] |= candidate[:, -band:]
    connected = ndimage.binary_propagation(seeds, mask=candidate)
    soft = ndimage.binary_propagation(seeds, mask=(distance <= 46.0))
    alpha = cell[:, :, 3].astype(np.float32)
    alpha[connected] = 0
    fringe = soft & ~connected
    alpha[fringe] *= np.clip((distance[fringe] - 34.0) / 12.0, 0.0, 1.0)
    result = cell.copy()
    result[:, :, 3] = np.clip(alpha, 0, 255).astype(np.uint8)
    return result


def grid_bounds(size: int, cells: int) -> list[int]:
    return [round(i * size / cells) for i in range(cells + 1)]


def extract_sheet(name: str, data: bytes) -> tuple[str, list[Image.Image], float, tuple[float, float]]:
    character_id = SHEET_TO_ID[name]
    with Image.open(data_stream(data)) as source:
        sheet = np.asarray(source.convert("RGBA"))
    xs, ys = grid_bounds(sheet.shape[1], 4), grid_bounds(sheet.shape[0], 2)
    raw_frames: list[Image.Image] = []
    boxes: list[tuple[int, int, int, int]] = []
    for row in range(2):
        for col in range(4):
            cell = sheet[ys[row]:ys[row + 1], xs[col]:xs[col + 1]].copy()
            alpha = cell[:, :, 3]
            alpha[alpha < ALPHA_FLOOR] = 0
            cell[:, :, 3] = alpha
            if character_id in WHITE_BG_IDS:
                cell = remove_connected_background(cell)
            frame = Image.fromarray(cell, "RGBA")
            bounds = frame.getchannel("A").getbbox()
            if bounds is None:
                raise ValueError(f"{name}: empty frame {row * 4 + col + 1}")
            # Keep the full sheet cell. Per-frame trimming and centering makes
            # the body drift whenever the aura changes its outer silhouette.
            raw_frames.append(frame)
            boxes.append(bounds)

    median_h = float(np.median([box[3] - box[1] for box in boxes]))
    median_w = float(np.median([box[2] - box[0] for box in boxes]))
    fit_scale = min(1.0, (CANVAS[0] - 16) / median_w, (PIVOT[1] - 6) / median_h)
    # Use one anchor for all eight frames. The median alpha bounds define the
    # shared center/ground point without following aura growth frame by frame.
    anchor_x = float(np.median([(box[0] + box[2]) * 0.5 for box in boxes]))
    anchor_y = float(np.median([box[3] for box in boxes]))
    place_x = round(PIVOT[0] - anchor_x * fit_scale)
    place_y = round(PIVOT[1] - anchor_y * fit_scale)
    normalized: list[Image.Image] = []
    heights: list[int] = []
    for index, im in enumerate(raw_frames):
        w, h = max(1, round(im.width * fit_scale)), max(1, round(im.height * fit_scale))
        if (w, h) != im.size:
            im = im.resize((w, h), Image.Resampling.NEAREST)
        frame = Image.new("RGBA", CANVAS, (0, 0, 0, 0))
        frame.alpha_composite(im, (place_x, place_y))
        normalized.append(frame)
        heights.append(round((boxes[index][3] - boxes[index][1]) * fit_scale))
    return character_id, normalized, float(np.median(heights)), (anchor_x, anchor_y)


def data_stream(data: bytes):
    from io import BytesIO
    return BytesIO(data)


def save_folder(output: Path, character_id: str, frames: list[Image.Image], body_height: float,
                source_anchor: tuple[float, float]) -> None:
    frame_dir = output / character_id / "idle_loop"
    frame_dir.mkdir(parents=True, exist_ok=True)
    for index, frame in enumerate(frames, 1):
        frame.save(frame_dir / f"f{index:02d}.png", optimize=True)
    (output / character_id / "idle_import.json").write_text(json.dumps({
        "source": "one_piece_idle_spritesheets.zip",
        "frames": 8, "order": "left-to-right, top row then bottom row",
        "canvas": list(CANVAS), "pivot": list(PIVOT),
        "median_visible_height_px": round(body_height, 2),
        "alignment": "shared per-character anchor; no per-frame alpha-bounds recentering",
        "source_cell_anchor_px": [round(source_anchor[0], 2), round(source_anchor[1], 2)],
        "output_anchor_px": list(PIVOT),
    }, indent=2), encoding="utf-8")


def write_contact(output: Path, results: list[tuple[str, list[Image.Image]]]) -> Path:
    cell_w, cell_h = 160, 220
    cols = 8
    rows = math.ceil(len(results) * 8 / cols)
    sheet = Image.new("RGB", (cols * cell_w, rows * cell_h), (39, 42, 50))
    draw = ImageDraw.Draw(sheet)
    for char_idx, (name, frames) in enumerate(results):
        for frame_idx, frame in enumerate(frames):
            x, y = (char_idx * 8 + frame_idx) % cols * cell_w, (char_idx * 8 + frame_idx) // cols * cell_h
            thumb = frame.resize((cell_w - 8, cell_h - 26), Image.Resampling.NEAREST)
            bg = Image.new("RGBA", thumb.size, (39, 42, 50, 255))
            checker = ImageDraw.Draw(bg)
            step = 12
            for yy in range(0, thumb.height, step):
                for xx in range(0, thumb.width, step):
                    if (xx // step + yy // step) % 2 == 0:
                        checker.rectangle((xx, yy, xx + step - 1, yy + step - 1), fill=(54, 57, 65, 255))
            bg.alpha_composite(thumb)
            sheet.paste(bg.convert("RGB"), (x + 4, y + 20))
            draw.text((x + 3, y + 3), f"{name} F{frame_idx + 1}", fill="white")
    dest = output / "idle_contact.jpg"
    sheet.save(dest, quality=88)
    return dest


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("archive", type=Path)
    parser.add_argument("--output-root", required=True, type=Path)
    args = parser.parse_args()
    args.output_root.mkdir(parents=True, exist_ok=True)
    results = []
    scales: dict[str, float] = {}
    anchors: dict[str, dict] = {}
    with zipfile.ZipFile(args.archive) as archive:
        for member in archive.namelist():
            if not member.lower().endswith(".png"):
                continue
            name = Path(member).stem.lower()
            if name not in SHEET_TO_ID:
                print(f"SKIP unmapped sheet: {name}")
                continue
            character_id, frames, body_height, source_anchor = extract_sheet(name, archive.read(member))
            save_folder(args.output_root, character_id, frames, body_height, source_anchor)
            results.append((character_id, frames))
            scales[character_id] = round(body_height, 2)
            anchors[character_id] = {
                "source_cell_anchor_px": [round(source_anchor[0], 2), round(source_anchor[1], 2)],
                "output_anchor_px": list(PIVOT),
                "median_body_height_px": round(body_height, 2),
            }
            print(f"{character_id}: 8 frames, median visible height {body_height:.1f}px")
    contact = write_contact(args.output_root, results)
    (args.output_root / "import_report.json").write_text(json.dumps({
        "archive": str(args.archive), "characters": scales, "anchors": anchors,
        "missing_sheets": ["shanks"], "contact_sheet": str(contact),
    }, indent=2), encoding="utf-8")
    print(f"Contact: {contact}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
