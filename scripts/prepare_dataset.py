"""
TCGA-LGG Brain MRI Segmentation Dataset Preparation Script.

Fetches 15 distinct patient MRI slices and expert Ground Truth masks directly from
the open-access Hugging Face mirror of the TCGA-LGG dataset (Buda et al., 2019,
Computers in Biology and Medicine, DOI: 10.1016/j.compbiomed.2019.05.002)
using HTTP Range requests on the remote ZIP archive so only the selected
slices are downloaded.

Selection is strictly deterministic and based solely on patient diversity
and Ground Truth tumor area distribution (small, medium, large lesions).
"""

import csv
import io
import os
import struct
import zlib
from pathlib import Path
from typing import Dict, List, Tuple

import numpy as np
import requests
from PIL import Image

HF_ZIP_URL = (
    "https://huggingface.co/datasets/gymprathap/Brain-Tumor-Segmentation/"
    "resolve/main/Brain-Tumor-Segmentation-Dataset.zip"
)
SOURCE_CITATION = (
    "TCGA-LGG Brain MRI (Buda et al., 2019; DOI:10.1016/j.compbiomed.2019.05.002)"
)


class RemoteZipReader:
    """Minimal HTTP-Range ZIP reader using Central Directory metadata."""

    def __init__(self, url: str) -> None:
        self.session = requests.Session()
        head = self.session.head(url, allow_redirects=True, timeout=20)
        head.raise_for_status()
        self.url = head.url
        self.size = int(head.headers["Content-Length"])
        self.entries: Dict[str, Tuple[int, int, int, int]] = {}
        self._load_central_directory()

    def _fetch_range(self, start: int, end: int) -> bytes:
        resp = self.session.get(
            self.url,
            headers={"Range": f"bytes={start}-{end}"},
            timeout=30,
        )
        resp.raise_for_status()
        return resp.content

    def _load_central_directory(self) -> None:
        tail_start = max(0, self.size - 65536)
        tail = self._fetch_range(tail_start, self.size - 1)
        idx = tail.rfind(b"PK\x05\x06")
        if idx < 0:
            raise RuntimeError("ZIP End of Central Directory record not found.")
        eocd = tail[idx : idx + 22]
        _, _, _, _, _, cd_size, cd_offset, _ = struct.unpack("<IHHHHIIH", eocd)
        cd = self._fetch_range(cd_offset, cd_offset + cd_size - 1)
        pos = 0
        while pos < len(cd):
            if cd[pos : pos + 4] != b"PK\x01\x02":
                break
            (
                _,
                _,
                _,
                _,
                comp_method,
                _,
                _,
                _,
                comp_size,
                uncomp_size,
                fn_len,
                ex_len,
                cm_len,
                _,
                _,
                _,
                local_off,
            ) = struct.unpack("<IHHHHHHIIIHHHHHII", cd[pos : pos + 46])
            name = cd[pos + 46 : pos + 46 + fn_len].decode("utf-8", "replace")
            self.entries[name] = (comp_method, comp_size, uncomp_size, local_off)
            pos += 46 + fn_len + ex_len + cm_len

    def read_file(self, name: str) -> bytes:
        comp_method, comp_size, _, local_off = self.entries[name]
        # Fetch local header + compressed payload (+ small margin for extra fields)
        buf = self._fetch_range(local_off, local_off + 256 + comp_size)
        if buf[:4] != b"PK\x03\x04":
            raise RuntimeError(f"Invalid local file header for {name}")
        _, _, _, _, _, _, _, _, _, fn_len, ex_len = struct.unpack(
            "<IHHHHHIIIHH", buf[:30]
        )
        data_start = 30 + fn_len + ex_len
        payload = buf[data_start : data_start + comp_size]
        if len(payload) < comp_size:
            extra = self._fetch_range(
                local_off + data_start + len(payload),
                local_off + data_start + comp_size - 1,
            )
            payload += extra
        if comp_method == 0:
            return payload
        if comp_method == 8:
            return zlib.decompress(payload, -zlib.MAX_WBITS)
        raise RuntimeError(f"Unsupported ZIP compression method: {comp_method}")


