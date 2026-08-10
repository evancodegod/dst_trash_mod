# Trash Slot

Trash Slot adds one detached, native-looking slot to the bottom-left of each player's inventory HUD. It appears only while the inventory HUD is open.

## Behavior

- The server owns and validates the stored item.
- Every item type is accepted, including non-stackable items and full stacks.
- Click or drag an inventory item onto the slot to store it.
- Click the stored item to pick it up onto the normal inventory cursor, then drag it back into the inventory.
- Dropping another item onto an occupied slot permanently deletes the previous item.
- Closing the inventory HUD permanently deletes the current stored item.
- If the inventory cannot accept a retrieved item, the item remains in the trash slot.
- The mod is server-required and must be enabled for every client in a multiplayer world.

## Development installation

Copy or link this folder into:

`C:\Program Files (x86)\Steam\steamapps\common\Don't Starve Together\mods\trash_slot`

The repository also contains static validators and design documentation. DST ignores the extra test and documentation files when loading the mod.

## Static validation

From the repository root, run:

```powershell
powershell -NoProfile -File .\trash_slot\tests\validate_mod.ps1
```

Static validation currently passes in this workspace. Live DST smoke tests remain unobserved and are not claimed here.

## Manual verification checklist

1. Open the inventory and confirm the slot appears detached in the bottom-left corner.
2. Close the inventory and confirm the slot disappears and its item is permanently deleted.
3. Store stackable, non-stackable, full-stack, durable, and percentage-based items.
4. Retrieve an item by clicking it onto the inventory cursor and dragging it back into an inventory slot.
5. Replace an occupied slot and confirm the previous item is gone forever.
6. Fill the inventory, attempt retrieval, and confirm the item stays in the trash slot.
7. Reopen the inventory and confirm the previous slot contents were not preserved.
8. Test multiple HUD scales and resolutions.
9. Test with two players and confirm each player has an independent slot.
10. Confirm stale or duplicate requests do not duplicate, drop, or unexpectedly delete items.

Live DST results should be recorded here only after they are observed in-game.
