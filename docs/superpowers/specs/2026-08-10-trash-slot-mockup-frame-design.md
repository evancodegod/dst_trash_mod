# Trash Slot Mockup Frame Design

**Date:** 2026-08-10
**Status:** Approved

## Goal

Make the detached trash slot resemble the user's mockup: the normal bright inventory square remains centered and unchanged, while a compact, top-heavy wooden inventory surround sits behind it.

## Visual requirements

- Keep the interactive `TrashSlotWidget` using the native `inv_slot.tex` and the existing native slot size/scale.
- Keep the item tile, drag-out behavior, hover enlargement, tooltip layering, HUD-open visibility, and HUD-close clearing unchanged.
- Replace the current four independently rotated/squashed strips, which read as disconnected dark rails, with one coherent native inventory-bar shell.
- Use only native HUD artwork from `images/hud.xml`; do not add a custom raster asset.
- Keep the shell decorative and non-clickable, with the slot rendered above it.
- Keep the shell detached at the existing bottom-left HUD anchor and leave Quick Stack untouched.

## Approved approach

Use `inventory_bg.tex` as the shell's native inventory-bar artwork, scaled to a compact rectangular surround sized for one slot. The shell will be a child of `TrashSlotFrame`, centered on the same logical point as the slot. The slot remains a separate child rendered above the shell, so its light square and item tile stay crisp and interactive.

The shell will use explicit logical dimensions rather than the old `ThreeSlice`/rotated-piece construction:

```lua
local TRASH_FRAME_WIDTH = 128
local TRASH_FRAME_HEIGHT = 108
```

The slot remains:

```lua
local NATIVE_SLOT_SIZE = 68
local NATIVE_SLOT_SCALE = 0.6
```

The frame's dimensions are intentionally wider and taller than the slot to reproduce the mockup's broad top cap and short side legs without changing the slot itself.

## Behavior and layering

`TrashSlotFrame` remains non-clickable and moves behind `TrashSlotWidget`. The existing `controls.trashSlotRoot:MoveToFront()` and `controls.hover:MoveToFront()` calls remain so item names and hover content stay in front of the frame. No server, RPC, replica, item deletion, drag-out, or Quick Stack code changes are included.

## Testing

Update `tests/validate_ui.ps1` to require the native `inventory_bg.tex` shell, the new explicit dimensions, native slot centering, non-clickable frame, and removal of the rotated four-piece construction. Run the validator red before editing production Lua, then run focused and full source validators, deploy only to the standalone Steam Trash Slot folder, compare Lua hashes, and run the installed validator.

Live DST visual smoke testing remains a manual follow-up against the supplied mockup.
