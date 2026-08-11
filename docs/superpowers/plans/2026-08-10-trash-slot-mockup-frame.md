# Trash Slot Mockup Frame Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the disconnected rotated wood strips with a compact native inventory-bar shell behind the unchanged trash slot.

**Architecture:** Keep `TrashSlotWidget` and all server/client behavior unchanged. In `scripts/trash_slot_ui.lua`, make `TrashSlotFrame` a decorative widget containing one native `inventory_bg.tex` image scaled to a compact rectangle; keep the interactive native slot as a separate sibling above it. Update only the UI validator, then deploy the standalone mod folder after source and installed validation pass.

**Tech Stack:** Don't Starve Together Lua `Widget`/`Image` widgets, native `images/hud.xml` textures, PowerShell static validators, Git, and Windows PowerShell deployment checks.

## Global Constraints

- The normal bright slot remains `inv_slot.tex` at `NATIVE_SLOT_SIZE = 68` and `NATIVE_SLOT_SCALE = 0.6`.
- The native shell uses `inventory_bg.tex` and explicit logical dimensions `TRASH_FRAME_WIDTH = 128` and `TRASH_FRAME_HEIGHT = 108`.
- The shell is decorative, non-clickable, behind the slot, and centered on the same logical point as the slot.
- Item tile rendering, drag-out behavior, hover enlargement, tooltip ordering, HUD-open visibility, and HUD-close clearing remain unchanged.
- No custom raster asset, server/RPC/replica change, vanilla inventory-layout change, or Quick Stack change is included.
- Only `E:\CodingStuff\dst trash slot mod` and `C:\Program Files (x86)\Steam\steamapps\common\Don't Starve Together\mods\dst trash slot mod` are in scope.

---

### Task 1: Specify the native shell in the UI validator

**Files:**
- Modify: `tests/validate_ui.ps1`
- Test: `scripts/trash_slot_ui.lua`

**Interfaces:**
- Consumes: the existing UI validator and the current rotated four-piece frame source.
- Produces: assertions for the native background shell, explicit dimensions, centering, layering, and removal of the old strip construction.

- [ ] **Step 1: Require the approved shell construction**

Replace the old frame-specific required strings with:

```powershell
'inventory_bg.tex',
'local TRASH_FRAME_WIDTH = 128',
'local TRASH_FRAME_HEIGHT = 108',
'local frame = root:AddChild(Widget("TrashSlotFrame"))',
'local frameBackground = frame:AddChild(Image("images/hud.xml", "inventory_bg.tex"))',
'frameBackground:ScaleToSize(TRASH_FRAME_WIDTH, TRASH_FRAME_HEIGHT)',
'frameBackground:SetClickable(false)',
'frameBackground:SetPosition(0, 0, 0)',
'frame:SetScale(NATIVE_SLOT_SCALE)',
'frame:SetPosition(TRASH_FRAME_WIDTH * 0.5, TRASH_FRAME_HEIGHT * 0.5, 0)',
'controls.trashSlot:SetPosition(TRASH_FRAME_WIDTH * 0.5, TRASH_FRAME_HEIGHT * 0.5, 0)'
```

Keep the existing lifecycle, hover, anchoring, native slot scale, and `controls.trashSlotFrame` assertions.

- [ ] **Step 2: Reject the old rotated-strip frame**

Add these checks after the required-text loop:

```powershell
if ($ui -match 'inventory_corner\.tex|inventory_filler\.tex|CreateFramePiece|framePiece:|TRASH_FRAME_BORDER|TRASH_FRAME_SIZE|GetLooseScale|SetRotation') {
    throw 'UI integration must use one native inventory-bar shell instead of rotated frame strips.'
}
```

- [ ] **Step 3: Run the focused validator and observe red**

Run:

```powershell
powershell -NoProfile -File .\tests\validate_ui.ps1
```

Expected: the validator fails because the current source still uses `inventory_corner.tex`, `inventory_filler.tex`, and the old frame constants. Correct the assertions if it passes before production Lua is edited.

- [ ] **Step 4: Commit the failing validator**

```powershell
git add tests/validate_ui.ps1
git diff --cached --check
git commit -m "test: specify mockup-style native frame"
```

### Task 2: Replace the frame with the native inventory shell

**Files:**
- Modify: `scripts/trash_slot_ui.lua`
- Test: `tests/validate_ui.ps1`, `tests/validate_widget.ps1`

**Interfaces:**
- Consumes: `Widget`, `Image`, `TrashSlotWidget`, and the existing controls lifecycle.
- Produces: a non-clickable `controls.trashSlotFrame` containing the native shell, with the interactive slot centered above it.

