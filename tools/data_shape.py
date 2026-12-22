#!/usr/bin/env python3
"""Check that the carried loot tables are in 26.3's dialect, not 1.21.1's.

NeoForge 1.21.1 writes a block's drop guard as a pool-level `"conditions": [...]`
array beside `"bonus_rolls"`. 26.3 takes a **singular** `"condition": {...}` and
spells an integral `rolls` as `1`; the array form is evaluated as false, so the
block drops nothing at all. That failure passes `cargo horizon-mod check`,
`fits` and every unit test — only a real break, or this check, sees it.

The reference shape is the prepared 26.3 resources' own
`data/minecraft/loot_table/blocks/acacia_button.json`:

    "pools": [ { "condition": {"type": "minecraft:survives_explosion"},
                 "entries": [...], "rolls": 1 } ]

    python3 tools/data_shape.py <package.hmod> [more.hmod]
    python3 tools/data_shape.py --data <dir> [more dirs/files]

Exit 0 when every carried loot table is in the 26.3 dialect, every packed
item model is bound by its item definition, the carried smelting recipe is
the jar's smelting of the raw processor and the carried upgrade recipes are
the jar's upgrades whose base list names this port's own containers, one per
rung, 1 otherwise, printing each offender with the value it found.
"""
from __future__ import annotations

import json
import re
import sys
import zipfile
from pathlib import Path

# Fields 1.21.1 writes that 26.3 does not read.
BANNED = ("conditions", "bonus_rolls")


def pool_offenders(pool: dict) -> list[str]:
    """Every 1.21.1 spelling left in one loot pool."""
    bad = [f'"{key}": {json.dumps(pool[key])}' for key in BANNED if key in pool]
    condition = pool.get("condition")
    if condition is not None and not isinstance(condition, dict):
        bad.append(f'"condition" is not an object: {json.dumps(condition)}')
    if "rolls" in pool and isinstance(pool["rolls"], float):
        bad.append(f'"rolls": {json.dumps(pool["rolls"])} (26.3 spells an integral roll 1)')
    return bad


def entry_offenders(entry: dict) -> list[str]:
    """The same array form one level down, inside a pool entry."""
    return [f'entry "conditions": {json.dumps(entry["conditions"])}'
            for entry in entry.get("entries") or []
            if isinstance(entry, dict) and "conditions" in entry]


def check(name: str, table, bad: list[str]) -> None:
    pools = table.get("pools") if isinstance(table, dict) else None
    if not isinstance(pools, list):
        bad.append(f"{name}: no pools list")
        return
    found: list[str] = []
    for index, pool in enumerate(pools):
        if not isinstance(pool, dict):
            found.append(f"pool {index} is not an object")
            continue
        found += [f"pool {index}: {line}" for line in pool_offenders(pool)]
        found += [f"pool {index}: {line}" for line in entry_offenders(pool)]
    if found:
        bad += [f"{name}: 1.21.1 loot table", *[f"  {line}" for line in found]]
    else:
        print(f"  ok   {name}: 26.3 loot dialect (singular condition, rolls 1)")


def read(name: str) -> list[tuple[str, str]]:
    """(name, text) for every loot table under a package or a data dir."""
    found: list[tuple[str, str]] = []
    if name.endswith(".hmod"):
        with zipfile.ZipFile(name) as archive:
            for entry in sorted(archive.namelist()):
                if entry.startswith("data/") and "/loot_table/" in entry \
                        and entry.endswith(".json"):
                    found.append((f"{Path(name).name}:{entry}", archive.read(entry).decode()))
        return found
    root = Path(name)
    files = sorted(root.rglob("*.json")) if root.is_dir() else [root]
    for path in files:
        if "loot_table" in str(path):
            found.append((str(path), path.read_text()))
    return found


