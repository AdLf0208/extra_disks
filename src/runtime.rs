// Extra Disks slice 1 for Horizon: the 1024k item storage's pure model.
//
// Ported from Extra Disks 1.21.1-4.0.15 (ChaoticTrials/ExtraDisks, Apache-2.0);
// this is a clean-room rewrite from the mod's observed behaviour, its data files
// and its public documentation (see FINDINGS.md). Local-only until publishing is
// agreed.
//
// This module is the standalone, unit-tested core: the rung ladder and its
// capacity, a storage's resource identity, insert/extract with upstream's
// partial-insert rule, and the encoding a block entity's compound or a disk's
// item component keeps. Everything that needs the game (block entities, item
// components, the right-click and the commands) lives in `support.rs` and is
// injected as `crate::game::extradisks_state`.

/// The 1024k rung's capacity in items: `ExtraItemStorageVariant.TIER_6(1024L)`
/// × 1024 (FINDINGS.md, "The exact capacity of the 1024k rung").
pub const CAPACITY_1024K: u64 = 1024 * 1024;
/// The most distinct resources one container tracks. Upstream's resource list
/// has no cap; this port keeps the parent port's bound so one item component
/// (and one block entity compound) cannot grow without limit.
pub const MAX_RESOURCES: usize = 256;
/// The separator between an entry's amount, id and component key. Holds no
/// item id and is split only for the first two fields, so a component may
/// contain it.
pub const FIELD: char = '|';

/// One rung of Extra Disks' item ladder, in upstream order.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Variant {
    /// 256k (262,144 items).
    K256,
    /// 1024k (1,048,576 items).
    K1024,
    /// 4096k (4,194,304 items).
    K4096,
    /// 16384k (16,777,216 items).
    K16384,
    /// 65536k (67,108,864 items).
    K65536,
    /// 262144k (268,435,456 items).
    K262144,
    /// 1048576k (1,073,741,824 items).
    K1048576,
    /// The creative rung: no capacity at all (`TIER_12(null)`).
    Infinite,
}

impl Variant {
    /// Every rung, in upstream order.
    pub const ALL: [Variant; 8] = [
        Variant::K256,
        Variant::K1024,
        Variant::K4096,
        Variant::K16384,
        Variant::K65536,
        Variant::K262144,
        Variant::K1048576,
        Variant::Infinite,
    ];

    /// The rung's own name, as upstream's `getName`/`getSerializedName` give it.
    pub fn name(self) -> &'static str {
        match self {
            Variant::K256 => "256k",
            Variant::K1024 => "1024k",
            Variant::K4096 => "4096k",
            Variant::K16384 => "16384k",
            Variant::K65536 => "65536k",
            Variant::K262144 => "262144k",
            Variant::K1048576 => "1048576k",
            Variant::Infinite => "infinite",
        }
    }

    /// The rung a name stands for, none for anything else.
    pub fn from_name(name: &str) -> Option<Variant> {
        Variant::ALL.into_iter().find(|rung| rung.name() == name)
    }

    /// The capacity in items; none for the creative rung, which upstream
    /// leaves unlimited (`getCapacity` returns null).
    pub fn capacity(self) -> Option<u64> {
        match self {
            Variant::K256 => Some(256 * 1024),
            Variant::K1024 => Some(CAPACITY_1024K),
            Variant::K4096 => Some(4096 * 1024),
            Variant::K16384 => Some(16384 * 1024),
            Variant::K65536 => Some(65536 * 1024),
            Variant::K262144 => Some(262_144 * 1024),
            Variant::K1048576 => Some(1_048_576 * 1024),
            Variant::Infinite => None,
        }
    }

    /// The rung's storage block id (`extradisks:1024k_item_storage_block`).
    pub fn block_id(self) -> String {
        format!("extradisks:{}_item_storage_block", self.name())
    }

    /// The rung's disk id (`extradisks:1024k_item_storage_disk`).
    pub fn disk_id(self) -> String {
        format!("extradisks:{}_item_storage_disk", self.name())
    }

    /// The rung's storage part id (`extradisks:1024k_item_storage_part`): the
    /// inert crafting component the jar carries for every rung, never a disk.
    pub fn part_id(self) -> String {
        format!("extradisks:{}_item_storage_part", self.name())
    }

    /// The rung a storage block id stands for.
    pub fn from_block_id(id: &str) -> Option<Variant> {
        let name = id
            .strip_prefix("extradisks:")?
            .strip_suffix("_item_storage_block")?;
        Variant::from_name(name)
    }

    /// The rung a disk id stands for.
    pub fn from_disk_id(id: &str) -> Option<Variant> {
        let name = id
            .strip_prefix("extradisks:")?
            .strip_suffix("_item_storage_disk")?;
        Variant::from_name(name)
    }
}

/// The capacity a storage of `rung` is cut to: the rung's own capacity, or the
/// whole addressable range for the creative rung, whose upstream capacity is
/// null (a storage still needs one number).
pub fn capacity_for(rung: Variant) -> u64 {
    rung.capacity().unwrap_or(u64::MAX)
}

/// One rung of Extra Disks' fluid ladder (`ExtraFluidStorageVariant`), in
/// upstream order. The ladder is separate from the item one: its rungs are
/// named in buckets (`16384b`) and its capacity is `buckets × 1000` mB.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum FluidVariant {
    /// 16384b (16,384 buckets).
    B16384,
    /// 65536b (65,536 buckets).
    B65536,
    /// 262144b (262,144 buckets).
    B262144,
    /// 1048576b (1,048,576 buckets).
    B1048576,
    /// The creative fluid rung: no capacity at all (`TIER_9_FLUID(null)`).
    Infinite,
}

