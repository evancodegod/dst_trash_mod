# Trash Slot UI Tweaks Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make the detached Trash Slot flush with the bottom-left game-window corner, match vanilla inventory-slot size, remove its hover tooltip, and copy the verified result into the user's DST mods folder for testing.

**Architecture:** Keep the existing detached `Widget` attached to `widgets/controls`, with the root anchored left/bottom and scaled by the HUD scale. Match the vanilla inventory bar's `68` design-unit slot and `0.6` base scale by scaling the child widget and positioning its center at half of the scaled edge length. Remove only the custom hover-text call; server state, RPCs, and HUD lifecycle remain unchanged.

**Tech Stack:** DST Lua UI widgets, PowerShell static validators, Git, Windows filesystem copy.

## Global Constraints

- The trash slot remains detached from the vanilla inventory bar.
- The trash slot remains server-authoritative and visible only while the inventory HUD is open.
- The existing item placement, retrieval, replacement deletion, and close-clearing behavior must not change.
- Native DST textures remain in use; no new image assets are added.
- The exact test deployment target is `C:\Program Files (x86)\Steam\steamapps\common\Don't Starve Together\mods\dst trash slot mod`.

---

### Task 1: Add failing UI regression checks

**Files:**
- Modify: `tests/validate_ui.ps1`
- Modify: `tests/validate_widget.ps1`

**Interfaces:**
- Consumes: the current `scripts/trash_slot_ui.lua` and `scripts/widgets/trashslot.lua` source text.
- Produces: static checks that fail on the current full-size, inset, tooltip-enabled implementation and pass only after the approved UI changes.

- [ ] **Step 1: Require the native scale and centered corner placement in the UI validator**

Add these required strings to the UI validator's required-text list:

```powershell
'NATIVE_SLOT_SIZE',
'NATIVE_SLOT_SCALE',
'slot_edge',
'SetScale(NATIVE_SLOT_SCALE)',
'SetPosition(slot_edge * 0.5, slot_edge * 0.5, 0)'
```

Also reject the old inset placement:

```powershell
if ($ui -match 'SetPosition\(56, 58, 0\)') {
    throw 'UI integration must position the slot from the scaled native slot edge.'
}
```

- [ ] **Step 2: Require the tooltip removal in the widget validator**

Add this assertion after the existing native-texture checks:

```powershell
if ($widget -match 'SetHoverText') {
    throw 'The trash slot must not create hover text.'
}
```

- [ ] **Step 3: Run the focused validators and verify the expected red state**

Run:

```powershell
powershell -NoProfile -File .\tests\validate_ui.ps1
powershell -NoProfile -File .\tests\validate_widget.ps1
```

Expected: both commands fail because the current source lacks the new placement/scale markers and still contains `SetHoverText`.

- [ ] **Step 4: Commit the failing regression checks**

```powershell
git add tests/validate_ui.ps1 tests/validate_widget.ps1
git commit -m "test: specify trash slot UI alignment"
```

### Task 2: Implement native-size corner placement and remove tooltip

**Files:**
- Modify: `scripts/trash_slot_ui.lua`
- Modify: `scripts/widgets/trashslot.lua`

**Interfaces:**
- Consumes: the validator contract from Task 1 and the existing `TrashSlotWidget` constructor.
- Produces: the same `TrashSlotUI.Install` and widget input APIs with only visual placement, scale, and hover behavior changed.

- [ ] **Step 1: Add the native slot constants and apply them to the detached widget**

Near the top of `scripts/trash_slot_ui.lua`, add:

```lua
local NATIVE_SLOT_SIZE = 68
local NATIVE_SLOT_SCALE = 0.6
```

Replace the current arbitrary placement:

```lua
controls.trashSlot:SetPosition(56, 58, 0)
```

with:

```lua
local slot_edge = NATIVE_SLOT_SIZE * NATIVE_SLOT_SCALE
controls.trashSlot:SetScale(NATIVE_SLOT_SCALE)
controls.trashSlot:SetPosition(slot_edge * 0.5, slot_edge * 0.5, 0)
```

Keep the root's existing `SetHAnchor`, `SetVAnchor`, proportional scale, max-upscale, and HUD-size refresh code unchanged.

- [ ] **Step 2: Remove the custom hover text**

Delete this constructor line from `scripts/widgets/trashslot.lua`:

```lua
self:SetHoverText("Trash Slot\nReplacing or closing the inventory destroys the item.")
```

Do not add replacement hover text.

- [ ] **Step 3: Run the focused validators and verify the green state**

Run:

```powershell
powershell -NoProfile -File .\tests\validate_ui.ps1
powershell -NoProfile -File .\tests\validate_widget.ps1
```

Expected: both commands exit successfully and report their validation passed messages.

- [ ] **Step 4: Commit the UI implementation**

```powershell
git add scripts/trash_slot_ui.lua scripts/widgets/trashslot.lua
git commit -m "fix: match native trash slot HUD placement"
```

### Task 3: Run full source verification

**Files:**
- Test: `tests/validate_mod.ps1`
- Test: `git diff --check`

**Interfaces:**
- Consumes: the committed UI implementation from Task 2.
- Produces: fresh evidence that the complete Trash Slot static suite still passes and no whitespace errors were introduced.

- [ ] **Step 1: Run the complete Trash Slot validator**

Run:

```powershell
powershell -NoProfile -File .\tests\validate_mod.ps1
```

Expected: scaffold, server, RPC, widget, UI, and aggregate validation all pass.

- [ ] **Step 2: Check the final diff for whitespace errors**

Run:

```powershell
git diff HEAD~2..HEAD --check
```

Expected: no output and exit code `0`.

- [ ] **Step 3: Verify only the approved files changed**

Run:

```powershell
git diff --name-only HEAD~2..HEAD
```

Expected: the two validator files and two UI source files from Tasks 1 and 2.

### Task 4: Deploy the verified source into the DST test folder

**Files:**
- Update: `C:\Program Files (x86)\Steam\steamapps\common\Don't Starve Together\mods\dst trash slot mod\`

**Interfaces:**
- Consumes: the validated repository at `E:\CodingStuff\dst trash slot mod`.
- Produces: an installed mod folder containing the same source files as the repository, ready for manual DST testing.

- [ ] **Step 1: Confirm the exact deployment target exists**

Run:

```powershell
$target = "C:\Program Files (x86)\Steam\steamapps\common\Don't Starve Together\mods\dst trash slot mod"
if (-not (Test-Path -LiteralPath $target -PathType Container)) {
    throw "Deployment target is missing: $target"
}
```

- [ ] **Step 2: Copy the verified repository files without copying Git metadata**

Run from the repository root:

```powershell
$source = "E:\CodingStuff\dst trash slot mod"
$target = "C:\Program Files (x86)\Steam\steamapps\common\Don't Starve Together\mods\dst trash slot mod"
Copy-Item -Path "$source\*" -Destination $target -Recurse -Force
```

- [ ] **Step 3: Verify the deployed Lua files match the repository**

Run:

```powershell
$source = "E:\CodingStuff\dst trash slot mod"
$target = "C:\Program Files (x86)\Steam\steamapps\common\Don't Starve Together\mods\dst trash slot mod"
foreach ($relative in @("scripts\trash_slot_ui.lua", "scripts\widgets\trashslot.lua", "modmain.lua")) {
    $sourceHash = (Get-FileHash (Join-Path $source $relative)).Hash
    $targetHash = (Get-FileHash (Join-Path $target $relative)).Hash
    if ($sourceHash -ne $targetHash) {
        throw "Deployed file does not match source: $relative"
    }
}
```

Expected: no output and exit code `0`.
