#!/usr/bin/env bash
# In-game check for the Extra Disks slice: the 1024k item storage block and disk.
#
# The package is one flat `.hmod` (content + code): `GAME` must be a game the
# launcher built with this package (`horizon-launcher native-build <port>
# --instance <i> --trust-native-code`), because the code half is compiled into
# the client. The content half comes with it; there is no `--dev-mod` leg.
#
# The End arena (stone floor at y=63, the block at y=64), offscreen, creative.
# `--offscreen` (not `--headless`): the storage and upgrade phases click slots
# (`ctl click-slot` needs the rendered menu layout), and the same run takes the
# screenshots the slice's vision evidence reads.
#  - the fluid storage block's menu: its take slot offers the tank's fluid as a
#    bucket (the tank reads 0 while the offer sits), a water bucket into the
#    insert slot leaves an empty bucket and puts the 1,000 mB back,
#    shift-clicking the take slot hands a water bucket back and empties it, and
#    a vanilla barrel's menu keeps the water bucket in its slot (the
#    differential). SELFTEST=1 asserts the tank still holds its 1,000 mB after
#    the take (it must FAIL);
#  - the block places and reports an empty 1,048,576-item storage;
#  - the sort button orders the storage list: a block holding stone 100, dirt 5
#    and diamond 10 lists them in the storage's order (stone, dirt, diamond);
#    the button makes it stone 64, diamond 10, dirt 5 (count order), the mode
#    survives closing and reopening the menu, then diamond, dirt, stone (id
#    order), then the storage's order again. The differential is a
#    one-resource block, whose button cycles with its single offer unchanged.
#    SELFTEST=1 asserts the id press left the first slot on the stone (it must
#    FAIL);
#  - its menu (right-click) moves a 64-stone stack through the insert slot into
#    the storage and back out of the take-all slot, with a vanilla barrel's menu
#    as the differential;
#  - the menu's slot rules: a block filled to capacity refuses a 64-stone click
#    in the insert slot (the stack stays in the inventory; the take-all offer's
#    64 are not free room), the take-all slot still gives a stack, and with
#    room again the same click lands. SELFTEST=1 asserts the refused insert
#    grew the storage (it must FAIL);
#  - the storage list: a block holding stone 100, dirt 50 and diamond 10 lists
#    one take-only slot per resource (301 stone 64, 302 dirt 50, 303 diamond
#    10); shift-clicking the diamond slot puts the 10 diamonds in the inventory
#    and leaves 150 items in 2 resources. SELFTEST=1 asserts the diamond slot
#    took the stone instead (it must FAIL);
#  - `/extradisks insert` fills it to exactly 1,048,576 items;
#  - the control: one more insert is refused and the total does not change, and
#    a new resource is refused too;
#  - a partial insert takes only what fits (576 of 1,000), so the storage is
#    full again with two resources;
#  - the held 1024k disk carries its own 1,048,576 items in its item component,
#    is refused one item past capacity, and gives 64 back to the inventory;
#  - a vanilla barrel is not a storage block;
#  - the block keeps its exact contents and resources across `save` + relaunch;
#  - a comparator beside the block reads its fullness into redstone dust: 0 on
#    an empty storage, 8 at half, 15 at full (the dust's parsed `power`);
#  - a broken block's item carries its contents, and placing it puts them back;
#  - an empty block's item carries nothing (the same check, inverted);
#  - a doctored over-capacity item places a block clamped to 1,048,576;
#  - the block's own loot table drops it, with a vanilla barrel broken in the same
#    game as the differential, and every carried loot table is in 26.3's dialect;
#  - the 256k rung repeats the essentials at 262,144 items: the block fills to
#    exactly its capacity (one more refused), the 1024k block takes the same
#    1,048,576 insert whole while a 256k one takes only 262,144 (the
#    differential), a comparator reads 0/8/15, the disk carries 262,144, and the
#    block's loot table and carried contents are proven;
#  - the 4096k rung repeats the essentials at 4,194,304 items: the block fills to
#    exactly its capacity (one more refused), the 1024k block refuses the same
#    insert at 1,048,576 (the differential), a comparator reads 0/8/15, the disk
#    carries 4,194,304, and the block's loot table and carried contents are
#    proven as on the 1024k block;
#  - the 16384k rung does the same at 16,777,216 items: exact fill (one more
#    refused), the 4096k block refusing the same insert at 4,194,304 (the
#    differential), a comparator reading 0/8/15, the disk carrying 16,777,216,
#    and its loot table and carried contents;
#  - the 65536k rung does the same at 67,108,864 items: exact fill (one more
#    refused), the 16384k block refusing the same insert at 16,777,216 (the
#    differential), a comparator reading 0/8/15, the disk carrying 67,108,864,
#    and its loot table and carried contents;
#  - the 262144k rung does the same at 268,435,456 items: exact fill (one more
#    refused), the 65536k block refusing the same insert at 67,108,864 (the
#    differential), a comparator reading 0/8/15, the disk carrying 268,435,456,
#    and its loot table and carried contents;
#  - the 1048576k rung does the same at 1,073,741,824 items: exact fill (one more
#    refused), the 262144k block refusing the same insert at 268,435,456 (the
#    differential), a comparator reading 0/8/15, the disk carrying 1,073,741,824,
#    and its loot table and carried contents;
#  - the infinite rung has no capacity (u64::MAX): two 2,147,483,647 inserts
#    (the command's count is an i32) read 4,294,967,294 items, a third insert is
#    not refused, extraction returns what went in, the comparator reads 1 for
#    that tiny fraction (never 0, never 15), the 1048576k block refuses the same
#    insert past 1,073,741,824 (the differential), the disk repeats it, and its
#    loot table and carried contents are proven like the finite rungs'.
#  - the five fluid storage parts (16384b … infinite) are inert items: each is
#    given and read back with its stack count, its inventory entry carries no
#    `extradisks:fluid_storage` component, and `/extradisks fluid disk info`
#    refuses it by name; the infinite fluid disk is the differential (the same
#    command reads it, and its inventory line shows the component once it
#    holds fluid);
#  - the eight item storage parts (256k … infinite) are inert items the same
#    way: each is given and read back with its stack count, its inventory entry
#    carries no `extradisks:storage` component, and `/extradisks disk info`
#    refuses it by name; the infinite item disk is the differential (the same
#    command reads it, and its inventory line shows the component once it
#    holds items). SELFTEST=1 asserts that the infinite item part IS read as a
#    disk (it must FAIL), so this family's refusal cannot pass vacuously;
#  - the five chemical storage parts (65536b … infinite) are inert items the
#    same way: each is given and read back with its stack count, its inventory
#    entry carries neither an `extradisks:storage` nor an
#    `extradisks:fluid_storage` component, and `/extradisks disk info` refuses
#    it by name; the infinite item disk is the differential (the same command
#    reads it, and its inventory line shows the component once it holds items).
#  - the withering processors (raw and smelted) are inert items: each is given
#    and read back with its stack count, its inventory entry carries neither
#    an `extradisks:storage` nor an `extradisks:fluid_storage` component, and
#    `/extradisks disk info` refuses it by name; SELFTEST=1 asserts that the
#    withering processor IS read as a disk (it must FAIL);
#  - the withering processor's smelting recipe: a furnace primed with one raw
#    processor and one coal still holds the raw one shortly before its
#    200-tick cookingtime and holds exactly one withering processor after it,
#    while a furnace fed the withering processor itself (no recipe) stays
#    idle; SELFTEST=1 asserts that the unsmeltable one cooked too (it must FAIL);
#  - the advanced machine casing block and the advanced storage housing item
#    are carried, non-storage content: the casing places and its state reads
#    back, `/extradisks info` refuses it (a vanilla barrel is the differential),
#    the casing's own loot table drops it in survival, the housing is given and
#    read back, and the disk command refuses it by name;
#  - the 16384b fluid rung (16,384,000 mB): the block places empty, a water
#    bucket right-click pours 1,000 mB and leaves an empty bucket, a lava bucket
#    is a second resource, an empty bucket takes the first resource back out,
#    the command fills it to exactly 16,384,000 mB (one more insert and one more
#    bucket refused), a comparator reads 0/8/15, the disk carries 16,384,000
#    and gives 1,000 back into a bucket, the 1024k item block refuses the same
#    fluid (the differential), and the block's loot table and carried contents
#    are proven;
#  - the 65536b fluid rung (65,536,000 mB) repeats the essentials: the block
#    places empty, the command fills it to exactly 65,536,000 mB (one more
#    insert refused), the 16384b fluid block takes only 16,384,000 of the same
#    insert (the differential), a comparator reads 0/8/15, the disk carries
#    65,536,000 and gives 1,000 back into a bucket, and the block's loot table
#    and carried contents are proven;
#  - the 262144b fluid rung (262,144,000 mB) repeats them once more: exact fill
#    (one more insert refused), the 65536b fluid block taking only 65,536,000 of
#    the same insert (the differential), a comparator reading 0/8/15, the disk
#    carrying 262,144,000 and giving 1,000 back, and the loot table with the
#    carried contents;
#  - the 1048576b fluid rung (1,048,576,000 mB) repeats them a fourth time:
#    exact fill (one more insert refused), the 262144b fluid block taking only
#    262,144,000 of the same insert (the differential), a comparator reading
#    0/8/15, the disk carrying 1,048,576,000 and giving 1,000 back, and the loot
#    table with the carried contents;
#  - the infinite fluid rung has no capacity (u64::MAX): two 2,147,483,647 mB
#    inserts (the command's count is an i32) read 4,294,967,294 mB, a third
#    insert is not refused, extraction returns what went in, the comparator
#    reads 1 for that tiny fraction (never 0, never 15), the 1048576b fluid
#    block refuses the same insert past 1,048,576,000 (the differential), the
#    disk repeats it, and its loot table and carried contents are proven like
#    the finite rungs'.
#
#  - the storage-upgrade recipes: the 256k block, carrying 100 stone, is
#    crafted up through every rung (1024k … infinite) in the inventory grid
#    with that rung's own storage part; every result is exactly the upgraded
#    block and, placed, reads the 100 stone at the new capacity, the part is
#    consumed, and the base leaves the grid; the differential is the base
#    block alone in the grid (no part, no recipe: the result stays empty).
#  - the fluid container upgrades: a 16384b fluid disk holding 1,000 mB water
#    plus the 65536b fluid storage part crafts exactly one 65536b fluid disk
#    whose `/extradisks fluid disk info` reads 1,000 mB (the differential: the
#    disk alone in the grid, the result empty); a 16384b fluid block carrying
#    1,000 mB plus the same part crafts the 65536b fluid block, which placed
#    reads the 1,000 mB back through `/extradisks fluid info`.
#  - the jar's translations: the same vanilla /give answers `Gave 3 [65536B
#    Chemical Storage Part]` and `Gave 1 [65536k Storage Block]` by default,
#    then after a relaunch with options.txt `lang:ru_ru` the 65536k block is
#    named in Russian from the carried ru_ru; the 65536b chemical part, which
#    the jar's ru_ru does not translate, keeps its English item name (the
#    fallback).
#
# SELFTEST=1 asserts that the refused insert did grow the storage (it must FAIL),
# which proves the scenario can fail.
set -euo pipefail
export LC_ALL=C

CLONE=${CLONE:-$PWD}
PORT=${PORT:-$CLONE}
CTL=${CTL:-$PORT/target/horizon-cargo/fast/horizon-ctl}
GAME=${GAME:-$PORT/target/horizon-cargo/fast/horizon-client}
RES=${RES:-${HORIZON_RES:-/home/adlf/Desktop/horizon/.local/horizon-client/26.3}}
SOCK=${SOCK:-/tmp/opencode/extradisks-e2e.sock}
SHOT_DIR=${SHOT_DIR:-/tmp/opencode/extradisks-shots}
SELFTEST=${SELFTEST:-0}
KEEP=${KEEP:-0}
WORLD=ExtraDisksE2E
BLOCK=extradisks:1024k_item_storage_block
DISK=extradisks:1024k_item_storage_disk
BLOCK4096=extradisks:4096k_item_storage_block
DISK4096=extradisks:4096k_item_storage_disk
BLOCK16384=extradisks:16384k_item_storage_block
DISK16384=extradisks:16384k_item_storage_disk
BLOCK65536=extradisks:65536k_item_storage_block
DISK65536=extradisks:65536k_item_storage_disk
BLOCK262144=extradisks:262144k_item_storage_block
DISK262144=extradisks:262144k_item_storage_disk
BLOCK1048576=extradisks:1048576k_item_storage_block
DISK1048576=extradisks:1048576k_item_storage_disk
BLOCK256=extradisks:256k_item_storage_block
DISK256=extradisks:256k_item_storage_disk
BLOCK_INFINITE=extradisks:infinite_item_storage_block
DISK_INFINITE=extradisks:infinite_item_storage_disk
FLUID_BLOCK=extradisks:16384b_fluid_storage_block
FLUID_DISK=extradisks:16384b_fluid_storage_disk
FLUID_BLOCK65536=extradisks:65536b_fluid_storage_block
FLUID_DISK65536=extradisks:65536b_fluid_storage_disk
FLUID_BLOCK262144=extradisks:262144b_fluid_storage_block
FLUID_DISK262144=extradisks:262144b_fluid_storage_disk
FLUID_BLOCK1048576=extradisks:1048576b_fluid_storage_block
FLUID_DISK1048576=extradisks:1048576b_fluid_storage_disk
FLUID_BLOCK_INFINITE=extradisks:infinite_fluid_storage_block
FLUID_DISK_INFINITE=extradisks:infinite_fluid_storage_disk
HMOD=${HMOD:-$PORT/extradisks.hmod}

[ -x "$CTL" ] || { echo "missing horizon-ctl: $CTL" >&2; exit 1; }
[ -x "$GAME" ] || { echo "missing horizon-client: $GAME" >&2; exit 1; }
[ -d "$RES/assets" ] || { echo "missing prepared resources: $RES" >&2; exit 1; }
[ -f "${HMOD:-$PORT/extradisks.hmod}" ] || { echo "missing package: ${HMOD:-$PORT/extradisks.hmod} (the loot-dialect check reads its tables)" >&2; exit 1; }
echo "artifact: $(basename "$HMOD") $(stat -c %s "$HMOD") B sha256 $(sha256sum "$HMOD" | cut -d' ' -f1)"

SCRATCH=$(mktemp -d /tmp/opencode/extradisks-home.XXXXXX)
export HORIZON_HOME=$SCRATCH/game
export HORIZON_LAUNCHER_HOME=$SCRATCH/launcher
export XDG_DATA_HOME=$SCRATCH/data
export XDG_CONFIG_HOME=$SCRATCH/config
export HORIZON_NO_AUDIO=1
mkdir -p "$(dirname "$SOCK")" "$XDG_CONFIG_HOME" "$SHOT_DIR"
rm -f "$SOCK"

ctl() { "$CTL" --socket "$SOCK" "$@"; }
say() { ctl chat "/$1" >/dev/null; }
# The logs first, the verdict last: the verdict is the summary a reader (and
# the slice gate, which looks near the exit line) sees.
fail() { ctl logs --lines 60 >&2 || true; echo "FAIL: $*" >&2; exit 1; }

# The chat lines the game saw since a marker, so an unrelated line (an
# advancement, a join) cannot pass for the command's answer.
seq_mark() { ctl events | jq -r '.last'; }
new_chat() { # new_chat SEQ
    ctl events --since "$1" | jq -r '[.events[]? | select(.event == "chat") | .text] | join(" / ")'
}
new_chat_lines() { # new_chat_lines SEQ: one line per chat event since SEQ
    ctl events --since "$1" | jq -r '.events[]? | select(.event == "chat") | .text'
}
wait_chat() { # wait_chat SEQ PATTERN: the last new chat line matching PATTERN, waited for
    local before=$1 pattern=$2 line=""
    for _ in 1 2 3 4 5; do
        line=$(new_chat_lines "$before" | grep "$pattern" | tail -1 || true)
        [ -n "$line" ] && break
        ctl wait 4 >/dev/null
    done
    printf '%s\n' "$line"
}
expect_line() { # expect_line "expected text" COMMAND...
    local want=$1 before got
    shift
    before=$(seq_mark)
    say "$*"
    ctl wait 4 >/dev/null
    got=$(new_chat "$before")
    echo "  /$* -> $got"
    case "$got" in
        *"$want"*) ;;
        *) fail "expected '$want', got '$got'" ;;
    esac
}
expect_command() { # expect_command "expected text" VANILLA COMMAND...
    # The vanilla command path (`ctl command`), for feedback the game itself
    # translates - the locale's own frame around an item's display name.
    local want=$1 before got
    shift
    before=$(seq_mark)
    ctl command "$*" >/dev/null
    ctl wait 4 >/dev/null
    got=$(new_chat "$before")
    echo "  /$* -> $got"
    case "$got" in
        *"$want"*) ;;
        *) fail "expected '$want', got '$got'" ;;
    esac
}
count_of() { # count_of ITEM
    ctl inventory | jq -r --arg item "$1" \
        '[((.hotbar // [])[] | select(.item == $item) | .count), ((.main // [])[] | select(.item == $item) | .count)] | add // 0'
}
held() { ctl state | jq -r '.held.item // "nothing"'; }
block_name() { ctl block "$1" "$2" "$3" | jq -r '.block // empty'; }
# The parsed redstone power a redstone dust carries: its own `power` state.
dust_power() { # dust_power X Y Z
    ctl block "$1" "$2" "$3" | jq -r '.state // ""' \
        | grep -o 'power=[0-9]*' | head -1 | cut -d= -f2 || true
}
expect_power() { # expect_power X Y Z WANT
    local got
    got=$(dust_power "$1" "$2" "$3")
    echo "  redstone dust($1,$2,$3).power = ${got:-missing} (expected $4)"
    [ "${got:-missing}" = "$4" ] \
        || fail "the comparator signal through the dust at $1,$2,$3 is ${got:-missing}, expected $4"
}

# The drawn buttons of the open screen (`ctl screen` reports the widgets the
# last drawn frame recorded, in window GUI pixels): the first one labelled
# LABEL as the centre "cx cy" a click goes to, or empty.
screen_button() { # screen_button LABEL
    ctl screen | jq -r --arg l "$1" \
        '[.buttons[] | select(.label == $l)][0]
         | if . == null then "" else "\(.x + .w / 2) \(.y + .h / 2)" end'
}
# The page label the screen draws: the disabled button whose label is a number.
page_label() {
    ctl screen | jq -r '[.buttons[] | select(.enabled == false and (.label | test("^[0-9]+$")))][0].label // empty'
}
click_screen_button() { # click_screen_button LABEL
    local center x y
    center=$(screen_button "$1")
    [ -n "$center" ] || fail "no button labelled '$1': $(ctl screen | jq -c '.buttons')"
    read -r x y <<<"$center"
    ctl click-at "$x" "$y" >/dev/null || fail "the click on '$1' at $x,$y failed"
}
# Click a drawn button only once its label is drawn: a press's label flips
# after the server applied it, so clicking the next label too early would
# press the same button twice and skip a mode (run 50854666259: 'cnt' read as
# absent, then present one read later).
click_screen_button_when_drawn() { # click_screen_button_when_drawn LABEL
    local center
    for _ in $(seq 1 30); do
        center=$(screen_button "$1")
        [ -n "$center" ] && break
        ctl wait 2 >/dev/null
    done
    [ -n "$center" ] || fail "no button labelled '$1' after waiting: $(ctl screen | jq -c '.buttons')"
    local x y
    read -r x y <<<"$center"
    ctl click-at "$x" "$y" >/dev/null || fail "the click on '$1' at $x,$y failed"
}

# A fresh furnace at X Y Z: its block entity, so its slots, starts empty.
furnace_at() { # furnace_at X Y Z
    ctl command "execute in minecraft:the_end run setblock $1 $2 $3 minecraft:air" >/dev/null
    ctl command "execute in minecraft:the_end run setblock $1 $2 $3 minecraft:furnace" >/dev/null
    ctl wait 3
}
# Put COUNT of ITEM in furnace slot SLOT (0 input, 1 fuel, 2 output).
furnace_put() { # furnace_put X Y Z SLOT ITEM COUNT
    ctl command "execute in minecraft:the_end run item replace block $1 $2 $3 container.$4 with $5 $6" >/dev/null
    ctl wait 4
}
# One furnace slot as "item xcount", or "empty": read from the block entity,
# so no menu or renderer is involved.
furnace_slot() { # furnace_slot X Y Z SLOT
    ctl container "$1" "$2" "$3" \
        | jq -r --argjson s "$4" '.slots[$s] | if . == null then "empty" else "\(.item) x\(.count)" end'
}

# The items a container at X Y Z holds, summed over its slots (a hopper's five,
# a barrel's twenty-seven): what moved in or out.
container_count() { # container_count X Y Z
    ctl container "$1" "$2" "$3" | jq -r '[.slots[]? | (.count // 0)] | add // 0'
}
container_summary() { # container_summary X Y Z
    ctl container "$1" "$2" "$3" | jq -c '[.slots[]? | select(. != null)]'
}

# The chat line `/data get entity @s Inventory` replies for everything the player
# carries: an item's own components ride with it, in whichever slot picked it up.
# (`SelectedItem` reads the hotbar only, and a collected drop can land in the main
# inventory.) The reply is read from the events since a marker, so an older reply
# still in the message window cannot be mistaken for it. The line is printed only
# when it names ITEM.
held_item_line() { # held_item_line ITEM
    local item=$1 before line
    before=$(seq_mark)
    ctl command "data get entity @s Inventory" >/dev/null
    line=$(wait_chat "$before" 'has the following entity data')
    if [[ "$line" == *"id: \"$item\""* ]]; then printf '%s\n' "$line"; fi
}

# The same line, after a break: a dropped block can still be on the ground when
# the first collect runs (a hosted runner's timing varies), so the collect is
# retried until the inventory line names ITEM.
carried_line() { # carried_line ITEM
    local item=$1 line=""
    for _ in $(seq 1 12); do
        ctl collect 8 >/dev/null 2>&1 || true
        ctl wait 10 >/dev/null
        line=$(held_item_line "$item")
        if [ -n "$line" ]; then
            printf '%s\n' "$line"
            return 0
        fi
    done
    return 0
}

# The chat line `/data get block X Y Z` replies for a block entity's saved compound.
block_data_line() { # block_data_line X Y Z
    local before
    before=$(seq_mark)
    ctl command "data get block $1 $2 $3" >/dev/null
    wait_chat "$before" 'has the following block data'
}

# `ctl place --item` places from the hotbar only, and a broken block's contents can
# fill the hotbar, so free the last hotbar slot and move the carried stack there with
# the game's own `item` command: `container.<slot>` names a player's raw inventory
# slot. `from` copies, so the source slot is cleared afterwards - a leftover copy
# would make a later storage check read it instead of the freshly broken block.
hold_carried() { # hold_carried ITEM
    local item=$1 slot
    if ctl inventory | jq -e "[.hotbar[] | select(.item == \"$item\")] | length >= 1" >/dev/null 2>&1; then
        return 0
    fi
    slot=$(ctl inventory | jq -r --arg i "$item" '[.main[] | select(.item == $i)][0].slot // empty')
    [ -n "$slot" ] || fail "the carried $item is in no inventory slot: $(ctl inventory | jq -c '{hotbar,main}')"
    ctl command "item replace entity @s hotbar.8 with minecraft:air" >/dev/null
    ctl wait 4 >/dev/null
    ctl command "item replace entity @s hotbar.8 from entity @s container.$slot" >/dev/null
    ctl wait 6 >/dev/null
    ctl command "item replace entity @s container.$slot with minecraft:air" >/dev/null
    ctl wait 4 >/dev/null
    ctl inventory | jq -e "[.hotbar[] | select(.item == \"$item\")] | length >= 1" >/dev/null \
        || fail "the carried $item did not reach the hotbar: $(ctl inventory | jq -c '{hotbar,main}')"
}

clear_at() { # clear_at X Y Z [RADIUS]
    ctl command "execute in minecraft:the_end run kill @e[type=!player,x=$1,y=$2,z=$3,distance=..${4:-2}]" \
        >/dev/null 2>&1 || true
    ctl wait 4 >/dev/null
}

# Place the carried ITEM at X Y Z. Retried: the client's selection and aim settle a
# tick or two after a teleport, and a mob or a dropped item standing on the target
# makes the click refuse.
try_place() { # try_place ITEM X Y Z
    local item=$1 x=$2 y=$3 z=$4 attempt reply=""
    for attempt in 1 2 3; do
        ctl select "$item" >/dev/null 2>&1 || true
        ctl wait 3 >/dev/null
        ctl look-at-block "$x" $((y - 1)) "$z" up >/dev/null 2>&1 || true
        ctl wait 1 >/dev/null
        if reply=$(ctl place "$x" "$y" "$z" --item "$item" 2>&1); then
            return 0
        fi
        echo "  place attempt $attempt refused: $(tr -d '\n' <<<"$reply" | cut -c1-240)" >&2
        clear_at "$x" "$y" "$z" 2
        ctl wait 10 >/dev/null
    done
    fail "ctl place $item at $x,$y,$z was refused three times: $(ctl inventory | jq -c '{hotbar,main}')"
}