def check_item_models(archive: zipfile.ZipFile, label: str, bad: list[str]) -> None:
    """Every packed item model is bound by its 26.3 `items/` definition.

    Since 1.21.4 an item's model is resolved from `assets/<ns>/items/<name>.json`,
    not from `models/item/` alone: a model without that definition renders as the
    missing model (the 4096k block and disk shipped that way in 0.2.4). Each
    definition must also name a model the package actually holds.
    """
    names = set(archive.namelist())
    models = sorted(n for n in names
                    if re.fullmatch(r"assets/[^/]+/models/item/[^/]+\.json", n))
    bound = 0
    for model in models:
        _, namespace, _, _, file = model.split("/")
        definition = f"assets/{namespace}/items/{file}"
        if definition not in names:
            bad.append(f"{label}:{model}: no item definition {definition}")
            continue
        try:
            parsed = json.loads(archive.read(definition))
        except json.JSONDecodeError as error:
            bad.append(f"{label}:{definition}: not JSON ({error})")
            continue
        named = parsed.get("model", {}).get("model") if isinstance(parsed, dict) else None
        wanted = (f"assets/{namespace}/models/{named.split(':', 1)[1]}.json"
                  if isinstance(named, str) and ":" in named else None)
        if wanted is None or wanted not in names:
            bad.append(f"{label}:{definition}: names {named!r}, not a packed model")
            continue
        bound += 1
    print(f"  ok   {label}: {bound} item model(s) bound by their item definitions")


# The storage parts the jar carries for each ladder (`assets/extradisks/models/
# item/<name>_<family>_storage_part.json`). They are inert crafting components
# upstream - Refined Storage's storage part items - so the rule this checks is
# that each is an ordinary stackable item: declared, modelled, textured, named
# and in the creative tab, and carrying no components (a part is not a disk).
PARTS = {
    "fluid": ("16384b", "65536b", "262144b", "1048576b", "infinite"),
    "chemical": ("65536b", "262144b", "1048576b", "8388608b", "infinite"),
    "item": ("256k", "1024k", "4096k", "16384k", "65536k", "262144k",
             "1048576k", "infinite"),
}


def check_parts(archive: zipfile.ZipFile, label: str, bad: list[str], family: str) -> None:
    """Every storage part of one ladder is carried as an inert, component-free item."""
    before = len(bad)
    names = set(archive.namelist())
    try:
        tab = json.loads(archive.read("data/extradisks/horizon/creative_tab/extradisks.json"))
        listed = set(tab.get("items") or [])
    except (KeyError, json.JSONDecodeError):
        listed = set()
    try:
        lang = json.loads(archive.read("assets/extradisks/lang/en_us.json"))
    except (KeyError, json.JSONDecodeError):
        lang = {}
    carried = 0
    for part in PARTS[family]:
        item = f"extradisks:{part}_{family}_storage_part"
        declaration = f"data/extradisks/horizon/item/{part}_{family}_storage_part.json"
        model = f"assets/extradisks/models/item/{part}_{family}_storage_part.json"
        texture = f"assets/extradisks/textures/item/{part}_{family}_storage_part.png"
        if declaration not in names:
            bad.append(f"{label}:{declaration}: the part is not declared")
            continue
        parsed = json.loads(archive.read(declaration))
        if parsed.get("components"):
            bad.append(f"{label}:{declaration}: a part carries components: {parsed['components']}")
        if model not in names:
            bad.append(f"{label}:{model}: no item model")
        else:
            layer = json.loads(archive.read(model)).get("textures", {}).get("layer0")
            wanted = f"extradisks:item/{part}_{family}_storage_part"
            if layer != wanted:
                bad.append(f"{label}:{model}: layer0 is {layer!r}, expected {wanted!r}")
            if texture not in names:
                bad.append(f"{label}:{texture}: the texture the model names is not packed")
        if item not in listed:
            bad.append(f"{label}:the creative tab does not list {item}")
        key = f"item.extradisks.{part}_{family}_storage_part"
        if key not in lang:
            bad.append(f"{label}:{key}: no lang line")
        carried += 1
    if len(bad) == before:
        print(f"  ok   {label}: {carried} {family} storage part(s) carried as inert items")



