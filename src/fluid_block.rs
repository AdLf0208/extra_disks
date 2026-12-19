//! The 16384b fluid storage block: its saved compound, its fluid capability
//! and what a player does with it.
//!
//! The block is a block entity of the type this mod declares in `register`
//! (`extradisks:fluid_storage`, held by `extradisks:16384b_fluid_storage_block`).
//! Its storage lives in the saved compound under [`SAVED_KEY`], as the list of
//! lines [`Storage::encode`] makes; the engine saves and reloads that compound
//! with the chunk, which is what keeps the contents across a relaunch.
//!
//! Upstream the block is a Refined Storage network node with a GUI. This port
//! has no network and no screen for a mod menu, so its interface is the
//! bucket right-click (a filled bucket pours in, an empty one takes a bucket
//! out), the `/extradisks fluid …` commands, and the break (the contents
//! travel on the dropped item). The capacity rule, the resource identity and
//! the encoding are [`crate::runtime`]'s; this module only moves them in and
//! out of the game.
//!
//! The block also answers the game's fluid capability ([`FLUIDS`]) from its
//! saved compound, one tank index, so a pipe or another mod's machine reaches
//! the same storage a player does.

use std::sync::OnceLock;

use mod_api::{
    BlockClick, BlockDropsEvent, BlockKey, BlockSide, Compound, FluidResource, FluidStack, Hand,
    Host, ItemKey, ItemPart, ItemStack, LevelHost, LevelRef, OnBlockPlacedByEvent, PlayerRef,
    Registrar, ResourceHandler, ServerHost, Tag, Text, Transaction,
};

use crate::format::{fluid_summary, grouped};
use crate::runtime::{self, FluidVariant, Resource, Storage};
use crate::storage_block;

/// The saved compound key a fluid storage block's contents live under.
pub const SAVED_KEY: &str = "ExtradisksFluidStorage";
/// The block-state property the storage's comparator signal is published in.
pub const SIGNAL_KEY: &str = "signal";
/// The block entity type id this mod declares in `register`; a carried payload
/// is tagged with it so vanilla's placement loads it only into this block
/// entity.
pub const BE_TYPE_ID: &str = "extradisks:fluid_storage";
/// The vanilla component a dropped block's saved data travels in.
const BLOCK_ENTITY_DATA: &str = "minecraft:block_entity_data";
/// A bucket in millibuckets.
pub const BUCKET: u32 = 1000;
/// The rungs this slice implements; everything else in the jar is a gap.
pub const RUNGS: [FluidVariant; 5] = [
    FluidVariant::B16384,
    FluidVariant::B65536,
    FluidVariant::B262144,
    FluidVariant::B1048576,
    FluidVariant::Infinite,
];
/// The fluid storage block items, resolved once in `register`: `block_drops`
/// runs with a read-only level host that cannot name an item.
static BLOCK_ITEMS: OnceLock<Vec<(FluidVariant, ItemKey)>> = OnceLock::new();

/// The rung of the fluid storage block at `pos`, none for any other block.
pub fn rung_at(host: &dyn Host, level: LevelRef, pos: [i32; 3]) -> Option<FluidVariant> {
    let block = storage_block::block_id_at(host, level, pos)?;
    let rung = FluidVariant::from_block_id(&block)?;
    RUNGS.contains(&rung).then_some(rung)
}

/// The storage a block entity's saved compound holds; empty when there is no
/// block entity or no saved key.
pub fn read(host: &dyn Host, level: LevelRef, pos: [i32; 3], rung: FluidVariant) -> Storage {
    let saved = host
        .block_entity(level, pos)
        .and_then(|entity| entity.data(host))
        .map(|data| crate::codec::saved_lines(Tag::from(&data).get(SAVED_KEY)))
        .unwrap_or_default();
    Storage::parse(runtime::fluid_capacity_for(rung), &saved)
}

/// Write a storage into a block entity's saved compound; an empty one keeps no
/// key at all.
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
        data.insert(SAVED_KEY.into(), crate::codec::lines_tag(&storage.encode()));
    }
    if entity.replace_data(host, data).is_ok() {
        publish_signal(host, level, pos, storage);
    }
}

/// Publish a storage's comparator signal into the block's [`SIGNAL_KEY`]
/// state property, which the state-only `analog_output` hook answers from.
fn publish_signal(host: &mut dyn ServerHost, level: LevelRef, pos: [i32; 3], storage: &Storage) {
    let signal = runtime::comparator_signal(storage.total(), storage.capacity()).to_string();
    if level.block_property(&*host, pos, SIGNAL_KEY).as_deref() == Some(signal.as_str()) {
        return;
    }
    let _ = host.set_block_property(pos, SIGNAL_KEY, &signal);
}