place_kept() { # place_kept X Y Z ITEM
    local x=$1 y=$2 z=$3 item=$4
    ctl command "execute in minecraft:the_end run tp @s $((x - 2)).5 $y $z.5" >/dev/null
    ctl wait 6 >/dev/null
    hold_carried "$item"
    try_place "$item" "$x" "$y" "$z"
    ctl wait 8 >/dev/null
    [ "$(block_name "$x" "$y" "$z")" = "$item" ] || fail "the carried $item did not place at $x,$y,$z"
}
expect_playing() {
    # In a `--headless` world `ctl screen` is null (and can block), and `ctl state`
    # is the reduced scripting summary with no `.server`; `wait-ready` returns the
    # full snapshot, whose `.server.joined` is the reliable "the world is live" read.
    local snap
    snap=$(ctl wait-ready 180) || fail "wait-ready failed"
    [ "$(jq -r '.server.joined // false' <<<"$snap")" = true ] \
        || fail "not in the world: $(jq -c '{screen, joined: .server.joined, status: .server.status}' <<<"$snap")"
}

# The open inventory's slot as its reply object ({"slot":N,"item":...}); an
# empty slot has item null. Grid slots are 100-103, the result 200.
open_inventory() { ctl open-inventory >/dev/null; ctl wait 4; }
screen_slot() { # screen_slot SLOT
    ctl screen | jq -c --argjson s "$1" \
        '([.slots[] | select(.slot == $s)][0]) // {slot: $s, item: null}'
}
grid_put() { # grid_put ITEM GRID_SLOT: move one stack from the inventory into the grid
    local item=$1 target=$2 slot
    slot=$(ctl screen | jq -r --arg i "$item" '[.slots[] | select(.item == $i)][0].slot // empty')
    [ -n "$slot" ] \
        || fail "no $item in the inventory to put in the crafting grid: $(ctl screen | jq -c '[.slots[] | select(.item != null)]')"
    ctl click-slot "$slot" >/dev/null || fail "cannot pick up $item from slot $slot"
    ctl wait 1 >/dev/null
    ctl click-slot "$target" >/dev/null || fail "cannot place $item in grid slot $target"
    ctl wait 1 >/dev/null
}

cleanup() {
    local status=$?
    ctl quit >/dev/null 2>&1 || true
    sleep 1
    if [ "$KEEP" = 1 ]; then
        echo "kept scratch: $SCRATCH" >&2
    else
        rm -rf "$SCRATCH" 2>/dev/null || true
    fi
    echo "EXIT:$status"
}
trap cleanup EXIT

launch() {
    rm -f "$SOCK"
    cd "$SCRATCH"
    local out
    export RUST_BACKTRACE=1
    if ! out=$("$CTL" --socket "$SOCK" launch \
        --game "$GAME" --world "$WORLD" --seed 20261105 --creative --offscreen --wait \
        --resources "$RES" 2>&1); then
        echo "launch refused: $out" >&2
        ctl logs --lines 160 >&2 || true
        ctl logs --crash >&2 || true
        fail "the game did not launch"
    fi
    echo "  launch: $(tr -d '\n' <<<"$out" | cut -c1-200)"
    if ! ctl wait-ready 180 >/dev/null; then
        ctl logs --lines 160 >&2 || true
        ctl logs --crash >&2 || true
        fail "the game never became ready"
    fi
    ctl wait 40
}

# The first launch only: a stone floor and a clear volume in The End.
arena() {
    ctl command "execute in minecraft:the_end run tp @s 40.5 64 3.5"
    local loaded=false
    for _ in $(seq 1 120); do
        ctl wait 5
        if [ "$(ctl block 40 63 0 | jq -r '.loaded // false')" = true ]; then
            loaded=true
            break
        fi
    done
    [ "$loaded" = true ] || fail "the End arena chunk never loaded"
    ctl command "execute in minecraft:the_end run fill 32 63 -8 64 63 32 minecraft:stone"
    ctl command "execute in minecraft:the_end run fill 32 64 -8 64 74 32 minecraft:air"
    ctl command "execute in minecraft:the_end run kill @e[type=item]"
    # The dragon and endermen are not part of this slice and can kill the
    # player between the survival phases; the arena is made quiet once, on the
    # first launch (the measured failure: "the player is dead; use: respawn").
    # The dragon may not have spawned on the tick the player first arrives in
    # the End, so the kill retries until it answers (run 50028093384: one
    # attempt answered "No entity was found" and the dragon later killed the
    # player mid-scenario).
    local reply=""
    for _ in $(seq 1 6); do
        reply=$(ctl command "execute in minecraft:the_end run kill @e[type=ender_dragon]" 2>/dev/null || true)
        case "$reply" in
            *"Killed Ender Dragon"*) break ;;
        esac
        ctl wait 10
    done
    case "$reply" in
        *"Killed Ender Dragon"*) ;;
        *) echo "  note: the ender dragon was never found to kill (the later survival phases may be unsafe)" ;;
    esac
    ctl command "execute in minecraft:the_end run kill @e[type=enderman]"
    ctl wait 20
}

echo "== launch (The End arena, offscreen) =="
launch
arena
expect_playing

echo "== the 1024k storage block places and starts empty =="
ctl command "execute in minecraft:the_end run setblock 40 64 0 $BLOCK"
ctl wait 12
ctl block 40 64 0 | jq -e --arg b "$BLOCK" '.block == $b' >/dev/null \
    || fail "the block did not place: $(ctl block 40 64 0)"
echo "  block(40,64,0): $(ctl block 40 64 0 | jq -c '{block,state}')"
expect_line "0 / 1,048,576 items in 0 resources, 1,048,576 free" extradisks info 40 64 0

echo "== the fluid storage block's menu: a bucket in, a bucket out =="
# The fluid blocks open their own menu too
# (`data/extradisks/horizon/menu/fluid_storage.json`, the container declared in
# `register`): slot 300 is the insert (a bucket exchanges with the tank there),
# 301 is the take slot (the list's overflow), and 302 on is the stored-fluid
# list - one bucket of one stored fluid per slot, taken out of the tank while
# the menu is open and returned when it closes.
FM_X=36; FM_Y=64; FM_Z=0
ctl command "execute in minecraft:the_end run setblock $FM_X $FM_Y $FM_Z $FLUID_BLOCK"
ctl wait 12
ctl command "clear @s"
ctl wait 4
expect_line "Inserted 1,000 x minecraft:water (refused 0).; 16,383,000 of 16,384,000 free" \
    extradisks fluid insert $FM_X $FM_Y $FM_Z minecraft:water 1000
ctl command "execute in minecraft:the_end run tp @s $((FM_X)).5 64 $((FM_Z + 2)).5"
ctl wait 6
ctl interact $FM_X $FM_Y $FM_Z
ctl wait-for screen container --timeout 10 >/dev/null \
    || fail "the fluid storage block opened no menu (screen=$(ctl screen | jq -c '{screen, title}'))"
ctl wait 8
ctl screen | jq -e '.screen == "container" and (([.title[]?.text] | join("")) | contains("16384B Fluid Storage Block"))' >/dev/null \
    || fail "the fluid storage block opened no menu: $(ctl screen | jq -c '{screen, container, title}')"
echo "  menu: $(ctl screen | jq -c '{screen, title: ((.title // []) | map(.text) | join(""))}')"
# The stored-fluid list offers the tank's 1,000 mB as a water bucket (slot
# 302; the take slot 301 is the list's overflow, empty while the list has
# room), so the tank reads 0 while the offer sits.
for _ in $(seq 1 20); do
    [ "$(screen_slot 302 | jq -r '.item // empty')" = minecraft:water_bucket ] && break
    ctl wait 2 >/dev/null
done
[ "$(screen_slot 302 | jq -r '.item // empty')" = minecraft:water_bucket ] \
    || fail "the stored-fluid list offers no bucket: $(screen_slot 302)"
expect_line "0 / 16,384,000 mB in 0 resources, 16,384,000 free" extradisks fluid info $FM_X $FM_Y $FM_Z
ctl screenshot "$SHOT_DIR/fluid-menu.png" >/dev/null \
    || fail "the fluid menu screenshot was not written"
# The list's offer takes the water: the bucket reaches the inventory and the
# tank is empty. A taken slot is not made again while the menu stays open.
ctl click-slot 302 shift >/dev/null || fail "cannot take the offered bucket"
ctl wait 4
[ "$(count_of minecraft:water_bucket)" -ge 1 ] \
    || fail "the taken bucket did not reach the inventory: $(ctl inventory | jq -c '{hotbar,main}')"
expect_line "0 / 16,384,000 mB in 0 resources, 16,384,000 free" extradisks fluid info $FM_X $FM_Y $FM_Z
# A water bucket clicked into the insert slot is poured: the slot then holds
# the empty bucket.
ctl give minecraft:water_bucket 1
ctl wait 4
bucket=$(ctl screen | jq -r '[.slots[] | select(.item == "minecraft:water_bucket" and .slot < 100)][0].slot // empty')
[ -n "$bucket" ] || fail "no water bucket in the inventory: $(ctl screen | jq -c '[.slots[] | select(.item != null)]')"
ctl click-slot "$bucket" >/dev/null || fail "cannot pick up the water bucket"
ctl wait 1
ctl click-slot 300 >/dev/null || fail "cannot put the water bucket in the insert slot"
ctl wait 8
[ "$(screen_slot 300 | jq -r '.item // empty')" = minecraft:bucket ] \
    || fail "the insert slot did not empty the water bucket: $(screen_slot 300); block: $(ctl container $FM_X $FM_Y $FM_Z | jq -c '.slots[0:4]')"
ctl close
ctl wait 4
# Closed, the list's offer is back in the tank: the pour's 1,000 mB is read.
expect_line "1,000 / 16,384,000 mB in 1 resources, 16,383,000 free" extradisks fluid info $FM_X $FM_Y $FM_Z
# The differential: a vanilla barrel's menu keeps the water bucket in its slot.
ctl command "execute in minecraft:the_end run setblock $((FM_X - 4)) $FM_Y $FM_Z minecraft:barrel"
ctl wait 8
ctl command "execute in minecraft:the_end run tp @s $((FM_X - 4)).5 64 $((FM_Z + 2)).5"
ctl wait 6
ctl interact $((FM_X - 4)) $FM_Y $FM_Z
ctl wait-for screen container --timeout 10 >/dev/null \
    || fail "the barrel opened no menu (screen=$(ctl screen | jq -c '{screen, title}'))"
ctl wait 8
ctl command "clear @s"
ctl give minecraft:water_bucket 1
ctl wait 4
bucket=$(ctl screen | jq -r '[.slots[] | select(.item == "minecraft:water_bucket" and .slot < 100)][0].slot // empty')
[ -n "$bucket" ] || fail "no water bucket in the inventory for the barrel: $(ctl screen | jq -c '[.slots[] | select(.item != null)]')"
ctl click-slot "$bucket" >/dev/null || fail "cannot pick up the water bucket (barrel)"
ctl wait 1
ctl click-slot 300 >/dev/null || fail "cannot put the water bucket in the barrel"
ctl wait 8
[ "$(screen_slot 300 | jq -r '.item // empty')" = minecraft:water_bucket ] \
    || fail "the barrel changed the water bucket: $(screen_slot 300)"
ctl click-slot 300 shift >/dev/null || fail "cannot take the water bucket back from the barrel"
ctl wait 4
ctl close
ctl wait 4
ctl command "clear @s"
ctl wait 4

echo "== the fluid list: every stored fluid, and the lava slot takes the lava =="
# A tank holding two fluids lists both, one bucket each, in the tank's order
# (water at 302, lava at 303): a player reads every stored fluid, not only the
# first, and takes the one they choose. The offers leave the tank while they
# sit, so taking the lava leaves the tank's own remainder as the 1,000 mB the
# info names.
FM2_X=38; FM2_Y=64; FM2_Z=0
ctl command "execute in minecraft:the_end run setblock $FM2_X $FM2_Y $FM2_Z $FLUID_BLOCK"
ctl wait 12
ctl command "clear @s"
ctl wait 4
expect_line "Inserted 1,000 x minecraft:water (refused 0)." \
    extradisks fluid insert $FM2_X $FM2_Y $FM2_Z minecraft:water 1000
expect_line "Inserted 2,000 x minecraft:lava (refused 0)." \
    extradisks fluid insert $FM2_X $FM2_Y $FM2_Z minecraft:lava 2000
ctl command "execute in minecraft:the_end run tp @s $((FM2_X)).5 64 $((FM2_Z + 2)).5"
ctl wait 6
ctl interact $FM2_X $FM2_Y $FM2_Z
ctl wait-for screen container --timeout 10 >/dev/null \
    || fail "the two-fluid block opened no menu (screen=$(ctl screen | jq -c '{screen, title}'))"
ctl wait 8
for _ in $(seq 1 20); do
    [ "$(screen_slot 303 | jq -r '.item // empty')" = minecraft:lava_bucket ] && break
    ctl wait 2 >/dev/null
done
[ "$(screen_slot 302 | jq -r '.item // empty')" = minecraft:water_bucket ] \
    || fail "the list does not offer the water first: $(screen_slot 302)"
[ "$(screen_slot 303 | jq -r '.item // empty')" = minecraft:lava_bucket ] \
    || fail "the list does not offer the lava second: $(screen_slot 303)"
echo "  list: 302 $(screen_slot 302 | jq -c .), 303 $(screen_slot 303 | jq -c .)"
ctl click-slot 303 shift >/dev/null || fail "cannot take the lava"
ctl wait 4
[ "$(count_of minecraft:lava_bucket)" -ge 1 ] \
    || fail "the taken lava did not reach the inventory: $(ctl inventory | jq -c '{hotbar,main}')"
expect_line "1,000 / 16,384,000 mB in 1 resources" extradisks fluid info $FM2_X $FM2_Y $FM2_Z
if [ "$SELFTEST" = 1 ]; then
    # The lava was taken, so the slot no longer offers it: asserting the water
    # is still there must fail.
    echo "(selftest, must fail) asserting slot 303 still offers the water after the lava was taken)"
    [ "$(screen_slot 303 | jq -r '.item // empty')" = minecraft:water_bucket ] \
        || fail "(selftest) the lava slot kept the lava, not the water"
fi
ctl close
ctl wait 4
ctl command "clear @s"
ctl wait 4

echo "== the sort button orders the list by count, then by id, then back =="
# Upstream's storage GUI has a sorting panel beside the list; here the screen
# draws one sort button (screen_draw) and a press on it is a menu button
# (screen_click -> menu_button), the mode living in the block's saved data
# (`ExtradisksSort`) exactly as the page does. A block holding stone 100, dirt
# 5 and diamond 10 opens in the storage's order; the button cycles count order
# (100, 10, 5), id order (diamond, dirt, stone) and back. The differential is a
# one-resource block, whose button cycles with its single offer unchanged.
ctl command "execute in minecraft:the_end run setblock 60 64 0 $BLOCK"
ctl command "execute in minecraft:the_end run setblock 62 64 0 $BLOCK"
ctl wait 8
expect_line "Inserted 100 x minecraft:stone (refused 0)." extradisks insert 60 64 0 minecraft:stone 100
expect_line "Inserted 5 x minecraft:dirt (refused 0)." extradisks insert 60 64 0 minecraft:dirt 5
expect_line "Inserted 10 x minecraft:diamond (refused 0)." extradisks insert 60 64 0 minecraft:diamond 10
expect_line "Inserted 1 x minecraft:stone (refused 0)." extradisks insert 62 64 0 minecraft:stone 1
ctl command "execute in minecraft:the_end run tp @s 60.5 64 2.5"
ctl wait 4
ctl interact 60 64 0
ctl wait-for screen container --timeout 10 >/dev/null \
    || fail "the sort block opened no menu (screen=$(ctl screen | jq -c '{screen, title}'))"
ctl wait 8
for _ in $(seq 1 30); do
    [ "$(screen_slot 301 | jq -r '.item // empty')" = minecraft:stone ] && break
    ctl wait 2 >/dev/null
done
[ "$(screen_slot 301 | jq -r '.item // empty')" = minecraft:stone ] \
    || fail "the storage order does not offer the stone first: $(screen_slot 301)"
[ "$(screen_slot 302 | jq -r '.item // empty')" = minecraft:dirt ] \
    || fail "the storage order does not offer the dirt second: $(screen_slot 302)"
[ "$(screen_slot 303 | jq -r '.item // empty')" = minecraft:diamond ] \
    || fail "the storage order does not offer the diamond third: $(screen_slot 303)"
echo "  storage order: slot 301 $(screen_slot 301 | jq -c .), slot 302 $(screen_slot 302 | jq -c .), slot 303 $(screen_slot 303 | jq -c .)"
click_screen_button_when_drawn 'idx'
for _ in $(seq 1 30); do
    [ "$(screen_slot 302 | jq -r '.item // empty')" = minecraft:diamond ] && break
    ctl wait 2 >/dev/null
done
[ "$(screen_slot 301 | jq -r '.item // empty')" = minecraft:stone ] \
    || fail "the count order does not offer the stone first: $(screen_slot 301)"
[ "$(screen_slot 302 | jq -r '.item // empty')" = minecraft:diamond ] \
    || fail "the count order does not offer the diamond second: $(screen_slot 302)"
[ "$(screen_slot 303 | jq -r '.item // empty')" = minecraft:dirt ] \
    || fail "the count order does not offer the dirt third: $(screen_slot 303)"
echo "  count order: slot 301 $(screen_slot 301 | jq -c .), slot 302 $(screen_slot 302 | jq -c .), slot 303 $(screen_slot 303 | jq -c .)"
ctl screenshot "$SHOT_DIR/storage-sort.png" >/dev/null \
    || fail "the sort screenshot was not written"
# The mode is the block's saved data, not the menu's: a reopened menu is still
# in count order.
ctl close
ctl wait 4
ctl interact 60 64 0
ctl wait-for screen container --timeout 10 >/dev/null \
    || fail "the sort block opened no menu after the close (screen=$(ctl screen | jq -c '{screen, title}'))"
ctl wait 8
for _ in $(seq 1 30); do
    [ "$(screen_slot 302 | jq -r '.item // empty')" = minecraft:diamond ] && break
    ctl wait 2 >/dev/null
done
[ "$(screen_slot 302 | jq -r '.item // empty')" = minecraft:diamond ] \
    || fail "the count order did not survive the menu close: $(screen_slot 302)"
echo "  reopened: slot 302 $(screen_slot 302 | jq -c .) (count order kept)"
click_screen_button_when_drawn 'cnt'
for _ in $(seq 1 30); do
    [ "$(screen_slot 301 | jq -r '.item // empty')" = minecraft:diamond ] && break
    ctl wait 2 >/dev/null
done
[ "$(screen_slot 301 | jq -r '.item // empty')" = minecraft:diamond ] \
    || fail "the id order does not offer the diamond first: $(screen_slot 301)"
[ "$(screen_slot 302 | jq -r '.item // empty')" = minecraft:dirt ] \
    || fail "the id order does not offer the dirt second: $(screen_slot 302)"
[ "$(screen_slot 303 | jq -r '.item // empty')" = minecraft:stone ] \
    || fail "the id order does not offer the stone third: $(screen_slot 303)"
echo "  id order: slot 301 $(screen_slot 301 | jq -c .), slot 302 $(screen_slot 302 | jq -c .), slot 303 $(screen_slot 303 | jq -c .)"
if [ "$SELFTEST" = 1 ]; then
    # The brief's inversion ("still the stone after the first press") cannot
    # fail: count order keeps the 100-count stone first. The first press that
    # moves slot 301 is the id one, so the inversion sits there.
    echo "(selftest, must fail) asserting the first list slot still offers the stone after the id press)"
    [ "$(screen_slot 301 | jq -r '.item // empty')" = minecraft:stone ] \
        || fail "(selftest) the id press moved the first slot"
fi
click_screen_button_when_drawn 'a-z'
# 303 is the distinctive slot: diamond only in the storage's order (dirt in
# count order, stone in id order), so the wait cannot pass on the old offers.
for _ in $(seq 1 30); do
    [ "$(screen_slot 303 | jq -r '.item // empty')" = minecraft:diamond ] && break
    ctl wait 2 >/dev/null
done
[ "$(screen_slot 301 | jq -r '.item // empty')" = minecraft:stone ] \
    || fail "the third press did not bring the storage order back: $(screen_slot 301)"
[ "$(screen_slot 302 | jq -r '.item // empty')" = minecraft:dirt ] \
    || fail "the third press did not bring the dirt back second: $(screen_slot 302)"
[ "$(screen_slot 303 | jq -r '.item // empty')" = minecraft:diamond ] \
    || fail "the third press did not bring the diamond back third: $(screen_slot 303)"
echo "  back to the storage order: slot 301 $(screen_slot 301 | jq -c .), slot 302 $(screen_slot 302 | jq -c .)"
ctl close
ctl wait 4
# The differential: one resource, so every press cycles the mode but the list
# stays the one offer.
ctl interact 62 64 0
ctl wait-for screen container --timeout 10 >/dev/null \
    || fail "the one-resource block opened no menu (screen=$(ctl screen | jq -c '{screen, title}'))"
ctl wait 8
for _ in $(seq 1 30); do
    [ "$(screen_slot 301 | jq -r '.item // empty')" = minecraft:stone ] && break
    ctl wait 2 >/dev/null
done
for label in idx cnt a-z; do
    click_screen_button_when_drawn "$label"
    for _ in $(seq 1 15); do
        [ "$(screen_slot 301 | jq -r '.item // empty')" = minecraft:stone ] && break
        ctl wait 2 >/dev/null
    done
    [ "$(screen_slot 301 | jq -r '.item // empty')" = minecraft:stone ] \
        || fail "the one-resource block's list changed under '$label': $(screen_slot 301)"
done
echo "  one resource: slot 301 $(screen_slot 301 | jq -c .) through idx, cnt and a-z"
ctl close
ctl wait 4
ctl command "execute in minecraft:the_end run setblock 60 64 0 minecraft:air"
ctl command "execute in minecraft:the_end run setblock 62 64 0 minecraft:air"
ctl wait 4

echo "== the storage list pages: the 55th resource is on page 2, and back =="
# Upstream's list is a scrollable pane; here the screen draws a previous and
# a next arrow (screen_draw) and a press on one is a menu button the client
# sends to the server (screen_click -> menu_button), the page living in the
# block's saved data and its number in the menu's data slots. 60 resources
# are two pages of 54: list slot 301 (index 0) offers resource 0 on page 1
# and resource 54 on page 2. The arrows and the label are read from the
# frame's drawn widgets, the same rectangles a player clicks.
PAGE_ITEMS=(
    minecraft:stone minecraft:dirt minecraft:diamond minecraft:emerald
    minecraft:gold_ingot minecraft:iron_ingot minecraft:coal minecraft:charcoal
    minecraft:redstone minecraft:lapis_lazuli minecraft:quartz minecraft:copper_ingot
    minecraft:netherite_ingot minecraft:amethyst_shard minecraft:flint minecraft:feather
    minecraft:leather minecraft:string minecraft:bone minecraft:gunpowder
    minecraft:arrow minecraft:stick minecraft:apple minecraft:bread
    minecraft:wheat minecraft:wheat_seeds minecraft:carrot minecraft:potato
    minecraft:beetroot minecraft:sugar minecraft:egg minecraft:honeycomb
    minecraft:slime_ball minecraft:clay_ball minecraft:brick minecraft:paper
    minecraft:book minecraft:glass_bottle minecraft:phantom_membrane minecraft:rabbit_hide
    minecraft:turtle_scute minecraft:blaze_rod minecraft:ender_pearl minecraft:ender_eye
    minecraft:ghast_tear minecraft:magma_cream minecraft:nether_brick minecraft:prismarine_shard
    minecraft:prismarine_crystals minecraft:shulker_shell minecraft:echo_shard minecraft:breeze_rod
    minecraft:armadillo_scute minecraft:honey_bottle minecraft:obsidian minecraft:crying_obsidian
    minecraft:glowstone minecraft:glowstone_dust minecraft:sponge minecraft:melon_slice
)
[ "${#PAGE_ITEMS[@]}" = 60 ] || fail "the paging scenario needs 60 resources, has ${#PAGE_ITEMS[@]}"
ctl command "clear @s"
ctl command "execute in minecraft:the_end run tp @s 40.5 64 2.5"
ctl wait 4
for item in "${PAGE_ITEMS[@]}"; do
    expect_line "Inserted 1 x $item (refused 0)." extradisks insert 40 64 0 "$item" 1
done

echo "== the search box narrows the storage list, and clearing it brings the page back =="
# Upstream's `Menus.getItemStorage()` has a search box over the resource list.
# Here it is a text field the screen draws on the insert slot's row and the
# screen hooks edit: a click focuses it, typed characters are a filter the menu
# sends to the server as a payload, and the list re-offers the matching
# resources with the page count following them. The differential is the same
# typing with the box not focused: nothing changes.
ctl interact 40 64 0
ctl wait-for screen container --timeout 10 >/dev/null \
    || fail "the storage block opened no menu (screen=$(ctl screen | jq -c '{screen, title}'))"
ctl wait 8
for _ in $(seq 1 30); do
    [ "$(screen_slot 301 | jq -r '.item // empty')" = "${PAGE_ITEMS[0]}" ] && break
    ctl wait 2 >/dev/null
done
[ "$(screen_slot 301 | jq -r '.item // empty')" = "${PAGE_ITEMS[0]}" ] \
    || fail "the 60-resource menu's first slot is $(screen_slot 301), expected ${PAGE_ITEMS[0]}"