impl FluidVariant {
    /// Every fluid rung, in upstream order.
    pub const ALL: [FluidVariant; 5] = [
        FluidVariant::B16384,
        FluidVariant::B65536,
        FluidVariant::B262144,
        FluidVariant::B1048576,
        FluidVariant::Infinite,
    ];

    /// The rung's own name, as upstream's `getName`/`getSerializedName` give it.
    pub fn name(self) -> &'static str {
        match self {
            FluidVariant::B16384 => "16384b",
            FluidVariant::B65536 => "65536b",
            FluidVariant::B262144 => "262144b",
            FluidVariant::B1048576 => "1048576b",
            FluidVariant::Infinite => "infinite",
        }
    }

    /// The rung a name stands for, none for anything else.
    pub fn from_name(name: &str) -> Option<FluidVariant> {
        FluidVariant::ALL
            .into_iter()
            .find(|rung| rung.name() == name)
    }

    /// The capacity in millibuckets: upstream's bucket count × 1000
    /// (`getCapacity`); none for the creative rung, which upstream leaves
    /// unlimited.
    pub fn capacity(self) -> Option<u64> {
        match self {
            FluidVariant::B16384 => Some(16_384_000),
            FluidVariant::B65536 => Some(65_536_000),
            FluidVariant::B262144 => Some(262_144_000),
            FluidVariant::B1048576 => Some(1_048_576_000),
            FluidVariant::Infinite => None,
        }
    }

    /// The rung's fluid storage block id
    /// (`extradisks:16384b_fluid_storage_block`).
    pub fn block_id(self) -> String {
        format!("extradisks:{}_fluid_storage_block", self.name())
    }

    /// The rung's fluid storage disk id
    /// (`extradisks:16384b_fluid_storage_disk`).
    pub fn disk_id(self) -> String {
        format!("extradisks:{}_fluid_storage_disk", self.name())
    }

    /// The rung's fluid storage part id
    /// (`extradisks:16384b_fluid_storage_part`): the inert crafting component
    /// the jar carries for every rung, never a disk.
    pub fn part_id(self) -> String {
        format!("extradisks:{}_fluid_storage_part", self.name())
    }

    /// The rung a fluid storage block id stands for.
    pub fn from_block_id(id: &str) -> Option<FluidVariant> {
        let name = id
            .strip_prefix("extradisks:")?
            .strip_suffix("_fluid_storage_block")?;
        FluidVariant::from_name(name)
    }

    /// The rung a fluid storage disk id stands for.
    pub fn from_disk_id(id: &str) -> Option<FluidVariant> {
        let name = id
            .strip_prefix("extradisks:")?
            .strip_suffix("_fluid_storage_disk")?;
        FluidVariant::from_name(name)
    }
}

/// The capacity a fluid storage of `rung` is cut to: the rung's own capacity,
/// or the whole addressable range for the creative rung, whose upstream
/// capacity is null (a storage still needs one number).
pub fn fluid_capacity_for(rung: FluidVariant) -> u64 {
    rung.capacity().unwrap_or(u64::MAX)
}

/// The jar's five chemical storage part ids (`65536b_chemical_storage_part` …
/// `infinite_chemical_storage_part`). Upstream they are Refined Storage's
/// crafting components; the chemical ladder itself has no storage here - the
/// pin knows no chemical resource - so there is no chemical variant, only these
/// inert part ids.
pub fn chemical_part_ids() -> [String; 5] {
    ["65536b", "262144b", "1048576b", "8388608b", "infinite"]
        .map(|rung| format!("extradisks:{rung}_chemical_storage_part"))
}

/// The jar's machine casing block id. Upstream it is a plain decorative
/// block (`Registration.ADVANCED_MACHINE_CASING_BLOCK`) that the storage block
/// items return as their container item - never storage itself.
pub fn casing_id() -> &'static str {
    "extradisks:advanced_machine_casing"
}

/// The jar's storage housing item id. Upstream it is the item the storage
/// disks return as their container item (`Registration.ADVANCED_STORAGE_HOUSING`)
/// - never a disk.
pub fn housing_id() -> &'static str {
    "extradisks:advanced_storage_housing"
}

/// The jar's raw withering processor item id. Upstream it is a crafting
/// component (`Registration.RAW_WITHERING_PROCESSOR`) - never storage.
pub fn raw_processor_id() -> &'static str {
    "extradisks:raw_withering_processor"
}

/// The jar's withering processor item id. Upstream it is what the raw one
/// smelts into (`Registration.WITHERING_PROCESSOR`) - never storage.
pub fn withering_processor_id() -> &'static str {
    "extradisks:withering_processor"
}

/// One carried cooking recipe, as its data file declares it: the recipe type,
/// the one item it accepts, what that cooks into, and the time and experience
/// the jar's JSON gives.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct SmeltingRecipe {
    /// The `minecraft:` recipe type id the data file declares.
    pub recipe_type: &'static str,
    /// The one item the recipe accepts.
    pub ingredient: &'static str,
    /// What one ingredient cooks into.
    pub result: &'static str,
    /// How many of the result one cook makes.
    pub result_count: u32,
    /// The cook time in ticks (`cookingtime`).
    pub cooking_ticks: u32,
    /// The experience one cook is worth (`experience`).
    pub experience: f64,
}