# The jar's two non-storage members (`Registration.ADVANCED_MACHINE_CASING_BLOCK`
# and `ADVANCED_STORAGE_HOUSING`): a plain decorative block and a plain item.
# Upstream both are Refined Storage's crafting components, so the rule is that
# each is ordinary content - declared, modelled, textured, named and in the
# creative tab - and the casing carries a 26.3 loot table of its own.
FURNITURE = (
    ("block", "advanced_machine_casing"),
    ("item", "advanced_storage_housing"),
)


# The storage block's menu (`data/extradisks/horizon/menu/storage.json`): the
# insert slot plus the storage list, every list slot fenced as a result
# (players take from them, never put into them), and the three data slots the
# screen reads the page, the page count and the sort mode from.
MENU_FILE = "data/extradisks/horizon/menu/storage.json"
MENU_SLOTS = 55
MENU_DATA_SLOTS = 3
MENU_RESULTS = list(range(1, MENU_SLOTS))


# The fluid storage block's menu (`data/extradisks/horizon/menu/fluid_storage.json`):
# the insert bucket slot, the take slot (the list's overflow) and the 9 x 6
# stored-fluid list, every slot past the insert fenced as a result (players take
# from them, never put into them), and the one data slot the screen reads the
# tank's fullness from.
FLUID_MENU_FILE = "data/extradisks/horizon/menu/fluid_storage.json"
FLUID_MENU_SLOTS = 56
FLUID_MENU_DATA_SLOTS = 1
FLUID_MENU_RESULTS = list(range(1, FLUID_MENU_SLOTS))


def check_fluid_menu(archive: zipfile.ZipFile, label: str, bad: list[str]) -> None:
    """The fluid storage block's menu is carried, with the slots the port expects."""
    before = len(bad)
    try:
        declaration = json.loads(archive.read(FLUID_MENU_FILE))
    except KeyError:
        bad.append(f"{label}:{FLUID_MENU_FILE}: the menu is not declared")
        return
    if declaration.get("slots") != FLUID_MENU_SLOTS:
        bad.append(
            f"{label}:{FLUID_MENU_FILE}: {declaration.get('slots')!r} container slots, not {FLUID_MENU_SLOTS}"
        )
    if declaration.get("data_slots") != FLUID_MENU_DATA_SLOTS:
        bad.append(
            f"{label}:{FLUID_MENU_FILE}: {declaration.get('data_slots')!r} data slots, not {FLUID_MENU_DATA_SLOTS}"
        )
    if declaration.get("results") != FLUID_MENU_RESULTS:
        bad.append(
            f"{label}:{FLUID_MENU_FILE}: results {declaration.get('results')!r}, not {FLUID_MENU_RESULTS}"
        )
    if len(bad) == before:
        print(
            f"  ok   {label}: the fluid storage menu is carried ({FLUID_MENU_SLOTS} slots, {FLUID_MENU_DATA_SLOTS} data slots, the {len(FLUID_MENU_RESULTS)} offer slots results)"
        )


def check_menu(archive: zipfile.ZipFile, label: str, bad: list[str]) -> None:
    """The storage block's menu is carried, with the slots the port expects."""
    before = len(bad)
    try:
        declaration = json.loads(archive.read(MENU_FILE))
    except KeyError:
        bad.append(f"{label}:{MENU_FILE}: the menu is not declared")
        return
    if declaration.get("slots") != MENU_SLOTS:
        bad.append(
            f"{label}:{MENU_FILE}: {declaration.get('slots')!r} container slots, not {MENU_SLOTS}"
        )
    if declaration.get("data_slots") != MENU_DATA_SLOTS:
        bad.append(
            f"{label}:{MENU_FILE}: {declaration.get('data_slots')!r} data slots, not {MENU_DATA_SLOTS}"
        )
    if declaration.get("results") != MENU_RESULTS:
        bad.append(
            f"{label}:{MENU_FILE}: results {declaration.get('results')!r}, not the {len(MENU_RESULTS)} list slots"
        )
    if len(bad) == before:
        print(
            f"  ok   {label}: the storage menu is carried ({MENU_SLOTS} slots, {MENU_DATA_SLOTS} data slots, the {len(MENU_RESULTS)} list slots results)"
        )