SEARCH_LABEL=$(page_label)
read -r label_x label_y <<<"$(screen_button "$SEARCH_LABEL")"
[ -n "$label_x" ] || fail "the menu draws no page label: $(ctl screen | jq -c '.buttons')"
ctl type "dia" >/dev/null 2>&1 || true
ctl wait 4
[ "$(screen_slot 301 | jq -r '.item // empty')" = "${PAGE_ITEMS[0]}" ] \
    || fail "typing with no box focused changed the list: $(screen_slot 301)"
[ "$(page_label)" = "$SEARCH_LABEL" ] \
    || fail "typing with no box focused changed the label: '$(page_label)'"
echo "  unfocused typing: slot 301 $(screen_slot 301 | jq -c .), label $(page_label) (unchanged)"
# The box's centre is [58,25] of the panel and the label's is [146,25], so the
# label's drawn centre (ctl screen) gives the box's: the same frame a player
# clicks.
SEARCH_X=$(awk -v x="$label_x" 'BEGIN { printf "%.0f", x - 88 }')
SEARCH_Y=$(awk -v y="$label_y" 'BEGIN { printf "%.0f", y }')
ctl click-at "$SEARCH_X" "$SEARCH_Y" >/dev/null || fail "the click on the search box failed"
ctl wait 2
ctl type "diamond" >/dev/null || fail "typing diamond into the search box failed"
# Both slots settle: the client applies the menu's slot updates one by one, so
# a single read can catch 302 before its old offer is cleared (run 50849738018:
# the loop saw it cleared, the very next read did not). The condition must hold
# on two consecutive reads, and every assertion below reads the captured
# values, never a fresh one, so the failure prints what was actually asserted.
d301=""; d302=""; dlabel=""
for _ in $(seq 1 40); do
    a=$(screen_slot 301 | jq -r '.item // empty')
    b=$(screen_slot 302 | jq -r '.item // empty')
    l=$(page_label)
    if [ "$a" = minecraft:diamond ] && [ -z "$b" ] && [ "$l" = 1 ]; then
        [ "$d301" = "$a" ] && [ "$d302" = "$b" ] && [ "$dlabel" = "$l" ] && break
        d301=$a; d302=$b; dlabel=$l
    else
        d301=""; d302=""; dlabel=""
    fi
    ctl wait 2 >/dev/null
done
[ "$d301" = minecraft:diamond ] \
    || fail "the search for diamond did not offer the diamond: slot 301 '$d301', slot 302 '$d302', label '$dlabel'"
[ "$dlabel" = 1 ] \
    || fail "one match is '$dlabel' page(s), expected 1 (slot 301 '$d301', slot 302 '$d302')"
[ -z "$d302" ] \
    || fail "one match offered more than one slot: slot 302 '$d302' (slot 301 '$d301', label '$dlabel')"
echo "  diamond: slot 301 $(screen_slot 301 | jq -c .), label $(page_label)"
ctl screenshot "$SHOT_DIR/storage-search.png" >/dev/null \
    || fail "the search screenshot was not written"
if [ "$SELFTEST" = 1 ]; then
    echo "(selftest, must fail) asserting the first list slot still offers the first resource after typing diamond)"
    [ "$(screen_slot 301 | jq -r '.item // empty')" = "${PAGE_ITEMS[0]}" ] \
        || fail "(selftest) the search filtered the list"
fi
for _ in $(seq 1 7); do ctl key backspace tap >/dev/null; ctl wait 1; done
for _ in $(seq 1 30); do
    [ "$(screen_slot 301 | jq -r '.item // empty')" = "${PAGE_ITEMS[0]}" ] && break
    ctl wait 2 >/dev/null
done
[ "$(screen_slot 301 | jq -r '.item // empty')" = "${PAGE_ITEMS[0]}" ] \
    || fail "clearing the search did not bring page 1 back: $(screen_slot 301)"
[ "$(page_label)" = 1 ] || fail "clearing the search left the label at '$(page_label)'"
echo "  cleared: slot 301 $(screen_slot 301 | jq -c .), label $(page_label)"
# stone matches minecraft:stone, minecraft:redstone, minecraft:glowstone and
# minecraft:glowstone_dust: four offers, in the storage's order (the redstone is
# resource 8 and the glowstone resource 56, past the first page, so the later
# slots are what prove the filter keeps the storage's order).
ctl type "stone" >/dev/null || fail "typing stone into the search box failed"
for _ in $(seq 1 30); do
    [ "$(screen_slot 303 | jq -r '.item // empty')" = minecraft:glowstone ] && break
    ctl wait 2 >/dev/null
done
[ "$(screen_slot 301 | jq -r '.item // empty')" = minecraft:stone ] \
    || fail "the search for stone does not offer the stone: $(screen_slot 301)"
[ "$(screen_slot 302 | jq -r '.item // empty')" = minecraft:redstone ] \
    || fail "the search for stone does not offer the redstone second: $(screen_slot 302)"
[ "$(screen_slot 303 | jq -r '.item // empty')" = minecraft:glowstone ] \
    || fail "the search for stone does not offer the glowstone third: $(screen_slot 303)"
echo "  stone: slot 301 $(screen_slot 301 | jq -c .), slot 302 $(screen_slot 302 | jq -c .), slot 303 $(screen_slot 303 | jq -c .)"
for _ in $(seq 1 5); do ctl key backspace tap >/dev/null; ctl wait 1; done
for _ in $(seq 1 30); do
    [ "$(screen_slot 302 | jq -r '.item // empty')" = minecraft:dirt ] && break
    ctl wait 2 >/dev/null
done
[ "$(screen_slot 301 | jq -r '.item // empty')" = "${PAGE_ITEMS[0]}" ] \
    || fail "clearing the second search did not bring page 1 back: $(screen_slot 301)"
[ "$(screen_slot 302 | jq -r '.item // empty')" = minecraft:dirt ] \
    || fail "the second clear did not restore the second resource: $(screen_slot 302)"
echo "  cleared again: slot 301 $(screen_slot 301 | jq -c .), label $(page_label)"
ctl close
ctl wait 4

ctl interact 40 64 0
ctl wait-for screen container --timeout 10 >/dev/null \
    || fail "the storage block opened no menu (screen=$(ctl screen | jq -c '{screen, title}'))"
ctl wait 8
for _ in $(seq 1 30); do
    [ -n "$(screen_button '>')" ] && break
    ctl wait 2 >/dev/null
done
[ -n "$(screen_button '>')" ] \
    || fail "page 1 of 2 draws no next arrow: $(ctl screen | jq -c '.buttons')"
for _ in $(seq 1 30); do
    [ "$(screen_slot 301 | jq -r '.item // empty')" = "${PAGE_ITEMS[0]}" ] && break
    ctl wait 2 >/dev/null
done
[ "$(screen_slot 301 | jq -r '.item // empty')" = "${PAGE_ITEMS[0]}" ] \
    || fail "page 1's first slot is $(screen_slot 301), expected ${PAGE_ITEMS[0]}"
[ "$(page_label)" = 1 ] || fail "page 1's label is '$(page_label)', expected '1'"
echo "  page 1: slot 301 $(screen_slot 301 | jq -c .), label $(page_label), next arrow at $(screen_button '>')"
NEXT_BUTTON=$(screen_button '>')
click_screen_button '>'
ctl wait 8
for _ in $(seq 1 30); do
    [ "$(screen_slot 301 | jq -r '.item // empty')" = "${PAGE_ITEMS[54]}" ] && break
    ctl wait 2 >/dev/null
done
[ "$(screen_slot 301 | jq -r '.item // empty')" = "${PAGE_ITEMS[54]}" ] \
    || fail "after the next arrow, the first slot is $(screen_slot 301), expected ${PAGE_ITEMS[54]}"
[ "$(page_label)" = 2 ] || fail "after the next arrow, the label is '$(page_label)', expected '2'"
echo "  page 2: slot 301 $(screen_slot 301 | jq -c .), label $(page_label), prev arrow at $(screen_button '<')"
ctl screenshot "$SHOT_DIR/storage-paging.png" >/dev/null \
    || fail "the paging screenshot was not written"
if [ "$SELFTEST" = 1 ]; then
    echo "(selftest, must fail) asserting the first list slot still offers the first resource after the page click)"
    [ "$(screen_slot 301 | jq -r '.item // empty')" = "${PAGE_ITEMS[0]}" ] \
        || fail "(selftest) the page click moved the list, not the first slot"
fi
click_screen_button '<'
ctl wait 8
for _ in $(seq 1 30); do
    [ "$(screen_slot 301 | jq -r '.item // empty')" = "${PAGE_ITEMS[0]}" ] && break
    ctl wait 2 >/dev/null
done
[ "$(screen_slot 301 | jq -r '.item // empty')" = "${PAGE_ITEMS[0]}" ] \
    || fail "the previous arrow did not bring page 1 back: $(screen_slot 301)"
[ "$(page_label)" = 1 ] || fail "the previous arrow left the label at '$(page_label)'"
echo "  back on page 1: slot 301 $(screen_slot 301 | jq -c .), label $(page_label)"
ctl close
ctl wait 4

echo "== the differential: a one-page storage draws no arrow, and a click there changes nothing =="
ctl command "execute in minecraft:the_end run setblock 42 64 0 $BLOCK"
ctl wait 8
expect_line "Inserted 1 x minecraft:stone (refused 0)." extradisks insert 42 64 0 minecraft:stone 1
expect_line "Inserted 1 x minecraft:dirt (refused 0)." extradisks insert 42 64 0 minecraft:dirt 1
expect_line "Inserted 1 x minecraft:diamond (refused 0)." extradisks insert 42 64 0 minecraft:diamond 1
ctl interact 42 64 0
ctl wait-for screen container --timeout 10 >/dev/null \
    || fail "the one-page storage block opened no menu (screen=$(ctl screen | jq -c '{screen, title}'))"
ctl wait 8
[ -z "$(screen_button '>')" ] \
    || fail "a one-page storage drew a next arrow: $(ctl screen | jq -c '.buttons')"
[ "$(page_label)" = 1 ] || fail "a one-page storage's label is '$(page_label)'"
echo "  one page: slot 301 $(screen_slot 301 | jq -c .), label $(page_label), no next arrow"
read -r page_x page_y <<<"$NEXT_BUTTON"
ctl click-at "$page_x" "$page_y" >/dev/null || fail "the click on the one-page screen failed"
ctl wait 6
[ "$(screen_slot 301 | jq -r '.item // empty')" = minecraft:stone ] \
    || fail "a click on a one-page storage changed its list: $(screen_slot 301)"
[ "$(page_label)" = 1 ] || fail "a click on a one-page storage changed its label: '$(page_label)'"
ctl close
ctl wait 4
ctl command "execute in minecraft:the_end run setblock 40 64 0 minecraft:air"
ctl command "execute in minecraft:the_end run setblock 40 64 0 $BLOCK"
ctl command "execute in minecraft:the_end run setblock 42 64 0 minecraft:air"
ctl wait 8
ctl command "clear @s"
ctl wait 4

echo "== the storage list: one take-only slot per resource, and the diamond slot takes the diamond =="
# Upstream's `Menus.getItemStorage()` lists every stored resource with its own
# slot and count. Here each list slot (301 on: Main slots 1..) offers one stack
# of one stored resource, so a player takes the resource they choose instead of
# the first one: three resources, three slots, and the third slot's diamond.
ctl command "clear @s"
ctl command "execute in minecraft:the_end run tp @s 40.5 64 2.5"
ctl wait 4
expect_line "Inserted 100 x minecraft:stone (refused 0)." extradisks insert 40 64 0 minecraft:stone 100
expect_line "Inserted 50 x minecraft:dirt (refused 0)." extradisks insert 40 64 0 minecraft:dirt 50
expect_line "Inserted 10 x minecraft:diamond (refused 0)." extradisks insert 40 64 0 minecraft:diamond 10
ctl interact 40 64 0
ctl wait-for screen container --timeout 10 >/dev/null \
    || fail "the storage block opened no menu (screen=$(ctl screen | jq -c '{screen, title}'))"
ctl wait 8
for _ in $(seq 1 20); do
    [ "$(screen_slot 303 | jq -r '.item // empty')" = minecraft:diamond ] && break
    ctl wait 2 >/dev/null
done
# One take-only slot per resource, each showing its resource and count (an
# offer is at most one stack: the stone's 100 read 64, the slot's own cap).
[ "$(screen_slot 301 | jq -r '.item // empty')" = minecraft:stone ] \
    || fail "the first list slot does not offer the stone: $(screen_slot 301)"
[ "$(screen_slot 301 | jq -r '.count // 0')" = 64 ] \
    || fail "the first list slot holds $(screen_slot 301), expected one 64-stone stack"
[ "$(screen_slot 302 | jq -r '.item // empty')" = minecraft:dirt ] \
    || fail "the second list slot does not offer the dirt: $(screen_slot 302)"
[ "$(screen_slot 302 | jq -r '.count // 0')" = 50 ] \
    || fail "the second list slot holds $(screen_slot 302), expected all 50 dirt"
[ "$(screen_slot 303 | jq -r '.item // empty')" = minecraft:diamond ] \
    || fail "the diamond has no slot of its own: $(screen_slot 303)"
[ "$(screen_slot 303 | jq -r '.count // 0')" = 10 ] \
    || fail "the diamond slot holds $(screen_slot 303), expected all 10"
echo "  list slots: $(for s in 301 302 303; do screen_slot "$s"; done | jq -cs '.')"
ctl screenshot "$SHOT_DIR/storage-list.png" >/dev/null \
    || fail "the storage list screenshot was not written"
ctl click-slot 303 shift >/dev/null || fail "cannot take the diamond from its slot"
ctl wait 4
ctl close
ctl wait 4
[ "$(count_of minecraft:diamond)" = 10 ] \
    || fail "the diamond did not reach the inventory: $(ctl inventory | jq -c '{hotbar,main}')"
expect_line "150 / 1,048,576 items in 2 resources" extradisks info 40 64 0
if [ "$SELFTEST" = 1 ]; then
    echo "(selftest, must fail) asserting the diamond slot took the stone instead)"
    [ "$(count_of minecraft:stone)" = 10 ] \
        || fail "(selftest) the diamond slot took the diamond, not the stone"
fi
ctl command "execute in minecraft:the_end run setblock 40 64 0 minecraft:air"
ctl command "execute in minecraft:the_end run setblock 40 64 0 $BLOCK"
ctl wait 8
ctl command "clear @s"
ctl wait 4

echo "== the menu's insert slot refuses a stack while the take-all offer holds the free space =="
# The insert slot is a storage slot: a click that could never be stored is
# refused at the slot (the block's MenuPart answers menu_slot_rules). The
# take-all slot keeps a stack out of the storage while the menu is open, so
# that stack is still the block's - the insert may not take its room. The
# take-all slot itself is never refused (a full block is exactly when a
# player needs to take from it), and once 64 are taken the same click lands.
ctl command "clear @s"
ctl wait 4
expect_line "Inserted 1,048,576 x minecraft:stone (refused 0).; 0 of 1,048,576 free" \
    extradisks insert 40 64 0 minecraft:stone 1048576
ctl command "execute in minecraft:the_end run tp @s 40.5 64 2.5"
ctl wait 4
ctl interact 40 64 0
ctl wait-for screen container --timeout 10 >/dev/null \
    || fail "the full storage block opened no menu (screen=$(ctl screen | jq -c '{screen, title}'))"
ctl wait 8
for _ in $(seq 1 20); do
    [ "$(screen_slot 301 | jq -r '.item // empty')" = minecraft:stone ] && break
    ctl wait 2 >/dev/null
done
[ "$(screen_slot 301 | jq -r '.count // 0')" = 64 ] \
    || fail "the take-all slot does not offer a stack on a full storage: $(screen_slot 301)"
echo "  take-all offer: $(screen_slot 301)"
# The offer is out of the storage: 64 of 1,048,576 read free, and the block's
# total (storage + offer) is still exactly its capacity.
expect_line "1,048,512 / 1,048,576 items in 1 resources, 64 free" extradisks info 40 64 0
ctl give minecraft:stone 64
ctl wait 4
stone=$(ctl screen | jq -r '[.slots[] | select(.item == "minecraft:stone" and .slot < 100)][0].slot // empty')
[ -n "$stone" ] || fail "no stone in the inventory: $(ctl screen | jq -c '[.slots[] | select(.item != null)]')"
ctl click-slot "$stone" >/dev/null || fail "cannot pick up the stone"
ctl wait 1
ctl click-slot 300 >/dev/null || fail "cannot click the insert slot"
ctl wait 4
menu_insert=$(screen_slot 300)
[ "$(jq -r '.item // empty' <<<"$menu_insert")" = "" ] \
    || fail "the insert slot took the stack the block cannot hold: $menu_insert"
ctl screenshot "$SHOT_DIR/menu-full-refused.png" >/dev/null \
    || fail "the refused-insert screenshot was not written"
ctl close
ctl wait 4
[ "$(count_of minecraft:stone)" = 64 ] \
    || fail "the refused stack did not stay in the inventory: $(ctl inventory | jq -c '{hotbar,main}')"
expect_line "1,048,576 / 1,048,576 items in 1 resources, 0 free" extradisks info 40 64 0
if [ "$SELFTEST" = 1 ]; then
    echo "(selftest, must fail) asserting the refused insert grew the full storage)"
    expect_line "1,048,640 / 1,048,576 items" extradisks info 40 64 0
fi
echo "== ... and the take-all slot still gives a stack from the full storage =="
ctl interact 40 64 0
ctl wait-for screen container --timeout 10 >/dev/null \
    || fail "the full storage block did not reopen its menu (screen=$(ctl screen | jq -c '{screen, title}'))"
ctl wait 8
for _ in $(seq 1 20); do
    [ "$(screen_slot 301 | jq -r '.item // empty')" = minecraft:stone ] && break
    ctl wait 2 >/dev/null
done
[ "$(screen_slot 301 | jq -r '.item // empty')" = minecraft:stone ] \
    || fail "the take-all slot is empty on a full storage: $(screen_slot 301)"
ctl click-slot 301 shift >/dev/null || fail "cannot take from the take-all slot of a full storage"
ctl wait 4
[ "$(count_of minecraft:stone)" = 128 ] \
    || fail "the take from the take-all slot did not reach the inventory: $(ctl inventory | jq -c '{hotbar,main}')"
echo "== ... and with room again the same click lands =="
stone=$(ctl screen | jq -r '[.slots[] | select(.item == "minecraft:stone" and .slot < 100)][0].slot // empty')
[ -n "$stone" ] || fail "no stone in the inventory to click back in: $(ctl screen | jq -c '[.slots[] | select(.item != null)]')"
ctl click-slot "$stone" >/dev/null || fail "cannot pick the stone up again"
ctl wait 1
ctl click-slot 300 >/dev/null || fail "cannot click the insert slot once there is room"
ctl wait 4
ctl close
ctl wait 4
expect_line "1,048,576 / 1,048,576 items in 1 resources, 0 free" extradisks info 40 64 0
[ "$(count_of minecraft:stone)" = 64 ] \
    || fail "the landed click did not take the 64 in: $(ctl inventory | jq -c '{hotbar,main}')"
# Leave the block as the later phases expect it: placed and empty.
ctl command "execute in minecraft:the_end run setblock 40 64 0 minecraft:air"
ctl command "execute in minecraft:the_end run setblock 40 64 0 $BLOCK"
ctl wait 8
expect_line "0 / 1,048,576 items in 0 resources, 1,048,576 free" extradisks info 40 64 0
ctl command "clear @s"
ctl wait 4

echo "== the storage block's menu: a 64-stone stack into the insert slot, out of the take-all slot =="
# The menu is the block's own (`data/extradisks/horizon/menu/storage.json`, opened
# by the container declared in `register`): slot 300 is the insert, 301 the
# take-all. The storage block no longer has the right-click shortcut - the GUI is
# the interface, as upstream's menu is.
# An empty hand opens the block (a held block item would place instead), so the
# stone is given only once the menu is open.
ctl command "clear @s"
ctl command "execute in minecraft:the_end run tp @s 40.5 64 2.5"
ctl wait 4
ctl interact 40 64 0
ctl wait-for screen container --timeout 10 >/dev/null \
    || fail "the storage block opened no menu (screen=$(ctl screen | jq -c '{screen, title}'))"
ctl wait 8
ctl screen | jq -e '.screen == "container" and (([.title[]?.text] | join("")) | contains("1024k Storage Block"))' >/dev/null \
    || fail "the storage block opened no menu: $(ctl screen | jq -c '{screen, container, title}')"
echo "  menu: $(ctl screen | jq -c '{screen, title: ((.title // []) | map(.text) | join(""))}')"
ctl give minecraft:stone 64
ctl wait 4
stone=$(ctl screen | jq -r '[.slots[] | select(.item == "minecraft:stone")][0].slot // empty')
[ -n "$stone" ] || fail "no stone in the inventory: $(ctl screen | jq -c '[.slots[] | select(.item != null)]')"
ctl click-slot "$stone" >/dev/null || fail "cannot pick up the stone"
ctl wait 1
ctl click-slot 300 >/dev/null || fail "cannot put the stone in the insert slot"
ctl wait 4
ctl close
ctl wait 4
expect_line "64 / 1,048,576 items in 1 resources, 1,048,512 free" extradisks info 40 64 0
if [ "$SELFTEST" = 1 ]; then
    echo "(selftest, must fail) asserting the menu insert left the storage empty)"
    expect_line "0 / 1,048,576 items" extradisks info 40 64 0
fi
echo "== ... and the take-all slot gives the 64 back =="
ctl interact 40 64 0
ctl wait-for screen container --timeout 10 >/dev/null \
    || fail "the storage block did not reopen its menu (screen=$(ctl screen | jq -c '{screen, title}'))"
ctl wait 8
for _ in $(seq 1 20); do
    [ "$(screen_slot 301 | jq -r '.item // empty')" = minecraft:stone ] && break
    ctl wait 2 >/dev/null
done
[ "$(screen_slot 301 | jq -r '.item // empty')" = minecraft:stone ] \
    || fail "the take-all slot is empty: $(screen_slot 301)"
[ "$(screen_slot 301 | jq -r '.count // 0')" = 64 ] \
    || fail "the take-all slot holds $(screen_slot 301), expected 64 stone"
ctl screenshot "$SHOT_DIR/storage-menu.png" >/dev/null \
    || fail "the storage menu screenshot was not written"
ctl click-slot 301 shift >/dev/null || fail "cannot take the 64 from the take-all slot"
ctl wait 4
ctl close
ctl wait 4
[ "$(count_of minecraft:stone)" = 64 ] \
    || fail "the 64 came not back: $(ctl inventory | jq -c '{hotbar,main}')"
expect_line "0 / 1,048,576 items in 0 resources, 1,048,576 free" extradisks info 40 64 0

echo "== the differential: the same clicks move a stack through a vanilla barrel's menu =="
ctl command "clear @s"
ctl command "execute in minecraft:the_end run setblock 42 64 2 minecraft:barrel"
ctl wait 8
ctl command "execute in minecraft:the_end run tp @s 42.5 64 3.5"
ctl wait 6
ctl interact 42 64 2
ctl wait-for screen container --timeout 10 >/dev/null \
    || fail "the barrel opened no menu (screen=$(ctl screen | jq -c '{screen, title}'))"
ctl wait 8
ctl screen | jq -e '.screen == "container" and (([.title[]?.text] | join("")) | contains("Barrel"))' >/dev/null \
    || fail "the barrel opened no menu: $(ctl screen | jq -c '{screen, container, title}')"
ctl give minecraft:stone 64
ctl wait 4
stone=$(ctl screen | jq -r '[.slots[] | select(.item == "minecraft:stone")][0].slot // empty')
[ -n "$stone" ] || fail "no stone in the inventory: $(ctl screen | jq -c '[.slots[] | select(.item != null)]')"
ctl click-slot "$stone" >/dev/null || fail "cannot pick up the stone (barrel)"
ctl wait 1
ctl click-slot 300 >/dev/null || fail "cannot put the stone in the barrel"
ctl wait 4
[ "$(container_count 42 64 2)" = 64 ] \
    || fail "the barrel holds $(container_count 42 64 2), expected 64: the click path itself is broken"
ctl click-slot 300 shift >/dev/null || fail "cannot take the stone back from the barrel"
ctl wait 4
ctl close
ctl wait 4
[ "$(count_of minecraft:stone)" = 64 ] \
    || fail "the stone did not come back from the barrel: $(ctl inventory | jq -c '{hotbar,main}')"
ctl command "clear @s"
ctl wait 4

echo "== a hopper pushes into the storage block and pulls out of it (the item capability) =="
# The block entity answers the game's item capability over the storage it
# already has, so a hopper's own automation path moves items through it: the
# hopper above ejects one item per operation (8 ticks each), so 64 items take
# 512 ticks and the loop waits for the hopper to empty instead of sleeping a
# guessed time.
HOP_X=40; HOP_Y=64; HOP_Z=9
ctl command "execute in minecraft:the_end run setblock $HOP_X $HOP_Y $HOP_Z $BLOCK"
ctl command "execute in minecraft:the_end run setblock $HOP_X $((HOP_Y + 1)) $HOP_Z minecraft:hopper"
ctl wait 8
ctl command "item replace block $HOP_X $((HOP_Y + 1)) $HOP_Z container.0 with minecraft:stone 64"
ctl wait 4
echo "  hopper above: $(container_summary $HOP_X $((HOP_Y + 1)) $HOP_Z)"
for _ in $(seq 1 90); do
    [ "$(container_count $HOP_X $((HOP_Y + 1)) $HOP_Z)" = 0 ] && break
    ctl wait 10 >/dev/null