/// The jar's one carried cooking recipe
/// (`data/extradisks/recipe/withering_processor.json`): a plain
/// `minecraft:smelting` of this port's own raw withering processor. It is the
/// only jar recipe with no `refinedstorage:` ingredient and no custom recipe
/// type.
pub fn withering_smelting() -> SmeltingRecipe {
    SmeltingRecipe {
        recipe_type: "minecraft:smelting",
        ingredient: raw_processor_id(),
        result: withering_processor_id(),
        result_count: 1,
        cooking_ticks: 200,
        experience: 0.5,
    }
}

/// One decoded `extradisks:upgrade_recipe`: the base containers one of which it
/// accepts, the storage part it consumes, and the upgraded container it makes.
/// The jar's JSON is the only source. `base` holds alternatives: a plain item id,
/// or a `#tag` kept for the round trip (a crafting handler has no tag lookup, so
/// a tag entry never matches here - upstream's own behaviour when a mod is absent).
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct Upgrade {
    /// The base container alternatives, item ids or `#tag`s.
    pub base: Vec<String>,
    /// The storage part item id the recipe consumes.
    pub part: String,
    /// The upgraded container the recipe makes.
    pub result: String,
    /// How many of it one craft makes.
    pub count: u32,
}

/// Which grid cells an upgrade consumes: the base container's and the storage
/// part's, in cell order. Exactly one of each must be present, each at count
/// one, and every other cell must be empty. A count above one is not an upgrade:
/// the leftover stack would keep a copy of the storage the result moved.
pub fn upgrade_cells(upgrade: &Upgrade, cells: &[Option<(String, u32)>]) -> Option<(usize, usize)> {
    let mut base = None;
    let mut part = None;
    for (index, cell) in cells.iter().enumerate() {
        let Some((id, count)) = cell else { continue };
        if *count != 1 {
            return None;
        }
        let base_match = upgrade
            .base
            .iter()
            .any(|candidate| candidate == id && !candidate.starts_with('#'));
        let slot = if base_match {
            &mut base
        } else if *id == upgrade.part {
            &mut part
        } else {
            return None;
        };
        if slot.replace(index).is_some() {
            return None;
        }
    }
    Some((base?, part?))
}

/// The storage an upgraded container of `capacity` holds: the base's saved
/// entries, merged and cut to the result's capacity (never trusted beyond it).
pub fn upgrade_storage(capacity: u64, saved: &[String]) -> Vec<String> {
    Storage::parse(capacity, saved).encode()
}

/// What one stored entry is: the item id and the resource's component key.
/// Upstream's `ItemResource` compares the item and its components, so two
/// otherwise identical stacks with different components are two resources.
#[derive(Clone, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub struct Resource {
    id: String,
    extra: String,
}

impl Resource {
    /// A resource of a bare item id (no components beyond the defaults).
    pub fn new(id: impl Into<String>) -> Self {
        Resource {
            id: id.into(),
            extra: String::new(),
        }
    }

    /// A resource of an item id and a component key.
    pub fn with_extra(id: impl Into<String>, extra: impl Into<String>) -> Self {
        Resource {
            id: id.into(),
            extra: extra.into(),
        }
    }

    /// The item id.
    pub fn id(&self) -> &str {
        &self.id
    }

    /// The component key; empty when the item carries none.
    pub fn extra(&self) -> &str {
        &self.extra
    }
}

/// One resource and how much of it is stored.
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct Entry {
    pub resource: Resource,
    pub amount: u64,
}

/// A capacity-bounded set of (resource, amount) pairs.
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct Storage {
    capacity: u64,
    entries: Vec<Entry>,
}

impl Storage {
    /// An empty storage of `capacity` items.
    pub fn new(capacity: u64) -> Self {
        Storage {
            capacity,
            entries: Vec::new(),
        }
    }

    /// The capacity in items.
    pub fn capacity(&self) -> u64 {
        self.capacity
    }

    /// Everything stored, one entry per resource, in insertion order.
    pub fn entries(&self) -> &[Entry] {
        &self.entries
    }

    /// The items stored.
    pub fn total(&self) -> u64 {
        self.entries.iter().map(|entry| entry.amount).sum()
    }

    /// The items the storage can still take.
    pub fn free(&self) -> u64 {
        self.capacity.saturating_sub(self.total())
    }

    /// The distinct resources stored.
    pub fn resources(&self) -> usize {
        self.entries.len()
    }

    /// Whether the storage holds nothing.
    pub fn is_empty(&self) -> bool {
        self.entries.is_empty()
    }

    /// How many of `resource` are stored.
    pub fn amount(&self, resource: &Resource) -> u64 {
        self.entries
            .iter()
            .filter(|entry| &entry.resource == resource)
            .map(|entry| entry.amount)
            .sum()
    }

    /// Whether one more of `resource` may be stored: it is already stored, or
    /// there is room for another resource.
    pub fn accepts(&self, resource: &Resource) -> bool {
        self.amount(resource) > 0 || self.entries.len() < MAX_RESOURCES
    }

    /// Insert up to `amount` of `resource`, answering how many the storage took.
    /// Upstream's `LimitedStorageImpl.insert` takes `min(amount, free)` and takes
    /// nothing at all once the storage is full.
    pub fn insert(&mut self, resource: Resource, amount: u64) -> u64 {
        if !self.accepts(&resource) {
            return 0;
        }
        let took = amount.min(self.free());
        if took == 0 {
            return 0;
        }
        match self.entries.iter_mut().find(|e| e.resource == resource) {
            Some(entry) => entry.amount += took,
            None => self.entries.push(Entry {
                resource,
                amount: took,
            }),
        }
        took
    }

