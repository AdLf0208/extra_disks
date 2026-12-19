//! The 1024k storage block: its saved compound, and what a player does with it.
//!
//! The block is a block entity of the type this mod declares in `register`
//! (`extradisks:item_storage`, held by `extradisks:1024k_item_storage_block`).
//! Its storage lives in the saved compound under one key, as the list of lines
//! [`Storage::encode`] makes; the engine saves and reloads that compound with the
//! chunk, which is what keeps the contents across a relaunch.
//!
//! Upstream the block is a Refined Storage network node with a GUI. This port has
//! no network and no screen for a mod menu, so its interface is the right-click
//! (a held stack goes in, an empty hand takes a stack out), the `/extradisks`
//! commands, and the break (the contents go to the breaker). The capacity rule,
//! the resource identity and the encoding are [`crate::runtime`]'s; this module
//! only moves them in and out of the game.

use std::sync::OnceLock;

use mod_api::{
    AnalogOutputEvent, BlockClick, BlockDropsEvent, BlockKey, BlockPart, Compound, Hand,
    HasAnalogOutputEvent, Host, ItemKey, ItemPart, ItemStack, LevelHost, LevelRef,
    OnBlockPlacedByEvent, PlayerRef, ServerHost, Tag, Text,
};

use crate::codec;
use crate::format::grouped;
use crate::runtime::{self, Resource, Storage, Variant};

/// The saved compound key a storage block's contents live under.
pub const SAVED_KEY: &str = "ExtradisksStorage";
/// The block-state property the storage's comparator signal is published in.
/// `analog_output` is handed only a `LevelHost`, which has no block-entity
/// lookup (that is on `Host`), so the signal must travel in the state.
pub const SIGNAL_KEY: &str = "signal";
/// The block entity type id this mod declares in `register`; a carried payload is
/// tagged with it so vanilla's placement loads it only into this block entity.
pub const BE_TYPE_ID: &str = "extradisks:item_storage";
/// The vanilla component a dropped block's saved data travels in: placement reads it
/// back into the block entity (`BlockItem.updateCustomBlockEntityTag`).
const BLOCK_ENTITY_DATA: &str = "minecraft:block_entity_data";
/// The rungs this slice implements; everything else in the jar is a gap.
pub const RUNGS: [Variant; 8] = [
    Variant::K256,
    Variant::K1024,
    Variant::K4096,
    Variant::K16384,
    Variant::K65536,
    Variant::K262144,
    Variant::K1048576,
    Variant::Infinite,
];
/// The storage block items, resolved once in `register`: `block_drops` runs with a
/// read-only level host that cannot name an item.
static BLOCK_ITEMS: OnceLock<Vec<(Variant, ItemKey)>> = OnceLock::new();

/// The block id at `pos`, none when it is not loaded.
pub fn block_id_at(host: &dyn Host, level: LevelRef, pos: [i32; 3]) -> Option<String> {
    if !level.is_loaded(host, pos) {
        return None;
    }
    let block: BlockKey = level.block(host, pos)?;
    Some(block.id(host))
}

/// The rung of the storage block at `pos`, none for any other block.
pub fn rung_at(host: &dyn Host, level: LevelRef, pos: [i32; 3]) -> Option<Variant> {
    let rung = Variant::from_block_id(&block_id_at(host, level, pos)?)?;
    RUNGS.contains(&rung).then_some(rung)
}

/// The storage a block entity's saved compound holds; empty when there is no
/// block entity or no saved key.
pub fn read(host: &dyn Host, level: LevelRef, pos: [i32; 3], rung: Variant) -> Storage {
    let saved = host
        .block_entity(level, pos)
        .and_then(|entity| entity.data(host))
        .map(|data| codec::saved_lines(Tag::from(&data).get(SAVED_KEY)))
        .unwrap_or_default();
    Storage::parse(runtime::capacity_for(rung), &saved)
}

/// Write a storage into a block entity's saved compound; an empty one keeps no
/// key at all, so a fresh block entity's compound stays empty.
pub fn write(host: &mut dyn ServerHost, level: LevelRef, pos: [i32; 3], storage: &Storage) {
    let Some(entity) = host.block_entity(level, pos) else {
        return;
    };
    let Some(mut data) = entity.data(host) else {
        return;
    };
    if storage.is_empty() {
        data.retain(|key, _| key.to_string_lossy() != SAVED_KEY);
    } else {
        data.insert(SAVED_KEY.into(), codec::lines_tag(&storage.encode()));
    }
    // A stale handle (the block went away mid-interaction) writes nothing; the
    // storage then simply did not move, which the caller's feedback states.
    if entity.replace_data(host, data).is_ok() {
        publish_signal(host, level, pos, storage);
    }
}

