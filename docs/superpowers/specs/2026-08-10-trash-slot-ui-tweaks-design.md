# Trash Slot UI Tweaks Design

**Date:** 2026-08-10  
**Status:** Approved

## Goal

Make the detached trash slot visually match the vanilla DST inventory slots and sit flush with the bottom-left corner of the game window, while removing its hover tooltip.

## Requirements

1. The trash slot's outer edge must have zero inset from the bottom-left game-window corner.
2. The trash slot must use the same visual scale as vanilla inventory slots.
3. Hovering the trash slot must not display a custom tooltip or instructional text.
4. Existing server-authoritative item placement, retrieval, replacement deletion, HUD visibility, and close-clearing behavior must remain unchanged.

## Recommended approach

Keep the current detached `Widget` rooted at `widgets/controls`, anchored with `ANCHOR_LEFT` and `ANCHOR_BOTTOM`, and scaled by `TheFrontEnd:GetHUDScale()`.

The native DST inventory bar defines its slot width as `68` and renders the inventory bar at a base scale of `0.6`. The trash slot will use the same `0.6` child scale. Because widget positions are centered, its center will be placed at half the scaled slot width and height:

```lua
local NATIVE_SLOT_SIZE = 68
local NATIVE_SLOT_SCALE = 0.6
local slot_edge = NATIVE_SLOT_SIZE * NATIVE_SLOT_SCALE

trashSlot:SetScale(NATIVE_SLOT_SCALE)
trashSlot:SetPosition(slot_edge * 0.5, slot_edge * 0.5, 0)
```

The root's existing proportional HUD scale and `refreshhudsize` refresh remain in place, so the corner alignment and native relative size scale together with the HUD.

The widget will stop calling `SetHoverText`. It will continue to inherit the native `ItemSlot` visuals and input behavior without adding replacement hover copy.

## Alternatives considered

- **Insert the slot into `inventorybar`:** This would inherit the vanilla scale automatically, but would violate the requirement that the trash slot remain detached from the inventory HUD.
- **Measure the texture at runtime:** This could avoid the native size constant, but adds complexity while the native inventory layout already exposes the stable `68` design-unit slot width.

## Testing

Update static validators before production edits so they fail on the current implementation and require:

- native `0.6` slot scaling;
- centered bottom-left placement derived from the native slot size;
- no `SetHoverText` call in the trash-slot widget.

Run the complete Trash Slot validation suite and `git diff --check`. Live DST visual smoke testing remains a manual follow-up because the workspace does not provide a running game harness.

## Non-goals

This change does not alter server RPCs, replicated state, item deletion rules, inventory drag behavior, HUD open/close lifecycle, Quick Stack, or mod metadata.
