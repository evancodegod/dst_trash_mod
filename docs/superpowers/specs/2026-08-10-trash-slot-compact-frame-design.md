# Trash Slot Compact Frame Design

**Date:** 2026-08-10  
**Status:** Approved

## Goal

Replace the current tall side-rail surround with a clean, compact square wooden surround around the native-sized trash slot.

## Confirmed problem

The current surround is a horizontal `ThreeSlice` made from two tall native cap textures. Even after its height scaling was corrected, the cap geometry still reads as two vertical rails rather than a four-sided slot frame.

## Approved design

Build a decorative `TrashSlotFrame` widget from four native HUD `Image` children:

- left and right pieces use `inventory_corner.tex`;
- top and bottom pieces use `inventory_filler.tex`, rotated 90 degrees;
- the right and bottom pieces are mirrored so the wood ends face inward consistently;
- each piece is scaled to a compact border around the slot;
- the frame is non-clickable and remains behind the interactive `TrashSlotWidget`.

The frame uses:

```lua
local TRASH_FRAME_BORDER = 12
local TRASH_FRAME_SIZE = NATIVE_SLOT_SIZE + TRASH_FRAME_BORDER * 2
```

The slot remains `68` logical units at the native `.6` scale, is centered in the square frame, and keeps its existing hover enlargement. The bottom-left anchor, HUD-open visibility, HUD-close clearing, tooltip ordering, server-authoritative item handling, permanent deletion, and Quick Stack isolation remain unchanged.

No custom raster asset or change to the vanilla inventory layout is included.

## Testing

Update `tests/validate_ui.ps1` to require the four-piece native-image construction and reject the old `ThreeSlice` frame and filler constants. Run the UI validator red before editing `scripts/trash_slot_ui.lua`, then run the focused and full source validators, deploy only to the standalone Steam Trash Slot folder, compare Lua hashes, and run the installed validator.

Live DST visual smoke testing remains a manual follow-up.