def check_furniture(archive: zipfile.ZipFile, label: str, bad: list[str]) -> None:
    """The casing and housing are carried as ordinary, non-storage content."""
    before = len(bad)
    names = set(archive.namelist())
    try:
        tab = json.loads(archive.read("data/extradisks/horizon/creative_tab/extradisks.json"))
        listed = set(tab.get("items") or [])
    except (KeyError, json.JSONDecodeError):
        listed = set()
    try:
        lang = json.loads(archive.read("assets/extradisks/lang/en_us.json"))
    except (KeyError, json.JSONDecodeError):
        lang = {}
    carried = 0
    for kind, name in FURNITURE:
        folder = "block" if kind == "block" else "item"
        declaration = f"data/extradisks/horizon/{kind}/{name}.json"
        model = f"assets/extradisks/models/{folder}/{name}.json"
        item_model = f"assets/extradisks/models/item/{name}.json"
        texture = f"assets/extradisks/textures/{folder}/{name}.png"
        if declaration not in names:
            bad.append(f"{label}:{declaration}: the {kind} is not declared")
            continue
        if kind == "block":
            blockstate = f"assets/extradisks/blockstates/{name}.json"
            if blockstate not in names:
                bad.append(f"{label}:{blockstate}: no blockstate")
            else:
                variants = json.loads(archive.read(blockstate)).get("variants") or {}
                named = {v.get("model") for v in variants.values() if isinstance(v, dict)}
                wanted = {f"extradisks:{folder}/{name}"}
                if not wanted <= named:
                    bad.append(f"{label}:{blockstate}: names {sorted(named)}, not {sorted(wanted)}")
            loot = f"data/extradisks/loot_table/blocks/{name}.json"
            if loot not in names:
                bad.append(f"{label}:{loot}: no loot table")
        if model not in names:
            bad.append(f"{label}:{model}: no model")
        if item_model not in names:
            bad.append(f"{label}:{item_model}: no item model")
        if texture not in names:
            bad.append(f"{label}:{texture}: the texture is not packed")
        if f"extradisks:{name}" not in listed:
            bad.append(f"{label}:the creative tab does not list extradisks:{name}")
        key = f"{kind}.extradisks.{name}"
        if key not in lang:
            bad.append(f"{label}:{key}: no lang line")
        carried += 1
    if len(bad) == before:
        print(f"  ok   {label}: {carried} casing/housing member(s) carried as non-storage content")


# The jar's two processor items (`assets/extradisks/models/item/<name>.json`):
# upstream they are crafting components (the raw one is assembled from Refined
# Storage's parts, the other smelts from it), so the rule is that each is an
# ordinary stackable item - declared, modelled, textured, named and in the
# creative tab - and carries no components.
PROCESSORS = ("raw_withering_processor", "withering_processor")


def check_processors(archive: zipfile.ZipFile, label: str, bad: list[str]) -> None:
    """The processors are carried as inert, component-free items."""
    before = len(bad)
    names = set(archive.namelist())
    try:
        tab = json.loads(archive.read("data/extradisks/horizon/creative_tab/extradisks.json"))
        listed = set(tab.get("items") or [])
    except (KeyError, json.JSONDecodeError):
        listed = set()
    try:
        lang = json.loads(archive.read("assets/extradisks/lang/en_us.json"))
    except (KeyError, json.JSONDecodeError):
        lang = {}
    carried = 0
    for processor in PROCESSORS:
        item = f"extradisks:{processor}"
        declaration = f"data/extradisks/horizon/item/{processor}.json"
        model = f"assets/extradisks/models/item/{processor}.json"
        texture = f"assets/extradisks/textures/item/{processor}.png"
        if declaration not in names:
            bad.append(f"{label}:{declaration}: the processor is not declared")
            continue
        parsed = json.loads(archive.read(declaration))
        if parsed.get("components"):
            bad.append(f"{label}:{declaration}: a processor carries components: {parsed['components']}")
        if model not in names:
            bad.append(f"{label}:{model}: no item model")
        else:
            layer = json.loads(archive.read(model)).get("textures", {}).get("layer0")
            wanted = f"extradisks:item/{processor}"
            if layer != wanted:
                bad.append(f"{label}:{model}: layer0 is {layer!r}, expected {wanted!r}")
            if texture not in names:
                bad.append(f"{label}:{texture}: the texture the model names is not packed")
        if item not in listed:
            bad.append(f"{label}:the creative tab does not list {item}")
        key = f"item.extradisks.{processor}"
        if key not in lang:
            bad.append(f"{label}:{key}: no lang line")
        carried += 1
    if len(bad) == before:
        print(f"  ok   {label}: {carried} processor(s) carried as inert items")