- [ ] **Step 1: Replace the old constants and frame children**

Replace the old border/size constants with:

```lua
local TRASH_FRAME_WIDTH = 128
local TRASH_FRAME_HEIGHT = 108
```

Replace the current `frame_half`, `border_half`, `CreateFramePiece`, and four-piece construction with:

```lua
local frame = root:AddChild(Widget("TrashSlotFrame"))
local frameBackground = frame:AddChild(Image("images/hud.xml", "inventory_bg.tex"))
frameBackground:ScaleToSize(TRASH_FRAME_WIDTH, TRASH_FRAME_HEIGHT)
frameBackground:SetClickable(false)
frameBackground:SetPosition(0, 0, 0)
frame:SetScale(NATIVE_SLOT_SCALE)
frame:SetPosition(TRASH_FRAME_WIDTH * 0.5, TRASH_FRAME_HEIGHT * 0.5, 0)
frame:SetClickable(false)
frame:MoveToBack()
controls.trashSlotFrame = frame
```

Keep the slot construction and change only its center coordinate to:

```lua
controls.trashSlot:SetPosition(TRASH_FRAME_WIDTH * 0.5, TRASH_FRAME_HEIGHT * 0.5, 0)
```

Do not change `TrashSlotWidget`, `ShowTrashSlot`, `HideTrashSlot`, the root anchor/inset, or the hover-front ordering.

- [ ] **Step 2: Run focused validators and verify green**

Run:

```powershell
powershell -NoProfile -File .\tests\validate_ui.ps1
powershell -NoProfile -File .\tests\validate_widget.ps1
```

Expected: both exit 0 and print their validation-passed messages.

- [ ] **Step 3: Commit the production change**

```powershell
git add scripts/trash_slot_ui.lua
git diff --cached --check
git commit -m "fix: use native inventory shell for trash frame"
```

### Task 3: Verify and deploy the mockup frame

**Files:**
- Verify: `tests/*.ps1`, `scripts/trash_slot_ui.lua`, `scripts/widgets/trashslot.lua`, `modmain.lua`
- Deploy: `C:\Program Files (x86)\Steam\steamapps\common\Don't Starve Together\mods\dst trash slot mod\`

**Interfaces:**
- Consumes: the committed source and exact installed Trash Slot directory.
- Produces: green source/installed validation and matching Lua hashes without touching Quick Stack.

- [ ] **Step 1: Run the complete source validator**

Run:

```powershell
powershell -NoProfile -File .\tests\validate_mod.ps1
```

Expected: `Full Trash Slot validation passed.`.

- [ ] **Step 2: Update only the standalone installed mod**

Run:

```powershell
$sourceRoot = (Get-Location).Path
$target = "C:\Program Files (x86)\Steam\steamapps\common\Don't Starve Together\mods\dst trash slot mod"
$quickStack = "C:\Program Files (x86)\Steam\steamapps\common\Don't Starve Together\mods\quick_stack_dev"
if (-not (Test-Path -LiteralPath $target -PathType Container)) {
    throw "Missing installed Trash Slot mod folder: $target"
}
if (-not (Test-Path -LiteralPath $quickStack -PathType Container)) {
    throw "Quick Stack folder not found for isolation check: $quickStack"
}
Copy-Item -Path (Join-Path $sourceRoot '*') -Destination $target -Recurse -Force
```

Expected: the standalone Trash Slot folder is updated and the Quick Stack folder is not a copy target.

- [ ] **Step 3: Verify deployed hashes and installed validators**

Run:

```powershell
foreach ($relativePath in @('scripts/trash_slot_ui.lua', 'scripts/widgets/trashslot.lua', 'modmain.lua')) {
    $sourceHash = (Get-FileHash -LiteralPath (Join-Path $sourceRoot $relativePath) -Algorithm SHA256).Hash
    $targetHash = (Get-FileHash -LiteralPath (Join-Path $target $relativePath) -Algorithm SHA256).Hash
    if ($sourceHash -ne $targetHash) {
        throw "Installed file differs from source: $relativePath"
    }
}
Write-Output 'Installed Lua hashes match source.'
powershell -NoProfile -File (Join-Path $target 'tests\validate_mod.ps1')
```

Expected: matching hashes and `Full Trash Slot validation passed.`.

- [ ] **Step 4: Record final state**

Run:

```powershell
git status --short --branch
```

Expected: the source worktree is clean; live DST visual testing remains manual against the user's mockup.