    /// Take up to `want` of `resource`, answering how many came out. An entry
    /// that reaches zero is dropped.
    pub fn extract(&mut self, resource: &Resource, want: u64) -> u64 {
        let Some(index) = self.entries.iter().position(|e| &e.resource == resource) else {
            return 0;
        };
        let took = want.min(self.entries[index].amount);
        if took == 0 {
            return 0;
        }
        if took == self.entries[index].amount {
            self.entries.remove(index);
        } else {
            self.entries[index].amount -= took;
        }
        took
    }

    /// Replace the contents with saved ones: merged, emptied entries dropped,
    /// cut to capacity and to [`MAX_RESOURCES`].
    pub fn set_entries(&mut self, saved: Vec<Entry>) {
        self.entries.clear();
        for Entry { resource, amount } in saved {
            if amount == 0 || !self.accepts(&resource) {
                continue;
            }
            let took = amount.min(self.free());
            if took == 0 {
                break;
            }
            self.insert(resource, took);
        }
    }

    /// The storage as the strings a saved compound or an item component keeps:
    /// `"<amount>|<id>|<component key>"` per entry, in insertion order.
    pub fn encode(&self) -> Vec<String> {
        self.entries
            .iter()
            .map(|entry| {
                format!(
                    "{}{FIELD}{}{FIELD}{}",
                    entry.amount, entry.resource.id, entry.resource.extra
                )
            })
            .collect()
    }

    /// A storage read back from saved strings. Unreadable entries are skipped
    /// (an item id and a component key are both free text, so a cut-off entry is
    /// data damage, not a reason to refuse the whole container), and the rest is
    /// cut to `capacity`.
    pub fn parse(capacity: u64, saved: &[String]) -> Self {
        let mut storage = Storage::new(capacity);
        let entries = saved.iter().filter_map(|line| decode_entry(line)).collect();
        storage.set_entries(entries);
        storage
    }

    /// `saved` in this storage's canonical form: parsed (capacity-trimmed,
    /// merged, resource-bounded) and re-encoded. Equal to `saved` when it
    /// already is canonical, which is what a placed block compares to decide
    /// whether the storage an item carried needs rewriting.
    pub fn canonical(capacity: u64, saved: &[String]) -> Vec<String> {
        Storage::parse(capacity, saved).encode()
    }
}

/// The comparator signal a storage of `total` items in `capacity` reads:
/// vanilla's container formula
/// (`AbstractContainerMenu.getRedstoneSignalFromContainer`), the fullness
/// scaled to 1..=15 while anything is stored and 0 when empty, so a full
/// storage answers 15 and a half-full one 8.
pub fn comparator_signal(total: u64, capacity: u64) -> i32 {
    if total == 0 || capacity == 0 {
        return 0;
    }
    // u128 so an arbitrary capacity cannot overflow the scale; the result is
    // at most 14 + 1.
    let scaled = u128::from(total.min(capacity)) * 14 / u128::from(capacity);
    i32::try_from(scaled + 1).unwrap_or(15)
}

