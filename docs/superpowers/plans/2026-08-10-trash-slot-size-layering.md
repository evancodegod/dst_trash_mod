# Trash Slot Size and Tooltip Layering Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Match the detached trash frame and slot to native DST inventory sizing and render the native item tooltip above the trash UI.

**Architecture:** Keep the existing server-authoritative widget and native `ItemTile(item)` unchanged. Adjust the existing proportional UI root's frame height and the slot's local base/highlight scales, then move DST's existing `controls.hover` widget to the front after the trash root. Extend the static UI validator before production edits, and deploy the validated source to the standalone Steam mod folder.

**Tech Stack:** Don't Starve Together Lua widgets (`ItemSlot`, `ItemTile`, `ThreeSlice`, `Widget`), PowerShell validators, Git, and Windows PowerShell deployment checks.

## Global Constraints

- The mod remains server-authoritative and required by all clients.
- Item placement, replacement deletion, retrieval, inventory-HUD visibility, and Quick Stack behavior remain unchanged.
- The slot continues to use native `inv_slot.tex` and `ItemTile(item)`; no custom tooltip or raster asset is added.
- The wooden frame remains non-clickable and is visible only while the inventory HUD is open.
- The frame keeps the existing width, inset, proportional root, and native HUD scale refresh.
- Only `E:\CodingStuff\dst trash slot mod` and the exact installed folder `C:\Program Files (x86)\Steam\steamapps\common\Don't Starve Together\mods\dst trash slot mod` are in scope; `dst_quickstack_mod` is not touched.
- No GitHub push is part of this update.

---

### Task 1: Add failing validator coverage for native sizing and tooltip layering

**Files:**
- Modify: `tests/validate_ui.ps1`
- Test: `scripts/trash_slot_ui.lua` and `scripts/widgets/trashslot.lua` through the existing validators

**Interfaces:**
- Consumes: the current UI validator and its source-text assertions.
- Produces: static checks for one-slot frame height, corrected ItemSlot focus scales, native tooltip draw order, and rejection of the obsolete 150-unit frame.

- [ ] **Step 1: Require the approved sizing and layering strings**

Extend the required-text array in `tests/validate_ui.ps1` with:

```powershell
'TRASH_FRAME_HEIGHT = NATIVE_SLOT_SIZE',
'TRASH_SLOT_HIGHLIGHT_SCALE',
'controls.trashSlot.base_scale = NATIVE_SLOT_SCALE',
'controls.trashSlot.highlight_scale = NATIVE_SLOT_SCALE * TRASH_SLOT_HIGHLIGHT_SCALE',
'controls.hover:MoveToFront()'
```

Keep all existing frame, anchor, lifecycle, native-texture, and inventory-layout assertions.

- [ ] **Step 2: Reject the old oversized frame constant**

After the required-text loop, add:

```powershell
if ($ui -match 'TRASH_FRAME_HEIGHT\s*=\s*150') {
    throw 'UI integration must use the native one-slot frame height.'
}
```

- [ ] **Step 3: Run the focused validators and observe the intended red result**

Run:

```powershell
powershell -NoProfile -File .\tests\validate_ui.ps1
powershell -NoProfile -File .\tests\validate_widget.ps1
```

Expected: `validate_ui.ps1` fails because the current UI lacks the new height, slot-scale, and tooltip-layer assertions and still contains `TRASH_FRAME_HEIGHT = 150`. `validate_widget.ps1` passes because the widget already uses native `ItemTile(item)`, remains clickable, and has no custom hover text. Correct the assertions if the UI validator passes before editing production Lua.

- [ ] **Step 4: Commit the failing validator specification**

```powershell
git add tests/validate_ui.ps1
git diff --cached --check
git commit -m "test: specify trash slot sizing and tooltip layer"
```

### Task 2: Implement native sizing and tooltip draw order

**Files:**
- Modify: `scripts/trash_slot_ui.lua`
- Test: `tests/validate_ui.ps1`, `tests/validate_widget.ps1`

**Interfaces:**
- Consumes: the existing `ThreeSlice` frame, `TrashSlotWidget`, controls show/hide hooks, and Task 1 validator assertions.
- Produces: a one-slot-height frame, native-equivalent slot focus sizing, and a tooltip widget rendered above the trash root.

- [ ] **Step 1: Replace the oversized frame height and define the native highlight scale**

Change the constants near the top of `scripts/trash_slot_ui.lua` to:

```lua
local TRASH_FRAME_HEIGHT = NATIVE_SLOT_SIZE
local TRASH_SLOT_HIGHLIGHT_SCALE = 1.3
```

Keep `NATIVE_SLOT_SIZE = 68`, `NATIVE_SLOT_SCALE = 0.6`, and the existing frame width/inset constants unchanged.

- [ ] **Step 2: Match normal ItemSlot resting and focus sizes**

Immediately after the existing slot scale assignment in `InstallOnControls`, add:

```lua
controls.trashSlot.base_scale = NATIVE_SLOT_SCALE
controls.trashSlot.highlight_scale = NATIVE_SLOT_SCALE * TRASH_SLOT_HIGHLIGHT_SCALE
```

Leave `controls.trashSlot:SetScale(NATIVE_SLOT_SCALE)` in place. This makes the detached slot's effective resting scale `0.6` and focused scale `0.78`, matching an `ItemSlot` inside the native inventory bar's `0.6` parent.

- [ ] **Step 3: Put DST's existing tooltip above the custom root**

In `ShowTrashSlot`, keep the root front operation, then add:

```lua
controls.trashSlotRoot:MoveToFront()
if controls.hover ~= nil then
    controls.hover:MoveToFront()
end
RefreshItem(controls)
```

Do not add `SetHoverText`, custom text widgets, or a second tooltip. The native `controls.hover` remains responsible for item names, action strings, colors, and mouse conditions.

- [ ] **Step 4: Run the focused validators and verify green**

Run:

```powershell
powershell -NoProfile -File .\tests\validate_ui.ps1
powershell -NoProfile -File .\tests\validate_widget.ps1
```

Expected: both exit 0 and print `UI validation passed.` and `Widget validation passed.`.

- [ ] **Step 5: Commit the production implementation**

```powershell
git add scripts/trash_slot_ui.lua
git diff --cached --check
git commit -m "fix: match native trash slot sizing and tooltip layer"
```

### Task 3: Verify the complete source mod

**Files:**
- Verify: `scripts/trash_slot_ui.lua`, `scripts/widgets/trashslot.lua`, `tests/*.ps1`, `modinfo.lua`, `README.md`

**Interfaces:**
- Consumes: the committed sizing/layering implementation and existing server/RPC validators.
- Produces: fresh source validation evidence and a clean feature diff.

- [ ] **Step 1: Run the full source validator**

Run:

```powershell
powershell -NoProfile -File .\tests\validate_mod.ps1
```

Expected: exit code 0 with `Full Trash Slot validation passed.`.

- [ ] **Step 2: Check the feature diff for whitespace errors**

Run:

```powershell
git diff HEAD~2..HEAD --check
```

Expected: no output and exit code 0; the range contains the validator and production implementation commits for this update.

### Task 4: Deploy and verify the standalone Steam mod copy

**Files:**
- Source: `E:\CodingStuff\dst trash slot mod\`
- Deploy: `C:\Program Files (x86)\Steam\steamapps\common\Don't Starve Together\mods\dst trash slot mod\`

**Interfaces:**
- Consumes: the validated source mod and existing standalone install directory.
- Produces: an installed copy whose relevant Lua files match source and whose validator suite passes.

- [ ] **Step 1: Confirm the exact target folder**

Run:

```powershell
$target = "C:\Program Files (x86)\Steam\steamapps\common\Don't Starve Together\mods\dst trash slot mod"
if (-not (Test-Path -LiteralPath $target -PathType Container)) {
    throw "Missing installed Trash Slot mod folder: $target"
}
```

Expected: the target exists; do not copy into Quick Stack or the parent `mods` directory.

- [ ] **Step 2: Copy the source mod into the exact target**

Run from `E:\CodingStuff\dst trash slot mod`:

```powershell
$target = "C:\Program Files (x86)\Steam\steamapps\common\Don't Starve Together\mods\dst trash slot mod"
Copy-Item -Path '.\*' -Destination $target -Recurse -Force
```

- [ ] **Step 3: Compare the deployed Lua hashes**

Run:

```powershell
$sourceRoot = (Get-Location).Path
$target = "C:\Program Files (x86)\Steam\steamapps\common\Don't Starve Together\mods\dst trash slot mod"
foreach ($relativePath in @('scripts/trash_slot_ui.lua', 'scripts/widgets/trashslot.lua', 'modmain.lua')) {
    $sourceHash = (Get-FileHash -LiteralPath (Join-Path $sourceRoot $relativePath) -Algorithm SHA256).Hash
    $targetHash = (Get-FileHash -LiteralPath (Join-Path $target $relativePath) -Algorithm SHA256).Hash
    if ($sourceHash -ne $targetHash) {
        throw "Installed file differs from source: $relativePath"
    }
}
Write-Output 'Installed Lua hashes match source.'
```

Expected: exit code 0 and the matching-hashes message.

- [ ] **Step 4: Run the installed validator suite**

Run:

```powershell
$target = "C:\Program Files (x86)\Steam\steamapps\common\Don't Starve Together\mods\dst trash slot mod"
powershell -NoProfile -File "$target\tests\validate_mod.ps1"
```

Expected: exit code 0 with `Full Trash Slot validation passed.`.

- [ ] **Step 5: Record the repository state**

Run:

```powershell
git status --short --branch
```

Expected: the source worktree is clean, only local commits are ahead of `origin/main`, and no Quick Stack files are changed. A live DST visual check remains the final manual step.