done
[ "$(container_count $HOP_X $((HOP_Y + 1)) $HOP_Z)" = 0 ] \
    || fail "the hopper above did not empty into the storage block: $(container_summary $HOP_X $((HOP_Y + 1)) $HOP_Z)"
expect_line "64 / 1,048,576 items in 1 resources, 1,048,512 free" extradisks info $HOP_X $HOP_Y $HOP_Z
ctl command "execute in minecraft:the_end run tp @s 42.5 64 6.5"
ctl wait 6
ctl look-at $HOP_X.5 $((HOP_Y + 1)) $HOP_Z.5 >/dev/null 2>&1 || true
ctl wait 4
ctl screenshot "$SHOT_DIR/hopper-push.png" >/dev/null \
    || fail "the hopper push screenshot was not written"
echo "== ... and a hopper below the block takes them back =="
ctl command "execute in minecraft:the_end run setblock $HOP_X $((HOP_Y - 1)) $HOP_Z minecraft:hopper"
ctl wait 4
for _ in $(seq 1 90); do
    [ "$(container_count $HOP_X $((HOP_Y - 1)) $HOP_Z)" = 64 ] && break
    ctl wait 10 >/dev/null
done
expect_line "0 / 1,048,576 items in 0 resources, 1,048,576 free" extradisks info $HOP_X $HOP_Y $HOP_Z
[ "$(container_count $HOP_X $((HOP_Y - 1)) $HOP_Z)" = 64 ] \
    || fail "the hopper below did not take the 64 back: $(container_summary $HOP_X $((HOP_Y - 1)) $HOP_Z)"
if [ "$SELFTEST" = 1 ]; then
    echo "(selftest, must fail) asserting the pulled storage still holds its 64 through the capability)"
    expect_line "64 / 1,048,576 items" extradisks info $HOP_X $HOP_Y $HOP_Z
fi
echo "== the differential: the same hopper pair moves items through a vanilla barrel =="
# The hopper pair itself works in this arena: the same two hoppers move 8
# stone through a vanilla barrel (the count is the storage's assertion, this
# one only proves the pair moves items at all).
BAR_X=44; BAR_Y=64; BAR_Z=9
ctl command "execute in minecraft:the_end run setblock $BAR_X $BAR_Y $BAR_Z minecraft:barrel"
ctl command "execute in minecraft:the_end run setblock $BAR_X $((BAR_Y + 1)) $BAR_Z minecraft:hopper"
ctl wait 8
ctl command "item replace block $BAR_X $((BAR_Y + 1)) $BAR_Z container.0 with minecraft:stone 8"
ctl wait 4
for _ in $(seq 1 30); do
    [ "$(container_count $BAR_X $((BAR_Y + 1)) $BAR_Z)" = 0 ] && break
    ctl wait 10 >/dev/null
done
[ "$(container_count $BAR_X $BAR_Y $BAR_Z)" = 8 ] \
    || fail "the hopper above did not push into the barrel: $(container_summary $BAR_X $((BAR_Y + 1)) $BAR_Z) / $(container_summary $BAR_X $BAR_Y $BAR_Z)"
ctl command "execute in minecraft:the_end run setblock $BAR_X $((BAR_Y - 1)) $BAR_Z minecraft:hopper"
ctl wait 4
for _ in $(seq 1 30); do
    [ "$(container_count $BAR_X $((BAR_Y - 1)) $BAR_Z)" = 8 ] && break
    ctl wait 10 >/dev/null
done
[ "$(container_count $BAR_X $BAR_Y $BAR_Z)" = 0 ] \
    && [ "$(container_count $BAR_X $((BAR_Y - 1)) $BAR_Z)" = 8 ] \
    || fail "the hopper below did not pull from the barrel: barrel $(container_summary $BAR_X $BAR_Y $BAR_Z), hopper $(container_summary $BAR_X $((BAR_Y - 1)) $BAR_Z)"

echo "== the raw withering processor smelts into the withering processor (200 ticks) =="
# The jar's one recipe that needs nothing from refinedstorage:
# data/extradisks/recipe/withering_processor.json, a plain minecraft:smelting
# (cookingtime 200, experience 0.5). The furnace is primed through the game's
# own /item command (slot 0 input, 1 fuel, 2 output) and read through
# ctl container, so no menu or renderer is involved.
furnace_at 36 64 8
furnace_put 36 64 8 0 extradisks:raw_withering_processor 1
furnace_put 36 64 8 1 minecraft:coal 1
echo "  primed: input $(furnace_slot 36 64 8 0), output $(furnace_slot 36 64 8 2)"
[ "$(furnace_slot 36 64 8 0)" = "extradisks:raw_withering_processor x1" ] \
    && [ "$(furnace_slot 36 64 8 2)" = empty ] \
    || fail "the furnace was not primed with one raw processor: $(ctl container 36 64 8)"
ctl wait 160
echo "  after ~160 of 200 ticks: input $(furnace_slot 36 64 8 0), output $(furnace_slot 36 64 8 2)"
[ "$(furnace_slot 36 64 8 0)" = "extradisks:raw_withering_processor x1" ] \
    && [ "$(furnace_slot 36 64 8 2)" = empty ] \
    || fail "the raw processor cooked before its 200-tick cookingtime: $(ctl container 36 64 8)"
ctl wait 60
echo "  after ~220 of 200 ticks: input $(furnace_slot 36 64 8 0), output $(furnace_slot 36 64 8 2)"
[ "$(furnace_slot 36 64 8 2)" = "extradisks:withering_processor x1" ] \
    || fail "the smelting recipe made $(furnace_slot 36 64 8 2), not one withering processor"
[ "$(furnace_slot 36 64 8 0)" = empty ] \
    || fail "the smelted raw processor was not consumed: $(ctl container 36 64 8)"
# The differential: the same furnace fed the smelted processor. The jar has
# no recipe for it, so it stays in the input and the output stays empty.
furnace_at 36 64 10
furnace_put 36 64 10 0 extradisks:withering_processor 1
furnace_put 36 64 10 1 minecraft:coal 1
ctl wait 230
echo "  the withering processor after 230 ticks: input $(furnace_slot 36 64 10 0), output $(furnace_slot 36 64 10 2) (no recipe for it)"
[ "$(furnace_slot 36 64 10 0)" = "extradisks:withering_processor x1" ] \
    && [ "$(furnace_slot 36 64 10 2)" = empty ] \
    || fail "the withering processor cooked without a recipe: $(ctl container 36 64 10)"
if [ "$SELFTEST" = 1 ]; then
    echo "(selftest, must fail) asserting the unsmeltable withering processor cooked too)"
    [ "$(furnace_slot 36 64 10 2)" = "extradisks:withering_processor x1" ] \
        || fail "the differential furnace's output is empty (the withering processor has no recipe)"
fi

echo "== the withering processors are inert items, refused as disks =="
# A processor is a crafting component upstream (the raw one is assembled from
# Refined Storage's parts, the other smelts from it): this port has no
# withering machine to give it a behaviour, so what must hold is that each
# arrives as an ordinary stackable item, carries no storage component, and
# the disk command refuses it by name.
for proc in raw_withering_processor withering_processor; do
    PROC="extradisks:$proc"
    ctl command "clear @s"
    ctl wait 4
    ctl give "$PROC" 2 || fail "the game refused to give $PROC"
    ctl wait 4
    ctl select "$PROC" >/dev/null || fail "no $PROC in the hotbar"
    ctl wait 4
    got=$(count_of "$PROC")
    echo "  $PROC in the inventory: $got (expected 2)"
    [ "$got" = 2 ] || fail "the inventory holds $got of $PROC, expected 2: $(ctl inventory | jq -c '{hotbar,main}')"
    PROC_LINE=$(held_item_line "$PROC")
    [ -n "$PROC_LINE" ] || fail "no /data get reply for $PROC: $(ctl messages 8 | jq -c '.chat')"
    echo "  $PROC_LINE" >&2
    [[ "$PROC_LINE" != *'"extradisks:storage"'* ]] \
        || fail "the processor carries an item storage component: $PROC_LINE"
    [[ "$PROC_LINE" != *'"extradisks:fluid_storage"'* ]] \
        || fail "the processor carries a fluid storage component: $PROC_LINE"
    expect_line "Hold an Extra Disks storage disk first (this is $PROC)." extradisks disk info
done
if [ "$SELFTEST" = 1 ]; then
    echo "(selftest, must fail) asserting the withering processor is read as a disk)"
    expect_line "The held infinite storage disk: 0 / 18,446,744,073,709,551,615 items in 0 resources, 18,446,744,073,709,551,615 free" extradisks disk info
fi
ctl command "clear @s"
ctl wait 4

echo "== the eight item storage parts are inert items, refused as disks =="
# A part is a crafting component upstream (Refined Storage's storage part
# item): this port has no drive or network to give it a storage behaviour, so
# what must hold is that it arrives as an ordinary stackable item, carries no
# storage component, and the disk command refuses it by name. The infinite
# item disk is the differential: the same command reads it, and the same
# inventory line shows its component once it holds items.
for part in 256k 1024k 4096k 16384k 65536k 262144k 1048576k infinite; do
    PART="extradisks:${part}_item_storage_part"
    ctl command "clear @s"
    ctl wait 4
    ctl give "$PART" 3 || fail "the game refused to give $PART"
    ctl wait 4
    ctl select "$PART" >/dev/null || fail "no $PART in the hotbar"
    ctl wait 4
    got=$(count_of "$PART")
    echo "  $PART in the inventory: $got (expected 3)"
    [ "$got" = 3 ] || fail "the inventory holds $got of $PART, expected 3: $(ctl inventory | jq -c '{hotbar,main}')"
    PART_LINE=$(held_item_line "$PART")
    [ -n "$PART_LINE" ] || fail "no /data get reply for $PART: $(ctl messages 8 | jq -c '.chat')"
    echo "  $PART_LINE" >&2
    [[ "$PART_LINE" != *'"extradisks:storage"'* ]] \
        || fail "the part carries a storage component: $PART_LINE"
    expect_line "Hold an Extra Disks storage disk first (this is $PART)." extradisks disk info
done
if [ "$SELFTEST" = 1 ]; then
    echo "(selftest, must fail) asserting the infinite item storage part is read as a disk)"
    expect_line "The held infinite storage disk: 0 / 18,446,744,073,709,551,615 items in 0 resources, 18,446,744,073,709,551,615 free" extradisks disk info
fi
echo "== the differential: the infinite item disk is read by the same command =="
ctl command "clear @s"
ctl wait 2
ctl give "$DISK_INFINITE" 1
ctl wait 4
ctl select "$DISK_INFINITE"
ctl wait 4
expect_line "The held infinite storage disk: 0 / 18,446,744,073,709,551,615 items in 0 resources, 18,446,744,073,709,551,615 free" extradisks disk info
expect_line "Inserted 1,000 x minecraft:diamond (refused 0). The held infinite storage disk: 1,000 / 18,446,744,073,709,551,615 items in 1 resources, 18,446,744,073,709,550,615 free" \
    extradisks disk insert minecraft:diamond 1000
DISK_LINE=$(held_item_line "$DISK_INFINITE")
[ -n "$DISK_LINE" ] || fail "no /data get reply for $DISK_INFINITE: $(ctl messages 8 | jq -c '.chat')"
echo "  $DISK_LINE" >&2
[[ "$DISK_LINE" == *'"extradisks:storage"'* ]] \
    || fail "the differential disk shows no storage component: $DISK_LINE"
echo "  the differential disk carries the component the eight parts do not"
ctl command "clear @s"
ctl wait 4

echo "== the five fluid storage parts are inert items, refused as disks =="
# A part is a crafting component upstream (Refined Storage's storage part
# item): this port has no drive or network to give it a storage behaviour, so
# what must hold is that it arrives as an ordinary stackable item, carries no
# storage component, and the disk command refuses it by name. The infinite
# fluid disk is the differential: the same command reads it, and the same
# inventory line shows its component once it holds fluid.
for part in 16384b 65536b 262144b 1048576b infinite; do
    PART="extradisks:${part}_fluid_storage_part"
    ctl command "clear @s"
    ctl wait 4
    ctl give "$PART" 3 || fail "the game refused to give $PART"
    ctl wait 4
    ctl select "$PART" >/dev/null || fail "no $PART in the hotbar"
    ctl wait 4
    got=$(count_of "$PART")
    echo "  $PART in the inventory: $got (expected 3)"
    [ "$got" = 3 ] || fail "the inventory holds $got of $PART, expected 3: $(ctl inventory | jq -c '{hotbar,main}')"
    PART_LINE=$(held_item_line "$PART")
    [ -n "$PART_LINE" ] || fail "no /data get reply for $PART: $(ctl messages 8 | jq -c '.chat')"
    echo "  $PART_LINE" >&2
    [[ "$PART_LINE" != *'"extradisks:fluid_storage"'* ]] \
        || fail "the part carries a fluid storage component: $PART_LINE"
    expect_line "Hold an Extra Disks fluid storage disk first (this is $PART)." extradisks fluid disk info
done
echo "== the differential: the infinite fluid disk is read by the same command =="
ctl command "clear @s"
ctl wait 2
ctl give "$FLUID_DISK_INFINITE" 1
ctl wait 4
ctl select "$FLUID_DISK_INFINITE"
ctl wait 4
expect_line "The held infinite fluid storage disk: 0 / 18,446,744,073,709,551,615 mB in 0 resources, 18,446,744,073,709,551,615 free" extradisks fluid disk info
expect_line "Inserted 1,000 x minecraft:water (refused 0). The held infinite fluid storage disk: 1,000 / 18,446,744,073,709,551,615 mB in 1 resources, 18,446,744,073,709,550,615 free" \
    extradisks fluid disk insert minecraft:water 1000
DISK_LINE=$(held_item_line "$FLUID_DISK_INFINITE")
[ -n "$DISK_LINE" ] || fail "no /data get reply for $FLUID_DISK_INFINITE: $(ctl messages 8 | jq -c '.chat')"
echo "  $DISK_LINE" >&2
[[ "$DISK_LINE" == *'"extradisks:fluid_storage"'* ]] \
    || fail "the differential disk shows no fluid storage component: $DISK_LINE"
echo "  the differential disk carries the component the five parts do not"
ctl command "clear @s"
ctl wait 4

echo "== the five chemical storage parts are inert items, refused as disks =="
# A part is a crafting component upstream (Refined Storage's storage part
# item): this port has no drive or network to give it a storage behaviour, and
# the pin knows no chemical resource at all, so what must hold is that each
# arrives as an ordinary stackable item, carries neither storage component,
# and the disk command refuses it by name. The infinite item disk is the
# differential: the same command reads it, and the same inventory line shows
# its component once it holds items.
for part in 65536b 262144b 1048576b 8388608b infinite; do
    PART="extradisks:${part}_chemical_storage_part"
    ctl command "clear @s"
    ctl wait 4
    ctl give "$PART" 3 || fail "the game refused to give $PART"
    ctl wait 4
    ctl select "$PART" >/dev/null || fail "no $PART in the hotbar"
    ctl wait 4
    got=$(count_of "$PART")
    echo "  $PART in the inventory: $got (expected 3)"
    [ "$got" = 3 ] || fail "the inventory holds $got of $PART, expected 3: $(ctl inventory | jq -c '{hotbar,main}')"
    PART_LINE=$(held_item_line "$PART")
    [ -n "$PART_LINE" ] || fail "no /data get reply for $PART: $(ctl messages 8 | jq -c '.chat')"
    echo "  $PART_LINE" >&2
    [[ "$PART_LINE" != *'"extradisks:storage"'* ]] \
        || fail "the part carries an item storage component: $PART_LINE"
    [[ "$PART_LINE" != *'"extradisks:fluid_storage"'* ]] \
        || fail "the part carries a fluid storage component: $PART_LINE"
    expect_line "Hold an Extra Disks storage disk first (this is $PART)." extradisks disk info
done
echo "== the differential: the infinite item disk is read by the same command =="
ctl command "clear @s"
ctl wait 2
ctl give "$DISK_INFINITE" 1
ctl wait 4
ctl select "$DISK_INFINITE"
ctl wait 4
expect_line "The held infinite storage disk: 0 / 18,446,744,073,709,551,615 items in 0 resources, 18,446,744,073,709,551,615 free" extradisks disk info
expect_line "Inserted 1,000 x minecraft:diamond (refused 0). The held infinite storage disk: 1,000 / 18,446,744,073,709,551,615 items in 1 resources, 18,446,744,073,709,550,615 free" \
    extradisks disk insert minecraft:diamond 1000
DISK_LINE=$(held_item_line "$DISK_INFINITE")
[ -n "$DISK_LINE" ] || fail "no /data get reply for $DISK_INFINITE: $(ctl messages 8 | jq -c '.chat')"
echo "  $DISK_LINE" >&2
[[ "$DISK_LINE" == *'"extradisks:storage"'* ]] \
    || fail "the differential disk shows no storage component: $DISK_LINE"
echo "  the differential disk carries the component the five parts do not"
ctl command "clear @s"
ctl wait 4

echo "== the infinite fluid storage block places and starts empty =="
ctl command "execute in minecraft:the_end run setblock 36 64 12 $FLUID_BLOCK_INFINITE"
ctl wait 12
ctl block 36 64 12 | jq -e --arg b "$FLUID_BLOCK_INFINITE" '.block == $b' >/dev/null \
    || fail "the infinite fluid block did not place: $(ctl block 36 64 12)"
echo "  block(36,64,12): $(ctl block 36 64 12 | jq -c '{block,state}')"
expect_line "0 / 18,446,744,073,709,551,615 mB in 0 resources, 18,446,744,073,709,551,615 free" extradisks fluid info 36 64 12

echo "== the infinite fluid block keeps growing past every finite rung =="
# The command's count is an i32, so one insert is at most 2,147,483,647; two of
# them prove the storage is not cut to any finite capacity, and a third that is
# not refused proves there is no full state.
expect_line "Inserted 2,147,483,647 x minecraft:water (refused 0).; 18,446,744,071,562,067,968 of 18,446,744,073,709,551,615 free" \
    extradisks fluid insert 36 64 12 minecraft:water 2147483647
expect_line "Inserted 2,147,483,647 x minecraft:water (refused 0).; 18,446,744,069,414,584,321 of 18,446,744,073,709,551,615 free" \
    extradisks fluid insert 36 64 12 minecraft:water 2147483647
expect_line "4,294,967,294 / 18,446,744,073,709,551,615 mB in 1 resources, 18,446,744,069,414,584,321 free" extradisks fluid info 36 64 12
expect_line "Inserted 64 x minecraft:water (refused 0).; 18,446,744,069,414,584,257 of 18,446,744,073,709,551,615 free" \
    extradisks fluid insert 36 64 12 minecraft:water 64
ctl give minecraft:bucket 1
ctl wait 4
expect_line "Extracted 1,000 x minecraft:water into your bucket (the storage had 4,294,967,358, 4,294,966,358 stayed).; 18,446,744,069,414,585,257 of 18,446,744,073,709,551,615 free" \
    extradisks fluid extract 36 64 12 minecraft:water 1000
ctl command "clear @s"
ctl wait 4

echo "== a comparator reads the infinite fluid storage's tiny fraction as 1 =="
# 4,294,966,358 of 18,446,744,073,709,551,615 is a tiny fraction: the formula
# floors to 0 and adds 1 for a non-empty storage, so the read is 1 - not 0
# (empty) and not 15 (full, which this rung can never be).
ctl command "execute in minecraft:the_end run setblock 37 64 12 minecraft:comparator[facing=west]"
ctl command "execute in minecraft:the_end run setblock 38 64 12 minecraft:redstone_wire"
ctl wait 8
expect_power 38 64 12 1
if [ "$SELFTEST" = 1 ]; then
    echo "(selftest, must fail) asserting the infinite fluid storage reads 0 through the comparator, not 1)"
    expect_power 38 64 12 0
fi

echo "== the 1048576b fluid block refuses the same insert past 1,048,576,000 (the differential) =="
ctl command "execute in minecraft:the_end run setblock 36 64 16 $FLUID_BLOCK1048576"
ctl wait 8
expect_line "Inserted 1,048,576,000 x minecraft:water (refused 1,098,907,647).; 0 of 1,048,576,000 free" \
    extradisks fluid insert 36 64 16 minecraft:water 2147483647
expect_line "1,048,576,000 / 1,048,576,000 mB in 1 resources, 0 free" extradisks fluid info 36 64 16

echo "== the held infinite fluid disk carries far past every finite rung =="
ctl give "$FLUID_DISK_INFINITE" 1
ctl wait 4
ctl select "$FLUID_DISK_INFINITE"
ctl wait 4
expect_line "The held infinite fluid storage disk: 0 / 18,446,744,073,709,551,615 mB in 0 resources, 18,446,744,073,709,551,615 free" \
    extradisks fluid disk info
expect_line "Inserted 2,147,483,647 x minecraft:water (refused 0). The held infinite fluid storage disk: 2,147,483,647 / 18,446,744,073,709,551,615 mB in 1 resources, 18,446,744,071,562,067,968 free" \
    extradisks fluid disk insert minecraft:water 2147483647
expect_line "Inserted 2,147,483,647 x minecraft:water (refused 0). The held infinite fluid storage disk: 4,294,967,294 / 18,446,744,073,709,551,615 mB in 1 resources, 18,446,744,069,414,584,321 free" \
    extradisks fluid disk insert minecraft:water 2147483647
ctl give minecraft:bucket 1
ctl wait 4
ctl select "$FLUID_DISK_INFINITE"
ctl wait 4
expect_line "Extracted 1,000 x minecraft:water into your bucket (the storage had 4,294,967,294, 4,294,966,294 stayed). The held infinite fluid storage disk: 4,294,966,294 / 18,446,744,073,709,551,615 mB in 1 resources, 18,446,744,069,414,585,321 free" \
    extradisks fluid disk extract minecraft:water 1000
[ "$(count_of minecraft:water_bucket)" -ge 1 ] \
    || fail "the extracted water is not in a bucket: $(ctl inventory | jq -c '{hotbar,main}')"
ctl command "clear @s"
ctl wait 4

echo "== the infinite fluid block's loot table drops it, and its item carries the fluid =="
ctl command "gamemode survival @s"
ctl command "clear @s"
ctl give minecraft:iron_pickaxe 1
ctl wait 4
ctl select minecraft:iron_pickaxe
ctl command "execute in minecraft:the_end run setblock 36 64 18 $FLUID_BLOCK_INFINITE"
ctl wait 8
expect_line "Inserted 100 x minecraft:water (refused 0).; 18,446,744,073,709,551,515 of 18,446,744,073,709,551,615 free" \
    extradisks fluid insert 36 64 18 minecraft:water 100
ctl command "execute in minecraft:the_end run tp @s 36.5 64 19.5"
ctl wait 6
ctl look-at-block 36 64 18 >/dev/null 2>&1 || true
reply=$(ctl break 36 64 18) || fail "cannot break the infinite fluid storage block: $reply"
echo "  $FLUID_BLOCK_INFINITE: $reply"
ctl wait 6
got=$(jq -r --arg d "$FLUID_BLOCK_INFINITE" '.drops[$d] // 0' <<<"$reply")
[ "$got" -ge 1 ] || fail "the infinite fluid storage block dropped $got of itself: $reply"
[ "$(count_of minecraft:water_bucket)" = 0 ] \
    || fail "the breaker got the infinite contents instead of the item: $(ctl inventory | jq -c '[.hotbar[] | select(.item != null)]')"
ctl collect 8 >/dev/null 2>&1 || true
ctl wait 10
DROP_LINE=$(carried_line "$FLUID_BLOCK_INFINITE")
[ -n "$DROP_LINE" ] || fail "no /data get reply for the picked-up infinite fluid block: $(ctl messages 8 | jq -c '.chat')"
echo "  $DROP_LINE" >&2
eval "$(python3 "$PORT/tools/parse_drop.py" "$DROP_LINE" "$FLUID_BLOCK_INFINITE" 100 extradisks:fluid_storage)" \
    || fail "the dropped infinite fluid block does not carry its 100 mB: $DROP_LINE"
[ "${ok:-0}" = 1 ] || fail "the carried infinite fluid storage did not parse: $DROP_LINE"
echo "  the picked-up infinite fluid block carries $carried mB ($component)"
place_kept 36 64 18 "$FLUID_BLOCK_INFINITE"
expect_line "100 / 18,446,744,073,709,551,615 mB in 1 resources, 18,446,744,073,709,551,515 free" extradisks fluid info 36 64 18
ctl command "gamemode creative @s"
ctl command "clear @s"
ctl wait 4

echo "== the 1048576b fluid storage block places and starts empty =="
ctl command "execute in minecraft:the_end run setblock 42 64 30 $FLUID_BLOCK1048576"
ctl wait 12
ctl block 42 64 30 | jq -e --arg b "$FLUID_BLOCK1048576" '.block == $b' >/dev/null \
    || fail "the 1048576b fluid block did not place: $(ctl block 42 64 30)"
echo "  block(42,64,30): $(ctl block 42 64 30 | jq -c '{block,state}')"
expect_line "0 / 1,048,576,000 mB in 0 resources, 1,048,576,000 free" extradisks fluid info 42 64 30