# The jar's only recipe that needs no `refinedstorage:` item and no custom
# recipe type: the raw withering processor smelts into the withering
# processor (`data/extradisks/recipe/withering_processor.json`, cookingtime
# 200, experience 0.5). The rule is that the packed recipe IS that one - the
# port's own ingredient in, its own result out - and nothing else under
# `recipe/` is carried, because every other jar recipe needs Refined
# Storage's items or its tags.
SMELTING = {
    "file": "data/extradisks/recipe/withering_processor.json",
    "type": "minecraft:smelting",
    "ingredient": "extradisks:raw_withering_processor",
    "result": "extradisks:withering_processor",
    "count": 1,
    "cookingtime": 200,
    "experience": 0.5,
}


def check_recipes(archive: zipfile.ZipFile, label: str, bad: list[str]) -> None:
    """The one carried smelting recipe is the jar's smelting of the raw processor."""
    before = len(bad)
    names = set(archive.namelist())
    path = SMELTING["file"]
    recipes = sorted(n for n in names
                     if n.startswith("data/extradisks/recipe/")
                     and "/storage_upgrade/" not in n)
    if recipes != [path]:
        bad.append(f"{label}: carried recipes are {recipes}, expected only {path}")
    if path not in names:
        bad.append(f"{label}:{path}: the recipe is not carried")
        return
    try:
        recipe = json.loads(archive.read(path))
    except json.JSONDecodeError as error:
        bad.append(f"{label}:{path}: not JSON ({error})")
        return
    for key in ("type", "cookingtime", "experience"):
        if recipe.get(key) != SMELTING[key]:
            bad.append(f"{label}:{path}: {key} is {recipe.get(key)!r}, expected {SMELTING[key]!r}")
    ingredient = recipe.get("ingredient")
    if isinstance(ingredient, dict):
        ingredient = ingredient.get("item")
    if ingredient != SMELTING["ingredient"]:
        bad.append(
            f"{label}:{path}: ingredient is {ingredient!r}, expected {SMELTING['ingredient']!r}"
        )
    result = recipe.get("result") or {}
    got = (result.get("id"), result.get("count", 1))
    want = (SMELTING["result"], SMELTING["count"])
    if got != want:
        bad.append(f"{label}:{path}: result is {got!r}, expected {want!r}")
    for item in (SMELTING["ingredient"], SMELTING["result"]):
        declaration = f"data/extradisks/horizon/item/{item.split(':', 1)[1]}.json"
        if declaration not in names:
            bad.append(f"{label}:{path}: {item} is not declared ({declaration})")
    if len(bad) == before:
        print(
            f"  ok   {label}: the smelting recipe is carried "
            f"({SMELTING['ingredient']} -> {SMELTING['result']})"
        )


