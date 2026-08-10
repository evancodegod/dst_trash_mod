# Trash Slot Frame and Hover Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or **superpowers:executing-plans** to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add a native-looking wooden surround around the detached trash slot, preserve normal DST item hover behavior, and inset the complete group from the bottom-left screen edge.

**Architecture:** Keep the existing server-authoritative `TrashSlotWidget` and its native `ItemTile(item)` implementation unchanged. Add a non-clickable `ThreeSlice` frame as a sibling behind the slot inside the existing proportional HUD root; position both at the frame center and move the root inward by a small HUD-scale-aware inset. Extend static validators first so the desired geometry, native texture usage, lifecycle, and hover behavior are regression-checked before production code is changed.

**Tech Stack:** Don't Starve Together Lua widget APIs (`Widget`, `ItemSlot`, `ItemTile`, `ThreeSlice`), PowerShell static validators, Git, and Windows PowerShell deployment checks.

## Global Constraints

- The mod remains a server mod required by all clients; no client-only metadata is added.
- Server RPCs, replicated trash-slot state, permanent deletion, retrieval, inventory-HUD visibility, and Quick Stack behavior remain unchanged.
- The detached slot continues to use native DST `ItemTile(item)` hover behavior and `inv_slot.tex` for the clickable slot.
- The wooden surround uses native `images/hud.xml` textures `inventory_corner.tex` and `inventory_filler.tex` through `widgets/threeslice`.
- The frame is non-clickable and is visible only while the inventory HUD is open.
- The frame and slot use the existing proportional HUD root and `TheFrontEnd:GetHUDScale()` refresh behavior.
- No custom texture asset, hover-label API, inventory-bar layout modification, or GitHub push is part of this update.

---

### Task 1: Add failing static coverage for the approved frame design

**Files:**
- Modify: `tests/validate_ui.ps1`
- Modify: `tests/validate_widget.ps1`
- Test: `scripts/trash_slot_ui.lua` and `scripts/widgets/trashslot.lua` through the validators

**Interfaces:**
- Consumes: the existing UI and widget source files and their current PowerShell validator structure.
- Produces: validator assertions for the native wooden frame, centered slot, inset root, visibility lifecycle, native item tile, and clickable slot.

- [ ] **Step 1: Replace the old exact-corner UI assertions with the approved frame assertions**

In `tests/validate_ui.ps1`, require these exact strings in the concatenated UI/main source:

```powershell
@(
    'Install',
    'widgets/controls',
    'ShowCraftingAndInventory',
    'HideCraftingAndInventory',
    'ANCHOR_LEFT',
    'ANCHOR_BOTTOM',
    'refreshhudsize',
    'trash_slot_item_dirty',
    'widgets/threeslice',
    'inventory_corner.tex',
    'inventory_filler.tex',
    'NATIVE_SLOT_SIZE',
    'NATIVE_SLOT_SCALE',
    'TRASH_FRAME_SIDE_PADDING',
    'TRASH_FRAME_WIDTH',
    'TRASH_FRAME_HEIGHT',
    'TRASH_HUD_INSET',
    'Flow(TRASH_FRAME_WIDTH, TRASH_FRAME_HEIGHT, true)',
    'controls.trashSlotFrame',
    'frame:SetClickable(false)',
    'SetPosition(TRASH_FRAME_WIDTH * 0.5, TRASH_FRAME_HEIGHT * 0.5, 0)',
    'root:SetPosition(TRASH_HUD_INSET, TRASH_HUD_INSET, 0)',
    'trashSlotFrame:Show()',
    'trashSlotFrame:Hide()'
)
```

Reject both old placement forms so the test cannot pass by retaining the current geometry:

```powershell
if ($ui -match 'SetPosition\(56, 58, 0\)') {
    throw 'UI integration must not use the old hard-coded corner position.'
}
if ($ui -match 'SetPosition\(slot_edge \* 0\.5, slot_edge \* 0\.5, 0\)') {
    throw 'UI integration must center the slot inside the wooden frame.'
}
```

Keep the existing checks that prevent changes to `widgets/inventorybar`, `inventory.maxslots`, and `AddEquipSlot`.

- [ ] **Step 2: Strengthen the widget validator around native hover behavior**

