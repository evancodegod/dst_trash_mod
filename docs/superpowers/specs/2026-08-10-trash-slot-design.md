# Trash Slot Mod Design

**Date:** 2026-08-10

**Status:** Approved design

## Goal

Add a server-required Don't Starve Together mod that gives every player one detached, native-looking trash slot in the bottom-left corner of the screen while the inventory HUD is open. Players can place any item in it, retrieve the current item by dragging it back out, replace it with another item, or close the inventory HUD; replacing or clearing the slot permanently deletes the item that was already stored.

## Scope and isolation

The existing Quick Stack mod at the repository root remains unchanged. The new mod is a separate mod root at `trash_slot/` with its own `modinfo.lua`, `modmain.lua`, Lua modules, tests, README, and design/plan documentation.

The trash slot is per-player. It is not added to the vanilla inventory size, does not alter Quick Stack behavior, and does not create a normal visible container window.

## Requirements

- The mod is server-required: `client_only_mod = false` and `all_clients_require_mod = true`.
- The server owns the stored item and performs all inventory mutation and deletion.
- Every item type is accepted, including non-stackable items and full stacks.
- The slot is visible only while the inventory HUD is open.
- The slot is detached from the centered inventory bar and anchored to the bottom-left of the screen.
- The slot uses DST's native inventory-slot appearance and item-tile rendering, including stack counts and durability/percentage overlays.
- A player can drag the stored item back into the inventory.
- Dropping another item on an occupied slot permanently deletes the old item and stores the new item.
- Closing the inventory HUD permanently deletes the stored item and clears the slot.
- A retrieval request that cannot fit in the player's inventory leaves the item in the trash slot.
- Invalid, stale, duplicated, or late requests are harmless no-ops.

## Architecture

### Server authority

`TrashSlotServer` owns one trash item per player. A small player-side trash-slot component stores the server item reference and exposes a replicated entity reference for the client UI. The server removes accepted items from the player's inventory before parking them in the trash-slot state, and it removes stored entities only through server-side deletion paths.

The server exposes separate request paths for:

1. placing an inventory item into the slot;
2. retrieving the current slot item; and
3. clearing the slot when the inventory HUD closes or the player leaves.

Each request validates the player, item validity, item ownership, and current trash-slot state. For replacement, the server validates and removes the incoming item first; only after that succeeds does it delete the old stored item and publish the new item. If validation or removal fails, the old item remains untouched.

For retrieval, the server gives the stored item back to the player's inventory using a safe insertion path that does not drop or destroy it when the inventory is full. The stored item remains in the slot until the insertion succeeds.

The client never decides whether an item is deleted. It only sends an item reference or lifecycle request and updates its visual slot from the replicated server state.

### Client UI

The client installs a detached `TrashSlotWidget` on the HUD's screen-anchored overlay root. The widget uses DST's native item-slot frame and item-tile APIs and is positioned relative to the bottom-left screen anchor, with a small responsive margin that remains correct across HUD scales and resolutions.

The widget reuses DST's active-item cursor and item-slot interaction conventions. Dragging an inventory item onto the slot sends a place request. Dragging the displayed item back to an inventory destination sends a retrieve request. Clicking an occupied slot while the active cursor is empty uses the same retrieve path. Replacing an occupied slot has no confirmation dialog, matching the requested destructive behavior.

The UI module hooks the inventory HUD lifecycle, not the inventory data structure:

- inventory HUD opens: create/show the slot and synchronize its current item;
- inventory HUD closes: hide the slot and request server-side permanent deletion;
- HUD resize: recompute the anchored position;
- player/HUD teardown: remove the widget and send the cleanup request when applicable.

The slot is attached outside the inventory bar so it does not change the vanilla inventory layout or Quick Stack's container UI.

## Data flow

```text
Inventory item
      |
      | drag to trash slot
      v
Client request ----> Server validates ownership and state
                              |
                              +--> reject: leave inventory unchanged
                              |
                              +--> accept: remove incoming item
                                           |
                                           +--> delete old trash item
                                           +--> publish new trash item
                                           +--> client refreshes tile

Trash item
      |
      | drag back to inventory
      v
Client request ----> Server tries safe inventory insertion
                              |
                              +--> no room: keep trash item
                              +--> success: clear slot and publish empty

Inventory HUD closes ----> Server deletes current trash item and clears slot
```

## Error handling and safety

- A request for an invalid player, invalid item, or item not owned by the requesting player is rejected.
- A request for a replacement item is rejected before the existing trash item is changed if the incoming item cannot be removed safely.
- A stale request that references an item no longer in the expected slot is rejected without dropping anything.
- A retrieval request never uses an insertion API that silently drops an item when the inventory is full.
- Server cleanup on HUD close, player removal, and invalid stored entities clears the replicated reference and permanently removes the stored entity exactly once.
- The client hides and clears stale visual tiles when the replicated entity becomes nil or invalid.

## Testing strategy

The mod will use small, repeatable PowerShell validators for source-level contracts because a live DST Lua runtime is not available as a repository test dependency. Validators will cover:

- required mod metadata and separate-folder scaffold;
- server-only ownership, replacement, retrieval, and deletion behavior;
- RPC registration and client/server module boundaries;
- native slot rendering, detached HUD placement, inventory-HUD lifecycle, and resize handling;
- aggregate validation and clean `git diff --check` output.

Manual DST verification will cover:

1. the slot appears only while the inventory HUD is open;
2. the slot is detached from the inventory bar and remains bottom-left at multiple HUD scales and resolutions;
3. stackable, non-stackable, full-stack, durable, and percentage-based items render correctly;
4. an item can be dragged into the slot and dragged back out;
5. replacing an item permanently deletes the previous item;
6. closing the inventory permanently deletes the current item;
7. a full inventory prevents retrieval without deleting the stored item;
8. reopening the inventory does not preserve a previous trash item;
9. two players have independent slots and server-authoritative behavior;
10. stale or duplicate requests do not duplicate, drop, or unexpectedly delete items.

## References

- Klei forum discussion of `AddClassPostConstruct` and widget extension: https://forums.kleientertainment.com/forums/topic/121487-how-to-use-widgets/
- Klei forum example of passing entity parameters through mod RPC: https://forums.kleientertainment.com/forums/topic/53711-parameters-for-rpc/