/// `" … 16,384,000 free"` for a feedback line.
pub fn free_note(storage: &Storage) -> String {
    format!(
        "; {} of {} free",
        grouped(storage.free()),
        grouped(storage.capacity())
    )
}

/// The block's one-line summary.
pub fn block_line(rung: FluidVariant, pos: [i32; 3], storage: &Storage) -> String {
    fluid_summary(
        &format!(
            "Extra Disks {} fluid storage block at {},{},{}",
            rung.name(),
            pos[0],
            pos[1],
            pos[2]
        ),
        storage,
    )
}

/// The block's one tank, as the game's fluid capability reaches it.
pub struct FluidTank {
    at: BlockSide,
}

impl FluidTank {
    /// A tank handler for the block entity at `at`.
    pub fn new(at: BlockSide) -> Self {
        FluidTank { at }
    }

    /// The rung and storage at the tank's block.
    fn storage(&self, host: &mut dyn ServerHost) -> Option<(FluidVariant, Storage)> {
        let rung = rung_at(&*host, self.at.level, self.at.pos)?;
        Some((rung, read(&*host, self.at.level, self.at.pos, rung)))
    }
}

impl ResourceHandler<FluidResource> for FluidTank {
    fn size(&self, _: &mut dyn ServerHost) -> usize {
        1
    }

    fn resource(&self, host: &mut dyn ServerHost, index: usize) -> Option<FluidResource> {
        if index != 0 {
            return None;
        }
        let (_, storage) = self.storage(host)?;
        let entry = storage.entries().first()?;
        let key = host.fluid_key(entry.resource.id())?;
        Some(FluidResource::of(&FluidStack::new(key, 1)))
    }

    fn amount(&self, host: &mut dyn ServerHost, index: usize) -> u32 {
        if index != 0 {
            return 0;
        }
        self.storage(host).map_or(0, |(_, storage)| {
            u32::try_from(storage.total()).unwrap_or(u32::MAX)
        })
    }

    fn capacity(&self, host: &mut dyn ServerHost, index: usize, resource: &FluidResource) -> u32 {
        if index != 0 {
            return 0;
        }
        let Some((rung, storage)) = self.storage(host) else {
            return 0;
        };
        let Some(key) = resource.fluid().key() else {
            return 0;
        };
        if !storage.accepts(&Resource::new(key.id(&*host))) {
            return 0;
        }
        u32::try_from(runtime::fluid_capacity_for(rung)).unwrap_or(u32::MAX)
    }

    fn insert(
        &self,
        host: &mut dyn ServerHost,
        _tx: &Transaction,
        index: usize,
        resource: &FluidResource,
        amount: u32,
    ) -> u32 {
        if index != 0 || resource.to_stack(amount).has_components() {
            // The tank's identity is the fluid id: a component-carrying fluid
            // (a potion) is refused rather than merged with the plain one.
            return 0;
        }
        let Some(key) = resource.fluid().key() else {
            return 0;
        };
        let Some((_rung, mut storage)) = self.storage(host) else {
            return 0;
        };
        let id = key.id(&*host);
        let took = storage.insert(Resource::new(id), u64::from(amount));
        if took > 0 {
            write(host, self.at.level, self.at.pos, &storage);
        }
        u32::try_from(took).unwrap_or(amount)
    }

    fn extract(
        &self,
        host: &mut dyn ServerHost,
        _tx: &Transaction,
        index: usize,
        resource: &FluidResource,
        amount: u32,
    ) -> u32 {
        if index != 0 {
            return 0;
        }
        let Some(key) = resource.fluid().key() else {
            return 0;
        };
        let Some((_rung, mut storage)) = self.storage(host) else {
            return 0;
        };
        let id = key.id(&*host);
        let took = storage.extract(&Resource::new(id), u64::from(amount));
        if took > 0 {
            write(host, self.at.level, self.at.pos, &storage);
        }
        u32::try_from(took).unwrap_or(amount)
    }
}

/// The block's saved compound as the disk's component: the same lines.
fn saved_lines(data: &Compound) -> Vec<String> {
    crate::codec::saved_lines(Tag::from(data).get(SAVED_KEY))
}

