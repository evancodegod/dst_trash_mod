# Trash Slot Compact Frame Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the tall side-rail surround with a compact four-sided native-asset frame around the trash slot.

**Architecture:** Keep the existing server/client state flow and `TrashSlotWidget`. Replace only the decorative `ThreeSlice` frame in `scripts/trash_slot_ui.lua` with a `TrashSlotFrame` widget containing four native HUD `Image` children. The slot and frame share one center coordinate, and the frame remains behind the slot while the existing hover widget is moved to the front.

**Tech Stack:** Don't Starve Together Lua `Widget`/`Image` widgets, native `images/hud.xml` textures, PowerShell static validators, Git, and Windows PowerShell deployment checks.

## Global Constraints

- `NATIVE_SLOT_SIZE = 68` and `NATIVE_SLOT_SCALE = 0.6` remain unchanged.
- The frame border is `TRASH_FRAME_BORDER = 12` and the outer logical frame size is `TRASH_FRAME_SIZE = NATIVE_SLOT_SIZE + TRASH_FRAME_BORDER * 2`.
- The frame uses only `inventory_corner.tex` and `inventory_filler.tex`; no custom image asset is added.
- The slot remains interactive, draggable, server-authoritative, permanently deleting replaced items, and clear-on-HUD-close.
- The frame remains bottom-left anchored, visible only with the inventory HUD, non-clickable, and behind the slot.
- Tooltip ordering remains in front of the trash UI, and Quick Stack files and behavior remain untouched.
- Only the standalone Trash Slot source and exact Steam install folder are updated; no GitHub push is performed.

---

### Task 1: Add a failing validator for the compact frame

**Files:**
- Modify: `tests/validate_ui.ps1`
- Test: `scripts/trash_slot_ui.lua`

**Interfaces:**
- Consumes: the existing UI validator and current `ThreeSlice` frame implementation.
- Produces: assertions for the four native image pieces, compact frame constants, centering, and old-frame removal.

- [ ] **Step 1: Require the compact frame construction**

Add these entries to the existing UI required-text array:

```powershell
'widgets/image',
'TrashSlotFrame',
'TRASH_FRAME_BORDER',
'local TRASH_FRAME_BORDER = 12',
'TRASH_FRAME_SIZE',
'local TRASH_FRAME_SIZE = NATIVE_SLOT_SIZE + TRASH_FRAME_BORDER * 2',
'local function CreateFramePiece',
'inventory_corner.tex',
'inventory_filler.tex',
'framePiece:SetClickable(false)',
'framePiece:ScaleToSize(TRASH_FRAME_BORDER, TRASH_FRAME_SIZE)',
'framePiece:SetRotation(90)',
'frame:SetClickable(false)',
'frame:SetPosition(TRASH_FRAME_SIZE * 0.5, TRASH_FRAME_SIZE * 0.5, 0)',
'controls.trashSlot:SetPosition(TRASH_FRAME_SIZE * 0.5, TRASH_FRAME_SIZE * 0.5, 0)'
```

- [ ] **Step 2: Reject the side-rail implementation and stale constants**

Add these checks after the required-text loop:

```powershell
if ($ui -match 'widgets/threeslice|ThreeSlice\(') {
    throw 'UI integration must use a compact four-piece frame instead of ThreeSlice.'
}
if ($ui -match 'TRASH_FRAME_SIDE_PADDING|TRASH_FRAME_FILLER_ALLOWANCE|TRASH_FRAME_WIDTH|TRASH_FRAME_HEIGHT') {
    throw 'UI integration must not retain the old side-rail frame dimensions.'
}
```

- [ ] **Step 3: Run the focused validator and observe red**

Run:

```powershell
powershell -NoProfile -File .\tests\validate_ui.ps1
```

Expected: `validate_ui.ps1` fails because the current source still imports and constructs `ThreeSlice`, and it does not define the compact frame pieces. Correct the assertions if it passes before production Lua is edited.

- [ ] **Step 4: Commit the failing validator**

```powershell
git add tests/validate_ui.ps1
git diff --cached --check
git commit -m "test: specify compact trash frame"
```

### Task 2: Build the compact native frame

**Files:**
- Modify: `scripts/trash_slot_ui.lua`
- Test: `tests/validate_ui.ps1`, `tests/validate_widget.ps1`

**Interfaces:**
- Consumes: `Widget`, `TrashSlotWidget`, the existing controls lifecycle, and native HUD atlas pieces.
- Produces: `CreateFramePiece(parent, texture, rotation, mirror)` and a centered non-clickable `TrashSlotFrame` used by `controls.trashSlotFrame`.

- [ ] **Step 1: Add the minimal native image implementation**

Replace the `ThreeSlice` import and frame constants with:

```lua
local Image = require "widgets/image"
local TrashSlotWidget = require "widgets/trashslot"

local NATIVE_SLOT_SIZE = 68
local NATIVE_SLOT_SCALE = 0.6
local TRASH_FRAME_BORDER = 12
local TRASH_FRAME_SIZE = NATIVE_SLOT_SIZE + TRASH_FRAME_BORDER * 2
```

Add this helper before `InstallOnControls`:

```lua
local function CreateFramePiece(parent, texture, rotation, mirror)
    local framePiece = parent:AddChild(Image("images/hud.xml", texture))
    framePiece:SetClickable(false)
    framePiece:SetRotation(rotation or 0)
    framePiece:ScaleToSize(TRASH_FRAME_BORDER, TRASH_FRAME_SIZE)
    if mirror then
        framePiece:SetScale(-1, 1, 1)
    end
    return framePiece
end
```

Construct the four pieces inside a `Widget("TrashSlotFrame")`, position them at the four border centers, and keep the frame at `NATIVE_SLOT_SCALE`. Put the frame behind the slot and center both at `TRASH_FRAME_SIZE * 0.5`.

- [ ] **Step 2: Run focused validators and verify green**

Run:

```powershell
powershell -NoProfile -File .\tests\validate_ui.ps1
powershell -NoProfile -File .\tests\validate_widget.ps1
```

Expected: both exit 0 and print their validation-passed messages. If the UI validator fails, fix the source/test contract rather than weakening the assertions.

- [ ] **Step 3: Commit the production change**

```powershell
git add scripts/trash_slot_ui.lua
git diff --cached --check
git commit -m "fix: use compact native trash frame"
```

### Task 3: Verify and deploy the corrected mod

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
git diff HEAD~2..HEAD --check
```

Expected: the validator exits 0 with `Full Trash Slot validation passed.` and the diff check emits no output.

- [ ] **Step 2: Confirm and update the exact installed folder**

Run:

```powershell
$sourceRoot = (Get-Location).Path
$target = "C:\Program Files (x86)\Steam\steamapps\common\Don't Starve Together\mods\dst trash slot mod"
if (-not (Test-Path -LiteralPath $target -PathType Container)) {
    throw "Missing installed Trash Slot mod folder: $target"
}
Copy-Item -Path (Join-Path $sourceRoot '*') -Destination $target -Recurse -Force
```

Expected: only the standalone Trash Slot directory is updated; Quick Stack is not a copy target.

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

Expected: the source worktree is clean, with local commits ahead of `origin/main`; live DST visual testing remains manual.
