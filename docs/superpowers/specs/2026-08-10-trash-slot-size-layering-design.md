# Trash Slot Size and Tooltip Layering Design

**Date:** 2026-08-10
**Status:** Approved

## Goal

Make the detached trash UI match the native DST inventory bar and slots in the supplied screenshot: a one-slot-height wooden surround, a normal-sized trash slot, and the native item tooltip rendered in front of the surround.

## Requirements

1. The wooden surround must use the same one-slot-height visual scale as the native inventory bar.
2. The trash slot must have the same resting and focused size as a normal DST inventory slot.
3. The existing native item name/action tooltip must render above the detached trash UI.
4. Server-authoritative item storage, replacement deletion, retrieval, HUD-only visibility, and Quick Stack behavior must remain unchanged.

## Root-cause findings

The frame height is hard-coded to `TRASH_FRAME_HEIGHT = 150`, producing the tall vertical surround shown in the screenshot. The native inventory slot geometry is `NATIVE_SLOT_SIZE = 68`, so the replacement frame height will use that same logical dimension.

The trash widget is scaled to `NATIVE_SLOT_SCALE = 0.6`, but `ItemSlot` keeps its local `base_scale = 1` and `highlight_scale = 1.3`. When the mouse focuses the custom slot, the inherited highlight animation resets it toward those unscaled values. Native inventory slots get the same animation inside the inventory bar's `0.6` parent scale; the detached slot needs equivalent local base/highlight values of `0.6` and `0.78`.

DST's normal mouse tooltip is `controls.hover`, a direct child of `controls`. The mod currently moves `trashSlotRoot` to the front after opening the inventory, so its opaque wooden surround renders above the tooltip. Moving `controls.hover` to the front after the trash root preserves the existing native `ItemTile` tooltip path and puts its text above the frame.

## Recommended implementation

In `scripts/trash_slot_ui.lua`:

```lua
local TRASH_FRAME_HEIGHT = NATIVE_SLOT_SIZE
local TRASH_SLOT_HIGHLIGHT_SCALE = 1.3
```

Keep the existing frame width and native slot scale. After constructing the slot:

```lua
controls.trashSlot:SetScale(NATIVE_SLOT_SCALE)
controls.trashSlot.base_scale = NATIVE_SLOT_SCALE
controls.trashSlot.highlight_scale = NATIVE_SLOT_SCALE * TRASH_SLOT_HIGHLIGHT_SCALE
```

In `ShowTrashSlot`, keep the frame and slot visible, move the root to the front, then move the native tooltip widget above it:

```lua
controls.trashSlotRoot:MoveToFront()
if controls.hover ~= nil then
    controls.hover:MoveToFront()
end
```

No custom tooltip text or new image asset is added. The frame remains non-clickable and the slot remains the only interactive trash widget.

## Alternatives considered

- **Nested scale carrier:** Put the slot inside a `0.6`-scaled child and leave `ItemSlot`'s local focus values untouched. This would preserve the native class internals but adds another widget layer and coordinate indirection; matching the two scale values directly is smaller and equivalent.
- **Custom tooltip proxy:** Create a separate top-level tooltip label. This duplicates DST tooltip behavior and risks diverging from item action text, colour, and controller/mouse conditions; moving the existing `controls.hover` is safer.
- **Keep a 150-unit frame and only move it:** Does not address the screenshot's height mismatch.

## Testing

Before production edits, extend static validators to require:

- `TRASH_FRAME_HEIGHT = NATIVE_SLOT_SIZE`;
- `TRASH_SLOT_HIGHLIGHT_SCALE`;
- `trashSlot.base_scale = NATIVE_SLOT_SCALE`;
- `trashSlot.highlight_scale = NATIVE_SLOT_SCALE * TRASH_SLOT_HIGHLIGHT_SCALE`;
- `controls.hover:MoveToFront()`;
- continued native `ItemTile(item)` construction and absence of custom hover text;
- absence of the previous `TRASH_FRAME_HEIGHT = 150`.

Run focused validators red before the production edit, then the full source validator, deployed-folder validator, Lua hash comparison, and `git diff --check`. Live DST visual smoke testing remains a manual follow-up.

## Non-goals

This update does not alter server RPCs, replicated state, item deletion rules, inventory drag semantics, mod metadata, Quick Stack files, or the existing native tooltip implementation.
