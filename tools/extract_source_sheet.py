#!/usr/bin/env python3
"""Extract reviewed frame cells from a source sprite sheet into normalized PNG frames.

The source sheet is never modified. A JSON spec defines exact cell rectangles because
generated sheets often have nonuniform row layouts, labels, and partially obscured cells.
Requires Pillow and numpy (same environment as sprite_tools.py).
"""
import argparse
import json
import zipfile
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw


def remove_connected_background(cell: np.ndarray, settings: dict) -> np.ndarray:
    """Make edge-connected pixels matching the sheet backdrop transparent.

    This is a conservative color-key cleanup for opaque generated sheets. It only
    removes pixels connected to the crop border, protecting dark details enclosed
    by the sprite outline. A palette is estimated from the crop border so mild
    background gradients are supported.
    """
    from scipy import ndimage

    rgb = cell[:, :, :3].astype(np.int16)
    h, w = rgb.shape[:2]
    band = max(1, min(int(settings.get("edge_band", 3)), h // 8, w // 8))
    border = np.concatenate((rgb[:band].reshape(-1, 3), rgb[-band:].reshape(-1, 3),
                             rgb[:, :band].reshape(-1, 3), rgb[:, -band:].reshape(-1, 3)))
    # Quantized color histogram yields stable representatives while ignoring a
    # few foreground pixels that happen to touch a crop edge.
    quant = (border // 16).clip(0, 15)
    keys, counts = np.unique(quant, axis=0, return_counts=True)
    order = np.argsort(counts)[::-1][:max(1, int(settings.get("palette_size", 4)))]
    centers = []
    for key in keys[order]:
        cluster = border[np.all(quant == key, axis=1)]
        centers.append(np.median(cluster, axis=0))
    centers = np.asarray(centers, dtype=np.float32)
    delta = rgb[:, :, None, :].astype(np.float32) - centers[None, None, :, :]
    distance = np.sqrt(np.sum(delta * delta, axis=3)).min(axis=2)
    tolerance = float(settings.get("tolerance", 22))
    candidate = distance <= tolerance
    seeds = np.zeros((h, w), dtype=bool)
    seeds[:band, :] = candidate[:band, :]
    seeds[-band:, :] = candidate[-band:, :]
    seeds[:, :band] |= candidate[:, :band]
    seeds[:, -band:] |= candidate[:, -band:]
    connected = ndimage.binary_propagation(seeds, mask=candidate)

    # A narrow feather keeps antialiased backdrop pixels from forming a dark
    # rectangular halo while preserving saturated aura pixels.
    feather = float(settings.get("feather", 9))
    alpha = cell[:, :, 3].astype(np.float32)
    soft = ndimage.binary_propagation(seeds, mask=(distance <= tolerance + feather))
    feather_weight = np.clip((distance - tolerance) / max(feather, 1.0), 0.0, 1.0)
    alpha[connected] = 0
    feather_pixels = soft & ~connected
    alpha[feather_pixels] *= feather_weight[feather_pixels]
    result = cell.copy()
    result[:, :, 3] = np.clip(alpha, 0, 255).astype(np.uint8)
    return result


def extract(spec_path: Path, output_root: Path) -> Path:
    spec = json.loads(spec_path.read_text(encoding="utf-8"))
    source = Path(spec.get("source", spec.get("source_zip", "")))
    if not source.exists():
        raise FileNotFoundError(source)
    canvas_w, canvas_h = map(int, spec.get("canvas", [448, 576]))
    pivot_x, pivot_y = map(int, spec.get("pivot", [224, 389]))
    scale = float(spec.get("scale", 2.15))
    alpha_floor = int(spec.get("alpha_floor", 16))
    bg_settings = spec.get("background_key")
    results = []

    if spec.get("source_member"):
        archive = zipfile.ZipFile(source)
        source_stream = archive.open(spec["source_member"])
    else:
        archive = None
        source_stream = source
    with Image.open(source_stream) as src:
        sheet = np.asarray(src.convert("RGBA"))
        for clip in spec["clips"]:
            name = clip["name"]
            region = clip["grid"]
            x0, y0 = int(region["x"]), int(region["y"])
            cell_w, cell_h = int(region["cell_w"]), int(region["cell_h"])
            indices = clip.get("source_indices", list(range(int(clip["count"]))))
            dest = output_root / spec["character"] / name
            dest.mkdir(parents=True, exist_ok=True)
            contact_frames = []
            for out_idx, source_idx in enumerate(indices, 1):
                row, col = divmod(int(source_idx), int(region["cols"]))
                left = x0 + col * cell_w
                top = y0 + row * cell_h
                right, bottom = left + cell_w, top + cell_h
                cell = sheet[top:bottom, left:right].copy()
                if cell.size == 0 or cell.shape[0] != cell_h or cell.shape[1] != cell_w:
                    raise ValueError(f"{name} source index {source_idx} lies outside the sheet")
                alpha = cell[:, :, 3]
                alpha[alpha < alpha_floor] = 0
                cell[:, :, 3] = alpha
                if bg_settings:
                    cell = remove_connected_background(cell, bg_settings)
                # Remove sheet labels/badges that overlap a frame. Rectangles
                # are defined in coordinates local to the cropped cell and may
                # be keyed per source index.
                erase_regions = clip.get("erase_regions", {})
                regions = erase_regions.get(str(source_idx), erase_regions.get("default", []))
                if regions:
                    erase_alpha = cell[:, :, 3]
                    for rect in regions:
                        ex0, ey0, ex1, ey1 = map(int, rect)
                        erase_alpha[max(0, ey0):min(cell_h, ey1), max(0, ex0):min(cell_w, ex1)] = 0
                    cell[:, :, 3] = erase_alpha
                im = Image.fromarray(cell).convert("RGBA")
                # Optional per-source-frame trim, applied after alpha cleanup.
                trim = clip.get("trim_top", {})
                cut_top = int(trim.get(str(source_idx), trim.get("default", 0)))
                if cut_top:
                    im = im.crop((0, cut_top, im.width, im.height))
                bounds = im.getchannel("A").getbbox()
                if bounds is None:
                    raise ValueError(f"{name} source index {source_idx} is empty after cleanup")
                im = im.crop(bounds)
                width, height = round(im.width * scale), round(im.height * scale)
                im = im.resize((width, height), Image.Resampling.NEAREST)
                frame = Image.new("RGBA", (canvas_w, canvas_h), (0, 0, 0, 0))
                frame.alpha_composite(im, (round(pivot_x - width / 2), pivot_y - height))
                frame.save(dest / f"f{out_idx:02d}.png")
                contact_frames.append(frame)
            results.append((name, contact_frames))
    if archive is not None:
        source_stream.close()
        archive.close()

    # Human-readable checkerboard contact sheet for visual approval.
    thumb_w, thumb_h, cols = 224, 168, 4
    total = sum(len(frames) for _, frames in results)
    rows = (total + cols - 1) // cols
    contact = Image.new("RGB", (cols * thumb_w, rows * thumb_h), (39, 42, 50))
    draw = ImageDraw.Draw(contact)
    idx = 0
    for clip_name, frames in results:
        for frame_idx, frame in enumerate(frames, 1):
            thumb = frame.resize((thumb_w, thumb_h), Image.Resampling.NEAREST)
            bg = Image.new("RGBA", thumb.size, (38, 40, 48, 255))
            bd = ImageDraw.Draw(bg)
            step = 16
            for yy in range(0, thumb_h, step):
                for xx in range(0, thumb_w, step):
                    if (xx // step + yy // step) % 2 == 0:
                        bd.rectangle((xx, yy, xx + step - 1, yy + step - 1), fill=(51, 54, 62, 255))
            bg.alpha_composite(thumb)
            x, y = (idx % cols) * thumb_w, (idx // cols) * thumb_h
            contact.paste(bg.convert("RGB"), (x, y))
            draw.text((x + 5, y + 4), f"{clip_name} f{frame_idx:02d}", fill=(255, 255, 255))
            idx += 1
    contact_path = output_root / spec["character"] / "contact.png"
    contact_path.parent.mkdir(parents=True, exist_ok=True)
    contact.save(contact_path)
    return contact_path


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("spec", type=Path, help="JSON extraction spec")
    parser.add_argument("--output", type=Path, required=True, help="staging output directory")
    args = parser.parse_args()
    print(extract(args.spec, args.output))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