/// The fluid a bucket item carries: its fluid id and the bucket it becomes.
fn bucket_fluid(item: &str) -> Option<(&'static str, &'static str)> {
    match item {
        "minecraft:water_bucket" => Some(("minecraft:water", "minecraft:bucket")),
        "minecraft:lava_bucket" => Some(("minecraft:lava", "minecraft:bucket")),
        _ => None,
    }
}

/// The bucket that holds `fluid`, none for a fluid no bucket holds.
fn bucket_for(fluid: &str) -> Option<&'static str> {
    match fluid {
        "minecraft:water" => Some("minecraft:water_bucket"),
        "minecraft:lava" => Some("minecraft:lava_bucket"),
        _ => None,
    }
}

/// Replace one item of the held stack with `with` (a bucket for a bucket):
/// the rest of the stack stays, and the new item goes to the inventory when
/// there is more than one. Answers whether the hand changed.
fn replace_one(host: &mut dyn ServerHost, player: PlayerRef, hand: Hand, with: &str) -> bool {
    let Some(slot) = storage_block::hand_slot(&*host, player, hand) else {
        return false;
    };
    let Some((_, stack)) = player
        .inventory_slots(&*host)
        .and_then(|slots| slots.into_iter().find(|(index, _)| *index == slot))
    else {
        return false;
    };
    if stack.count() > 1 {
        let mut rest = stack;
        let _ = rest.set_count(rest.count() - 1);
        if player.set_inventory_slot(host, slot, Some(rest)).is_err() {
            return false;
        }
        storage_block::give(host, player, &Resource::new(with), 1) == 1
    } else {
        let Some(new) = storage_block::stack_of(&*host, &Resource::new(with), 1) else {
            return false;
        };
        player.set_inventory_slot(host, slot, Some(new)).is_ok()
    }
}

/// Tell `player` one line.
fn tell(host: &mut dyn ServerHost, player: PlayerRef, line: String) {
    let _ = player.tell(host, Text::literal(line));
}

/// A player right-clicked a fluid storage block with a bucket: a filled one
/// pours in, an empty one takes a bucket out. Answers whether the click was
/// the storage's, so the caller can consume it (the bucket's own pour must not
/// run on top of the block).
pub fn on_right_click(host: &mut dyn ServerHost, click: &BlockClick<'_>) -> bool {
    let Some(level) = host.level(click.dimension.key().id()) else {
        return false;
    };
    let Some(rung) = rung_at(&*host, level, click.pos) else {
        return false;
    };
    let Some(player) = host.players().acting_player() else {
        return false;
    };
    let Some(stack) = click.stack.filter(|stack| stack.count() > 0) else {
        return false;
    };
    let item = stack.item().id(&*host);
    if let Some((fluid, _)) = bucket_fluid(&item) {
        pour(host, player, level, click, rung, fluid);
        true
    } else if item == "minecraft:bucket" {
        fill(host, player, level, click, rung);
        true
    } else {
        false
    }
}

/// A filled bucket pours its 1000 mB into the storage and becomes an empty
/// bucket; a full storage keeps the bucket as it is and says so.
fn pour(
    host: &mut dyn ServerHost,
    player: PlayerRef,
    level: LevelRef,
    click: &BlockClick<'_>,
    rung: FluidVariant,
    fluid: &str,
) {
    let mut storage = read(&*host, level, click.pos, rung);
    let took = storage.insert(Resource::new(fluid), u64::from(BUCKET));
    if took == 0 {
        tell(
            host,
            player,
            format!("The {} fluid storage block takes no more.", rung.name()),
        );
        return;
    }
    // The hand first: if it cannot be changed the storage stays as it was and
    // the player keeps the full bucket (a doubled item is worse than a retry).
    if !replace_one(host, player, click.hand, "minecraft:bucket") {
        tell(
            host,
            player,
            "Extra Disks: the fluid storage block could not reach your hand.".to_owned(),
        );
        return;
    }
    write(host, level, click.pos, &storage);
    tell(
        host,
        player,
        format!(
            "Stored {} mB of {fluid}{}",
            grouped(took),
            free_note(&storage)
        ),
    );
}