# The jar's storage-upgrade recipes whose base alternatives include one of this
# port's own containers: the 1024k … infinite item block upgrades, and the
# 65536b … infinite fluid block and fluid disk upgrades
# (`data/extradisks/recipe/storage_upgrade/<rung>_<family>_storage_<kind>_upgrade.json`).
# Each is the jar's own `extradisks:upgrade_recipe` - one storage part plus one
# base container in, the upgraded container out - so the rule is that each is
# carried once, names its own part and result, and lists at least one base
# alternative this port has (the `refinedstorage:` ones can never match here).
UPGRADES = tuple(
    (rung, family, kind)
    for family, kind, rungs in (
        ("item", "block", ("1024k", "4096k", "16384k", "65536k",
                           "262144k", "1048576k", "infinite")),
        ("fluid", "block", ("65536b", "262144b", "1048576b", "infinite")),
        ("fluid", "disk", ("65536b", "262144b", "1048576b", "infinite")),
    )
    for rung in rungs
)


def check_upgrades(archive: zipfile.ZipFile, label: str, bad: list[str]) -> None:
    """Every carried upgrade recipe is the jar's, one per rung, naming our items."""
    before = len(bad)
    names = set(archive.namelist())
    carried = 0
    for rung, family, kind in UPGRADES:
        path = (f"data/extradisks/recipe/storage_upgrade/"
                f"{rung}_{family}_storage_{kind}_upgrade.json")
        if path not in names:
            bad.append(f"{label}:{path}: the upgrade recipe is not carried")
            continue
        try:
            recipe = json.loads(archive.read(path))
        except json.JSONDecodeError as error:
            bad.append(f"{label}:{path}: not JSON ({error})")
            continue
        if recipe.get("type") != "extradisks:upgrade_recipe":
            bad.append(f"{label}:{path}: type is {recipe.get('type')!r}")
        part = (recipe.get("storage_part") or {}).get("item")
        want_part = f"extradisks:{rung}_{family}_storage_part"
        if part != want_part:
            bad.append(f"{label}:{path}: storage_part is {part!r}, expected {want_part!r}")
        result = recipe.get("result") or {}
        want_result = f"extradisks:{rung}_{family}_storage_{kind}"
        if result.get("id") != want_result:
            bad.append(f"{label}:{path}: result is {result.get('id')!r}, expected {want_result!r}")
        if result.get("count", 1) != 1:
            bad.append(f"{label}:{path}: result count is {result.get('count')!r}, expected 1")
        bases = [entry.get("item") for entry in recipe.get("base_disk") or []
                 if isinstance(entry, dict)]
        ours = [base for base in bases if base and base.startswith("extradisks:")]
        if not ours:
            bad.append(f"{label}:{path}: no base alternative of this port's: {bases}")
        for base in ours:
            name = base.split(":", 1)[1]
            if not any(f"data/extradisks/horizon/{folder}/{name}.json" in names
                       for folder in ("block", "item")):
                bad.append(f"{label}:{path}: the base {base} is not declared")
        declarations = {
            want_part: f"data/extradisks/horizon/item/{want_part.split(':', 1)[1]}.json",
            want_result: (f"data/extradisks/horizon/{'block' if kind == 'block' else 'item'}/"
                          f"{want_result.split(':', 1)[1]}.json"),
        }
        for item, declaration in declarations.items():
            if declaration not in names:
                bad.append(f"{label}:{path}: {item} is not declared ({declaration})")
        carried += 1
    packed = sorted(n for n in names if n.startswith("data/extradisks/recipe/storage_upgrade/"))
    if len(packed) != len(UPGRADES):
        bad.append(f"{label}: {len(packed)} upgrade recipe file(s) packed, expected {len(UPGRADES)}")
    if len(bad) == before:
        print(f"  ok   {label}: {carried} upgrade recipe(s) carried "
              "(base container + storage part -> the upgraded container)")


# The jar's non-English translations beside en_us (`assets/extradisks/lang/`,
# 12 files). They are inert resource content: the game loads en_us first and
# overlays the selected locale, so a carried translation only changes what a
# player reads. The rule is that every one of the 12 is packed, parses as a
# JSON object, and actually translates something (at least one key it shares
# with en_us has a different value). `ru_ru` is the file the in-game phase
# reads, so its exact name for the 65536k block is pinned here, and the
# chemical part family is pinned absent: the jar's ru_ru does not translate it,
# which is why the e2e expects the English fallback for that item.
LANG_CODES = ("de_de", "es_es", "fr_fr", "ja_jp", "ko_kr", "nl_nl",
              "pl_pl", "pt_br", "ru_ru", "tr_tr", "zh_cn", "zh_tw")