/// Publish a storage's comparator signal into the block's [`SIGNAL_KEY`]
/// state property, which the state-only `analog_output` hook answers from.
/// `set_block_property` uses `Level.setBlock`'s UPDATE_ALL, so a changed state
/// tells comparators beside the block to read again.
fn publish_signal(host: &mut dyn ServerHost, level: LevelRef, pos: [i32; 3], storage: &Storage) {
    let signal = runtime::comparator_signal(storage.total(), storage.capacity()).to_string();
    if level.block_property(&*host, pos, SIGNAL_KEY).as_deref() == Some(signal.as_str()) {
        return;
    }
    let _ = host.set_block_property(pos, SIGNAL_KEY, &signal);
}

/// The resource a stack is: its item and its components, without its count.
/// Upstream's `ItemResource` is the same pair, which is why two named diamonds
/// are two resources.
pub fn resource_of(host: &dyn Host, stack: &ItemStack) -> Resource {
    let id = stack.item().id(host);
    let key = codec::component_key(stack.components().map(|components| components.as_nbt()));
    Resource::with_extra(id, key)
}

/// A stack of `resource` at `count`; none when the item id is unknown to this
/// world or `count` is zero.
pub fn stack_of(host: &dyn Host, resource: &Resource, count: u32) -> Option<ItemStack> {
    let id = mod_api::Identifier::parse(resource.id()).ok()?;
    let item = host.item_key(&id)?;
    let mut stack = ItemStack::new(item, count)?;
    if let Some(patch) = codec::patch(resource.extra()) {
        // A patch the game refuses leaves a plain stack: the resource is still
        // the item, only its decoration was damaged.
        let _ = stack.set_components(patch);
    }
    Some(stack)
}

/// The item's own stack size, at least one.
fn stack_size(host: &dyn Host, resource: &Resource) -> u32 {
    stack_of(host, resource, 1)
        .and_then(|stack| host.max_stack_size(stack.item()))
        .unwrap_or(1)
        .max(1)
}

/// Hand up to `count` of `resource` to `player`, answering how many were handed
/// over. `/give` semantics: what the inventory cannot hold is thrown at the
/// player's feet and stays theirs, so nothing is lost and the whole count counts
/// as given.
pub fn give(host: &mut dyn ServerHost, player: PlayerRef, resource: &Resource, count: u64) -> u64 {
    let per = u64::from(stack_size(host, resource));
    let mut given = 0;
    while given < count {
        let piece = (count - given).min(per);
        let Ok(piece) = u32::try_from(piece) else {
            break;
        };
        let Some(stack) = stack_of(host, resource, piece) else {
            break;
        };
        let asked = u64::from(stack.count());
        if player.give_stack(host, stack).is_err() {
            break;
        }
        given += asked;
    }
    given
}

/// Tell `player` one line, as the block's feedback.
fn tell(host: &mut dyn ServerHost, player: PlayerRef, line: String) {
    let _ = player.tell(host, Text::literal(line));
}

/// `" … 1,048,576 free"` for a feedback line.
pub fn free_note(storage: &Storage) -> String {
    format!(
        "; {} of {} free",
        grouped(storage.free()),
        grouped(storage.capacity())
    )
}

/// The hand slot a click came from: the selected hotbar slot for the main hand,
/// 40 for the off hand.
pub fn hand_slot(host: &dyn Host, player: PlayerRef, hand: Hand) -> Option<u32> {
    if matches!(hand, Hand::Off) {
        return Some(40);
    }
    u32::try_from(player.selected_slot(host)?).ok()
}

