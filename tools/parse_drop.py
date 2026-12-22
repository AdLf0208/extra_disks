#!/usr/bin/env python3
"""Parse the `/data get entity @s Inventory` reply for a carried storage's contents.

The engine answers vanilla's line, one item among the inventory's:

    Player ... has the following entity data: [{count:1,id:"extradisks:1024k_item_storage_block",
    components:{"minecraft:block_entity_data":{ExtradisksStorage:["100|minecraft:stone|"],
    id:"extradisks:item_storage"}}}, ...]

This prints the shell assignments the e2e evaluates, and exits 1 when the reply
is not what was asked for:

    ok=1 component=present carried=100

The item id is required: an inventory line lists every carried item, so a check
that only looked for a storage component anywhere in it would pass on another
rung's block (measured: the 4096k carry check passed because a 1024k block was
still in the inventory).

Usage: parse_drop.py "<reply line>" <item-id> none|<items> [block-entity-type]
"""

import re
import sys

COMPONENT = "minecraft:block_entity_data"
TYPE = "extradisks:item_storage"
# One saved line: "<amount>|<id>|<component key>".
LINE = re.compile(r"(-?\d+)\|[a-z0-9_.:/-]+\|")


def entries(line):
    """The top-level ``{...}`` entries of the reply's inventory list, as text.

    A small scanner: depth over ``[]``/``{}``, strings skipped whole (a component
    key is free text and may hold brackets).
    """
    start = line.find("[")
    if start < 0:
        return []
    found, depth, in_string, escape, begin = [], 0, False, False, None
    for index, char in enumerate(line[start:], start):
        if in_string:
            if escape:
                escape = False
            elif char == "\\":
                escape = True
            elif char == '"':
                in_string = False
            continue
        if char == '"':
            in_string = True
        elif char in "[{":
            depth += 1
            if char == "{" and depth == 2:
                begin = index
        elif char in "]}":
            depth -= 1
            if char == "}" and depth == 1 and begin is not None:
                found.append(line[begin:index + 1])
                begin = None
    return found


def main(argv):
    if len(argv) not in (4, 5):
        print("usage: parse_drop.py '<data get reply>' <item-id> none|<items> [block-entity-type]", file=sys.stderr)
        return 2
    line, item, expect = argv[1], argv[2], argv[3].strip()
    wanted_type = argv[4] if len(argv) == 5 else TYPE
    mine = [entry for entry in entries(line) if f'id: "{item}"' in entry]
    present = any(COMPONENT in entry for entry in mine)
    carried = 0
    for entry in mine:
        after = entry.split(COMPONENT, 1)[1] if COMPONENT in entry else ""
        carried += sum(int(amount) for amount in LINE.findall(after))
    if expect == "none":
        ok = bool(mine) and not present
    else:
        try:
            wanted = int(expect)
        except ValueError:
            print(f"bad expectation {expect!r}", file=sys.stderr)
            return 2
        typed = any(wanted_type in entry for entry in mine)
        ok = bool(mine) and present and carried == wanted and typed
    print(f"ok={1 if ok else 0}")
    print(f"component={'present' if present else 'absent'}")
    print(f"carried={carried}")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
