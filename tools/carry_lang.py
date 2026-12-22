#!/usr/bin/env python3
"""Carry the jar's non-English translations into assets/extradisks/lang/.

The jar ships 13 lang files: `en_us` and 12 translations. The port's own
`en_us` is curated for the families it carries, so only the 12 translations
are carried here, byte for byte from the jar - they are inert resource
content the game overlays on `en_us` when a player selects that locale.

    python3 tools/carry_lang.py            # write the 12 files
    python3 tools/carry_lang.py --check    # verify the tree matches the jar

The jar defaults to ../_shared/licence-cache/ExtraDisks-1.21.1-4.0.15.jar
relative to the port; pass --jar PATH to read another copy. The jar is
evidence and is never packed, so --check runs where the jar exists (the
campaign tree), not on a hosted runner.
"""
from __future__ import annotations

import argparse
import json
import sys
import zipfile
from pathlib import Path

PORT = Path(__file__).resolve().parents[1]
DEFAULT_JAR = PORT.parent / "_shared/licence-cache/ExtraDisks-1.21.1-4.0.15.jar"
LANG_DIR = PORT / "assets/extradisks/lang"
# The translations the jar ships beside en_us.
CODES = ("de_de", "es_es", "fr_fr", "ja_jp", "ko_kr", "nl_nl",
         "pl_pl", "pt_br", "ru_ru", "tr_tr", "zh_cn", "zh_tw")


def carried(jar: Path) -> dict[str, bytes]:
    """(file name, exact bytes) for every translation in the jar."""
    out: dict[str, bytes] = {}
    with zipfile.ZipFile(jar) as archive:
        for code in CODES:
            entry = f"assets/extradisks/lang/{code}.json"
            raw = archive.read(entry)
            parsed = json.loads(raw)
            if not isinstance(parsed, dict):
                raise SystemExit(f"{entry}: not a JSON object")
            out[f"{code}.json"] = raw
    return out


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[1])
    parser.add_argument("--jar", type=Path, default=DEFAULT_JAR)
    parser.add_argument("--check", action="store_true",
                        help="verify the carried files are the jar's bytes")
    args = parser.parse_args(argv)
    if not args.jar.is_file():
        print(f"jar not found: {args.jar}", file=sys.stderr)
        return 66
    wanted = carried(args.jar)
    bad = 0
    LANG_DIR.mkdir(parents=True, exist_ok=True)
    for name, raw in sorted(wanted.items()):
        path = LANG_DIR / name
        if args.check:
            have = path.read_bytes() if path.is_file() else None
            if have != raw:
                print(f"  FAIL {path}: {'missing' if have is None else 'differs from'} "
                      f"the jar's {len(raw)} B", file=sys.stderr)
                bad += 1
        else:
            path.write_bytes(raw)
            print(f"  wrote {path} ({len(raw)} B)")
    if args.check:
        if bad:
            return 1
        print(f"carry check: {len(wanted)} translation(s) are the jar's bytes")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