echo "== the 1048576b fluid capacity is exact: 1,048,576,000 mB, then one more is refused =="
expect_line "Inserted 1,048,576,000 x minecraft:water (refused 0).; 0 of 1,048,576,000 free" \
    extradisks fluid insert 42 64 30 minecraft:water 1048576000
expect_line "1,048,576,000 / 1,048,576,000 mB in 1 resources, 0 free" extradisks fluid info 42 64 30
expect_line "Refused: minecraft:water does not fit (the storage takes no more).; 0 of 1,048,576,000 free" \
    extradisks fluid insert 42 64 30 minecraft:water 1000

echo "== the 262144b fluid block takes only 262,144,000 of the same insert (the differential) =="
ctl command "execute in minecraft:the_end run setblock 42 64 32 $FLUID_BLOCK262144"
ctl wait 8
expect_line "Inserted 262,144,000 x minecraft:water (refused 786,432,000).; 0 of 262,144,000 free" \
    extradisks fluid insert 42 64 32 minecraft:water 1048576000
expect_line "262,144,000 / 262,144,000 mB in 1 resources, 0 free" extradisks fluid info 42 64 32

echo "== a comparator reads the 1048576b fluid storage's fullness =="
ctl command "execute in minecraft:the_end run setblock 42 64 28 $FLUID_BLOCK1048576"
ctl command "execute in minecraft:the_end run setblock 43 64 28 minecraft:comparator[facing=west]"
ctl command "execute in minecraft:the_end run setblock 44 64 28 minecraft:redstone_wire"
ctl wait 8
expect_power 44 64 28 0
expect_line "Inserted 524,288,000 x minecraft:water (refused 0).; 524,288,000 of 1,048,576,000 free" \
    extradisks fluid insert 42 64 28 minecraft:water 524288000
ctl wait 4
expect_power 44 64 28 8
expect_line "Inserted 524,288,000 x minecraft:water (refused 0).; 0 of 1,048,576,000 free" \
    extradisks fluid insert 42 64 28 minecraft:water 524288000
ctl wait 4
expect_power 44 64 28 15
if [ "$SELFTEST" = 1 ]; then
    echo "(selftest, must fail) asserting the full 1048576b fluid storage reads 14 through the comparator, not 15)"
    expect_power 44 64 28 14
fi

echo "== the held 1048576b fluid disk carries its own 1,048,576,000 mB =="
ctl give "$FLUID_DISK1048576" 1
ctl wait 4
ctl select "$FLUID_DISK1048576"
ctl wait 4
expect_line "The held 1048576b fluid storage disk: 0 / 1,048,576,000 mB in 0 resources, 1,048,576,000 free" \
    extradisks fluid disk info
expect_line "Inserted 1,048,576,000 x minecraft:water (refused 0). The held 1048576b fluid storage disk: 1,048,576,000 / 1,048,576,000 mB in 1 resources, 0 free" \
    extradisks fluid disk insert minecraft:water 1048576000
expect_line "Refused: minecraft:water does not fit (the disk takes no more)." \
    extradisks fluid disk insert minecraft:water 1
ctl give minecraft:bucket 1
ctl wait 4
ctl select "$FLUID_DISK1048576"
ctl wait 4
expect_line "Extracted 1,000 x minecraft:water into your bucket (the storage had 1,048,576,000, 1,048,575,000 stayed). The held 1048576b fluid storage disk: 1,048,575,000 / 1,048,576,000 mB in 1 resources, 1,000 free" \
    extradisks fluid disk extract minecraft:water 1000
[ "$(count_of minecraft:water_bucket)" -ge 1 ] \
    || fail "the extracted water is not in a bucket: $(ctl inventory | jq -c '{hotbar,main}')"
ctl command "clear @s"
ctl wait 4

echo "== the 1048576b fluid block's loot table drops it, and its item carries the fluid =="
ctl command "gamemode survival @s"
ctl command "clear @s"
ctl give minecraft:iron_pickaxe 1
ctl wait 4
ctl select minecraft:iron_pickaxe
ctl command "execute in minecraft:the_end run setblock 48 64 30 $FLUID_BLOCK1048576"
ctl wait 8
expect_line "Inserted 100 x minecraft:water (refused 0).; 1,048,575,900 of 1,048,576,000 free" \
    extradisks fluid insert 48 64 30 minecraft:water 100
ctl command "execute in minecraft:the_end run tp @s 48.5 64 31.5"
ctl wait 6
ctl look-at-block 48 64 30 >/dev/null 2>&1 || true
reply=$(ctl break 48 64 30) || fail "cannot break the 1048576b fluid storage block: $reply"
echo "  $FLUID_BLOCK1048576: $reply"
ctl wait 6
got=$(jq -r --arg d "$FLUID_BLOCK1048576" '.drops[$d] // 0' <<<"$reply")
[ "$got" -ge 1 ] || fail "the 1048576b fluid storage block dropped $got of itself: $reply"
[ "$(count_of minecraft:water_bucket)" = 0 ] \
    || fail "the breaker got the 1048576b contents instead of the item: $(ctl inventory | jq -c '[.hotbar[] | select(.item != null)]')"
ctl collect 8 >/dev/null 2>&1 || true
ctl wait 10
DROP_LINE=$(carried_line "$FLUID_BLOCK1048576")
[ -n "$DROP_LINE" ] || fail "no /data get reply for the picked-up 1048576b fluid block: $(ctl messages 8 | jq -c '.chat')"
echo "  $DROP_LINE" >&2
eval "$(python3 "$PORT/tools/parse_drop.py" "$DROP_LINE" "$FLUID_BLOCK1048576" 100 extradisks:fluid_storage)" \
    || fail "the dropped 1048576b fluid block does not carry its 100 mB: $DROP_LINE"
[ "${ok:-0}" = 1 ] || fail "the carried 1048576b fluid storage did not parse: $DROP_LINE"
echo "  the picked-up 1048576b fluid block carries $carried mB ($component)"
place_kept 48 64 30 "$FLUID_BLOCK1048576"
expect_line "100 / 1,048,576,000 mB in 1 resources, 1,048,575,900 free" extradisks fluid info 48 64 30
ctl command "gamemode creative @s"
ctl command "clear @s"
ctl wait 4

echo "== the 262144b fluid storage block places and starts empty =="
ctl command "execute in minecraft:the_end run setblock 32 64 24 $FLUID_BLOCK262144"
ctl wait 12
ctl block 32 64 24 | jq -e --arg b "$FLUID_BLOCK262144" '.block == $b' >/dev/null \
    || fail "the 262144b fluid block did not place: $(ctl block 32 64 24)"
echo "  block(32,64,24): $(ctl block 32 64 24 | jq -c '{block,state}')"
expect_line "0 / 262,144,000 mB in 0 resources, 262,144,000 free" extradisks fluid info 32 64 24

echo "== the 262144b fluid capacity is exact: 262,144,000 mB, then one more is refused =="
expect_line "Inserted 262,144,000 x minecraft:water (refused 0).; 0 of 262,144,000 free" \
    extradisks fluid insert 32 64 24 minecraft:water 262144000
expect_line "262,144,000 / 262,144,000 mB in 1 resources, 0 free" extradisks fluid info 32 64 24
expect_line "Refused: minecraft:water does not fit (the storage takes no more).; 0 of 262,144,000 free" \
    extradisks fluid insert 32 64 24 minecraft:water 1000

echo "== the 65536b fluid block takes only 65,536,000 of the same insert (the differential) =="
ctl command "execute in minecraft:the_end run setblock 32 64 28 $FLUID_BLOCK65536"
ctl wait 8
expect_line "Inserted 65,536,000 x minecraft:water (refused 196,608,000).; 0 of 65,536,000 free" \
    extradisks fluid insert 32 64 28 minecraft:water 262144000
expect_line "65,536,000 / 65,536,000 mB in 1 resources, 0 free" extradisks fluid info 32 64 28

echo "== a comparator reads the 262144b fluid storage's fullness =="
ctl command "execute in minecraft:the_end run setblock 32 64 26 $FLUID_BLOCK262144"
ctl command "execute in minecraft:the_end run setblock 33 64 26 minecraft:comparator[facing=west]"
ctl command "execute in minecraft:the_end run setblock 34 64 26 minecraft:redstone_wire"
ctl wait 8
expect_power 34 64 26 0
expect_line "Inserted 131,072,000 x minecraft:water (refused 0).; 131,072,000 of 262,144,000 free" \
    extradisks fluid insert 32 64 26 minecraft:water 131072000
ctl wait 4
expect_power 34 64 26 8
expect_line "Inserted 131,072,000 x minecraft:water (refused 0).; 0 of 262,144,000 free" \
    extradisks fluid insert 32 64 26 minecraft:water 131072000
ctl wait 4
expect_power 34 64 26 15
if [ "$SELFTEST" = 1 ]; then
    echo "(selftest, must fail) asserting the full 262144b fluid storage reads 14 through the comparator, not 15)"
    expect_power 34 64 26 14
fi

echo "== the held 262144b fluid disk carries its own 262,144,000 mB =="
ctl give "$FLUID_DISK262144" 1
ctl wait 4
ctl select "$FLUID_DISK262144"
ctl wait 4
expect_line "The held 262144b fluid storage disk: 0 / 262,144,000 mB in 0 resources, 262,144,000 free" \
    extradisks fluid disk info
expect_line "Inserted 262,144,000 x minecraft:water (refused 0). The held 262144b fluid storage disk: 262,144,000 / 262,144,000 mB in 1 resources, 0 free" \
    extradisks fluid disk insert minecraft:water 262144000
expect_line "Refused: minecraft:water does not fit (the disk takes no more)." \
    extradisks fluid disk insert minecraft:water 1
ctl give minecraft:bucket 1
ctl wait 4
ctl select "$FLUID_DISK262144"
ctl wait 4
expect_line "Extracted 1,000 x minecraft:water into your bucket (the storage had 262,144,000, 262,143,000 stayed). The held 262144b fluid storage disk: 262,143,000 / 262,144,000 mB in 1 resources, 1,000 free" \
    extradisks fluid disk extract minecraft:water 1000
[ "$(count_of minecraft:water_bucket)" -ge 1 ] \
    || fail "the extracted water is not in a bucket: $(ctl inventory | jq -c '{hotbar,main}')"
ctl command "clear @s"
ctl wait 4

echo "== the 262144b fluid block's loot table drops it, and its item carries the fluid =="
ctl command "gamemode survival @s"
ctl command "clear @s"
ctl give minecraft:iron_pickaxe 1
ctl wait 4
ctl select minecraft:iron_pickaxe
ctl command "execute in minecraft:the_end run setblock 46 64 24 $FLUID_BLOCK262144"
ctl wait 8
expect_line "Inserted 100 x minecraft:water (refused 0).; 262,143,900 of 262,144,000 free" \
    extradisks fluid insert 46 64 24 minecraft:water 100
ctl command "execute in minecraft:the_end run tp @s 46.5 64 25.5"
ctl wait 6
ctl look-at-block 46 64 24 >/dev/null 2>&1 || true
reply=$(ctl break 46 64 24) || fail "cannot break the 262144b fluid storage block: $reply"
echo "  $FLUID_BLOCK262144: $reply"
ctl wait 6
got=$(jq -r --arg d "$FLUID_BLOCK262144" '.drops[$d] // 0' <<<"$reply")
[ "$got" -ge 1 ] || fail "the 262144b fluid storage block dropped $got of itself: $reply"
[ "$(count_of minecraft:water_bucket)" = 0 ] \
    || fail "the breaker got the 262144b contents instead of the item: $(ctl inventory | jq -c '[.hotbar[] | select(.item != null)]')"
ctl collect 8 >/dev/null 2>&1 || true
ctl wait 10
DROP_LINE=$(carried_line "$FLUID_BLOCK262144")
[ -n "$DROP_LINE" ] || fail "no /data get reply for the picked-up 262144b fluid block: $(ctl messages 8 | jq -c '.chat')"
echo "  $DROP_LINE" >&2
eval "$(python3 "$PORT/tools/parse_drop.py" "$DROP_LINE" "$FLUID_BLOCK262144" 100 extradisks:fluid_storage)" \
    || fail "the dropped 262144b fluid block does not carry its 100 mB: $DROP_LINE"
[ "${ok:-0}" = 1 ] || fail "the carried 262144b fluid storage did not parse: $DROP_LINE"
echo "  the picked-up 262144b fluid block carries $carried mB ($component)"
place_kept 46 64 24 "$FLUID_BLOCK262144"
expect_line "100 / 262,144,000 mB in 1 resources, 262,143,900 free" extradisks fluid info 46 64 24
ctl command "gamemode creative @s"
ctl command "clear @s"
ctl wait 4

echo "== the 65536b fluid storage block places and starts empty =="
ctl command "execute in minecraft:the_end run setblock 34 64 24 $FLUID_BLOCK65536"
ctl wait 12
ctl block 34 64 24 | jq -e --arg b "$FLUID_BLOCK65536" '.block == $b' >/dev/null \
    || fail "the 65536b fluid block did not place: $(ctl block 34 64 24)"
echo "  block(34,64,24): $(ctl block 34 64 24 | jq -c '{block,state}')"
expect_line "0 / 65,536,000 mB in 0 resources, 65,536,000 free" extradisks fluid info 34 64 24

echo "== the 65536b fluid capacity is exact: 65,536,000 mB, then one more is refused =="
expect_line "Inserted 65,536,000 x minecraft:water (refused 0).; 0 of 65,536,000 free" \
    extradisks fluid insert 34 64 24 minecraft:water 65536000
expect_line "65,536,000 / 65,536,000 mB in 1 resources, 0 free" extradisks fluid info 34 64 24
expect_line "Refused: minecraft:water does not fit (the storage takes no more).; 0 of 65,536,000 free" \
    extradisks fluid insert 34 64 24 minecraft:water 1000

echo "== the 16384b fluid block takes only 16,384,000 of the same insert (the differential) =="
ctl command "execute in minecraft:the_end run setblock 34 64 28 $FLUID_BLOCK"
ctl wait 8
expect_line "Inserted 16,384,000 x minecraft:water (refused 49,152,000).; 0 of 16,384,000 free" \
    extradisks fluid insert 34 64 28 minecraft:water 65536000
expect_line "16,384,000 / 16,384,000 mB in 1 resources, 0 free" extradisks fluid info 34 64 28

echo "== a comparator reads the 65536b fluid storage's fullness =="
ctl command "execute in minecraft:the_end run setblock 34 64 26 $FLUID_BLOCK65536"
ctl command "execute in minecraft:the_end run setblock 35 64 26 minecraft:comparator[facing=west]"
ctl command "execute in minecraft:the_end run setblock 36 64 26 minecraft:redstone_wire"
ctl wait 8
expect_power 36 64 26 0
expect_line "Inserted 32,768,000 x minecraft:water (refused 0).; 32,768,000 of 65,536,000 free" \
    extradisks fluid insert 34 64 26 minecraft:water 32768000
ctl wait 4
expect_power 36 64 26 8
expect_line "Inserted 32,768,000 x minecraft:water (refused 0).; 0 of 65,536,000 free" \
    extradisks fluid insert 34 64 26 minecraft:water 32768000
ctl wait 4
expect_power 36 64 26 15
if [ "$SELFTEST" = 1 ]; then
    echo "(selftest, must fail) asserting the full 65536b fluid storage reads 14 through the comparator, not 15)"
    expect_power 36 64 26 14
fi

echo "== the held 65536b fluid disk carries its own 65,536,000 mB =="
ctl give "$FLUID_DISK65536" 1
ctl wait 4
ctl select "$FLUID_DISK65536"
ctl wait 4
expect_line "The held 65536b fluid storage disk: 0 / 65,536,000 mB in 0 resources, 65,536,000 free" \
    extradisks fluid disk info
expect_line "Inserted 65,536,000 x minecraft:water (refused 0). The held 65536b fluid storage disk: 65,536,000 / 65,536,000 mB in 1 resources, 0 free" \
    extradisks fluid disk insert minecraft:water 65536000
expect_line "Refused: minecraft:water does not fit (the disk takes no more)." \
    extradisks fluid disk insert minecraft:water 1
ctl give minecraft:bucket 1
ctl wait 4
ctl select "$FLUID_DISK65536"
ctl wait 4
expect_line "Extracted 1,000 x minecraft:water into your bucket (the storage had 65,536,000, 65,535,000 stayed). The held 65536b fluid storage disk: 65,535,000 / 65,536,000 mB in 1 resources, 1,000 free" \
    extradisks fluid disk extract minecraft:water 1000
[ "$(count_of minecraft:water_bucket)" -ge 1 ] \
    || fail "the extracted water is not in a bucket: $(ctl inventory | jq -c '{hotbar,main}')"
ctl command "clear @s"
ctl wait 4

echo "== the 65536b fluid block's loot table drops it, and its item carries the fluid =="
ctl command "gamemode survival @s"
ctl command "clear @s"
ctl give minecraft:iron_pickaxe 1
ctl wait 4
ctl select minecraft:iron_pickaxe
ctl command "execute in minecraft:the_end run setblock 50 64 24 $FLUID_BLOCK65536"
ctl wait 8
expect_line "Inserted 100 x minecraft:water (refused 0).; 65,535,900 of 65,536,000 free" \
    extradisks fluid insert 50 64 24 minecraft:water 100
ctl command "execute in minecraft:the_end run tp @s 50.5 64 25.5"
ctl wait 6
ctl look-at-block 50 64 24 >/dev/null 2>&1 || true
reply=$(ctl break 50 64 24) || fail "cannot break the 65536b fluid storage block: $reply"
echo "  $FLUID_BLOCK65536: $reply"
ctl wait 6
got=$(jq -r --arg d "$FLUID_BLOCK65536" '.drops[$d] // 0' <<<"$reply")
[ "$got" -ge 1 ] || fail "the 65536b fluid storage block dropped $got of itself: $reply"
[ "$(count_of minecraft:water_bucket)" = 0 ] \
    || fail "the breaker got the 65536b contents instead of the item: $(ctl inventory | jq -c '[.hotbar[] | select(.item != null)]')"
ctl collect 8 >/dev/null 2>&1 || true
ctl wait 10
DROP_LINE=$(carried_line "$FLUID_BLOCK65536")
[ -n "$DROP_LINE" ] || fail "no /data get reply for the picked-up 65536b fluid block: $(ctl messages 8 | jq -c '.chat')"
echo "  $DROP_LINE" >&2
eval "$(python3 "$PORT/tools/parse_drop.py" "$DROP_LINE" "$FLUID_BLOCK65536" 100 extradisks:fluid_storage)" \
    || fail "the dropped 65536b fluid block does not carry its 100 mB: $DROP_LINE"
[ "${ok:-0}" = 1 ] || fail "the carried 65536b fluid storage did not parse: $DROP_LINE"
echo "  the picked-up 65536b fluid block carries $carried mB ($component)"
place_kept 50 64 24 "$FLUID_BLOCK65536"
expect_line "100 / 65,536,000 mB in 1 resources, 65,535,900 free" extradisks fluid info 50 64 24
ctl command "gamemode creative @s"
ctl command "clear @s"
ctl wait 4

echo "== the 16384b fluid storage block places and starts empty =="
ctl command "execute in minecraft:the_end run setblock 38 64 24 $FLUID_BLOCK"
ctl wait 12
ctl block 38 64 24 | jq -e --arg b "$FLUID_BLOCK" '.block == $b' >/dev/null \
    || fail "the 16384b fluid block did not place: $(ctl block 38 64 24)"
echo "  block(38,64,24): $(ctl block 38 64 24 | jq -c '{block,state}')"
expect_line "0 / 16,384,000 mB in 0 resources, 16,384,000 free" extradisks fluid info 38 64 24

echo "== a water bucket right-click fills it and leaves an empty bucket =="
ctl command "clear @s"
ctl give minecraft:water_bucket 1
ctl wait 4
ctl select minecraft:water_bucket
ctl wait 4
ctl command "execute in minecraft:the_end run tp @s 38.5 64 26.5"
ctl wait 6
ctl interact 38 64 24
ctl wait 8
[ "$(held)" = minecraft:bucket ] || fail "the water bucket did not become an empty bucket: $(held)"
expect_line "1,000 / 16,384,000 mB in 1 resources, 16,383,000 free" extradisks fluid info 38 64 24

echo "== a lava bucket is a second resource =="
ctl give minecraft:lava_bucket 1
ctl wait 4
ctl select minecraft:lava_bucket
ctl wait 4
ctl interact 38 64 24
ctl wait 8
[ "$(held)" = minecraft:bucket ] || fail "the lava bucket did not become an empty bucket: $(held)"
expect_line "2,000 / 16,384,000 mB in 2 resources, 16,382,000 free" extradisks fluid info 38 64 24

echo "== an empty bucket takes the first resource back out =="
ctl select minecraft:bucket
ctl wait 4
ctl interact 38 64 24
ctl wait 8
[ "$(held)" = minecraft:water_bucket ] || fail "the empty bucket did not fill with the first resource: $(held)"
expect_line "1,000 / 16,384,000 mB in 1 resources, 16,383,000 free" extradisks fluid info 38 64 24
ctl command "clear @s"
ctl wait 4

echo "== the fluid capacity is exact: 16,384,000 mB, then one more is refused =="
expect_line "Inserted 16,383,000 x minecraft:water (refused 0).; 0 of 16,384,000 free" \
    extradisks fluid insert 38 64 24 minecraft:water 16383000
expect_line "16,384,000 / 16,384,000 mB in 2 resources, 0 free" extradisks fluid info 38 64 24
expect_line "Refused: minecraft:water does not fit (the storage takes no more).; 0 of 16,384,000 free" \
    extradisks fluid insert 38 64 24 minecraft:water 1000
ctl give minecraft:water_bucket 1
ctl wait 4
ctl select minecraft:water_bucket
ctl wait 4
before=$(seq_mark)
ctl interact 38 64 24
ctl wait 8
[ "$(held)" = minecraft:water_bucket ] || fail "a full fluid storage consumed the water bucket: $(held)"
got=$(new_chat "$before")
echo "  /interact (full storage) -> $got"
expect_line "16,384,000 / 16,384,000 mB in 2 resources, 0 free" extradisks fluid info 38 64 24
ctl give minecraft:bucket 1
ctl wait 4
expect_line "Extracted 1,000 x minecraft:water into your bucket (the storage had 16,383,000, 16,382,000 stayed).; 1,000 of 16,384,000 free" \
    extradisks fluid extract 38 64 24 minecraft:water 1000
[ "$(count_of minecraft:water_bucket)" -ge 1 ] \
    || fail "the extracted water is not in a bucket: $(ctl inventory | jq -c '{hotbar,main}')"
ctl command "clear @s"
ctl wait 4

echo "== a comparator reads the fluid storage's fullness =="
ctl command "execute in minecraft:the_end run setblock 38 64 28 $FLUID_BLOCK"
ctl command "execute in minecraft:the_end run setblock 39 64 28 minecraft:comparator[facing=west]"
ctl command "execute in minecraft:the_end run setblock 40 64 28 minecraft:redstone_wire"
ctl wait 8
expect_power 40 64 28 0
expect_line "Inserted 8,192,000 x minecraft:water (refused 0).; 8,192,000 of 16,384,000 free" \
    extradisks fluid insert 38 64 28 minecraft:water 8192000
ctl wait 4
expect_power 40 64 28 8
expect_line "Inserted 8,192,000 x minecraft:water (refused 0).; 0 of 16,384,000 free" \
    extradisks fluid insert 38 64 28 minecraft:water 8192000
ctl wait 4
expect_power 40 64 28 15
if [ "$SELFTEST" = 1 ]; then
    echo "(selftest, must fail) asserting the full 16384b fluid storage reads 14 through the comparator, not 15)"
    expect_power 40 64 28 14
fi

echo "== the held 16384b fluid disk carries its own 16,384,000 mB =="
ctl give "$FLUID_DISK" 1
ctl wait 4
ctl select "$FLUID_DISK"
ctl wait 4
expect_line "The held 16384b fluid storage disk: 0 / 16,384,000 mB in 0 resources, 16,384,000 free" \
    extradisks fluid disk info
expect_line "Inserted 16,384,000 x minecraft:water (refused 0). The held 16384b fluid storage disk: 16,384,000 / 16,384,000 mB in 1 resources, 0 free" \
    extradisks fluid disk insert minecraft:water 16384000
expect_line "Refused: minecraft:water does not fit (the disk takes no more)." \
    extradisks fluid disk insert minecraft:water 1
ctl give minecraft:bucket 1
ctl wait 4
ctl select "$FLUID_DISK"
ctl wait 4
expect_line "Extracted 1,000 x minecraft:water into your bucket (the storage had 16,384,000, 16,383,000 stayed). The held 16384b fluid storage disk: 16,383,000 / 16,384,000 mB in 1 resources, 1,000 free" \
    extradisks fluid disk extract minecraft:water 1000
[ "$(count_of minecraft:water_bucket)" -ge 1 ] \
    || fail "the extracted water is not in a bucket: $(ctl inventory | jq -c '{hotbar,main}')"
ctl command "clear @s"
ctl wait 4

