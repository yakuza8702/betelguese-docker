#!/usr/bin/env python3
"""Apply v0.8.0-only manifest fixes to the Betelgeuse user CLI.

Later releases are left untouched; upstream is expected to ship a corrected
download manifest. The fixes preserve all upstream SHA-256 verification.
"""

from pathlib import Path
import sys


path = Path(sys.argv[1] if len(sys.argv) > 1 else "/opt/betelgeuse/bin/betelgeuse")
tag = sys.argv[2] if len(sys.argv) > 2 else "unknown"

if tag != "v0.8.0":
    print(f"skipping v0.8.0 manifest patch for {tag}")
    raise SystemExit(0)

text = path.read_text()

replacements = [
    (
        '("tokenizer.json", 26178626,',
        '("tokenizer.json", 26178678,',
    ),
    (
        'url = f"{HF}/{MODEL_REPO}/resolve/main/{name}?download=true"',
        'remote_name = "tiktoken/tokenizer.model" if name == "tokenizer.model" else name\n'
        '        url = f"{HF}/{MODEL_REPO}/resolve/c9d028302cd0f035fdf8e7e91f089a4ce94d2195/{remote_name}?download=true"',
    ),
    (
        'url = f"{HF}/{ORACLE_REPO}/resolve/main/{name}?download=true"',
        'url = f"{HF}/{ORACLE_REPO}/resolve/30d4780986bd11e4e7b9be7026b60e01f41acced/{name}?download=true"',
    ),
]

for old, new in replacements:
    if old in text:
        text = text.replace(old, new, 1)
    elif new not in text:
        raise SystemExit(f"v0.8.0 manifest pattern not found: {old!r}")

path.write_text(text)
print("applied v0.8.0 manifest fixes")
