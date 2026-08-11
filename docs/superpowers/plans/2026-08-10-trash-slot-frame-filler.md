# Trash Slot Frame Filler Correction Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Give the native `ThreeSlice` frame a minimal filler segment so its one-slot height is actually applied.

**Architecture:** Preserve the current frame, slot, tooltip, and HUD structure. Add a four-unit logical filler allowance to the frame width expression; this makes DST's existing `ThreeSlice:Flow()` enter its height-scaling branch without changing the frame's visible proportions materially. Validate the exact expression before deployment.

**Tech Stack:** Don't Starve Together Lua `ThreeSlice`/HUD widgets, PowerShell static validators, Git, and Windows PowerShell deployment checks.

## Global Constraints

- `TRASH_FRAME_HEIGHT = NATIVE_SLOT_SIZE` remains unchanged.
- The native `inventory_corner.tex`/ `inventory_filler.tex` frame and non-clickable behavior remain unchanged.
- Slot scale, hover scale, tooltip layering, server behavior, HUD visibility, and Quick Stack behavior remain unchanged.
- No internal `ThreeSlice.root` manipulation or custom image asset is added.
- Only the standalone Trash Slot source and exact Steam install folder are updated; no GitHub push is performed.

---

### Task 1: Add a failing validator for the filler allowance

**Files:**
- Modify: `tests/validate_ui.ps1`
- Test: `scripts/trash_slot_ui.lua`

**Interfaces:**
- Consumes: the existing UI validator and current frame-width source expression.
- Produces: assertions that the frame has a positive filler allowance and no longer uses the exact two-cap width.

- [ ] **Step 1: Require the approved filler constants and expression**

Add these entries to the existing UI required-text array:

```powershell
'TRASH_FRAME_FILLER_ALLOWANCE',
'local TRASH_FRAME_FILLER_ALLOWANCE = 4',
'local TRASH_FRAME_WIDTH = NATIVE_SLOT_SIZE + TRASH_FRAME_SIDE_PADDING * 2 + TRASH_FRAME_FILLER_ALLOWANCE'
```

- [ ] **Step 2: Reject the zero-filler width expression**

Add this check after the required-text loop:

```powershell
if ($ui -match 'local TRASH_FRAME_WIDTH = NATIVE_SLOT_SIZE \\+ TRASH_FRAME_SIDE_PADDING \\* 2(?:\\r?\\n|$)') {
    throw 'UI integration must leave room for a ThreeSlice filler segment.'
}
```

- [ ] **Step 3: Run focused validators and observe red**

Run:

```powershell
powershell -NoProfile -File .\\tests\\validate_ui.ps1
powershell -NoProfile -File .\\tests\\validate_widget.ps1
```

Expected: `validate_ui.ps1` fails because the current source has no filler allowance and still uses the exact two-cap width; `validate_widget.ps1` passes. Correct the assertions if the UI validator passes before editing production Lua.

- [ ] **Step 4: Commit the failing validator**

```powershell
git add tests/validate_ui.ps1
git diff --cached --check
git commit -m "test: specify trash frame filler allowance"
```

### Task 2: Add the minimal native ThreeSlice filler allowance

**Files:**
- Modify: `scripts/trash_slot_ui.lua`
- Test: `tests/validate_ui.ps1`, `tests/validate_widget.ps1`

**Interfaces:**
- Consumes: the current `TRASH_FRAME_SIDE_PADDING`, `NATIVE_SLOT_SIZE`, and `ThreeSlice:Flow` call.
- Produces: a positive filler distance while preserving the existing height, slot, tooltip, and HUD behavior.

- [ ] **Step 1: Add the allowance constant and expand the width expression**

Replace:

```lua
local TRASH_FRAME_WIDTH = NATIVE_SLOT_SIZE + TRASH_FRAME_SIDE_PADDING * 2
```

with:

```lua
local TRASH_FRAME_FILLER_ALLOWANCE = 4
local TRASH_FRAME_WIDTH = NATIVE_SLOT_SIZE + TRASH_FRAME_SIDE_PADDING * 2 + TRASH_FRAME_FILLER_ALLOWANCE
```

Do not change `TRASH_FRAME_HEIGHT`, `TRASH_FRAME_SIDE_PADDING`, the frame scale, or slot coordinates.

- [ ] **Step 2: Run focused validators and verify green**

Run:

```powershell
powershell -NoProfile -File .\\tests\\validate_ui.ps1
powershell -NoProfile -File .\\tests\\validate_widget.ps1
```

Expected: both exit 0 and print their respective validation-passed messages.

- [ ] **Step 3: Commit the production change**

```powershell
git add scripts/trash_slot_ui.lua
git diff --cached --check
git commit -m "fix: force trash frame height scaling"
```

### Task 3: Verify and deploy the corrected mod

**Files:**
- Verify: `tests/*.ps1`, `scripts/trash_slot_ui.lua`, `scripts/widgets/trashslot.lua`
- Deploy: `C:\\Program Files (x86)\\Steam\\steamapps\\common\\Don't Starve Together\\mods\\dst trash slot mod\\`

**Interfaces:**
- Consumes: the committed source and exact installed Trash Slot directory.
- Produces: green source/installed validation and matching Lua hashes.

- [ ] **Step 1: Run the complete source validator and feature diff check**

Run:

```powershell
powershell -NoProfile -File .\\tests\\validate_mod.ps1
git diff HEAD~2..HEAD --check
```

Expected: the validator exits 0 with `Full Trash Slot validation passed.`; the diff check emits no output. The two commits in this correction are the validator and production commits.

- [ ] **Step 2: Confirm and update the exact installed folder**

Run:

```powershell
$target = "C:\\Program Files (x86)\\Steam\\steamapps\\common\\Don't Starve Together\\mods\\dst trash slot mod"
if (-not (Test-Path -LiteralPath $target -PathType Container)) {
    throw "Missing installed Trash Slot mod folder: $target"
}
Copy-Item -Path '.\\*' -Destination $target -Recurse -Force
```

Expected: the exact Trash Slot directory is updated; Quick Stack is not a copy target.

- [ ] **Step 3: Verify deployed hashes and installed validators**

Run:

```powershell
$sourceRoot = (Get-Location).Path
$target = "C:\\Program Files (x86)\\Steam\\steamapps\\common\\Don't Starve Together\\mods\\dst trash slot mod"
foreach ($relativePath in @('scripts/trash_slot_ui.lua', 'scripts/widgets/trashslot.lua', 'modmain.lua')) {
    $sourceHash = (Get-FileHash -LiteralPath (Join-Path $sourceRoot $relativePath) -Algorithm SHA256).Hash
    $targetHash = (Get-FileHash -LiteralPath (Join-Path $target $relativePath) -Algorithm SHA256).Hash
    if ($sourceHash -ne $targetHash) {
        throw "Installed file differs from source: $relativePath"
    }
}
Write-Output 'Installed Lua hashes match source.'
powershell -NoProfile -File "$target\\tests\\validate_mod.ps1"
```

Expected: matching hashes and `Full Trash Slot validation passed.`.

- [ ] **Step 4: Record final state**

Run:

```powershell
git status --short --branch
```

Expected: the source worktree is clean, with only local commits ahead of `origin/main`; live DST visual testing remains manual.