/// A player right-clicked a storage block: a held stack goes in (what fits of
/// it), an empty hand takes one stack of the first resource out. Answers whether
/// the click was a storage block's, so the caller can consume it.
pub fn on_right_click(host: &mut dyn ServerHost, click: &BlockClick<'_>) -> bool {
    let Some(level) = host.level(click.dimension.key().id()) else {
        return false;
    };
    let Some(rung) = rung_at(host, level, click.pos) else {
        return false;
    };
    let Some(player) = host.players().acting_player() else {
        return false;
    };
    match click.stack.filter(|stack| stack.count() > 0) {
        Some(stack) => deposit(host, player, level, click, stack, rung),
        None => withdraw(host, player, level, click.pos, rung),
    }
    true
}

/// The held stack goes in, and what did not fit stays in the hand.
///
/// The hand is changed through one inventory write, so an unreadable hand or a
/// refused write leaves the storage as it was: the items are never in both
/// places and never in neither.
fn deposit(
    host: &mut dyn ServerHost,
    player: PlayerRef,
    level: LevelRef,
    click: &BlockClick<'_>,
    stack: &ItemStack,
    rung: Variant,
) {
    let Some(slot) = hand_slot(host, player, click.hand) else {
        tell(
            host,
            player,
            "Extra Disks: the storage block could not reach your hand, so nothing was stored."
                .to_owned(),
        );
        return;
    };
    let resource = resource_of(host, stack);
    let name = stack.item().id(host);
    let mut storage = read(host, level, click.pos, rung);
    let accepted = storage.accepts(&resource);
    let took = storage.insert(resource.clone(), u64::from(stack.count()));
    if took == 0 {
        // Two different refusals: no room left, or the 256-resource bound.
        let line = if accepted {
            format!("The {} storage block is full.", rung.name())
        } else {
            format!(
                "The {} storage block already holds its 256 resources.",
                rung.name()
            )
        };
        tell(host, player, line);
        return;
    }
    let took = u32::try_from(took).unwrap_or(stack.count());
    let left = stack.count().saturating_sub(took);
    let remainder = if left == 0 {
        None
    } else {
        let mut remainder = stack.clone();
        // `left` is at least one, so the count is representable.
        let _ = remainder.set_count(left);
        Some(remainder)
    };
    if player.set_inventory_slot(host, slot, remainder).is_err() {
        // The hand did not change: put back what the storage just took.
        storage.extract(&resource, u64::from(took));
        write(host, level, click.pos, &storage);
        tell(
            host,
            player,
            "Extra Disks: the storage block could not reach your hand, so nothing was stored."
                .to_owned(),
        );
        return;
    }
    write(host, level, click.pos, &storage);
    tell(
        host,
        player,
        format!(
            "Stored {} x {} ({} left in hand){}",
            grouped(u64::from(took)),
            name,
            left,
            free_note(&storage)
        ),
    );
}

/// An empty hand takes one stack of the first resource out.
fn withdraw(
    host: &mut dyn ServerHost,
    player: PlayerRef,
    level: LevelRef,
    pos: [i32; 3],
    rung: Variant,
) {
    let mut storage = read(host, level, pos, rung);
    let Some(entry) = storage.entries().first().cloned() else {
        tell(
            host,
            player,
            format!("The {} storage block is empty.", rung.name()),
        );
        return;
    };
    let want = entry
        .amount
        .min(u64::from(stack_size(host, &entry.resource)));
    let took = storage.extract(&entry.resource, want);
    if took == 0 {
        tell(
            host,
            player,
            format!("The {} storage block is empty.", rung.name()),
        );
        return;
    }
    let given = give(host, player, &entry.resource, took);
    if given < took {
        // The player could not take them all: what stayed goes back in, so an
        // unfillable hand never destroys items.
        storage.insert(entry.resource.clone(), took - given);
    }
    write(host, level, pos, &storage);
    tell(
        host,
        player,
        format!(
            "Took {} x {}{}",
            grouped(given),
            entry.resource.id(),
            free_note(&storage)
        ),
    );
}

/// Remember the item each storage block drops as: `block_drops` gets no game
/// host, so it cannot resolve an item id itself.
pub fn remember_items(items: &[(Variant, ItemKey)]) {
    let _ = BLOCK_ITEMS.set(items.to_vec());
}

/// The item `rung`'s storage block drops as, once `register` resolved it.
fn item_for(rung: Variant) -> Option<ItemKey> {
    BLOCK_ITEMS
        .get()?
        .iter()
        .find(|(stored, _)| *stored == rung)
        .map(|(_, item)| *item)
}