def main() -> None:
    proj_root = Path(__file__).resolve().parent.parent
    img_dir = proj_root / "data" / "images"
    mask_dir = proj_root / "data" / "masks"
    img_dir.mkdir(parents=True, exist_ok=True)
    mask_dir.mkdir(parents=True, exist_ok=True)

    print("Reading remote ZIP Central Directory from Hugging Face...")
    zr = RemoteZipReader(HF_ZIP_URL)
    print(f"Found {len(zr.entries)} entries in archive.")

    # Pair image files with their mask files per patient
    patient_candidates: Dict[str, List[Tuple[str, str, int]]] = {}
    for name, (_, comp_size, _, _) in zr.entries.items():
        if not name.endswith("_mask.tif"):
            continue
        img_name = name[: -len("_mask.tif")] + ".tif"
        if img_name not in zr.entries:
            continue
        # Empty 256x256 binary masks deflate to ~175 bytes; non-empty masks are larger
        if comp_size < 450:
            continue
        parts = name.split("/")
        if len(parts) < 3:
            continue
        patient_id = parts[1]
        patient_candidates.setdefault(patient_id, []).append((img_name, name, comp_size))

    print(f"Found {len(patient_candidates)} patients with non-trivial tumor masks.")

    # Pick one candidate slice (median mask comp_size) across evenly spaced patients
    sorted_patients = sorted(patient_candidates.keys())
    step = max(1, len(sorted_patients) // 35)
    sampled_patients = sorted_patients[::step][:35]

    verified_pool = []
    for pid in sampled_patients:
        cands = sorted(patient_candidates[pid], key=lambda x: x[2])
        # Pick the 70th-percentile slice by compressed mask size for a clear lesion slice
        chosen_img, chosen_mask, _ = cands[int(0.7 * (len(cands) - 1))]
        mask_bytes = zr.read_file(chosen_mask)
        mask_pil = Image.open(io.BytesIO(mask_bytes)).convert("L")
        mask_arr = (np.array(mask_pil) > 127).astype(np.uint8)
        ratio = float(mask_arr.mean())
        # Keep realistic tumor slices: 1.5% to 18% of image area, avoiding border-clipped masks
        if 0.015 <= ratio <= 0.18:
            verified_pool.append((pid, chosen_img, chosen_mask, ratio, mask_arr))

    print(f"Verified pool size in [1.5%, 18%] area range: {len(verified_pool)}")
    if len(verified_pool) < 15:
        raise RuntimeError(f"Expected >= 15 valid slices, got {len(verified_pool)}")

    # Sort by GT tumor_pixel_ratio and pick 15 evenly spaced slices across small/medium/large tumors
    verified_pool.sort(key=lambda x: x[3])
    indices = np.linspace(0, len(verified_pool) - 1, 15, dtype=int)
    selected = [verified_pool[i] for i in indices]
    # Re-sort by patient ID for clean presentation
    selected.sort(key=lambda x: x[0])

    manifest_rows = []
    for idx, (pid, img_entry, mask_entry, ratio, mask_arr) in enumerate(selected, start=1):
        case_id = f"mri_{idx:02d}"
        img_out = img_dir / f"{case_id}.png"
        mask_out = mask_dir / f"{case_id}_mask.png"

        img_bytes = zr.read_file(img_entry)
        img_pil = Image.open(io.BytesIO(img_bytes)).convert("RGB")
        img_pil.save(img_out, format="PNG")

        mask_uint8 = (mask_arr * 255).astype(np.uint8)
        Image.fromarray(mask_uint8, mode="L").save(mask_out, format="PNG")

        manifest_rows.append(
            {
                "id": case_id,
                "image_file": f"data/images/{case_id}.png",
                "mask_file": f"data/masks/{case_id}_mask.png",
                "source_dataset": SOURCE_CITATION,
                "patient_id": pid,
                "original_file": os.path.basename(img_entry),
                "tumor_pixel_ratio": f"{ratio:.6f}",
            }
        )
        print(
            f"Saved {case_id}: {pid} | {os.path.basename(img_entry)} | "
            f"size={img_pil.size} | GT_ratio={ratio*100:.2f}%"
        )

    manifest_path = proj_root / "data" / "manifest.csv"
    with open(manifest_path, "w", newline="", encoding="utf-8") as f:
        writer = csv.DictWriter(
            f,
            fieldnames=[
                "id",
                "image_file",
                "mask_file",
                "source_dataset",
                "patient_id",
                "original_file",
                "tumor_pixel_ratio",
            ],
        )
        writer.writeheader()
        writer.writerows(manifest_rows)

    print(f"\nDataset preparation complete! Manifest saved to {manifest_path}")


if __name__ == "__main__":
    main()
