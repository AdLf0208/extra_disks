//! Extra Disks for Horizon: the 256k, 1024k, 4096k, 16384k, 65536k, 262144k and 1048576k item storages.
//!
//! Extra Disks (see `FINDINGS.md`) adds storage disks and blocks for Refined
//! Storage. This port carries the **256k**, **1024k**, **4096k**, **16384k**,
//! **65536k**, **262144k** and **1048576k** rungs: each has one block that holds
//! its capacity in items in up to 256 resources, and one disk that carries the
//! same storage in its item component. The capacity rule, the resource identity
//! and the saved encoding are [`runtime`]'s - a plain module with no `mod_api`
//! types, so `cargo test` exercises them on its own.
//!
//! The package is one flat `.hmod` carrying both halves: `assets/` and `data/`
//! declare the block, the disk item and the creative tab, and this file is the
//! code that makes them work. Upstream both halves are a Refined Storage network
//! node with a GUI; this port has no network and no menu, so the block is used by
//! right-click and the `/extradisks` commands, and the disk by
//! `/extradisks disk …`. Those gaps are listed in `notes.md` and are the honest
//! maximum at this pin.
pub mod codec;
pub mod commands;
pub mod disk;
pub mod fluid_block;
pub mod fluid_disk;
pub mod format;
pub mod runtime;
pub mod storage_block;
pub mod upgrade_recipe;

use mod_api::{
    self, BlockDropsEvent, ComponentTypesEvent, FLUIDS, Flow, Hooks, HostSide, ITEM_FLUIDS,
    InteractionResult, LevelHost, LogicalSide, RegisterCommandsEvent, Registrar,
    RegistrationContext, RightClickBlockEvent, RunModCommandEvent, ServerHost,
};

use crate::storage_block::StorageItemPart;

/// The mod has no session state: every storage's state is its own saved
/// compound or item component.
#[derive(Default)]
struct Mod;

#[mod_api::horizon_mod]
impl Hooks for Mod {
    /// Declare the block entity type the storage block uses. Upstream the block
    /// is a `StorageBlock` with its own `BlockEntity`; here the type is held by
    /// the one block of this slice and starts with an empty saved compound,
    /// which is where the storage lives (`storage_block::SAVED_KEY`).
    fn register(&self, r: &mut dyn Registrar, _cx: &RegistrationContext) {
        // The refusal is the game's to report at load; a mod cannot do anything
        // useful with a key it did not get, and the block then keeps no storage.
        // Every rung shares one block entity type, so a carried storage payload
        // (`extradisks:item_storage`) restores into any of them.
        let _ = r
            .block_entity_type("item_storage")
            .blocks(&[
                "256k_item_storage_block",
                "1024k_item_storage_block",
                "4096k_item_storage_block",
                "16384k_item_storage_block",
                "65536k_item_storage_block",
                "262144k_item_storage_block",
                "1048576k_item_storage_block",
                "infinite_item_storage_block",
            ])
            .build();
        let mut items = Vec::new();
        for rung in storage_block::RUNGS {
            // The comparator output is a property of the block itself, so its
            // part is attached to the block: `analog_output` reads only the
            // state.
            let block_id = rung.block_id();
            let block = r.block_key(&block_id);
            r.block_part(block, storage_block::StorageBlockPart);
            // `block_drops` has no game host, so the item it writes to is
            // resolved here; the item part clamps a carried storage when the
            // block is placed.
            let item = r.item_key(&block_id);
            r.item_part(item, StorageItemPart);
            items.push((rung, item));
        }
        storage_block::remember_items(&items);
        // The fluid rung: its own block entity type (so a carried item payload
        // can never restore into a fluid block or the other way round), one
        // tank answered from the saved compound, and the disk's fluid handler.
        let kind = r
            .block_entity_type("fluid_storage")
            .blocks(&[
                "16384b_fluid_storage_block",
                "65536b_fluid_storage_block",
                "262144b_fluid_storage_block",
                "1048576b_fluid_storage_block",
                "infinite_fluid_storage_block",
            ])
            .build();
        r.block_entity_capability(&FLUIDS, &kind, |_host, at| {
            Some(Box::new(fluid_block::FluidTank::new(at)))
        });
        let mut fluid_items = Vec::new();
        for rung in fluid_block::RUNGS {
            let block_id = rung.block_id();
            let block = r.block_key(&block_id);
            r.block_part(block, storage_block::StorageBlockPart);
            let item = r.item_key(&block_id);
            r.item_part(item, fluid_block::FluidItemPart);
            fluid_items.push((rung, item));
            let disk_id = rung.disk_id();
            r.item_capability(&ITEM_FLUIDS, &disk_id, move |_host, place| {
                Some(Box::new(fluid_disk::FluidDiskHandler {
                    rung,
                    place: place.clone(),
                }))
            });
        }
        fluid_block::remember_items(&fluid_items);
        // The jar's own crafting kind: the storage-upgrade recipes. It is a
        // `minecraft:crafting` serializer, so the game's own crafting menu runs
        // it; the grid rule and the storage move are `runtime`'s.
        let upgrade = upgrade_recipe::UpgradeKind::resolve(r);
        r.register_crafting_recipe_serializer(upgrade_recipe::RECIPE_TYPE, upgrade);
    }

    /// Before content loads: register `extradisks:storage`, the component that
    /// carries a disk's contents in the item, and `extradisks:fluid_storage`
    /// for the fluid disks.
    fn component_types(&self, _cx: &RegistrationContext, event: &mut ComponentTypesEvent<'_>) {
        event.types.push(disk::COMPONENT.to_owned());
        event.types.push(fluid_disk::COMPONENT.to_owned());
    }

    /// A held stack onto the storage block goes in (what fits of it); an empty
    /// hand takes one stack out. Every other block's click is left alone.
    fn right_click_block(&self, host: HostSide, event: &mut RightClickBlockEvent<'_>) -> Flow {
        let HostSide::Server(host) = host else {
            return Flow::Continue;
        };
        // The click is heard on the clicking client too; only the server may
        // move items, and only once.
        if event.click.side != LogicalSide::Server {
            return Flow::Continue;
        }
        if !storage_block::on_right_click(host, event.click)
            && !fluid_block::on_right_click(host, event.click)
        {
            return Flow::Continue;
        }
        // Consume the click: the storage block's own use is the interaction, so
        // neither the block's nor the held item's default use runs after it.
        *event.cancellation_result = InteractionResult::Success;
        Flow::Cancel
    }

    /// A broken storage block's item carries its contents, so placing it puts
    /// them back (upstream's `ExtraStorageBlockLootFunction`).
    fn block_drops(&self, level: &dyn LevelHost, event: &mut BlockDropsEvent<'_>) -> Flow {
        storage_block::on_block_drops(level, event);
        fluid_block::on_block_drops(level, event);
        Flow::Continue
    }

    /// `/extradisks info|insert|extract` and `/extradisks disk …`.
    fn register_commands(&self, _host: &mut dyn ServerHost, event: &mut RegisterCommandsEvent<'_>) {
        commands::register(event.commands);
    }

    /// The bodies of those commands; one that is not ours is left to the game.
    fn run_mod_command(
        &self,
        host: &mut dyn ServerHost,
        event: &mut RunModCommandEvent<'_>,
    ) -> Flow {
        if commands::run(host, event.command) {
            Flow::Cancel
        } else {
            Flow::Continue
        }
    }
}
