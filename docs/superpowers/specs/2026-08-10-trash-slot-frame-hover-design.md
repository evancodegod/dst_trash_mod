# Trash Slot Frame and Hover Design

**Date:** 2026-08-10  
**Status:** Approved

## Goal

Make the detached trash slot behave and look like a normal DST inventory slot when hovered, add the larger native wooden inventory-bar surround, and move the whole framed group slightly inward from the bottom-left corner.

## Requirements

1. Hovering an occupied trash slot must use the item's normal DST `ItemTile` tooltip and hover focus behavior.
2. The frame must be the larger wooden inventory-bar style, not only the small `inv_slot.tex` square border.
3. The frame must be non-clickable so it cannot intercept item placement, retrieval, or hover focus.
4. The framed group must be inset from the bottom-left corner by a small, scale-aware HUD offset so its content is not clipped and visually aligns with the inventory HUD.
5. Existing server-authoritative storage, deletion, retrieval, HUD visibility, and Quick Stack behavior must remain unchanged.

## Root-cause findings

The trash slot already creates `ItemTile(item)`, and DST's native `ItemTile:OnGainFocus` builds the item name/action tooltip. The screenshot's clipping is caused by the slot being placed with its outer edge exactly at the screen corner; the tooltip and tile extend beyond that boundary. The current detached widget has no separate wooden surround because it only uses the individual `inv_slot.tex` background inherited from `ItemSlot`.

## Recommended approach

Keep `TrashSlotWidget` as the clickable `ItemSlot` subclass and continue using `ItemTile(item)` for item visuals and hover text. In `trash_slot_ui.lua`, add a non-clickable `ThreeSlice` child before the slot:

```lua
local ThreeSlice = require "widgets/threeslice"

local NATIVE_SLOT_SIZE = 68
local NATIVE_SLOT_SCALE = 0.6
local TRASH_FRAME_SIDE_PADDING = 29
local TRASH_FRAME_WIDTH = NATIVE_SLOT_SIZE + TRASH_FRAME_SIDE_PADDING * 2
local TRASH_FRAME_HEIGHT = 150
local TRASH_HUD_INSET = 16
```

Build the frame from DST's native HUD pieces and place the slot at the frame center:

```lua
local frame = root:AddChild(
    ThreeSlice("images/hud.xml", "inventory_corner.tex", "inventory_filler.tex")
)
frame:Flow(TRASH_FRAME_WIDTH, TRASH_FRAME_HEIGHT, true)
frame:SetScale(NATIVE_SLOT_SCALE)
frame:SetPosition(TRASH_FRAME_WIDTH * 0.5, TRASH_FRAME_HEIGHT * 0.5, 0)
frame:SetClickable(false)

controls.trashSlot:SetScale(NATIVE_SLOT_SCALE)
controls.trashSlot:SetPosition(TRASH_FRAME_WIDTH * 0.5, TRASH_FRAME_HEIGHT * 0.5, 0)
root:SetPosition(TRASH_HUD_INSET, TRASH_HUD_INSET, 0)
```

The frame is added before the clickable slot so it renders behind the slot. The existing proportional root scale and HUD-size refresh remain unchanged; the inset and frame dimensions therefore follow the user's HUD scale.

Store the frame as `controls.trashSlotFrame`, hide it with the slot during installation, show it in `ShowTrashSlot`, and hide it in `HideTrashSlot`. This keeps the frame visible only while the inventory HUD is open.

## Alternatives considered

- **Stretch `inventory_bg.tex` around the slot:** simpler but distorts a long horizontal bar texture when reduced to one slot.
- **Add a custom cropped frame bitmap:** potentially precise, but adds an unnecessary custom asset and is less native/scale-robust.

## Testing

Add static validator requirements before production edits for:

- `widgets/threeslice` and native `inventory_corner.tex`/`inventory_filler.tex` usage;
- `Flow(TRASH_FRAME_WIDTH, TRASH_FRAME_HEIGHT, true)` and non-clickable frame behavior;
- centered slot placement and `TRASH_HUD_INSET` root offset;
- continued `ItemTile` construction and clickable slot behavior;
- absence of the old exact-corner placement.

Run the complete source and installed-folder validator suites, `git diff --check`, and compare deployed Lua file hashes with the repository. Live DST smoke testing remains a manual follow-up.

## Non-goals

This change does not alter server RPCs, replicated state, item destruction rules, inventory drag semantics, mod metadata, or Quick Stack.