/// One saved entry, or none when the line does not encode one.
fn decode_entry(line: &str) -> Option<Entry> {
    let (amount, rest) = line.split_once(FIELD)?;
    let (id, extra) = rest.split_once(FIELD)?;
    let amount = amount.parse::<u64>().ok()?;
    if id.is_empty() {
        return None;
    }
    Some(Entry {
        resource: Resource::with_extra(id, extra),
        amount,
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    fn stone() -> Resource {
        Resource::new("minecraft:stone")
    }

    fn named(name: &str) -> Resource {
        Resource::with_extra("minecraft:diamond", format!("{{custom_name:\"{name}\"}}"))
    }

    fn full() -> Storage {
        let mut storage = Storage::new(CAPACITY_1024K);
        assert_eq!(storage.insert(stone(), CAPACITY_1024K), CAPACITY_1024K);
        storage
    }

    #[test]
    fn the_1024k_rung_holds_one_million_forty_eight_thousand_five_hundred_seventy_six_items() {
        let rung = Variant::from_name("1024k").expect("the 1024k rung exists");
        assert_eq!(rung, Variant::K1024);
        assert_eq!(rung.capacity(), Some(CAPACITY_1024K));
        assert_eq!(CAPACITY_1024K, 1_048_576);
        assert_eq!(rung.name(), "1024k");
    }

    #[test]
    fn the_comparator_signal_is_vanillas_container_formula() {
        assert_eq!(comparator_signal(0, CAPACITY_1024K), 0);
        assert_eq!(comparator_signal(1, CAPACITY_1024K), 1);
        assert_eq!(comparator_signal(CAPACITY_1024K / 2, CAPACITY_1024K), 8);
        assert_eq!(comparator_signal(CAPACITY_1024K, CAPACITY_1024K), 15);
        // An over-full total cannot read past 15.
        assert_eq!(comparator_signal(CAPACITY_1024K + 1, CAPACITY_1024K), 15);
        // No capacity has no signal.
        assert_eq!(comparator_signal(5, 0), 0);
    }

    #[test]
    fn the_comparator_signal_never_drops_as_a_storage_fills() {
        let mut last = 0;
        for total in (0..=CAPACITY_1024K).step_by(65_536) {
            let got = comparator_signal(total, CAPACITY_1024K);
            assert!(
                got >= last,
                "the signal dropped at {total}: {last} -> {got}"
            );
            assert!(
                (0..=15).contains(&got),
                "the signal left 0..=15 at {total}: {got}"
            );
            last = got;
        }
    }

    #[test]
    fn the_ladder_is_the_upstream_ladder_with_an_unlimited_top_rung() {
        let ladder: Vec<(Option<u64>, &str)> = Variant::ALL
            .into_iter()
            .map(|rung| (rung.capacity(), rung.name()))
            .collect();
        assert_eq!(
            ladder,
            vec![
                (Some(262_144), "256k"),
                (Some(1_048_576), "1024k"),
                (Some(4_194_304), "4096k"),
                (Some(16_777_216), "16384k"),
                (Some(67_108_864), "65536k"),
                (Some(268_435_456), "262144k"),
                (Some(1_073_741_824), "1048576k"),
                (None, "infinite"),
            ]
        );
        assert_eq!(Variant::from_name("512k"), None);
        assert_eq!(Variant::from_name(""), None);
    }

    #[test]
    fn each_rung_reads_its_own_capacity() {
        assert_eq!(capacity_for(Variant::K256), 262_144);
        assert_eq!(capacity_for(Variant::K1024), CAPACITY_1024K);
        assert_eq!(capacity_for(Variant::K4096), 4_194_304);
        assert_eq!(capacity_for(Variant::K16384), 16_777_216);
        assert_eq!(capacity_for(Variant::K65536), 67_108_864);
        assert_eq!(capacity_for(Variant::K262144), 268_435_456);
        assert_eq!(capacity_for(Variant::K1048576), 1_073_741_824);
        // The creative rung has no upstream capacity; a storage still needs one.
        assert_eq!(capacity_for(Variant::Infinite), u64::MAX);
    }

    #[test]
    fn each_fluid_rung_reads_its_own_capacity() {
        // Upstream `ExtraFluidStorageVariant.getCapacity` is buckets x 1000 mB.
        assert_eq!(fluid_capacity_for(FluidVariant::B16384), 16_384_000);
        assert_eq!(fluid_capacity_for(FluidVariant::B65536), 65_536_000);
        assert_eq!(fluid_capacity_for(FluidVariant::B262144), 262_144_000);
        assert_eq!(fluid_capacity_for(FluidVariant::B1048576), 1_048_576_000);
        // The creative rung has no upstream capacity; a storage still needs one.
        assert_eq!(fluid_capacity_for(FluidVariant::Infinite), u64::MAX);
    }

    #[test]
    fn the_casing_and_housing_are_the_jars_and_are_never_storage() {
        // The jar ships one decorative block (`advanced_machine_casing`) and one
        // item (`advanced_storage_housing`) beside the ladder; upstream both are
        // Refined Storage's crafting components. No id may resolve as a storage
        // block or disk - those resolutions are what attach a storage part and a
        // capability, and what the `/extradisks` commands dispatch on.
        let casing = casing_id();
        let housing = housing_id();
        assert_eq!(casing, "extradisks:advanced_machine_casing");
        assert_eq!(housing, "extradisks:advanced_storage_housing");
        for id in [casing, housing] {
            assert_eq!(
                Variant::from_block_id(id),
                None,
                "{id} is not an item storage block"
            );
            assert_eq!(
                Variant::from_disk_id(id),
                None,
                "{id} is not an item storage disk"
            );
            assert_eq!(
                FluidVariant::from_block_id(id),
                None,
                "{id} is not a fluid storage block"
            );
            assert_eq!(
                FluidVariant::from_disk_id(id),
                None,
                "{id} is not a fluid storage disk"
            );
        }
    }

    #[test]
    fn the_processors_are_the_jars_and_are_never_storage() {
        // The jar ships two processor items (`raw_withering_processor` and the
        // `withering_processor` it smelts into); upstream both are crafting
        // components. No id may resolve as a storage block or disk - those
        // resolutions are what attach a storage part and a capability, and
        // what the `/extradisks` commands dispatch on.
        assert_eq!(raw_processor_id(), "extradisks:raw_withering_processor");
        assert_eq!(withering_processor_id(), "extradisks:withering_processor");
        for id in [raw_processor_id(), withering_processor_id()] {
            assert_eq!(
                Variant::from_block_id(id),
                None,
                "{id} is not an item storage block"
            );
            assert_eq!(
                Variant::from_disk_id(id),
                None,
                "{id} is not an item storage disk"
            );
            assert_eq!(
                FluidVariant::from_block_id(id),
                None,
                "{id} is not a fluid storage block"
            );
            assert_eq!(
                FluidVariant::from_disk_id(id),
                None,
                "{id} is not a fluid storage disk"
            );
        }
    }

    #[test]
    fn the_withering_processor_smelts_from_the_raw_one() {
        // The jar's one recipe that needs nothing from `refinedstorage`:
        // data/extradisks/recipe/withering_processor.json, a plain
        // minecraft:smelting with cookingtime 200 and experience 0.5.
        let recipe = withering_smelting();
        assert_eq!(recipe.recipe_type, "minecraft:smelting");
        assert_eq!(recipe.ingredient, raw_processor_id());
        assert_eq!(recipe.ingredient, "extradisks:raw_withering_processor");
        assert_eq!(recipe.result, withering_processor_id());
        assert_eq!(recipe.result, "extradisks:withering_processor");
        assert_eq!(recipe.result_count, 1);
        assert_eq!(recipe.cooking_ticks, 200);
        assert_eq!(recipe.experience, 0.5);
        // Nothing cooks the smelted processor itself: the in-game
        // differential feeds it to a furnace and expects it to stay put.
        assert_ne!(recipe.result, recipe.ingredient);
    }

    #[test]
    fn the_fluid_part_ids_are_the_jars_and_are_never_disks() {
        // The jar carries one storage part per fluid rung
        // (`assets/extradisks/models/item/<rung>_fluid_storage_part.json`); a
        // part is a crafting component, so no part id may ever resolve as a
        // disk - that resolution is what attaches the `ITEM_FLUIDS` handler and
        // hands out a storage component.
        let parts: Vec<String> = FluidVariant::ALL
            .into_iter()
            .map(FluidVariant::part_id)
            .collect();
        assert_eq!(
            parts,
            vec![
                "extradisks:16384b_fluid_storage_part",
                "extradisks:65536b_fluid_storage_part",
                "extradisks:262144b_fluid_storage_part",
                "extradisks:1048576b_fluid_storage_part",
                "extradisks:infinite_fluid_storage_part",
            ]
        );
        for (rung, part) in FluidVariant::ALL.into_iter().zip(&parts) {
            assert_eq!(
                FluidVariant::from_disk_id(part),
                None,
                "{part} is a part, not a disk"
            );
            assert_eq!(FluidVariant::from_disk_id(&rung.disk_id()), Some(rung));
        }
    }

    #[test]
    fn the_item_part_ids_are_the_jars_and_are_never_disks() {
        // The jar carries one storage part per item rung
        // (`assets/extradisks/models/item/<rung>_item_storage_part.json`); a
        // part is a crafting component, so no part id may ever resolve as a
        // disk - that resolution is what attaches the storage component and
        // hands out a storage.
        let parts: Vec<String> = Variant::ALL.into_iter().map(Variant::part_id).collect();
        assert_eq!(
            parts,
            vec![
                "extradisks:256k_item_storage_part",
                "extradisks:1024k_item_storage_part",
                "extradisks:4096k_item_storage_part",
                "extradisks:16384k_item_storage_part",
                "extradisks:65536k_item_storage_part",
                "extradisks:262144k_item_storage_part",
                "extradisks:1048576k_item_storage_part",
                "extradisks:infinite_item_storage_part",
            ]
        );
        for (rung, part) in Variant::ALL.into_iter().zip(&parts) {
            assert_eq!(
                Variant::from_disk_id(part),
                None,
                "{part} is a part, not a disk"
            );
            assert_eq!(Variant::from_disk_id(&rung.disk_id()), Some(rung));
        }
    }

    #[test]
    fn the_chemical_part_ids_are_the_jars_and_are_never_disks() {
        // The jar carries one storage part per chemical rung
        // (`assets/extradisks/models/item/<rung>_chemical_storage_part.json`);
        // a part is a crafting component, so no part id may ever resolve as a
        // disk - that resolution is what attaches a storage handler and hands
        // out a storage component. The chemical ladder has no storage at this
        // pin (the game knows no chemical resource), so only the two existing
        // disk resolutions can be checked.
        let parts = chemical_part_ids();
        assert_eq!(
            parts,
            [
                "extradisks:65536b_chemical_storage_part",
                "extradisks:262144b_chemical_storage_part",
                "extradisks:1048576b_chemical_storage_part",
                "extradisks:8388608b_chemical_storage_part",
                "extradisks:infinite_chemical_storage_part",
            ]
        );
        for part in &parts {
            assert_eq!(
                Variant::from_disk_id(part),
                None,
                "{part} is a part, not an item disk"
            );
            assert_eq!(
                FluidVariant::from_disk_id(part),
                None,
                "{part} is a part, not a fluid disk"
            );
        }
    }

    #[test]
    fn the_ids_are_the_jars_and_round_trip() {
        assert_eq!(
            Variant::K1024.block_id(),
            "extradisks:1024k_item_storage_block"
        );
        assert_eq!(
            Variant::K1024.disk_id(),
            "extradisks:1024k_item_storage_disk"
        );
        assert_eq!(
            Variant::from_block_id("extradisks:1024k_item_storage_block"),
            Some(Variant::K1024)
        );
        assert_eq!(
            Variant::from_disk_id("extradisks:1024k_item_storage_disk"),
            Some(Variant::K1024)
        );
        assert_eq!(Variant::from_block_id("minecraft:barrel"), None);
        assert_eq!(
            Variant::from_disk_id("extradisks:1024k_item_storage_part"),
            None
        );
        assert_eq!(Variant::from_block_id("refinedstorage:disk_drive"), None);
    }

    #[test]
    fn an_insert_is_taken_up_to_the_free_space() {
        let mut storage = Storage::new(CAPACITY_1024K);
        assert_eq!(storage.free(), 1_048_576);
        assert_eq!(storage.insert(stone(), 1_000_000), 1_000_000);
        assert_eq!(storage.total(), 1_000_000);
        assert_eq!(storage.free(), 48_576);
        assert_eq!(storage.amount(&stone()), 1_000_000);
        assert_eq!(storage.resources(), 1);
    }

    #[test]
    fn a_storage_exactly_full_takes_the_last_item_and_refuses_the_next() {
        let mut storage = full();
        assert_eq!(storage.total(), CAPACITY_1024K);
        assert_eq!(storage.free(), 0);
        assert_eq!(
            storage.insert(stone(), 1),
            0,
            "a full 1024k storage refuses every insert"
        );
        assert_eq!(storage.total(), CAPACITY_1024K, "and never grows past it");
        assert_eq!(
            storage.insert(Resource::new("minecraft:dirt"), 64),
            0,
            "including a resource it does not hold yet"
        );
    }

    #[test]
    fn an_over_capacity_insert_is_partial_not_refused_whole() {
        let mut storage = Storage::new(CAPACITY_1024K);
        assert_eq!(storage.insert(stone(), 1_048_000), 1_048_000);
        assert_eq!(
            storage.insert(Resource::new("minecraft:dirt"), 1_000),
            576,
            "upstream takes min(amount, free)"
        );
        assert_eq!(storage.amount(&Resource::new("minecraft:dirt")), 576);
        assert_eq!(storage.total(), CAPACITY_1024K);
        assert_eq!(
            storage.insert(Resource::new("minecraft:dirt"), 1),
            0,
            "and a resource with no room left takes nothing"
        );
    }

    #[test]
    fn an_extract_is_partial_and_an_emptied_resource_disappears() {
        let mut storage = Storage::new(CAPACITY_1024K);
        storage.insert(stone(), 10);
        assert_eq!(storage.extract(&stone(), 64), 10);
        assert_eq!(storage.extract(&stone(), 1), 0);
        assert!(storage.is_empty());
        assert_eq!(storage.resources(), 0);
    }

    #[test]
    fn an_extract_leaves_the_rest_behind() {
        let mut storage = Storage::new(CAPACITY_1024K);
        storage.insert(stone(), 100);
        assert_eq!(storage.extract(&stone(), 40), 40);
        assert_eq!(storage.amount(&stone()), 60);
        assert_eq!(storage.resources(), 1);
    }

    #[test]
    fn two_stacks_with_different_components_are_two_resources() {
        let mut storage = Storage::new(CAPACITY_1024K);
        assert_eq!(storage.insert(named("one"), 5), 5);
        assert_eq!(storage.insert(named("two"), 7), 7);
        assert_eq!(storage.resources(), 2);
        assert_eq!(storage.amount(&named("one")), 5);
        assert_eq!(storage.amount(&named("two")), 7);
        assert_eq!(storage.total(), 12);
        assert_eq!(storage.extract(&named("one"), 5), 5);
        assert_eq!(storage.resources(), 1, "only the named one left");
    }

    #[test]
    fn a_storage_tracks_at_most_256_resources_but_more_of_a_known_one() {
        let mut storage = Storage::new(CAPACITY_1024K);
        for index in 0..MAX_RESOURCES {
            let resource = Resource::new(format!("test:item{index}"));
            assert_eq!(storage.insert(resource, 1), 1);
        }
        assert_eq!(storage.resources(), MAX_RESOURCES);
        assert_eq!(
            storage.insert(Resource::new("test:one_too_many"), 1),
            0,
            "the 257th resource is refused"
        );
        assert_eq!(
            storage.insert(Resource::new("test:item0"), 10),
            10,
            "an existing resource still takes more"
        );
        assert_eq!(storage.resources(), MAX_RESOURCES);
    }

    #[test]
    fn a_saved_storage_is_cut_to_its_capacity() {
        let storage = Storage::parse(
            CAPACITY_1024K,
            &[
                "600000|minecraft:stone|".to_owned(),
                "600000|minecraft:dirt|".to_owned(),
                "1|minecraft:air|".to_owned(),
            ],
        );
        assert_eq!(storage.total(), CAPACITY_1024K, "a hostile save is cut");
        assert_eq!(storage.amount(&Resource::new("minecraft:stone")), 600_000);
        assert_eq!(storage.amount(&Resource::new("minecraft:dirt")), 448_576);
        assert_eq!(storage.amount(&Resource::new("minecraft:air")), 0);
    }

    #[test]
    fn a_saved_storage_round_trips_in_order() {
        let mut storage = Storage::new(CAPACITY_1024K);
        storage.insert(named("kept"), 3);
        storage.insert(stone(), 1_048_573);
        let encoded = storage.encode();
        assert_eq!(
            encoded,
            vec![
                "3|minecraft:diamond|{custom_name:\"kept\"}".to_owned(),
                "1048573|minecraft:stone|".to_owned(),
            ]
        );
        assert_eq!(Storage::parse(CAPACITY_1024K, &encoded), storage);
    }

    #[test]
    fn an_unreadable_saved_entry_is_skipped_not_fatal() {
        let storage = Storage::parse(
            CAPACITY_1024K,
            &[
                "nonsense".to_owned(),
                "12".to_owned(),
                "12|".to_owned(),
                "|minecraft:stone|".to_owned(),
                "0|minecraft:air|".to_owned(),
                "-4|minecraft:dirt|".to_owned(),
                "5|minecraft:gold_ingot|".to_owned(),
            ],
        );
        assert_eq!(storage.resources(), 1);
        assert_eq!(storage.amount(&Resource::new("minecraft:gold_ingot")), 5);
        assert_eq!(storage.total(), 5);
    }

    #[test]
    fn a_duplicate_saved_resource_is_merged() {
        let storage = Storage::parse(
            CAPACITY_1024K,
            &[
                "5|minecraft:stone|".to_owned(),
                "7|minecraft:stone|".to_owned(),
            ],
        );
        assert_eq!(storage.resources(), 1);
        assert_eq!(storage.amount(&stone()), 12);
    }

    #[test]
    fn a_canonical_save_is_left_alone() {
        let saved = full().encode();
        assert_eq!(Storage::canonical(CAPACITY_1024K, &saved), saved);
    }

    #[test]
    fn an_over_capacity_save_is_cut_to_capacity() {
        let saved = vec![format!("{}|minecraft:stone|", CAPACITY_1024K + 64)];
        let canonical = Storage::canonical(CAPACITY_1024K, &saved);
        assert_eq!(
            canonical,
            vec![format!("{CAPACITY_1024K}|minecraft:stone|")]
        );
    }

    #[test]
    fn a_duplicate_and_an_unreadable_line_leave_the_canonical_form() {
        let saved = vec![
            "10|minecraft:diamond|".to_owned(),
            "5|minecraft:diamond|".to_owned(),
            "not an entry".to_owned(),
        ];
        assert_eq!(
            Storage::canonical(CAPACITY_1024K, &saved),
            vec!["15|minecraft:diamond|".to_owned()]
        );
    }

    #[test]
    fn a_component_key_may_contain_the_separator() {
        let resource = Resource::with_extra("minecraft:stone", "a|b|c");
        let mut storage = Storage::new(CAPACITY_1024K);
        storage.insert(resource.clone(), 4);
        let encoded = storage.encode();
        assert_eq!(encoded, vec!["4|minecraft:stone|a|b|c".to_owned()]);
        assert_eq!(Storage::parse(CAPACITY_1024K, &encoded), storage);
        assert_eq!(storage.amount(&resource), 4);
    }

    #[test]
    fn a_whole_capacity_round_trip_keeps_every_item() {
        let storage = full();
        let back = Storage::parse(CAPACITY_1024K, &storage.encode());
        assert_eq!(back.total(), CAPACITY_1024K);
        assert_eq!(back, storage);
    }

    #[test]
    fn a_zero_capacity_storage_takes_nothing() {
        let mut storage = Storage::new(0);
        assert_eq!(storage.insert(stone(), 1), 0);
        assert_eq!(storage.free(), 0);
        assert!(storage.is_empty());
    }

    /// The jar's 1024k item block upgrade, decoded: several base alternatives
    /// (one of them this port's own lower rung), one part, one result.
    fn upgrade() -> Upgrade {
        Upgrade {
            base: vec![
                "refinedstorage:64k_storage_block".to_owned(),
                "#refinedstorage:disks/items/256k".to_owned(),
                "extradisks:256k_item_storage_block".to_owned(),
            ],
            part: "extradisks:1024k_item_storage_part".to_owned(),
            result: "extradisks:1024k_item_storage_block".to_owned(),
            count: 1,
        }
    }

    /// A grid of item ids at count one, `""` for an empty cell.
    fn cells(items: &[&str]) -> Vec<Option<(String, u32)>> {
        items
            .iter()
            .map(|item| (!item.is_empty()).then_some(((*item).to_owned(), 1)))
            .collect()
    }

    #[test]
    fn an_upgrade_needs_exactly_one_base_and_one_part() {
        let upgrade = upgrade();
        let base = "extradisks:256k_item_storage_block";
        let part = "extradisks:1024k_item_storage_part";
        assert_eq!(upgrade_cells(&upgrade, &cells(&[base, part])), Some((0, 1)));
        assert_eq!(upgrade_cells(&upgrade, &cells(&[part, base])), Some((1, 0)));
        assert_eq!(upgrade_cells(&upgrade, &cells(&[base, ""])), None);
        assert_eq!(upgrade_cells(&upgrade, &cells(&[part, ""])), None);
        let extra = cells(&[base, part, "minecraft:stone"]);
        assert_eq!(upgrade_cells(&upgrade, &extra), None, "an extra item");
        let two_bases = cells(&[base, base]);
        assert_eq!(upgrade_cells(&upgrade, &two_bases), None, "two bases");
        let tag = "#refinedstorage:disks/items/256k";
        assert_eq!(
            upgrade_cells(&upgrade, &cells(&[tag, part])),
            None,
            "a tag alternative never matches (no tag lookup here)"
        );
        assert_eq!(upgrade_cells(&upgrade, &[]), None);
        let mut two = cells(&[base, part]);
        two[0] = Some((base.to_owned(), 2));
        assert_eq!(upgrade_cells(&upgrade, &two), None, "a stack of two");
    }

    #[test]
    fn an_upgrade_carries_the_stored_resources_at_the_results_capacity() {
        let saved = vec!["100|minecraft:stone|".to_owned()];
        assert_eq!(
            upgrade_storage(capacity_for(Variant::K1024), &saved),
            saved,
            "what fits the base fits the bigger result"
        );
        let doctored = vec!["2000000|minecraft:stone|".to_owned()];
        assert_eq!(
            upgrade_storage(capacity_for(Variant::K1024), &doctored),
            vec!["1048576|minecraft:stone|".to_owned()],
            "a doctored payload is cut to the result's capacity, not trusted"
        );
        let messy = vec![
            "60|minecraft:stone|".to_owned(),
            "40|minecraft:stone|".to_owned(),
            "not an entry".to_owned(),
        ];
        assert_eq!(
            upgrade_storage(capacity_for(Variant::K1024), &messy),
            vec!["100|minecraft:stone|".to_owned()],
            "duplicates merge and unreadable lines drop, as a loaded save keeps"
        );
    }
}