/// An empty bucket takes one bucket of the storage's first resource out and
/// becomes that fluid's bucket.
fn fill(
    host: &mut dyn ServerHost,
    player: PlayerRef,
    level: LevelRef,
    click: &BlockClick<'_>,
    rung: FluidVariant,
) {
    let mut storage = read(&*host, level, click.pos, rung);
    let Some(entry) = storage.entries().first().cloned() else {
        tell(
            host,
            player,
            format!("The {} fluid storage block is empty.", rung.name()),
        );
        return;
    };
    let Some(bucket) = bucket_for(entry.resource.id()) else {
        tell(
            host,
            player,
            format!("No bucket holds {}.", entry.resource.id()),
        );
        return;
    };
    if entry.amount < u64::from(BUCKET) {
        tell(
            host,
            player,
            format!(
                "The {} fluid storage block holds less than a bucket of {}.",
                rung.name(),
                entry.resource.id()
            ),
        );
        return;
    }
    if !replace_one(host, player, click.hand, bucket) {
        tell(
            host,
            player,
            "Extra Disks: the fluid storage block could not reach your hand.".to_owned(),
        );
        return;
    }
    storage.extract(&entry.resource, u64::from(BUCKET));
    write(host, level, click.pos, &storage);
    tell(
        host,
        player,
        format!("Filled a {bucket}{}", free_note(&storage)),
    );
}

/// Remember the item each fluid storage block drops as: `block_drops` gets no
/// game host, so it cannot resolve an item id itself.
pub fn remember_items(items: &[(FluidVariant, ItemKey)]) {
    let _ = BLOCK_ITEMS.set(items.to_vec());
}

/// The item `rung`'s fluid storage block drops as, once `register` resolved it.
fn item_for(rung: FluidVariant) -> Option<ItemKey> {
    BLOCK_ITEMS
        .get()?
        .iter()
        .find(|(stored, _)| *stored == rung)
        .map(|(_, item)| *item)
}

/// A broken fluid storage block's item carries its contents (upstream's
/// `ExtraStorageBlockLootFunction` on the fluid block: the block item is a
/// storage container).
pub fn on_block_drops(level: &dyn LevelHost, event: &mut BlockDropsEvent<'_>) {
    let Some(rung) = level
        .state_block(event.state)
        .and_then(FluidVariant::from_block_id)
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
    if saved_lines(&saved).is_empty() {
        return;
    }
    let mut payload = saved;
    payload.insert("id".into(), Tag::String(BE_TYPE_ID.into()));
    let mut patch = Compound::new();
    patch.insert(BLOCK_ENTITY_DATA.into(), Tag::Compound(payload));
    for drop in event.drops.iter_mut() {
        if drop.stack.item() == item {
            let _ = drop.stack.apply_components(&patch);
        }
    }
}

/// A fluid storage placed from an item is clamped to capacity.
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
    let saved = saved_lines(&data);
    let storage = Storage::parse(runtime::fluid_capacity_for(rung), &saved);
    if storage.encode() != saved {
        write(host, level, pos, &storage);
    } else {
        publish_signal(host, level, pos, &storage);
    }
}

/// The fluid storage block's item: what a block placed from it keeps.
pub struct FluidItemPart;

#[mod_api::horizon_part]
impl ItemPart for FluidItemPart {
    /// Clamp the restored storage the moment the block exists.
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

/// The one line a fluid block reports, for a command that reached it.
pub fn info_line(host: &dyn Host, level: LevelRef, pos: [i32; 3], rung: FluidVariant) -> String {
    block_line(rung, pos, &read(host, level, pos, rung))
}

/// The stack a fluid id at `count` is, none for an unknown fluid.
pub fn fluid_stack(host: &dyn Host, id: &str, count: u32) -> Option<FluidStack> {
    let key = host.fluid_key(id)?;
    Some(FluidStack::new(key, count))
}

/// A held stack that is a bucket, as the fluid it carries.
pub fn held_bucket<'a>(
    host: &dyn Host,
    stack: &'a ItemStack,
) -> Option<(&'static str, &'a ItemStack)> {
    let item = stack.item().id(host);
    bucket_fluid(&item).map(|(fluid, _)| (fluid, stack))
}

/// The item key a fluid storage block is registered as, once `register` ran.
pub fn block_item(rung: FluidVariant) -> Option<ItemKey> {
    item_for(rung)
}

/// The block key a fluid storage block is registered as.
pub fn block_key(r: &mut dyn Registrar, rung: FluidVariant) -> BlockKey {
    r.block_key(&rung.block_id())
}

#[cfg(test)]
mod tests {
    use super::*;

    /// The rungs this package serves. Each one needs a block declaration, a
    /// block-entity entry, a block part, a disk and its item capability; the
    /// list is the slice.
    #[test]
    fn the_served_fluid_rungs_are_the_slices_blocks() {
        let served: Vec<&str> = RUNGS.iter().map(|rung| rung.name()).collect();
        assert_eq!(
            served,
            ["16384b", "65536b", "262144b", "1048576b", "infinite"]
        );
    }
}