echo "== the 1024k item storage block refuses the same fluid (the differential) =="
ctl command "execute in minecraft:the_end run setblock 44 64 24 $BLOCK"
ctl wait 8
expect_line "No Extra Disks fluid storage block there." extradisks fluid info 44 64 24
expect_line "No Extra Disks fluid storage block there." extradisks fluid insert 44 64 24 minecraft:water 1000

echo "== the 16384b fluid block's loot table drops it, and its item carries the fluid =="
ctl command "gamemode survival @s"
ctl command "clear @s"
ctl give minecraft:iron_pickaxe 1
ctl wait 4
ctl select minecraft:iron_pickaxe
ctl command "execute in minecraft:the_end run setblock 56 64 24 $FLUID_BLOCK"
ctl wait 8
expect_line "Inserted 100 x minecraft:water (refused 0).; 16,383,900 of 16,384,000 free" \
    extradisks fluid insert 56 64 24 minecraft:water 100
ctl command "execute in minecraft:the_end run tp @s 56.5 64 25.5"
ctl wait 6
ctl look-at-block 56 64 24 >/dev/null 2>&1 || true
reply=$(ctl break 56 64 24) || fail "cannot break the fluid storage block: $reply"
echo "  $FLUID_BLOCK: $reply"
ctl wait 6
got=$(jq -r --arg d "$FLUID_BLOCK" '.drops[$d] // 0' <<<"$reply")
[ "$got" -ge 1 ] || fail "the fluid storage block dropped $got of itself: $reply"
ctl collect 8 >/dev/null 2>&1 || true
ctl wait 10
DROP_LINE=$(carried_line "$FLUID_BLOCK")
[ -n "$DROP_LINE" ] || fail "no /data get reply for the picked-up fluid block: $(ctl messages 8 | jq -c '.chat')"
echo "  $DROP_LINE" >&2
eval "$(python3 "$PORT/tools/parse_drop.py" "$DROP_LINE" "$FLUID_BLOCK" 100 extradisks:fluid_storage)" \
    || fail "the dropped fluid block does not carry its 100 mB: $DROP_LINE"
[ "${ok:-0}" = 1 ] || fail "the carried fluid storage did not parse: $DROP_LINE"
echo "  the picked-up fluid block carries $carried mB ($component)"
place_kept 56 64 24 "$FLUID_BLOCK"
expect_line "100 / 16,384,000 mB in 1 resources, 16,383,900 free" extradisks fluid info 56 64 24
ctl command "gamemode creative @s"
ctl command "clear @s"
ctl wait 4

echo "== the infinite storage block starts empty, and a comparator reads 0 =="
ctl command "execute in minecraft:the_end run setblock 33 64 0 $BLOCK_INFINITE"
ctl wait 12
ctl block 33 64 0 | jq -e --arg b "$BLOCK_INFINITE" '.block == $b' >/dev/null \
    || fail "the infinite block did not place: $(ctl block 33 64 0)"
echo "  block(33,64,0): $(ctl block 33 64 0 | jq -c '{block,state}')"
expect_line "0 / 18,446,744,073,709,551,615 items in 0 resources, 18,446,744,073,709,551,615 free" extradisks info 33 64 0
ctl command "execute in minecraft:the_end run setblock 34 64 0 minecraft:comparator[facing=west]"
ctl command "execute in minecraft:the_end run setblock 35 64 0 minecraft:redstone_wire"
ctl wait 8
expect_power 35 64 0 0

echo "== the infinite block keeps growing past every finite rung =="
# The command's count is an i32, so one insert is at most 2,147,483,647; two of
# them prove the storage is not cut to any finite capacity, and a third that is
# not refused proves there is no full state.
expect_line "Inserted 2,147,483,647 x minecraft:stone (refused 0).; 18,446,744,071,562,067,968 of 18,446,744,073,709,551,615 free" \
    extradisks insert 33 64 0 minecraft:stone 2147483647
expect_line "Inserted 2,147,483,647 x minecraft:stone (refused 0).; 18,446,744,069,414,584,321 of 18,446,744,073,709,551,615 free" \
    extradisks insert 33 64 0 minecraft:stone 2147483647
expect_line "4,294,967,294 / 18,446,744,073,709,551,615 items in 1 resources, 18,446,744,069,414,584,321 free" extradisks info 33 64 0
expect_line "Inserted 64 x minecraft:stone (refused 0).; 18,446,744,069,414,584,257 of 18,446,744,073,709,551,615 free" \
    extradisks insert 33 64 0 minecraft:stone 64
expect_line "Extracted 1,000 x minecraft:stone (the storage had 1,000, 0 stayed).; 18,446,744,069,414,585,257 of 18,446,744,073,709,551,615 free" \
    extradisks extract 33 64 0 minecraft:stone 1000
ctl command "clear @s"
ctl wait 4

echo "== a comparator reads the infinite storage's tiny fraction as 1 =="
# 4,294,966,358 of 18,446,744,073,709,551,615 is a tiny fraction: the formula
# floors to 0 and adds 1 for a non-empty storage, so the read is 1 - not 0
# (empty) and not 15 (full, which this rung can never be).
ctl wait 4
expect_power 35 64 0 1
if [ "$SELFTEST" = 1 ]; then
    echo "(selftest, must fail) asserting the infinite storage reads 0 through the comparator, not 1)"
    expect_power 35 64 0 0
fi

echo "== the 1048576k block refuses the same insert past 1,073,741,824 (the differential) =="
ctl command "execute in minecraft:the_end run setblock 36 64 2 $BLOCK1048576"
ctl wait 8
expect_line "Inserted 1,073,741,824 x minecraft:stone (refused 1,073,741,823).; 0 of 1,073,741,824 free" \
    extradisks insert 36 64 2 minecraft:stone 2147483647
expect_line "1,073,741,824 / 1,073,741,824 items in 1 resources, 0 free" extradisks info 36 64 2

echo "== the held infinite disk carries far past every finite rung =="
ctl give "$DISK_INFINITE" 1
ctl wait 4
ctl select "$DISK_INFINITE"
ctl wait 4
expect_line "The held infinite storage disk: 0 / 18,446,744,073,709,551,615 items in 0 resources, 18,446,744,073,709,551,615 free" \
    extradisks disk info
expect_line "Inserted 2,147,483,647 x minecraft:diamond (refused 0). The held infinite storage disk: 2,147,483,647 / 18,446,744,073,709,551,615 items in 1 resources, 18,446,744,071,562,067,968 free" \
    extradisks disk insert minecraft:diamond 2147483647
expect_line "Inserted 2,147,483,647 x minecraft:diamond (refused 0). The held infinite storage disk: 4,294,967,294 / 18,446,744,073,709,551,615 items in 1 resources, 18,446,744,069,414,584,321 free" \
    extradisks disk insert minecraft:diamond 2147483647
expect_line "Extracted 64 x minecraft:diamond. The held infinite storage disk: 4,294,967,230 / 18,446,744,073,709,551,615 items in 1 resources, 18,446,744,069,414,584,385 free" \
    extradisks disk extract minecraft:diamond 64
[ "$(count_of minecraft:diamond)" = 64 ] \
    || fail "the extracted diamonds are not in the inventory: $(ctl inventory | jq -c '[.hotbar[] | select(.item != null)]')"
ctl command "clear @s"
ctl wait 4

echo "== the infinite block's loot table drops it, and its item carries the contents =="
ctl command "gamemode survival @s"
ctl command "clear @s"
ctl give minecraft:iron_pickaxe 1
ctl wait 4
ctl select minecraft:iron_pickaxe >/dev/null || fail "no pickaxe in the hotbar"
ctl command "execute in minecraft:the_end run setblock 54 64 6 $BLOCK_INFINITE"
ctl wait 8
expect_line "Inserted 100 x minecraft:stone (refused 0).; 18,446,744,073,709,551,515 of 18,446,744,073,709,551,615 free" \
    extradisks insert 54 64 6 minecraft:stone 100
ctl command "execute in minecraft:the_end run tp @s 54.5 64 7.5"
ctl wait 6
ctl look-at-block 54 64 6 >/dev/null 2>&1 || true
reply=$(ctl break 54 64 6) || fail "cannot break the infinite storage block: $reply"
echo "  $BLOCK_INFINITE: $reply"
ctl wait 6
got=$(jq -r --arg d "$BLOCK_INFINITE" '.drops[$d] // 0' <<<"$reply")
[ "$got" -ge 1 ] || fail "the infinite storage block dropped $got of itself: $reply"
[ "$(count_of minecraft:stone)" = 0 ] \
    || fail "the breaker got the infinite contents instead of the item: $(ctl inventory | jq -c '[.hotbar[] | select(.item != null)]')"
ctl collect 8 >/dev/null 2>&1 || true
ctl wait 10
DROP_LINE=$(carried_line "$BLOCK_INFINITE")
[ -n "$DROP_LINE" ] || fail "no /data get reply for the picked-up infinite block: $(ctl messages 8 | jq -c '.chat')"
echo "  $DROP_LINE" >&2
eval "$(python3 "$PORT/tools/parse_drop.py" "$DROP_LINE" "$BLOCK_INFINITE" 100)" \
    || fail "the dropped infinite block does not carry its 100 stone: $DROP_LINE"
[ "${ok:-0}" = 1 ] || fail "the carried infinite storage did not parse: $DROP_LINE"
echo "  the picked-up infinite block carries $carried item(s) ($component)"
place_kept 54 64 6 "$BLOCK_INFINITE"
expect_line "100 / 18,446,744,073,709,551,615 items in 1 resources, 18,446,744,073,709,551,515 free" extradisks info 54 64 6
ctl command "gamemode creative @s"
ctl command "clear @s"
ctl wait 4

echo "== the 256k storage block holds exactly 262,144 items =="
ctl command "execute in minecraft:the_end run setblock 40 64 2 $BLOCK256"
ctl wait 12
ctl block 40 64 2 | jq -e --arg b "$BLOCK256" '.block == $b' >/dev/null \
    || fail "the 256k block did not place: $(ctl block 40 64 2)"
echo "  block(40,64,2): $(ctl block 40 64 2 | jq -c '{block,state}')"
expect_line "0 / 262,144 items in 0 resources, 262,144 free" extradisks info 40 64 2
expect_line "Inserted 262,144 x minecraft:stone (refused 0).; 0 of 262,144 free" \
    extradisks insert 40 64 2 minecraft:stone 262144
expect_line "262,144 / 262,144 items in 1 resources, 0 free" extradisks info 40 64 2
expect_line "Refused: minecraft:stone does not fit (the storage takes no more).; 0 of 262,144 free" \
    extradisks insert 40 64 2 minecraft:stone 64

echo "== the 1024k block takes the same 1,048,576 insert whole, the 256k block only 262,144 (the differential) =="
ctl command "execute in minecraft:the_end run setblock 42 64 2 $BLOCK"
ctl wait 8
expect_line "Inserted 1,048,576 x minecraft:stone (refused 0).; 0 of 1,048,576 free" \
    extradisks insert 42 64 2 minecraft:stone 1048576
expect_line "1,048,576 / 1,048,576 items in 1 resources, 0 free" extradisks info 42 64 2
ctl command "execute in minecraft:the_end run setblock 44 64 2 $BLOCK256"
ctl wait 8
expect_line "Inserted 262,144 x minecraft:stone (refused 786,432).; 0 of 262,144 free" \
    extradisks insert 44 64 2 minecraft:stone 1048576
expect_line "262,144 / 262,144 items in 1 resources, 0 free" extradisks info 44 64 2

echo "== a comparator reads the 256k storage's fullness =="
ctl command "execute in minecraft:the_end run setblock 50 64 2 $BLOCK256"
ctl command "execute in minecraft:the_end run setblock 51 64 2 minecraft:comparator[facing=west]"
ctl command "execute in minecraft:the_end run setblock 52 64 2 minecraft:redstone_wire"
ctl wait 8
expect_power 52 64 2 0
expect_line "Inserted 131,072 x minecraft:stone (refused 0).; 131,072 of 262,144 free" \
    extradisks insert 50 64 2 minecraft:stone 131072
ctl wait 4
expect_power 52 64 2 8
expect_line "Inserted 131,072 x minecraft:stone (refused 0).; 0 of 262,144 free" \
    extradisks insert 50 64 2 minecraft:stone 131072
ctl wait 4
expect_power 52 64 2 15
if [ "$SELFTEST" = 1 ]; then
    echo "(selftest, must fail) asserting the full 256k storage reads 14 through the comparator, not 15)"
    expect_power 52 64 2 14
fi

echo "== the held 256k disk carries its own 262,144 items =="
ctl give "$DISK256" 1
ctl wait 4
ctl select "$DISK256"
ctl wait 4
expect_line "The held 256k storage disk: 0 / 262,144 items in 0 resources, 262,144 free" \
    extradisks disk info
expect_line "Inserted 262,144 x minecraft:diamond (refused 0). The held 256k storage disk: 262,144 / 262,144 items in 1 resources, 0 free" \
    extradisks disk insert minecraft:diamond 262144
expect_line "Refused: minecraft:diamond does not fit (the disk takes no more)." \
    extradisks disk insert minecraft:diamond 1
expect_line "Extracted 64 x minecraft:diamond. The held 256k storage disk: 262,080 / 262,144 items in 1 resources, 64 free" \
    extradisks disk extract minecraft:diamond 64
[ "$(count_of minecraft:diamond)" = 64 ] \
    || fail "the extracted diamonds are not in the inventory: $(ctl inventory | jq -c '[.hotbar[] | select(.item != null)]')"
ctl command "clear @s"
ctl wait 4

echo "== the 256k block's loot table drops it, and its item carries the contents =="
ctl command "gamemode survival @s"
ctl command "clear @s"
ctl give minecraft:iron_pickaxe 1
ctl wait 4
ctl select minecraft:iron_pickaxe >/dev/null || fail "no pickaxe in the hotbar"
ctl command "execute in minecraft:the_end run setblock 54 64 2 $BLOCK256"
ctl wait 8
expect_line "Inserted 100 x minecraft:stone (refused 0).; 262,044 of 262,144 free" \
    extradisks insert 54 64 2 minecraft:stone 100
ctl command "execute in minecraft:the_end run tp @s 54.5 64 3.5"
ctl wait 6
ctl look-at-block 54 64 2 >/dev/null 2>&1 || true
reply=$(ctl break 54 64 2) || fail "cannot break the 256k storage block: $reply"
echo "  $BLOCK256: $reply"
ctl wait 6
got=$(jq -r --arg d "$BLOCK256" '.drops[$d] // 0' <<<"$reply")
[ "$got" -ge 1 ] || fail "the 256k storage block dropped $got of itself: $reply"
[ "$(count_of minecraft:stone)" = 0 ] \
    || fail "the breaker got the 256k contents instead of the item: $(ctl inventory | jq -c '[.hotbar[] | select(.item != null)]')"
ctl collect 8 >/dev/null 2>&1 || true
ctl wait 10
DROP_LINE=$(carried_line "$BLOCK256")
[ -n "$DROP_LINE" ] || fail "no /data get reply for the picked-up 256k block: $(ctl messages 8 | jq -c '.chat')"
echo "  $DROP_LINE" >&2
eval "$(python3 "$PORT/tools/parse_drop.py" "$DROP_LINE" "$BLOCK256" 100)" \
    || fail "the dropped 256k block does not carry its 100 stone: $DROP_LINE"
[ "${ok:-0}" = 1 ] || fail "the carried 256k storage did not parse: $DROP_LINE"
echo "  the picked-up 256k block carries $carried item(s) ($component)"
place_kept 54 64 2 "$BLOCK256"
expect_line "100 / 262,144 items in 1 resources, 262,044 free" extradisks info 54 64 2
ctl command "gamemode creative @s"
ctl command "clear @s"
ctl wait 4

echo "== the storage fills to exactly 1,048,576 items =="
expect_line "Inserted 1,048,576 x minecraft:stone (refused 0).; 0 of 1,048,576 free" \
    extradisks insert 40 64 0 minecraft:stone 1048576
expect_line "1,048,576 / 1,048,576 items in 1 resources, 0 free" extradisks info 40 64 0

echo "== the 4096k storage block holds exactly 4,194,304 items =="
ctl command "execute in minecraft:the_end run setblock 40 64 4 $BLOCK4096"
ctl wait 12
ctl block 40 64 4 | jq -e --arg b "$BLOCK4096" '.block == $b' >/dev/null \
    || fail "the 4096k block did not place: $(ctl block 40 64 4)"
echo "  block(40,64,4): $(ctl block 40 64 4 | jq -c '{block,state}')"
expect_line "0 / 4,194,304 items in 0 resources, 4,194,304 free" extradisks info 40 64 4
expect_line "Inserted 4,194,304 x minecraft:stone (refused 0).; 0 of 4,194,304 free" \
    extradisks insert 40 64 4 minecraft:stone 4194304
expect_line "4,194,304 / 4,194,304 items in 1 resources, 0 free" extradisks info 40 64 4
expect_line "Refused: minecraft:stone does not fit (the storage takes no more).; 0 of 4,194,304 free" \
    extradisks insert 40 64 4 minecraft:stone 64

echo "== the 1024k block refuses the same 4,194,304 insert at 1,048,576 (the differential) =="
ctl command "execute in minecraft:the_end run setblock 40 64 6 $BLOCK"
ctl wait 8
expect_line "Inserted 1,048,576 x minecraft:stone (refused 3,145,728).; 0 of 1,048,576 free" \
    extradisks insert 40 64 6 minecraft:stone 4194304
expect_line "1,048,576 / 1,048,576 items in 1 resources, 0 free" extradisks info 40 64 6

echo "== the 16384k storage block holds exactly 16,777,216 items =="
ctl command "execute in minecraft:the_end run setblock 40 64 8 $BLOCK16384"
ctl wait 12
ctl block 40 64 8 | jq -e --arg b "$BLOCK16384" '.block == $b' >/dev/null \
    || fail "the 16384k block did not place: $(ctl block 40 64 8)"
echo "  block(40,64,8): $(ctl block 40 64 8 | jq -c '{block,state}')"
expect_line "0 / 16,777,216 items in 0 resources, 16,777,216 free" extradisks info 40 64 8
expect_line "Inserted 16,777,216 x minecraft:stone (refused 0).; 0 of 16,777,216 free" \
    extradisks insert 40 64 8 minecraft:stone 16777216
expect_line "16,777,216 / 16,777,216 items in 1 resources, 0 free" extradisks info 40 64 8
expect_line "Refused: minecraft:stone does not fit (the storage takes no more).; 0 of 16,777,216 free" \
    extradisks insert 40 64 8 minecraft:stone 64

echo "== the 4096k block refuses the same 16,777,216 insert at 4,194,304 (the differential) =="
ctl command "execute in minecraft:the_end run setblock 40 64 10 $BLOCK4096"
ctl wait 8
expect_line "Inserted 4,194,304 x minecraft:stone (refused 12,582,912).; 0 of 4,194,304 free" \
    extradisks insert 40 64 10 minecraft:stone 16777216
expect_line "4,194,304 / 4,194,304 items in 1 resources, 0 free" extradisks info 40 64 10

echo "== the 65536k storage block holds exactly 67,108,864 items =="
ctl command "execute in minecraft:the_end run setblock 40 64 12 $BLOCK65536"
ctl wait 12
ctl block 40 64 12 | jq -e --arg b "$BLOCK65536" '.block == $b' >/dev/null \
    || fail "the 65536k block did not place: $(ctl block 40 64 12)"
echo "  block(40,64,12): $(ctl block 40 64 12 | jq -c '{block,state}')"
expect_line "0 / 67,108,864 items in 0 resources, 67,108,864 free" extradisks info 40 64 12
expect_line "Inserted 67,108,864 x minecraft:stone (refused 0).; 0 of 67,108,864 free" \
    extradisks insert 40 64 12 minecraft:stone 67108864
expect_line "67,108,864 / 67,108,864 items in 1 resources, 0 free" extradisks info 40 64 12
expect_line "Refused: minecraft:stone does not fit (the storage takes no more).; 0 of 67,108,864 free" \
    extradisks insert 40 64 12 minecraft:stone 64

echo "== the 16384k block refuses the same 67,108,864 insert at 16,777,216 (the differential) =="
ctl command "execute in minecraft:the_end run setblock 40 64 14 $BLOCK16384"
ctl wait 8
expect_line "Inserted 16,777,216 x minecraft:stone (refused 50,331,648).; 0 of 16,777,216 free" \
    extradisks insert 40 64 14 minecraft:stone 67108864
expect_line "16,777,216 / 16,777,216 items in 1 resources, 0 free" extradisks info 40 64 14

echo "== the 262144k storage block holds exactly 268,435,456 items =="
ctl command "execute in minecraft:the_end run setblock 40 64 16 $BLOCK262144"
ctl wait 12
ctl block 40 64 16 | jq -e --arg b "$BLOCK262144" '.block == $b' >/dev/null \
    || fail "the 262144k block did not place: $(ctl block 40 64 16)"
echo "  block(40,64,16): $(ctl block 40 64 16 | jq -c '{block,state}')"
expect_line "0 / 268,435,456 items in 0 resources, 268,435,456 free" extradisks info 40 64 16
expect_line "Inserted 268,435,456 x minecraft:stone (refused 0).; 0 of 268,435,456 free" \
    extradisks insert 40 64 16 minecraft:stone 268435456
expect_line "268,435,456 / 268,435,456 items in 1 resources, 0 free" extradisks info 40 64 16
expect_line "Refused: minecraft:stone does not fit (the storage takes no more).; 0 of 268,435,456 free" \
    extradisks insert 40 64 16 minecraft:stone 64

echo "== the 65536k block refuses the same 268,435,456 insert at 67,108,864 (the differential) =="
ctl command "execute in minecraft:the_end run setblock 40 64 18 $BLOCK65536"
ctl wait 8
expect_line "Inserted 67,108,864 x minecraft:stone (refused 201,326,592).; 0 of 67,108,864 free" \
    extradisks insert 40 64 18 minecraft:stone 268435456
expect_line "67,108,864 / 67,108,864 items in 1 resources, 0 free" extradisks info 40 64 18

echo "== the 1048576k storage block holds exactly 1,073,741,824 items =="
ctl command "execute in minecraft:the_end run setblock 40 64 20 $BLOCK1048576"
ctl wait 12
ctl block 40 64 20 | jq -e --arg b "$BLOCK1048576" '.block == $b' >/dev/null \
    || fail "the 1048576k block did not place: $(ctl block 40 64 20)"
echo "  block(40,64,20): $(ctl block 40 64 20 | jq -c '{block,state}')"
expect_line "0 / 1,073,741,824 items in 0 resources, 1,073,741,824 free" extradisks info 40 64 20
expect_line "Inserted 1,073,741,824 x minecraft:stone (refused 0).; 0 of 1,073,741,824 free" \
    extradisks insert 40 64 20 minecraft:stone 1073741824
expect_line "1,073,741,824 / 1,073,741,824 items in 1 resources, 0 free" extradisks info 40 64 20
expect_line "Refused: minecraft:stone does not fit (the storage takes no more).; 0 of 1,073,741,824 free" \
    extradisks insert 40 64 20 minecraft:stone 64

echo "== the 262144k block refuses the same 1,073,741,824 insert at 268,435,456 (the differential) =="
ctl command "execute in minecraft:the_end run setblock 40 64 22 $BLOCK262144"
ctl wait 8
expect_line "Inserted 268,435,456 x minecraft:stone (refused 805,306,368).; 0 of 268,435,456 free" \
    extradisks insert 40 64 22 minecraft:stone 1073741824
expect_line "268,435,456 / 268,435,456 items in 1 resources, 0 free" extradisks info 40 64 22

echo "== a comparator reads the 1048576k storage's fullness =="
ctl command "execute in minecraft:the_end run setblock 50 64 20 $BLOCK1048576"
ctl command "execute in minecraft:the_end run setblock 51 64 20 minecraft:comparator[facing=west]"
ctl command "execute in minecraft:the_end run setblock 52 64 20 minecraft:redstone_wire"
ctl wait 8
expect_power 52 64 20 0
expect_line "Inserted 536,870,912 x minecraft:stone (refused 0).; 536,870,912 of 1,073,741,824 free" \
    extradisks insert 50 64 20 minecraft:stone 536870912
ctl wait 4
expect_power 52 64 20 8
expect_line "Inserted 536,870,912 x minecraft:stone (refused 0).; 0 of 1,073,741,824 free" \
    extradisks insert 50 64 20 minecraft:stone 536870912
ctl wait 4
expect_power 52 64 20 15
if [ "$SELFTEST" = 1 ]; then
    echo "(selftest, must fail) asserting the full 1048576k storage reads 14 through the comparator, not 15)"
    expect_power 52 64 20 14
fi

echo "== the held 1048576k disk carries its own 1,073,741,824 items =="
ctl give "$DISK1048576" 1
ctl wait 4
ctl select "$DISK1048576"
ctl wait 4
expect_line "The held 1048576k storage disk: 0 / 1,073,741,824 items in 0 resources, 1,073,741,824 free" \
    extradisks disk info
expect_line "Inserted 1,073,741,824 x minecraft:diamond (refused 0). The held 1048576k storage disk: 1,073,741,824 / 1,073,741,824 items in 1 resources, 0 free" \
    extradisks disk insert minecraft:diamond 1073741824
expect_line "Refused: minecraft:diamond does not fit (the disk takes no more)." \
    extradisks disk insert minecraft:diamond 1
expect_line "Extracted 64 x minecraft:diamond. The held 1048576k storage disk: 1,073,741,760 / 1,073,741,824 items in 1 resources, 64 free" \
    extradisks disk extract minecraft:diamond 64
