"""Publish a compact preview while keeping text legible on high-resolution frames."""
import hashlib
import io
import json
import sys
from pathlib import Path

from PIL import Image


def publish(source: Path, destination: Path) -> str:
    # The receipt must identify the same bytes the JPEG encoder actually read.
    data = source.read_bytes()
    with Image.open(io.BytesIO(data)) as frame:
        frame.thumbnail((1920, 1440), Image.Resampling.LANCZOS)
        while True:
            for quality in (94, 90, 86, 82, 78):
                output = io.BytesIO()
                frame.save(output, "JPEG", quality=quality, subsampling=0, optimize=True)
                if output.tell() <= 500 * 1024:
                    temporary = destination.with_suffix(".tmp")
                    temporary.write_bytes(output.getvalue())
                    temporary.replace(destination)
                    return hashlib.sha256(data).hexdigest()
            frame.thumbnail((int(frame.width * 0.85), int(frame.height * 0.85)), Image.Resampling.LANCZOS)


if __name__ == "__main__":
    source, preview = map(Path, sys.argv[1:3])
    if len(sys.argv) > 3 and sys.argv[3] not in ("keep", "release"):
        raise ValueError("Expected keep or release")
    raw_hash = publish(source, preview)
    if len(sys.argv) > 3:
        data = preview.read_bytes()
        with Image.open(io.BytesIO(data)) as check:
            check.load()
            if check.format != "JPEG" or not 0 < len(data) <= 500 * 1024:
                raise ValueError("Invalid JPEG preview")
        receipt = {
            "preview": str(preview), "verified": True, "keepRawFrame": sys.argv[3] == "keep",
            "jpegSha256": hashlib.sha256(data).hexdigest(),
            "rawSha256": raw_hash,
        }
        with (source.parent / "capture.json").open("x", encoding="utf-8") as output:
            json.dump(receipt, output, ensure_ascii=False, indent=2)
    else:
        print(preview)
