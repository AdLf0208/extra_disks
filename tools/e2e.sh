#!/usr/bin/env bash
# In-game check for the Extra Disks slice: the 1024k item storage block and disk.
#
# The package is one flat `.hmod` (content + code): `GAME` must be a game the
# launcher built with this package (`horizon-launcher native-build <port>
# --instance <i> --trust-native-code`), because the code half is compiled into
# the client. The content half comes with it; there is no `--dev-mod` leg.
#
# The End arena (stone floor at y=63, the block at y=64), offscreen, creative.
# `--offscreen` (not `--headless`): the storage-upgrade phase clicks slots
# (`ctl click-slot` needs the rendered menu layout), and the same run takes the
# one screenshot the slice's vision evidence reads.
#  - the block places and reports an empty 1,048,576-item storage;
#  - a held stack right-clicked onto it goes in (and leaves the hand), and an
#    empty-hand right-click takes a stack back out;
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
    ctl command "execute in minecraft:the_end run fill 32 63 -8 56 63 32 minecraft:stone"
    ctl command "execute in minecraft:the_end run fill 32 64 -8 56 74 32 minecraft:air"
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

echo "== a held stack right-clicked onto the block goes in, out of the hand =="
ctl give minecraft:diamond 5
ctl wait 4
ctl select minecraft:diamond
ctl wait 4
ctl command "execute in minecraft:the_end run tp @s 40.5 64 2.5"
ctl wait 4
ctl interact 40 64 0
ctl wait 8
[ "$(count_of minecraft:diamond)" = 0 ] \
    || fail "the diamonds stayed in the inventory: $(ctl inventory | jq -c '[.hotbar[] | select(.item != null)]')"
[ "$(held)" = nothing ] || fail "the hand still holds $(held)"
expect_line "5 / 1,048,576 items in 1 resources, 1,048,571 free" extradisks info 40 64 0

echo "== an empty-hand right-click takes a stack back out =="
ctl interact 40 64 0
ctl wait 8
[ "$(count_of minecraft:diamond)" = 5 ] \
    || fail "the diamonds did not come back: $(ctl inventory | jq -c '[.hotbar[] | select(.item != null)]')"
expect_line "0 / 1,048,576 items in 0 resources, 1,048,576 free" extradisks info 40 64 0
ctl command "clear @s"
ctl wait 4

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
DROP_LINE=$(held_item_line "$FLUID_BLOCK_INFINITE")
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
DROP_LINE=$(held_item_line "$FLUID_BLOCK1048576")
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
DROP_LINE=$(held_item_line "$FLUID_BLOCK262144")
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
DROP_LINE=$(held_item_line "$FLUID_BLOCK65536")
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
DROP_LINE=$(held_item_line "$FLUID_BLOCK")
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
DROP_LINE=$(held_item_line "$BLOCK_INFINITE")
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
DROP_LINE=$(held_item_line "$BLOCK256")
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
DROP_LINE=$(held_item_line "$BLOCK")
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
DROP_LINE=$(held_item_line "$BLOCK")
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
DROP_LINE=$(held_item_line "$BLOCK4096")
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
DROP_LINE=$(held_item_line "$BLOCK16384")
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
DROP_LINE=$(held_item_line "$BLOCK65536")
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
DROP_LINE=$(held_item_line "$BLOCK262144")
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
DROP_LINE=$(held_item_line "$BLOCK1048576")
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

python3 "$PORT/tools/data_shape.py" "$HMOD" \
    || fail "a carried data file is not in the expected shape (see the FAIL lines above)"

echo "PASS: the 1024k storage block took a held stack and gave it back, filled to exactly 1,048,576 items, refused one more and a new resource, took 576 of 1,000 in a partial insert, the held 1024k disk carried its own 1,048,576 diamonds and gave 64 back, a vanilla barrel is not a storage block, the block kept its exact contents across a relaunch, a broken block's item carried its contents and placing it restored them while an empty one carried nothing, a doctored item placed a block clamped to 1,048,576, and its loot table drops the block itself with a vanilla barrel as the control, and the 256k rung filled to exactly 262,144 items (the 1024k block taking the same 1,048,576 insert whole, a 256k one only 262,144), its comparator read 0/8/15, its disk carried 262,144, and its block's loot table dropped it with the 100 stone on the item, and the 4096k rung filled to exactly 4,194,304 items (the 1024k block refusing the same insert at 1,048,576), its comparator read 0/8/15, its disk carried 4,194,304, and its block's loot table dropped it with the 100 stone on the item, and the 16384k rung filled to exactly 16,777,216 items (the 4096k block refusing the same insert at 4,194,304), its comparator read 0/8/15, its disk carried 16,777,216, and its block's loot table dropped it with the 100 stone on the item, and the 65536k rung filled to exactly 67,108,864 items (the 16384k block refusing the same insert at 16,777,216), its comparator read 0/8/15, its disk carried 67,108,864, and its block's loot table dropped it with the 100 stone on the item, and the 262144k rung filled to exactly 268,435,456 items (the 65536k block refusing the same insert at 67,108,864), its comparator read 0/8/15, its disk carried 268,435,456, and its block's loot table dropped it with the 100 stone on the item, and the 1048576k rung filled to exactly 1,073,741,824 items (the 262144k block refusing the same insert at 268,435,456), its comparator read 0/8/15, its disk carried 1,073,741,824, and its block's loot table dropped it with the 100 stone on the item, and the fluid disk upgrade moved a 1,000 mB 16384b disk onto a 65536b one (the no-part differential empty), and the fluid block upgrade moved a 1,000 mB 16384b block onto a 65536b one that placed and read it back"
# The cleanup trap prints EXIT:<status> as the last line.