In `tests/validate_widget.ps1`, extend the required text list with `SetClickable(true)` and `SetTile(ItemTile(item))`. Keep the existing rejection of `SetHoverText` and custom `Asset(` or custom trash image paths. This proves the occupied slot still delegates item visuals and hover text to the native `ItemTile` path.

- [ ] **Step 3: Run the focused validators and verify the intended red failure**

Run:

```powershell
powershell -NoProfile -File .\tests\validate_ui.ps1
powershell -NoProfile -File .\tests\validate_widget.ps1
```

Expected: `validate_ui.ps1` fails because the current UI has no `ThreeSlice` frame, no frame lifecycle, no HUD inset, and still has the old `slot_edge` placement; `validate_widget.ps1` passes because the existing widget already uses native `ItemTile` and remains clickable. If the UI validator passes, correct the assertions before touching production code.

- [ ] **Step 4: Commit the failing validator specification**

```powershell
git add tests/validate_ui.ps1 tests/validate_widget.ps1
git commit -m "test: specify trash slot frame and hover"
```

### Task 2: Implement the native frame and scale-aware placement

**Files:**
- Modify: `scripts/trash_slot_ui.lua`
- Test: `tests/validate_ui.ps1`, `tests/validate_widget.ps1`

**Interfaces:**
- Consumes: the existing controls post-construction hook, `TrashSlotWidget`, client `Place`/`Take` callbacks, and the validator assertions from Task 1.
- Produces: `controls.trashSlotFrame`, a non-clickable native `ThreeSlice` frame, centered slot/frame placement, and frame visibility synchronized with the inventory HUD.

- [ ] **Step 1: Add the native frame dependency and geometry constants**

At the top of `scripts/trash_slot_ui.lua`, add:

```lua
local ThreeSlice = require "widgets/threeslice"

local TRASH_FRAME_SIDE_PADDING = 29
local TRASH_FRAME_WIDTH = NATIVE_SLOT_SIZE + TRASH_FRAME_SIDE_PADDING * 2
local TRASH_FRAME_HEIGHT = 150
local TRASH_HUD_INSET = 16
```

Keep `NATIVE_SLOT_SIZE = 68` and `NATIVE_SLOT_SCALE = 0.6` unchanged.

- [ ] **Step 2: Synchronize frame visibility with the inventory HUD**

Update the existing helpers as follows:

```lua
controls.trashSlotFrame:Show()
controls.trashSlot:Show()
```

inside `ShowTrashSlot`, before moving the root to the front, and:

```lua
controls.trashSlotFrame:Hide()
controls.trashSlot:Hide()
```

inside `HideTrashSlot`, after clearing the item. The existing early-return and server `client.Clear()` behavior remain intact.

- [ ] **Step 3: Build and center the frame before creating the clickable slot**

Inside `InstallOnControls`, after creating and scaling the root and before constructing the slot, add:

```lua
local frame = root:AddChild(
    ThreeSlice("images/hud.xml", "inventory_corner.tex", "inventory_filler.tex")
)
frame:Flow(TRASH_FRAME_WIDTH, TRASH_FRAME_HEIGHT, true)
frame:SetScale(NATIVE_SLOT_SCALE)
frame:SetPosition(TRASH_FRAME_WIDTH * 0.5, TRASH_FRAME_HEIGHT * 0.5, 0)
frame:SetClickable(false)
frame:MoveToBack()
controls.trashSlotFrame = frame
```

Create the slot as the next child, set its scale to `NATIVE_SLOT_SCALE`, and position it at the same center:

```lua
controls.trashSlot = root:AddChild(
    TrashSlotWidget(controls.owner, client.Place, client.Take)
)
controls.trashSlot:SetScale(NATIVE_SLOT_SCALE)
controls.trashSlot:SetPosition(TRASH_FRAME_WIDTH * 0.5, TRASH_FRAME_HEIGHT * 0.5, 0)
root:SetPosition(TRASH_HUD_INSET, TRASH_HUD_INSET, 0)
```

Remove the old `slot_edge` calculation and exact-corner `SetPosition` call. Initialize both `controls.trashSlotFrame` and `controls.trashSlot` hidden before the existing HUD hook setup.