[ "$(count_of minecraft:diamond)" = 64 ] \
    || fail "the extracted diamonds are not in the inventory: $(ctl inventory | jq -c '[.hotbar[] | select(.item != null)]')"
ctl command "clear @s"
ctl wait 4

echo "== a comparator reads the 262144k storage's fullness =="
ctl command "execute in minecraft:the_end run setblock 50 64 16 $BLOCK262144"
ctl command "execute in minecraft:the_end run setblock 51 64 16 minecraft:comparator[facing=west]"
ctl command "execute in minecraft:the_end run setblock 52 64 16 minecraft:redstone_wire"
ctl wait 8
expect_power 52 64 16 0
expect_line "Inserted 134,217,728 x minecraft:stone (refused 0).; 134,217,728 of 268,435,456 free" \
    extradisks insert 50 64 16 minecraft:stone 134217728
ctl wait 4
expect_power 52 64 16 8
expect_line "Inserted 134,217,728 x minecraft:stone (refused 0).; 0 of 268,435,456 free" \
    extradisks insert 50 64 16 minecraft:stone 134217728
ctl wait 4
expect_power 52 64 16 15
if [ "$SELFTEST" = 1 ]; then
    echo "(selftest, must fail) asserting the full 262144k storage reads 14 through the comparator, not 15)"
    expect_power 52 64 16 14
fi

echo "== the held 262144k disk carries its own 268,435,456 items =="
ctl give "$DISK262144" 1
ctl wait 4
ctl select "$DISK262144"
ctl wait 4
expect_line "The held 262144k storage disk: 0 / 268,435,456 items in 0 resources, 268,435,456 free" \
    extradisks disk info
expect_line "Inserted 268,435,456 x minecraft:diamond (refused 0). The held 262144k storage disk: 268,435,456 / 268,435,456 items in 1 resources, 0 free" \
    extradisks disk insert minecraft:diamond 268435456
expect_line "Refused: minecraft:diamond does not fit (the disk takes no more)." \
    extradisks disk insert minecraft:diamond 1
expect_line "Extracted 64 x minecraft:diamond. The held 262144k storage disk: 268,435,392 / 268,435,456 items in 1 resources, 64 free" \
    extradisks disk extract minecraft:diamond 64
[ "$(count_of minecraft:diamond)" = 64 ] \
    || fail "the extracted diamonds are not in the inventory: $(ctl inventory | jq -c '[.hotbar[] | select(.item != null)]')"
ctl command "clear @s"
ctl wait 4

echo "== a comparator reads the 65536k storage's fullness =="
ctl command "execute in minecraft:the_end run setblock 50 64 12 $BLOCK65536"
ctl command "execute in minecraft:the_end run setblock 51 64 12 minecraft:comparator[facing=west]"
ctl command "execute in minecraft:the_end run setblock 52 64 12 minecraft:redstone_wire"
ctl wait 8
expect_power 52 64 12 0
expect_line "Inserted 33,554,432 x minecraft:stone (refused 0).; 33,554,432 of 67,108,864 free" \
    extradisks insert 50 64 12 minecraft:stone 33554432
ctl wait 4
expect_power 52 64 12 8
expect_line "Inserted 33,554,432 x minecraft:stone (refused 0).; 0 of 67,108,864 free" \
    extradisks insert 50 64 12 minecraft:stone 33554432
ctl wait 4
expect_power 52 64 12 15
if [ "$SELFTEST" = 1 ]; then
    echo "(selftest, must fail) asserting the full 65536k storage reads 14 through the comparator, not 15)"
    expect_power 52 64 12 14
fi

echo "== the held 65536k disk carries its own 67,108,864 items =="
ctl give "$DISK65536" 1
ctl wait 4
ctl select "$DISK65536"
ctl wait 4
expect_line "The held 65536k storage disk: 0 / 67,108,864 items in 0 resources, 67,108,864 free" \
    extradisks disk info
expect_line "Inserted 67,108,864 x minecraft:diamond (refused 0). The held 65536k storage disk: 67,108,864 / 67,108,864 items in 1 resources, 0 free" \
    extradisks disk insert minecraft:diamond 67108864
expect_line "Refused: minecraft:diamond does not fit (the disk takes no more)." \
    extradisks disk insert minecraft:diamond 1
expect_line "Extracted 64 x minecraft:diamond. The held 65536k storage disk: 67,108,800 / 67,108,864 items in 1 resources, 64 free" \
    extradisks disk extract minecraft:diamond 64
[ "$(count_of minecraft:diamond)" = 64 ] \
    || fail "the extracted diamonds are not in the inventory: $(ctl inventory | jq -c '[.hotbar[] | select(.item != null)]')"
ctl command "clear @s"
ctl wait 4

echo "== a comparator reads the 16384k storage's fullness =="
ctl command "execute in minecraft:the_end run setblock 50 64 8 $BLOCK16384"
ctl command "execute in minecraft:the_end run setblock 51 64 8 minecraft:comparator[facing=west]"
ctl command "execute in minecraft:the_end run setblock 52 64 8 minecraft:redstone_wire"
ctl wait 8
expect_power 52 64 8 0
expect_line "Inserted 8,388,608 x minecraft:stone (refused 0).; 8,388,608 of 16,777,216 free" \
    extradisks insert 50 64 8 minecraft:stone 8388608
ctl wait 4
expect_power 52 64 8 8
expect_line "Inserted 8,388,608 x minecraft:stone (refused 0).; 0 of 16,777,216 free" \
    extradisks insert 50 64 8 minecraft:stone 8388608
ctl wait 4
expect_power 52 64 8 15
if [ "$SELFTEST" = 1 ]; then
    echo "(selftest, must fail) asserting the full 16384k storage reads 14 through the comparator, not 15)"
    expect_power 52 64 8 14
fi

echo "== the held 16384k disk carries its own 16,777,216 items =="
ctl give "$DISK16384" 1
ctl wait 4
ctl select "$DISK16384"
ctl wait 4
expect_line "The held 16384k storage disk: 0 / 16,777,216 items in 0 resources, 16,777,216 free" \
    extradisks disk info
expect_line "Inserted 16,777,216 x minecraft:diamond (refused 0). The held 16384k storage disk: 16,777,216 / 16,777,216 items in 1 resources, 0 free" \
    extradisks disk insert minecraft:diamond 16777216
expect_line "Refused: minecraft:diamond does not fit (the disk takes no more)." \
    extradisks disk insert minecraft:diamond 1
expect_line "Extracted 64 x minecraft:diamond. The held 16384k storage disk: 16,777,152 / 16,777,216 items in 1 resources, 64 free" \
    extradisks disk extract minecraft:diamond 64
[ "$(count_of minecraft:diamond)" = 64 ] \
    || fail "the extracted diamonds are not in the inventory: $(ctl inventory | jq -c '[.hotbar[] | select(.item != null)]')"
ctl command "clear @s"
ctl wait 4

echo "== a comparator reads the 4096k storage's fullness =="
ctl command "execute in minecraft:the_end run setblock 50 64 4 $BLOCK4096"
ctl command "execute in minecraft:the_end run setblock 51 64 4 minecraft:comparator[facing=west]"
ctl command "execute in minecraft:the_end run setblock 52 64 4 minecraft:redstone_wire"
ctl wait 8
expect_power 52 64 4 0
expect_line "Inserted 2,097,152 x minecraft:stone (refused 0).; 2,097,152 of 4,194,304 free" \
    extradisks insert 50 64 4 minecraft:stone 2097152
ctl wait 4
expect_power 52 64 4 8
expect_line "Inserted 2,097,152 x minecraft:stone (refused 0).; 0 of 4,194,304 free" \
    extradisks insert 50 64 4 minecraft:stone 2097152
ctl wait 4
expect_power 52 64 4 15
if [ "$SELFTEST" = 1 ]; then
    echo "(selftest, must fail) asserting the full 4096k storage reads 14 through the comparator, not 15)"
    expect_power 52 64 4 14
fi

echo "== the held 4096k disk carries its own 4,194,304 items =="
ctl give "$DISK4096" 1
ctl wait 4
ctl select "$DISK4096"
ctl wait 4
expect_line "The held 4096k storage disk: 0 / 4,194,304 items in 0 resources, 4,194,304 free" \
    extradisks disk info
expect_line "Inserted 4,194,304 x minecraft:diamond (refused 0). The held 4096k storage disk: 4,194,304 / 4,194,304 items in 1 resources, 0 free" \
    extradisks disk insert minecraft:diamond 4194304
expect_line "Refused: minecraft:diamond does not fit (the disk takes no more)." \
    extradisks disk insert minecraft:diamond 1
expect_line "Extracted 64 x minecraft:diamond. The held 4096k storage disk: 4,194,240 / 4,194,304 items in 1 resources, 64 free" \
    extradisks disk extract minecraft:diamond 64
[ "$(count_of minecraft:diamond)" = 64 ] \
    || fail "the extracted diamonds are not in the inventory: $(ctl inventory | jq -c '[.hotbar[] | select(.item != null)]')"
ctl command "clear @s"
ctl wait 4

echo "== a comparator reads the storage's fullness =="
# A comparator on the block's east face reads its analog output into a dust;
# the dust's own `power` state is the parsed value, not the absence of an error.
ctl command "execute in minecraft:the_end run setblock 50 64 0 $BLOCK"
# The comparator's `facing` points at what it reads (the pin's own chest test:
# chest at 0, comparator[facing=west] at 1, dust at 2), so it faces the block.
ctl command "execute in minecraft:the_end run setblock 51 64 0 minecraft:comparator[facing=west]"
ctl command "execute in minecraft:the_end run setblock 52 64 0 minecraft:redstone_wire"
ctl wait 8
expect_power 52 64 0 0
expect_line "Inserted 524,288 x minecraft:stone (refused 0).; 524,288 of 1,048,576 free" \
    extradisks insert 50 64 0 minecraft:stone 524288
ctl wait 4
expect_power 52 64 0 8
expect_line "Inserted 524,288 x minecraft:stone (refused 0).; 0 of 1,048,576 free" \
    extradisks insert 50 64 0 minecraft:stone 524288
ctl wait 4
expect_power 52 64 0 15
if [ "$SELFTEST" = 1 ]; then
    echo "(selftest, must fail) asserting the full storage reads 14 through the comparator, not 15)"
    expect_power 52 64 0 14
fi

echo "== the control: one more insert is refused, a new resource too =="
expect_line "Refused: minecraft:stone does not fit (the storage takes no more).; 0 of 1,048,576 free" \
    extradisks insert 40 64 0 minecraft:stone 64
expect_line "Refused: minecraft:dirt does not fit (the storage takes no more).; 0 of 1,048,576 free" \
    extradisks insert 40 64 0 minecraft:dirt 1
if [ "$SELFTEST" = 1 ]; then
    echo "(selftest, must fail) asserting the refused insert grew the storage)"
    expect_line "1,048,640 / 1,048,576 items" extradisks info 40 64 0
fi
expect_line "1,048,576 / 1,048,576 items in 1 resources, 0 free" extradisks info 40 64 0

echo "== a partial insert takes what fits (576 of 1,000) =="
expect_line "Extracted 576 x minecraft:stone (the storage had 576, 0 stayed).; 576 of 1,048,576 free" \
    extradisks extract 40 64 0 minecraft:stone 576
expect_line "Inserted 576 x minecraft:dirt (refused 424).; 0 of 1,048,576 free" \
    extradisks insert 40 64 0 minecraft:dirt 1000
expect_line "1,048,576 / 1,048,576 items in 2 resources, 0 free" extradisks info 40 64 0
ctl command "clear @s"
ctl wait 4

echo "== the held 1024k disk carries its own 1,048,576 items =="
ctl give "$DISK" 1
ctl wait 4
ctl select "$DISK"
ctl wait 4
expect_line "The held 1024k storage disk: 0 / 1,048,576 items in 0 resources, 1,048,576 free" \
    extradisks disk info
expect_line "Inserted 1,048,576 x minecraft:diamond (refused 0). The held 1024k storage disk: 1,048,576 / 1,048,576 items in 1 resources, 0 free" \
    extradisks disk insert minecraft:diamond 1048576
expect_line "Refused: minecraft:diamond does not fit (the disk takes no more)." \
    extradisks disk insert minecraft:diamond 1
expect_line "Extracted 64 x minecraft:diamond. The held 1024k storage disk: 1,048,512 / 1,048,576 items in 1 resources, 64 free" \
    extradisks disk extract minecraft:diamond 64
[ "$(count_of minecraft:diamond)" = 64 ] \
    || fail "the extracted diamonds are not in the inventory: $(ctl inventory | jq -c '[.hotbar[] | select(.item != null)]')"
# The disk is the only 1024k disk in the hand; its component is what carries the
# 1,048,512 diamonds, so a second read of the same item must agree.
expect_line "The held 1024k storage disk: 1,048,512 / 1,048,576 items in 1 resources, 64 free" \
    extradisks disk info
ctl command "clear @s"
ctl wait 4

echo "== a vanilla barrel is not a storage block =="
ctl command "execute in minecraft:the_end run setblock 56 64 0 minecraft:barrel"
ctl wait 6
expect_line "No Extra Disks storage block there." extradisks info 56 64 0

echo "== the block keeps its exact contents across a relaunch =="
ctl command "execute in minecraft:the_end run tp @s 40.5 64 2.5"
ctl save
ctl wait 10
ctl quit
sleep 3
launch
ctl wait 20
expect_playing
expect_line "1,048,576 / 1,048,576 items in 2 resources, 0 free" extradisks info 40 64 0
# ... and the block still works: take 576 dirt back out.
expect_line "Extracted 576 x minecraft:dirt (the storage had 576, 0 stayed).; 576 of 1,048,576 free" \
    extradisks extract 40 64 0 minecraft:dirt 576
[ "$(count_of minecraft:dirt)" = 576 ] \
    || fail "the dirt did not come back after the relaunch: $(ctl inventory | jq -c '[.hotbar[] | select(.item != null)]')"
expect_line "1,048,000 / 1,048,576 items in 1 resources, 576 free" extradisks info 40 64 0

echo "== a broken storage block carries its contents on its item =="
# The block item is a storage container upstream: the loot function moves the
# block's storage onto the dropped item, and placing the item puts it back.
# The breaker's inventory must NOT get the items directly (that would duplicate
# them beside the carried copy).
ctl command "gamemode survival @s"
ctl command "clear @s"
ctl give minecraft:iron_pickaxe 1
ctl wait 4
ctl select minecraft:iron_pickaxe >/dev/null || fail "no pickaxe in the hotbar"
ctl command "execute in minecraft:the_end run setblock 42 64 0 $BLOCK"
ctl wait 6
expect_line "Inserted 100 x minecraft:stone (refused 0).; 1,048,476 of 1,048,576 free" \
    extradisks insert 42 64 0 minecraft:stone 100
ctl command "execute in minecraft:the_end run tp @s 42.5 64 1.5"
ctl wait 6
ctl look-at-block 42 64 0 >/dev/null 2>&1 || true
reply=$(ctl break 42 64 0) || fail "cannot break the carried storage block: $reply"
echo "  $BLOCK: $reply"
ctl wait 6
[ "$(count_of minecraft:stone)" = 0 ] \
    || fail "the breaker got the contents instead of the item: $(ctl inventory | jq -c '[.hotbar[] | select(.item != null)]')"
ctl collect 8 >/dev/null 2>&1 || true
ctl wait 10
DROP_LINE=$(carried_line "$BLOCK")
[ -n "$DROP_LINE" ] || fail "no /data get reply for the picked-up storage block: $(ctl messages 8 | jq -c '.chat')"
echo "  $DROP_LINE" >&2
eval "$(python3 "$PORT/tools/parse_drop.py" "$DROP_LINE" "$BLOCK" 100)" \
    || fail "the dropped block does not carry its 100 stone: $DROP_LINE"
[ "${ok:-0}" = 1 ] || fail "the carried storage did not parse: $DROP_LINE"
echo "  the picked-up block carries $carried item(s) ($component)"
place_kept 42 64 0 "$BLOCK"
expect_line "100 / 1,048,576 items in 1 resources, 1,048,476 free" extradisks info 42 64 0

echo "== an empty block's item carries nothing (the same check, inverted) =="
# No carried block of this rung may be left from the phase above: the check below
# reads the whole inventory line, and a leftover would answer for the empty drop.
ctl command "clear @s $BLOCK"
ctl wait 4
ctl command "execute in minecraft:the_end run setblock 44 64 0 $BLOCK"
ctl wait 6
ctl command "execute in minecraft:the_end run tp @s 44.5 64 1.5"
ctl wait 6
ctl look-at-block 44 64 0 >/dev/null 2>&1 || true
reply=$(ctl break 44 64 0) || fail "cannot break the empty storage block: $reply"
ctl wait 6
ctl collect 8 >/dev/null 2>&1 || true
ctl wait 10
DROP_LINE=$(carried_line "$BLOCK")
[ -n "$DROP_LINE" ] || fail "no /data get reply for the picked-up empty block: $(ctl messages 8 | jq -c '.chat')"
echo "  $DROP_LINE" >&2
eval "$(python3 "$PORT/tools/parse_drop.py" "$DROP_LINE" "$BLOCK" none)" \
    || fail "an empty block's item carries block-entity data: $DROP_LINE"
[ "${ok:-0}" = 1 ] || fail "the empty drop did not parse: $DROP_LINE"
echo "  an empty block's item: $component"
place_kept 44 64 0 "$BLOCK"
expect_line "0 / 1,048,576 items in 0 resources, 1,048,576 free" extradisks info 44 64 0
ctl command "gamemode creative @s"
ctl command "clear @s"
ctl wait 4

echo "== the block's loot table drops it, with a vanilla block as the control =="
# The break above proves the contents reach the breaker; this proves the block
# item itself drops. The 1.21.1 `conditions` array makes 26.3 evaluate the pool
# as false, so a broken block left nothing behind. The vanilla barrel broken in
# the same game is the differential: a harness that cannot drop anything fails it
# too, so an empty storage-block drop isolates the loot table.
ctl command "gamemode survival @s"
ctl command "clear @s"
ctl give minecraft:iron_pickaxe 1
ctl wait 4
ctl select minecraft:iron_pickaxe >/dev/null || fail "no pickaxe in the hotbar"
ctl command "execute in minecraft:the_end run setblock 48 64 0 minecraft:barrel"
ctl command "execute in minecraft:the_end run setblock 46 64 0 $BLOCK"
ctl wait 8
ctl command "execute in minecraft:the_end run tp @s 46.5 64 2.5"
ctl wait 6
ctl look-at-block 48 64 0 >/dev/null 2>&1 || true
reply=$(ctl break 48 64 0) || fail "cannot break the control barrel: $reply"
echo "  vanilla barrel: $reply"
got=$(jq -r '.drops["minecraft:barrel"] // 0' <<<"$reply")
[ "$got" -ge 1 ] || fail "the vanilla control block dropped $got of itself: $reply"
ctl wait 4
ctl look-at-block 46 64 0 >/dev/null 2>&1 || true
reply=$(ctl break 46 64 0) || fail "cannot break the storage block: $reply"
echo "  $BLOCK: $reply"
got=$(jq -r --arg d "$BLOCK" '.drops[$d] // 0' <<<"$reply")
[ "$got" -ge 1 ] || fail "the storage block dropped $got of itself: $reply"
[ "$(ctl block 46 64 0 | jq -r '.block // empty')" = "minecraft:air" ] \
    || fail "the broken storage block is still there: $(ctl block 46 64 0)"

# The same two families on the 4096k rung: its own loot table drops the block
# item, and the break hook moves the storage onto that item (an item that
# dropped without the payload would lose the 100 stone silently).
echo "== the 4096k block's loot table drops it, and its item carries the contents =="
ctl command "execute in minecraft:the_end run setblock 54 64 0 $BLOCK4096"
ctl wait 8
expect_line "Inserted 100 x minecraft:stone (refused 0).; 4,194,204 of 4,194,304 free" \
    extradisks insert 54 64 0 minecraft:stone 100
ctl command "execute in minecraft:the_end run tp @s 54.5 64 1.5"
ctl wait 6
ctl look-at-block 54 64 0 >/dev/null 2>&1 || true
reply=$(ctl break 54 64 0) || fail "cannot break the 4096k storage block: $reply"
echo "  $BLOCK4096: $reply"
ctl wait 6
got=$(jq -r --arg d "$BLOCK4096" '.drops[$d] // 0' <<<"$reply")
[ "$got" -ge 1 ] || fail "the 4096k storage block dropped $got of itself: $reply"
[ "$(count_of minecraft:stone)" = 0 ] \
    || fail "the breaker got the 4096k contents instead of the item: $(ctl inventory | jq -c '[.hotbar[] | select(.item != null)]')"
ctl collect 8 >/dev/null 2>&1 || true
ctl wait 10
DROP_LINE=$(carried_line "$BLOCK4096")
[ -n "$DROP_LINE" ] || fail "no /data get reply for the picked-up 4096k block: $(ctl messages 8 | jq -c '.chat')"
echo "  $DROP_LINE" >&2
eval "$(python3 "$PORT/tools/parse_drop.py" "$DROP_LINE" "$BLOCK4096" 100)" \
    || fail "the dropped 4096k block does not carry its 100 stone: $DROP_LINE"
[ "${ok:-0}" = 1 ] || fail "the carried 4096k storage did not parse: $DROP_LINE"
echo "  the picked-up 4096k block carries $carried item(s) ($component)"
place_kept 54 64 0 "$BLOCK4096"
expect_line "100 / 4,194,304 items in 1 resources, 4,194,204 free" extradisks info 54 64 0
ctl command "gamemode creative @s"
ctl command "clear @s"
ctl wait 4

echo "== the 16384k block's loot table drops it, and its item carries the contents =="
ctl command "gamemode survival @s"
ctl command "clear @s"
ctl give minecraft:iron_pickaxe 1
ctl wait 4
ctl select minecraft:iron_pickaxe >/dev/null || fail "no pickaxe in the hotbar"
ctl command "execute in minecraft:the_end run setblock 54 64 8 $BLOCK16384"
ctl wait 8
expect_line "Inserted 100 x minecraft:stone (refused 0).; 16,777,116 of 16,777,216 free" \
    extradisks insert 54 64 8 minecraft:stone 100
ctl command "execute in minecraft:the_end run tp @s 54.5 64 9.5"
ctl wait 6
ctl look-at-block 54 64 8 >/dev/null 2>&1 || true
reply=$(ctl break 54 64 8) || fail "cannot break the 16384k storage block: $reply"
echo "  $BLOCK16384: $reply"
ctl wait 6
got=$(jq -r --arg d "$BLOCK16384" '.drops[$d] // 0' <<<"$reply")
[ "$got" -ge 1 ] || fail "the 16384k storage block dropped $got of itself: $reply"
[ "$(count_of minecraft:stone)" = 0 ] \
    || fail "the breaker got the 16384k contents instead of the item: $(ctl inventory | jq -c '[.hotbar[] | select(.item != null)]')"
ctl collect 8 >/dev/null 2>&1 || true
ctl wait 10
DROP_LINE=$(carried_line "$BLOCK16384")
[ -n "$DROP_LINE" ] || fail "no /data get reply for the picked-up 16384k block: $(ctl messages 8 | jq -c '.chat')"
echo "  $DROP_LINE" >&2
eval "$(python3 "$PORT/tools/parse_drop.py" "$DROP_LINE" "$BLOCK16384" 100)" \
    || fail "the dropped 16384k block does not carry its 100 stone: $DROP_LINE"
[ "${ok:-0}" = 1 ] || fail "the carried 16384k storage did not parse: $DROP_LINE"
echo "  the picked-up 16384k block carries $carried item(s) ($component)"
place_kept 54 64 8 "$BLOCK16384"
expect_line "100 / 16,777,216 items in 1 resources, 16,777,116 free" extradisks info 54 64 8
ctl command "gamemode creative @s"
ctl command "clear @s"
ctl wait 4

echo "== the 65536k block's loot table drops it, and its item carries the contents =="
ctl command "gamemode survival @s"
ctl command "clear @s"
ctl give minecraft:iron_pickaxe 1
ctl wait 4
ctl select minecraft:iron_pickaxe >/dev/null || fail "no pickaxe in the hotbar"
ctl command "execute in minecraft:the_end run setblock 54 64 12 $BLOCK65536"
ctl wait 8
expect_line "Inserted 100 x minecraft:stone (refused 0).; 67,108,764 of 67,108,864 free" \
    extradisks insert 54 64 12 minecraft:stone 100
ctl command "execute in minecraft:the_end run tp @s 54.5 64 13.5"
ctl wait 6
ctl look-at-block 54 64 12 >/dev/null 2>&1 || true
reply=$(ctl break 54 64 12) || fail "cannot break the 65536k storage block: $reply"
echo "  $BLOCK65536: $reply"
ctl wait 6
got=$(jq -r --arg d "$BLOCK65536" '.drops[$d] // 0' <<<"$reply")
[ "$got" -ge 1 ] || fail "the 65536k storage block dropped $got of itself: $reply"
[ "$(count_of minecraft:stone)" = 0 ] \
    || fail "the breaker got the 65536k contents instead of the item: $(ctl inventory | jq -c '[.hotbar[] | select(.item != null)]')"
