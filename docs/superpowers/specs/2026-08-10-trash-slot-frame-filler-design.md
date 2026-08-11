# Trash Slot Frame Filler Correction Design

**Date:** 2026-08-10
**Status:** Approved

## Goal

Make the existing one-slot-height trash frame actually honor its requested height while preserving its current visual width and native textures.

## Confirmed root cause

The frame currently has:

```lua
TRASH_FRAME_WIDTH = NATIVE_SLOT_SIZE + TRASH_FRAME_SIDE_PADDING * 2
```

With the current DST HUD atlas, the two `inventory_corner.tex` caps consume the complete 126-unit frame width. DST's `ThreeSlice:Flow()` computes a zero filler distance and enters its no-filler branch. That branch positions the caps but does not apply the horizontal frame's requested vertical scale, so each cap retains its tall source texture height. The frame therefore remains tall even when `TRASH_FRAME_HEIGHT = NATIVE_SLOT_SIZE`.

## Approved correction

Add a small logical filler allowance:

```lua
local TRASH_FRAME_FILLER_ALLOWANCE = 4
local TRASH_FRAME_WIDTH = NATIVE_SLOT_SIZE
    + TRASH_FRAME_SIDE_PADDING * 2
    + TRASH_FRAME_FILLER_ALLOWANCE
```

The allowance creates a positive filler distance, causing the native `ThreeSlice:Flow(TRASH_FRAME_WIDTH, TRASH_FRAME_HEIGHT, true)` path to apply the requested one-slot height. Four logical units changes the rendered width by only a few pixels at the existing scale and keeps the slot centered.

No custom image asset, internal `ThreeSlice` root manipulation, tooltip change, slot scale change, server behavior, or Quick Stack behavior is part of this correction.

## Testing

Require the filler allowance and expanded width expression in `tests/validate_ui.ps1`, and reject the old exact-width expression. Run the UI validator red before the production edit, then run the focused and full source validators, deploy to the standalone Steam folder, compare Lua hashes, and run the installed validator.

Live DST visual smoke testing remains a manual follow-up.