- [ ] **Step 4: Run the focused validators and verify green**

Run:

```powershell
powershell -NoProfile -File .\tests\validate_ui.ps1
powershell -NoProfile -File .\tests\validate_widget.ps1
```

Expected: both commands exit 0 and print `UI validation passed.` and `Widget validation passed.` with no errors.

- [ ] **Step 5: Commit the implementation**

```powershell
git add scripts/trash_slot_ui.lua
git commit -m "fix: add native trash slot frame"
```

### Task 3: Run the complete source validation suite

**Files:**
- Verify: `scripts/trash_slot_ui.lua`, `scripts/widgets/trashslot.lua`, `tests/*.ps1`, `modinfo.lua`, `README.md`

**Interfaces:**
- Consumes: the committed frame implementation and all existing server/RPC/widget validators.
- Produces: fresh evidence that the source mod still satisfies server-authoritative behavior and the new UI contract.

- [ ] **Step 1: Run the full source validator**

Run:

```powershell
powershell -NoProfile -File .\tests\validate_mod.ps1
```

Expected: exit code 0 with `Full Trash Slot validation passed.`

- [ ] **Step 2: Check the committed diff for whitespace errors**

Run:

```powershell
git diff HEAD~2..HEAD --check
```

Expected: no output and exit code 0. The two commits in this feature are the validator commit followed by the implementation commit.

### Task 4: Deploy and verify the standalone installed mod copy

**Files:**
- Deploy: `C:\Program Files (x86)\Steam\steamapps\common\Don't Starve Together\mods\dst trash slot mod\`
- Source: `E:\CodingStuff\dst trash slot mod\`

**Interfaces:**
- Consumes: the validated repository files and the existing installed mod directory.
- Produces: an installed copy matching the source for the Lua entry points and passing the same validator suite.

- [ ] **Step 1: Confirm the target is the intended standalone mod folder**

Run:

```powershell
$target = "C:\\Program Files (x86)\\Steam\\steamapps\\common\\Don't Starve Together\\mods\\dst trash slot mod"
if (-not (Test-Path -LiteralPath $target -PathType Container)) {
    throw "Missing installed Trash Slot mod folder: $target"
}
```

Expected: the exact target folder exists; do not copy into `dst_quickstack_mod` or the general `mods` folder root.

- [ ] **Step 2: Copy the source mod into the target folder**

Run from `E:\\CodingStuff\\dst trash slot mod`:

```powershell
$target = "C:\Program Files (x86)\Steam\steamapps\common\Don't Starve Together\mods\dst trash slot mod"
Copy-Item -Path '.\*' -Destination $target -Recurse -Force
```

This updates the standalone test copy while leaving the Quick Stack mod directory untouched.

- [ ] **Step 3: Compare deployed Lua hashes**

Run:

```powershell
$target = "C:\Program Files (x86)\Steam\steamapps\common\Don't Starve Together\mods\dst trash slot mod"
foreach ($relativePath in @('scripts/trash_slot_ui.lua', 'scripts/widgets/trashslot.lua', 'modmain.lua')) {
    $sourceHash = (Get-FileHash -LiteralPath (Join-Path (Get-Location) $relativePath) -Algorithm SHA256).Hash
    $targetHash = (Get-FileHash -LiteralPath (Join-Path $target $relativePath) -Algorithm SHA256).Hash
    if ($sourceHash -ne $targetHash) {
        throw "Installed file differs from source: $relativePath"
    }
}
Write-Output 'Installed Lua hashes match source.'
```

Expected: the hash comparison exits 0 and prints `Installed Lua hashes match source.`

- [ ] **Step 4: Run the installed validator suite**

Run:

```powershell
$target = "C:\Program Files (x86)\Steam\steamapps\common\Don't Starve Together\mods\dst trash slot mod"
powershell -NoProfile -File "$target\tests\validate_mod.ps1"
```

Expected: exit code 0 with `Full Trash Slot validation passed.`

- [ ] **Step 5: Record the final repository state**

Run:

```powershell
git status --short --branch
```

Expected: the source branch is clean, ahead of `origin/main` only by local commits, and no Quick Stack files are modified. Live DST visual smoke testing remains a manual follow-up in-game.