ctl collect 8 >/dev/null 2>&1 || true
ctl wait 10
DROP_LINE=$(carried_line "$BLOCK65536")
[ -n "$DROP_LINE" ] || fail "no /data get reply for the picked-up 65536k block: $(ctl messages 8 | jq -c '.chat')"
echo "  $DROP_LINE" >&2
eval "$(python3 "$PORT/tools/parse_drop.py" "$DROP_LINE" "$BLOCK65536" 100)" \
    || fail "the dropped 65536k block does not carry its 100 stone: $DROP_LINE"
[ "${ok:-0}" = 1 ] || fail "the carried 65536k storage did not parse: $DROP_LINE"
echo "  the picked-up 65536k block carries $carried item(s) ($component)"
place_kept 54 64 12 "$BLOCK65536"
expect_line "100 / 67,108,864 items in 1 resources, 67,108,764 free" extradisks info 54 64 12
ctl command "gamemode creative @s"
ctl command "clear @s"
ctl wait 4

echo "== the 262144k block's loot table drops it, and its item carries the contents =="
ctl command "gamemode survival @s"
ctl command "clear @s"
ctl give minecraft:iron_pickaxe 1
ctl wait 4
ctl select minecraft:iron_pickaxe >/dev/null || fail "no pickaxe in the hotbar"
ctl command "execute in minecraft:the_end run setblock 54 64 16 $BLOCK262144"
ctl wait 8
expect_line "Inserted 100 x minecraft:stone (refused 0).; 268,435,356 of 268,435,456 free" \
    extradisks insert 54 64 16 minecraft:stone 100
ctl command "execute in minecraft:the_end run tp @s 54.5 64 17.5"
ctl wait 6
ctl look-at-block 54 64 16 >/dev/null 2>&1 || true
reply=$(ctl break 54 64 16) || fail "cannot break the 262144k storage block: $reply"
echo "  $BLOCK262144: $reply"
ctl wait 6
got=$(jq -r --arg d "$BLOCK262144" '.drops[$d] // 0' <<<"$reply")
[ "$got" -ge 1 ] || fail "the 262144k storage block dropped $got of itself: $reply"
[ "$(count_of minecraft:stone)" = 0 ] \
    || fail "the breaker got the 262144k contents instead of the item: $(ctl inventory | jq -c '[.hotbar[] | select(.item != null)]')"
ctl collect 8 >/dev/null 2>&1 || true
ctl wait 10
DROP_LINE=$(carried_line "$BLOCK262144")
[ -n "$DROP_LINE" ] || fail "no /data get reply for the picked-up 262144k block: $(ctl messages 8 | jq -c '.chat')"
echo "  $DROP_LINE" >&2
eval "$(python3 "$PORT/tools/parse_drop.py" "$DROP_LINE" "$BLOCK262144" 100)" \
    || fail "the dropped 262144k block does not carry its 100 stone: $DROP_LINE"
[ "${ok:-0}" = 1 ] || fail "the carried 262144k storage did not parse: $DROP_LINE"
echo "  the picked-up 262144k block carries $carried item(s) ($component)"
place_kept 54 64 16 "$BLOCK262144"
expect_line "100 / 268,435,456 items in 1 resources, 268,435,356 free" extradisks info 54 64 16
ctl command "gamemode creative @s"
ctl command "clear @s"
ctl wait 4

echo "== the 1048576k block's loot table drops it, and its item carries the contents =="
ctl command "gamemode survival @s"
ctl command "clear @s"
ctl give minecraft:iron_pickaxe 1
ctl wait 4
ctl select minecraft:iron_pickaxe >/dev/null || fail "no pickaxe in the hotbar"
ctl command "execute in minecraft:the_end run setblock 54 64 20 $BLOCK1048576"
ctl wait 8
expect_line "Inserted 100 x minecraft:stone (refused 0).; 1,073,741,724 of 1,073,741,824 free" \
    extradisks insert 54 64 20 minecraft:stone 100
ctl command "execute in minecraft:the_end run tp @s 54.5 64 21.5"
ctl wait 6
ctl look-at-block 54 64 20 >/dev/null 2>&1 || true
reply=$(ctl break 54 64 20) || fail "cannot break the 1048576k storage block: $reply"
echo "  $BLOCK1048576: $reply"
ctl wait 6
got=$(jq -r --arg d "$BLOCK1048576" '.drops[$d] // 0' <<<"$reply")
[ "$got" -ge 1 ] || fail "the 1048576k storage block dropped $got of itself: $reply"
[ "$(count_of minecraft:stone)" = 0 ] \
    || fail "the breaker got the 1048576k contents instead of the item: $(ctl inventory | jq -c '[.hotbar[] | select(.item != null)]')"
ctl collect 8 >/dev/null 2>&1 || true
ctl wait 10
DROP_LINE=$(carried_line "$BLOCK1048576")
[ -n "$DROP_LINE" ] || fail "no /data get reply for the picked-up 1048576k block: $(ctl messages 8 | jq -c '.chat')"
echo "  $DROP_LINE" >&2
eval "$(python3 "$PORT/tools/parse_drop.py" "$DROP_LINE" "$BLOCK1048576" 100)" \
    || fail "the dropped 1048576k block does not carry its 100 stone: $DROP_LINE"
[ "${ok:-0}" = 1 ] || fail "the carried 1048576k storage did not parse: $DROP_LINE"
echo "  the picked-up 1048576k block carries $carried item(s) ($component)"
place_kept 54 64 20 "$BLOCK1048576"
expect_line "100 / 1,073,741,824 items in 1 resources, 1,073,741,724 free" extradisks info 54 64 20
ctl command "gamemode creative @s"
ctl command "clear @s"
ctl wait 4

echo "== a doctored item places a block clamped to capacity =="
# The item's payload is the item's to shape: this one claims 2,000,000 stone.
# The placed block must keep 1,048,576 in its saved compound (not merely report
# the trimmed read), so the clamp is asserted on `/data get block`.
ctl command "give @s $BLOCK[minecraft:block_entity_data={id:\"extradisks:item_storage\",ExtradisksStorage:[\"2000000|minecraft:stone|\"]}]"
ctl wait 8
place_kept 48 64 0 "$BLOCK"
expect_line "1,048,576 / 1,048,576 items in 1 resources, 0 free" extradisks info 48 64 0
CLAMP_LINE=$(block_data_line 48 64 0)
echo "  block data: $CLAMP_LINE" >&2
[[ "$CLAMP_LINE" == *"1048576|minecraft:stone|"* ]] \
    || fail "the placed block was not clamped to capacity: $CLAMP_LINE"
[[ "$CLAMP_LINE" != *"2000000"* ]] \
    || fail "the placed block kept the doctored amount: $CLAMP_LINE"

echo "== the casing and housing are carried, and are not storage =="
# The jar's two non-storage members: advanced_machine_casing is a plain
# decorative block (no block entity), advanced_storage_housing a plain item.
# Upstream both are Refined Storage's crafting components, so neither may
# resolve as a storage block or disk, and the casing's own loot table drops it.
ctl command "clear @s"
ctl wait 2
ctl give extradisks:advanced_machine_casing 1 || fail "the game refused to give extradisks:advanced_machine_casing"
ctl give extradisks:advanced_storage_housing 2 || fail "the game refused to give extradisks:advanced_storage_housing"
ctl wait 6
got=$(count_of extradisks:advanced_storage_housing)
echo "  extradisks:advanced_storage_housing in the inventory: $got (expected 2)"
[ "$got" = 2 ] || fail "the inventory holds $got of the housing, expected 2: $(ctl inventory | jq -c '{hotbar,main}')"
HOUSING_LINE=$(held_item_line extradisks:advanced_storage_housing)
[ -n "$HOUSING_LINE" ] || fail "no /data get reply for the housing: $(ctl messages 8 | jq -c '.chat')"
echo "  $HOUSING_LINE" >&2
ctl select extradisks:advanced_storage_housing >/dev/null || fail "no housing in the hotbar"
ctl wait 4
expect_line "Hold an Extra Disks storage disk first (this is extradisks:advanced_storage_housing)." extradisks disk info
# The casing is a block: place it, read its state back, and the storage command
# refuses it. A vanilla barrel is the differential - the command refuses any
# block that is not an Extra Disks storage block, so the casing's refusal
# isolates its own declaration.
ctl command "execute in minecraft:the_end run setblock 34 64 0 extradisks:advanced_machine_casing"
ctl command "execute in minecraft:the_end run setblock 34 64 2 minecraft:barrel"
ctl wait 8
CASING_STATE=$(ctl block 34 64 0 | jq -c '{block,state}')
echo "  block(34,64,0): $CASING_STATE"
[ "$(jq -r '.block // empty' <<<"$CASING_STATE")" = "extradisks:advanced_machine_casing" ] \
    || fail "the casing did not place: $CASING_STATE"
expect_line "No Extra Disks storage block there." extradisks info 34 64 0
expect_line "No Extra Disks storage block there." extradisks info 34 64 2
expect_line "No Extra Disks fluid storage block there." extradisks fluid info 34 64 0
# In survival the casing's own loot table drops it, as every carried block does.
ctl command "gamemode survival @s"
ctl command "clear @s"
ctl give minecraft:iron_pickaxe 1
ctl wait 4
ctl select minecraft:iron_pickaxe >/dev/null || fail "no pickaxe in the hotbar"
ctl command "execute in minecraft:the_end run tp @s 34.5 64 1.5"
ctl wait 6
ctl look-at-block 34 64 0 >/dev/null 2>&1 || true
reply=$(ctl break 34 64 0) || fail "cannot break the casing: $reply"
echo "  extradisks:advanced_machine_casing: $reply"
got=$(jq -r '.drops["extradisks:advanced_machine_casing"] // 0' <<<"$reply")
[ "$got" -ge 1 ] || fail "the casing dropped $got of itself: $reply"
[ "$(ctl block 34 64 0 | jq -r '.block // empty')" = "minecraft:air" ] \
    || fail "the broken casing is still there: $(ctl block 34 64 0)"
ctl command "gamemode creative @s"
ctl command "clear @s"
ctl wait 4

echo "== the storage-upgrade recipes: the carried block climbs every rung, keeping its 100 stone =="
# The jar's own recipe type (extradisks:upgrade_recipe): a storage container
# plus the next rung's storage part make the upgraded container with the
# base's stored resources moved onto the result. Every carried recipe whose
# base alternatives include one of this port's own containers is crafted here,
# in the inventory grid (100-103, result 200), through the rendered menu.
ctl command "gamemode survival @s"
ctl command "clear @s"
# The pickaxe lives in hotbar 7: `hold_carried` clears hotbar 8 when it moves a
# carried block there, so a pickaxe in 8 would be deleted mid-loop.
ctl command "item replace entity @s hotbar.7 with minecraft:iron_pickaxe"
ctl wait 4
ctl select minecraft:iron_pickaxe >/dev/null || fail "no pickaxe in the hotbar"
# One carried 256k block holding 100 stone is the first rung's base.
ctl command "execute in minecraft:the_end run setblock 42 64 4 $BLOCK256"
ctl wait 6
expect_line "Inserted 100 x minecraft:stone (refused 0).; 262,044 of 262,144 free" \
    extradisks insert 42 64 4 minecraft:stone 100
ctl command "execute in minecraft:the_end run tp @s 42.5 64 5.5"
ctl wait 6
ctl look-at-block 42 64 4 >/dev/null 2>&1 || true
reply=$(ctl break 42 64 4) || fail "cannot break the 256k storage block: $reply"
ctl wait 6
ctl collect 8 >/dev/null 2>&1 || true
ctl wait 10
base=$BLOCK256
for row in \
    "1024k 1,048,576 1,048,476" \
    "4096k 4,194,304 4,194,204" \
    "16384k 16,777,216 16,777,116" \
    "65536k 67,108,864 67,108,764" \
    "262144k 268,435,456 268,435,356" \
    "1048576k 1,073,741,824 1,073,741,724" \
    "infinite 18,446,744,073,709,551,615 18,446,744,073,709,551,515"
do
    read -r rung capacity free <<<"$row"
    part=extradisks:${rung}_item_storage_part
    result=extradisks:${rung}_item_storage_block
    ctl give "$part" 1 || fail "the game refused to give $part"
    ctl wait 4
    open_inventory
    grid_put "$base" 100
    grid_put "$part" 101
    ctl wait 4
    got=$(screen_slot 200)
    echo "  grid($base + $part) -> $got"
    [ "$(jq -r '.item // empty' <<<"$got")" = "$result" ] \
        || fail "the upgrade grid made $got, expected one $result"
    if [ "$rung" = 1024k ]; then
        ctl screenshot "$SHOT_DIR/upgrade-craft.png" >/dev/null \
            || fail "the upgrade screenshot was not written"
    fi
    ctl click-slot 200 shift >/dev/null || fail "cannot take the crafted $result"
    ctl wait 4
    [ "$(screen_slot 100 | jq -r '.item // empty')" = "" ] \
        || fail "the base stayed in the grid after the craft: $(screen_slot 100)"
    [ "$(screen_slot 101 | jq -r '.item // empty')" = "" ] \
        || fail "the storage part stayed in the grid after the craft: $(screen_slot 101)"
    ctl close
    ctl wait 4
    [ "$(count_of "$result")" = 1 ] \
        || fail "the crafted $result is not in the inventory: $(ctl inventory | jq -c '{hotbar,main}')"
    [ "$(count_of "$part")" = 0 ] || fail "the $part was not consumed"
    place_kept 42 64 4 "$result"
    expect_line "100 / $capacity items in 1 resources, $free free" extradisks info 42 64 4
    if [ "$rung" = 1024k ]; then
        ctl screenshot "$SHOT_DIR/upgrade-placed.png" >/dev/null \
            || fail "the placed-upgrade screenshot was not written"
    fi
    if [ "$rung" != infinite ]; then
        ctl select minecraft:iron_pickaxe >/dev/null || fail "the pickaxe is gone"
        ctl command "execute in minecraft:the_end run tp @s 42.5 64 5.5"
        ctl wait 6
        ctl look-at-block 42 64 4 >/dev/null 2>&1 || true
        reply=$(ctl break 42 64 4) || fail "cannot break the $result storage block: $reply"
        ctl wait 6
        ctl collect 8 >/dev/null 2>&1 || true
        ctl wait 10
        base=$result
    fi
done

echo "== the differential: a base block with no storage part makes no upgrade =="
ctl command "clear @s"
ctl give "$BLOCK" 1
ctl wait 4
open_inventory
grid_put "$BLOCK" 100
ctl wait 4
got=$(screen_slot 200)
echo "  grid($BLOCK alone) -> $got"
[ "$(jq -r '.item // empty' <<<"$got")" = "" ] \
    || fail "a base block with no storage part made $got"
if [ "$SELFTEST" = 1 ]; then
    echo "(selftest, must fail) asserting a base block with no storage part crafts an upgrade)"
    [ "$(jq -r '.item // empty' <<<"$got")" = "$BLOCK" ] \
        || fail "the no-part grid stayed empty, as required"
fi
ctl close
ctl command "clear @s"
ctl command "gamemode creative @s"
ctl wait 4

echo "== the fluid disk upgrade: a 16384b fluid disk holding 1,000 mB upgrades to 65536b =="
# The same registered kind serves the fluid ladder: the jar's 65536b fluid disk
# upgrade names this port's 16384b disk among its base alternatives, so the
# pair is craftable here and the disk's 1,000 mB moves onto the result. The
# grid is clicked through the rendered menu, which the item loop proves in
# survival: stay there for the craft, the differential and the block side.
ctl command "gamemode survival @s"
ctl command "clear @s"
ctl wait 4
ctl give "$FLUID_DISK" 1 || fail "the game refused to give $FLUID_DISK"
ctl wait 4
ctl select "$FLUID_DISK" >/dev/null || fail "no $FLUID_DISK in the hotbar"
ctl wait 4
expect_line "Inserted 1,000 x minecraft:water (refused 0). The held 16384b fluid storage disk: 1,000 / 16,384,000 mB in 1 resources, 16,383,000 free" \
    extradisks fluid disk insert minecraft:water 1000
fluid_part=extradisks:65536b_fluid_storage_part
fluid_result=extradisks:65536b_fluid_storage_disk
ctl give "$fluid_part" 1 || fail "the game refused to give $fluid_part"
ctl wait 4
open_inventory
grid_put "$FLUID_DISK" 100
grid_put "$fluid_part" 101
ctl wait 4
got=$(screen_slot 200)
echo "  grid($FLUID_DISK + $fluid_part) -> $got"
[ "$(jq -r '.item // empty' <<<"$got")" = "$fluid_result" ] \
    || fail "the fluid disk upgrade grid made $got, expected one $fluid_result"
[ "$(jq -r '.count // 1' <<<"$got")" = 1 ] \
    || fail "the fluid disk upgrade grid made a stack: $got"
ctl screenshot "$SHOT_DIR/fluid-upgrade-craft.png" >/dev/null \
    || fail "the fluid upgrade screenshot was not written"
ctl click-slot 200 shift >/dev/null || fail "cannot take the crafted $fluid_result"
ctl wait 4
[ "$(screen_slot 100 | jq -r '.item // empty')" = "" ] \
    || fail "the fluid disk stayed in the grid after the craft: $(screen_slot 100)"
[ "$(screen_slot 101 | jq -r '.item // empty')" = "" ] \
    || fail "the fluid storage part stayed in the grid after the craft: $(screen_slot 101)"
ctl close
ctl wait 4
[ "$(count_of "$fluid_result")" = 1 ] \
    || fail "the crafted $fluid_result is not in the inventory: $(ctl inventory | jq -c '{hotbar,main}')"
[ "$(count_of "$fluid_part")" = 0 ] || fail "the $fluid_part was not consumed"
# The crafted result can land in the main inventory, so move it to the hotbar
# the same way a carried block is held before selecting it.
hold_carried "$fluid_result"
ctl select "$fluid_result" >/dev/null || fail "no $fluid_result in the hotbar"
ctl wait 4
expect_line "The held 65536b fluid storage disk: 1,000 / 65,536,000 mB in 1 resources, 65,535,000 free" \
    extradisks fluid disk info

echo "== the differential: the same fluid disk with no storage part makes no upgrade =="
ctl command "clear @s"
ctl give "$FLUID_DISK" 1
ctl wait 4
open_inventory
grid_put "$FLUID_DISK" 100
ctl wait 4
got=$(screen_slot 200)
echo "  grid($FLUID_DISK alone) -> $got"
[ "$(jq -r '.item // empty' <<<"$got")" = "" ] \
    || fail "a fluid disk with no storage part made $got"
if [ "$SELFTEST" = 1 ]; then
    echo "(selftest, must fail) asserting a fluid disk with no storage part crafts an upgrade)"
    [ "$(jq -r '.item // empty' <<<"$got")" = "$fluid_result" ] \
        || fail "the no-part fluid grid stayed empty, as required"
fi
ctl close
ctl command "clear @s"
ctl wait 4

echo "== the fluid block upgrade: a 16384b fluid block carrying 1,000 mB upgrades to 65536b =="
# The block side of the same family: a 16384b fluid block carrying 1,000 mB is
# broken into its item (the contents travel on it, as every carried block), and
# that item plus the 65536b part crafts the 65536b block, which placed reads the
# 1,000 mB back at its own capacity.
ctl command "clear @s"
ctl command "item replace entity @s hotbar.7 with minecraft:iron_pickaxe"
ctl wait 4
ctl select minecraft:iron_pickaxe >/dev/null || fail "no pickaxe in the hotbar"
ctl command "execute in minecraft:the_end run setblock 34 64 20 $FLUID_BLOCK"
ctl wait 8
expect_line "Inserted 1,000 x minecraft:water (refused 0).; 16,383,000 of 16,384,000 free" \
    extradisks fluid insert 34 64 20 minecraft:water 1000
ctl command "execute in minecraft:the_end run tp @s 34.5 64 21.5"
ctl wait 6
ctl look-at-block 34 64 20 >/dev/null 2>&1 || true
reply=$(ctl break 34 64 20) || fail "cannot break the 16384b fluid storage block: $reply"
echo "  $FLUID_BLOCK: $reply"
ctl wait 6
got=$(jq -r --arg d "$FLUID_BLOCK" '.drops[$d] // 0' <<<"$reply")
[ "$got" -ge 1 ] || fail "the 16384b fluid storage block dropped $got of itself: $reply"
ctl collect 8 >/dev/null 2>&1 || true
ctl wait 10
ctl give "$fluid_part" 1 || fail "the game refused to give $fluid_part"
ctl wait 4
open_inventory
grid_put "$FLUID_BLOCK" 100
grid_put "$fluid_part" 101
ctl wait 4
got=$(screen_slot 200)
echo "  grid($FLUID_BLOCK carrying 1,000 mB + $fluid_part) -> $got"
[ "$(jq -r '.item // empty' <<<"$got")" = "$FLUID_BLOCK65536" ] \
    || fail "the fluid block upgrade grid made $got, expected one $FLUID_BLOCK65536"
ctl click-slot 200 shift >/dev/null || fail "cannot take the crafted $FLUID_BLOCK65536"
ctl wait 4
ctl close
ctl wait 4
place_kept 34 64 20 "$FLUID_BLOCK65536"
expect_line "1,000 / 65,536,000 mB in 1 resources, 65,535,000 free" extradisks fluid info 34 64 20
ctl screenshot "$SHOT_DIR/fluid-upgrade-placed.png" >/dev/null \
    || fail "the placed-upgrade screenshot was not written"
ctl command "clear @s"
ctl command "gamemode creative @s"
ctl wait 4

echo "== the jar's translations are carried: the same give answers in English and in Russian =="
# The jar ships 12 translations beside en_us; they are carried verbatim. The
# game resolves a name in the selected locale with en_us as the per-key
# fallback, so the vanilla /give feedback is read for two items: the 65536k
# block, which the jar's ru_ru names, and the 65536b chemical part, which it
# does not translate (the name stays the English fallback - recorded in
# notes.md). The locale is switched the way a player's options.txt does, at
# launch: `options-set lang` changes the setting but the command feedback's own
# frame stayed English in the red run, so the relaunch is the reliable route.
ctl command "clear @s"
ctl wait 2
expect_command "Gave 3 [65536B Chemical Storage Part]" give @s extradisks:65536b_chemical_storage_part 3
expect_command "Gave 1 [65536k Storage Block]" give @s extradisks:65536k_item_storage_block 1
ctl screenshot "$SHOT_DIR/lang-en-give.png" >/dev/null \
    || fail "the en_us give screenshot was not written"
ctl save
ctl wait 10
ctl quit
sleep 3
printf 'lang:ru_ru\n' > "$SCRATCH/options.txt"
launch
ctl wait 20
expect_playing
ctl command "clear @s"
ctl wait 2
expect_command "[65536B Chemical Storage Part]" give @s extradisks:65536b_chemical_storage_part 3
expect_command "[Блок хранения 65536k]" give @s extradisks:65536k_item_storage_block 1
ctl screenshot "$SHOT_DIR/lang-ru-give.png" >/dev/null \
    || fail "the ru_ru give screenshot was not written"

python3 "$PORT/tools/data_shape.py" "$HMOD" \
    || fail "a carried data file is not in the expected shape (see the FAIL lines above)"

echo "PASS: the 1024k storage block's menu moved a 64-stone stack into the insert slot and back out of the take-all slot (a vanilla barrel's menu moved the same stack), it filled to exactly 1,048,576 items, refused one more and a new resource, took 576 of 1,000 in a partial insert, the held 1024k disk carried its own 1,048,576 diamonds and gave 64 back, a vanilla barrel is not a storage block, the block kept its exact contents across a relaunch, a broken block's item carried its contents and placing it restored them while an empty one carried nothing, a doctored item placed a block clamped to 1,048,576, and its loot table drops the block itself with a vanilla barrel as the control, and the 256k rung filled to exactly 262,144 items (the 1024k block taking the same 1,048,576 insert whole, a 256k one only 262,144), its comparator read 0/8/15, its disk carried 262,144, and its block's loot table dropped it with the 100 stone on the item, and the 4096k rung filled to exactly 4,194,304 items (the 1024k block refusing the same insert at 1,048,576), its comparator read 0/8/15, its disk carried 4,194,304, and its block's loot table dropped it with the 100 stone on the item, and the 16384k rung filled to exactly 16,777,216 items (the 4096k block refusing the same insert at 4,194,304), its comparator read 0/8/15, its disk carried 16,777,216, and its block's loot table dropped it with the 100 stone on the item, and the 65536k rung filled to exactly 67,108,864 items (the 16384k block refusing the same insert at 16,777,216), its comparator read 0/8/15, its disk carried 67,108,864, and its block's loot table dropped it with the 100 stone on the item, and the 262144k rung filled to exactly 268,435,456 items (the 65536k block refusing the same insert at 67,108,864), its comparator read 0/8/15, its disk carried 268,435,456, and its block's loot table dropped it with the 100 stone on the item, and the 1048576k rung filled to exactly 1,073,741,824 items (the 262144k block refusing the same insert at 268,435,456), its comparator read 0/8/15, its disk carried 1,073,741,824, and its block's loot table dropped it with the 100 stone on the item, and the fluid disk upgrade moved a 1,000 mB 16384b disk onto a 65536b one (the no-part differential empty), and the fluid block upgrade moved a 1,000 mB 16384b block onto a 65536b one that placed and read it back"
# The cleanup trap prints EXIT:<status> as the last line.