/// A broken storage block's item carries its contents (upstream's
/// `ExtraStorageBlockLootFunction`: the block item is a storage container). The
/// engine has already built the drops and removed the block entity; its saved data
/// is held through the event, so the drop is given the same
/// `minecraft:block_entity_data` payload vanilla's placement applies.
pub fn on_block_drops(level: &dyn LevelHost, event: &mut BlockDropsEvent<'_>) {
    let Some(rung) = level
        .state_block(event.state)
        .and_then(Variant::from_block_id)
    else {
        return;
    };
    if !RUNGS.contains(&rung) {
        return;
    }
    let Some(item) = item_for(rung) else {
        return;
    };
    let Some(entity) = event.block_entity else {
        return;
    };
    let Some(saved) = level.block_entity_data(entity) else {
        return;
    };
    let lines = codec::saved_lines(Tag::from(&saved).get(SAVED_KEY));
    if lines.is_empty() {
        // An empty block's item stays a plain item, as an empty storage is a
        // plain stack.
        return;
    }
    let mut payload = saved;
    payload.insert("id".into(), Tag::String(BE_TYPE_ID.into()));
    let mut patch = Compound::new();
    patch.insert(BLOCK_ENTITY_DATA.into(), Tag::Compound(payload));
    for drop in event.drops.iter_mut() {
        if drop.stack.item() == item {
            // A refused patch leaves the drop as it was; the storage then stays
            // with the removed block entity and nothing can bring it back.
            let _ = drop.stack.apply_components(&patch);
        }
    }
}

/// A storage placed from an item is clamped to capacity: the carried payload is
/// the item's to shape, so a doctored or cut-off one is trimmed like a loaded save.
fn clamp_placed(host: &mut dyn ServerHost, level: LevelRef, pos: [i32; 3]) {
    let Some(rung) = rung_at(&*host, level, pos) else {
        return;
    };
    let Some(entity) = host.block_entity(level, pos) else {
        return;
    };
    let Some(data) = entity.data(&*host) else {
        return;
    };
    let saved = codec::saved_lines(Tag::from(&data).get(SAVED_KEY));
    let storage = Storage::parse(runtime::capacity_for(rung), &saved);
    if storage.encode() != saved {
        write(host, level, pos, &storage);
    } else {
        // The stored data is canonical, but the signal state a fresh placement
        // starts from is the default: publish what the carried storage is.
        publish_signal(host, level, pos, &storage);
    }
}

/// The storage block itself: what comparators read from it.
pub struct StorageBlockPart;

#[mod_api::horizon_part]
impl BlockPart for StorageBlockPart {
    /// Comparators read this block: its signal is in the state ([`SIGNAL_KEY`]).
    fn has_analog_output(&self, _level: &dyn LevelHost, event: &mut HasAnalogOutputEvent) {
        event.output = true;
    }

    /// The signal [`write`] published in the block's state; a state that does
    /// not parse reads 0, and the game clamps anything else to 0..=15.
    fn analog_output(&self, level: &dyn LevelHost, event: &mut AnalogOutputEvent) {
        let signal = level
            .state_property(event.state, SIGNAL_KEY)
            .and_then(|value| value.parse::<i32>().ok())
            .unwrap_or(0);
        event.output = signal.clamp(0, 15);
    }
}

/// The storage block's item: what a block placed from it keeps.
pub struct StorageItemPart;

#[mod_api::horizon_part]
impl ItemPart for StorageItemPart {
    /// Clamp the restored storage the moment the block exists, so a hostile or
    /// cut-off payload cannot make it hold more than its capacity.
    fn on_block_placed_by(&self, host: &mut dyn ServerHost, event: &mut OnBlockPlacedByEvent<'_>) {
        let Some(player) = event.placer else {
            return;
        };
        let Some(level) = player.level(&*host) else {
            return;
        };
        clamp_placed(host, level, event.pos);
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    /// The rungs this package serves. Each one needs a block declaration, a
    /// block-entity entry, a block part and a disk item; the 4096k slice made
    /// the plumbing a loop over this list, so the list is the slice.
    #[test]
    fn the_served_rungs_are_the_slices_blocks() {
        let served: Vec<&str> = RUNGS.iter().map(|rung| rung.name()).collect();
        assert_eq!(
            served,
            [
                "256k", "1024k", "4096k", "16384k", "65536k", "262144k", "1048576k", "infinite"
            ]
        );
    }
}