RU_BLOCK = "block.extradisks.65536k_item_storage_block"
RU_BLOCK_NAME = "Блок хранения 65536k"
RU_UNTRANSLATED = "item.extradisks.65536b_chemical_storage_part"


def check_lang(archive: zipfile.ZipFile, label: str, bad: list[str]) -> None:
    """The jar's 12 translations are carried and each is a real translation."""
    before = len(bad)
    names = set(archive.namelist())
    packed = sorted(n for n in names if n.startswith("assets/extradisks/lang/"))
    wanted = sorted([f"assets/extradisks/lang/{code}.json" for code in LANG_CODES]
                    + ["assets/extradisks/lang/en_us.json"])
    if packed != wanted:
        bad.append(f"{label}: packed lang files are {packed}, expected {wanted}")
    try:
        english = json.loads(archive.read("assets/extradisks/lang/en_us.json"))
    except (KeyError, json.JSONDecodeError) as error:
        bad.append(f"{label}: en_us lang unreadable ({error})")
        return
    carried = 0
    ru: dict = {}
    for code in LANG_CODES:
        path = f"assets/extradisks/lang/{code}.json"
        if path not in names:
            bad.append(f"{label}:{path}: the jar's translation is not carried")
            continue
        try:
            parsed = json.loads(archive.read(path))
        except json.JSONDecodeError as error:
            bad.append(f"{label}:{path}: not JSON ({error})")
            continue
        if not isinstance(parsed, dict):
            bad.append(f"{label}:{path}: not a JSON object")
            continue
        if not any(key in english and value != english[key]
                   for key, value in parsed.items()):
            bad.append(f"{label}:{path}: no key differs from en_us (not a translation)")
        if code == "ru_ru":
            ru = parsed
        carried += 1
    if ru:
        if ru.get(RU_BLOCK) != RU_BLOCK_NAME:
            bad.append(f"{label}: ru_ru names {RU_BLOCK} {ru.get(RU_BLOCK)!r}, "
                       f"expected {RU_BLOCK_NAME!r} (the e2e reads it)")
        if RU_UNTRANSLATED in ru:
            bad.append(f"{label}: ru_ru now translates {RU_UNTRANSLATED}; the e2e's "
                       "English-fallback probe must be revisited")
    if len(bad) == before:
        print(f"  ok   {label}: {carried} translation(s) carried "
              "(ru_ru names the 65536k block; the chemical family falls back to en_us)")


def main(argv: list[str]) -> int:
    if not argv:
        print(__doc__.splitlines()[-1], file=sys.stderr)
        return 64
    targets = argv[1:] if argv[0] == "--data" else argv
    bad: list[str] = []
    checked = 0
    for target in targets:
        if target.endswith(".hmod"):
            with zipfile.ZipFile(target) as archive:
                check_item_models(archive, Path(target).name, bad)
                check_menu(archive, Path(target).name, bad)
                check_fluid_menu(archive, Path(target).name, bad)
                check_parts(archive, Path(target).name, bad, "fluid")
                check_parts(archive, Path(target).name, bad, "chemical")
                check_parts(archive, Path(target).name, bad, "item")
                check_furniture(archive, Path(target).name, bad)
                check_processors(archive, Path(target).name, bad)
                check_recipes(archive, Path(target).name, bad)
                check_upgrades(archive, Path(target).name, bad)
                check_lang(archive, Path(target).name, bad)
        for name, text in read(target):
            try:
                parsed = json.loads(text)
            except json.JSONDecodeError as error:
                bad.append(f"{name}: not JSON ({error})")
                continue
            checked += 1
            check(name, parsed, bad)
    if bad:
        for line in bad:
            print(f"  FAIL {line}", file=sys.stderr)
        return 1
    print(f"data shape: {checked} loot table(s), every one in the 26.3 dialect")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
