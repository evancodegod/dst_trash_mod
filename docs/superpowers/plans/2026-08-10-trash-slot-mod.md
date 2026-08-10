# Trash Slot Mod Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a separate server-required DST mod that gives each player a native-looking trash slot at the bottom-left of the screen while the inventory HUD is open.

**Architecture:** Keep Quick Stack untouched and place the complete new mod under `trash_slot/`. A server-side `trash_slot` component owns one parked item per player and exposes a replicated entity reference through `trash_slot_replica.lua`; a server module validates place, retrieve, and clear requests. A client-only HUD module adds a detached `ItemSlot`-derived widget to a screen-anchored root and reuses DST's active-item cursor interaction.

**Tech Stack:** Don't Starve Together Lua mod API 10, DST `ItemSlot`/`ItemTile` widgets, `AddReplicableComponent`, `AddModRPCHandler`, `SendModRPCToServer`, PowerShell static validators.

## Global Constraints

- The existing Quick Stack mod at the repository root remains unchanged.
- The new mod root is `trash_slot/`; its Lua, tests, README, and docs stay inside that folder.
- The mod uses `client_only_mod = false` and `all_clients_require_mod = true`.
- Every item type is accepted, including non-stackable items and full stacks.
- The slot is visible only while the inventory HUD is open and is detached from the centered inventory bar.
- Replacing an occupied slot permanently deletes the old item after the incoming item has been safely removed from the player's inventory.
- Retrieving an item must not drop or destroy it when the inventory cannot accept it.
- Closing the inventory HUD permanently deletes the stored item on the server.
- No new raster asset is required; use DST's native `images/hud.xml` / `inv_slot.tex` slot frame and `ItemTile` rendering.
- Static validators must be written and observed failing before their production files are created.

---

### Task 1: Create the isolated mod scaffold

**Files:**
- Create: `trash_slot/modinfo.lua`
- Create: `trash_slot/README.md`
- Create: `trash_slot/tests/validate_scaffold.ps1`

**Interfaces:**
- Produces a mod root named `trash_slot` with DST API 10 metadata.
- Produces a repeatable scaffold validator invoked from the repository root with `pwsh -NoProfile -File .\trash_slot\tests\validate_scaffold.ps1`.

- [ ] **Step 1: Write the failing scaffold validator**

Create `trash_slot/tests/validate_scaffold.ps1` with:

```powershell
$modRoot = Split-Path -Parent $PSScriptRoot
$requiredFiles = @('modinfo.lua', 'README.md')
foreach ($relativePath in $requiredFiles) {
    $path = Join-Path $modRoot $relativePath
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
        throw "Missing required file: $relativePath"
    }
}

$modInfo = Get-Content -Raw (Join-Path $modRoot 'modinfo.lua')
foreach ($requiredLine in @(
    'api_version = 10',
    'dst_compatible = true',
    'client_only_mod = false',
    'all_clients_require_mod = true',
    'modid = "trash_slot"'
)) {
    if ($modInfo -notmatch [regex]::Escape($requiredLine)) {
        throw "modinfo.lua is missing: $requiredLine"
    }
}

$readme = Get-Content -Raw (Join-Path $modRoot 'README.md')
foreach ($requiredText in @('Trash Slot', 'bottom-left', 'server')) {
    if ($readme -notmatch [regex]::Escape($requiredText)) {
        throw "README.md is missing: $requiredText"
    }
}

Write-Output 'Trash Slot scaffold validation passed.'
```

- [ ] **Step 2: Run the validator and verify the expected failure**

Run:

```powershell
pwsh -NoProfile -File .\trash_slot\tests\validate_scaffold.ps1
```

Expected: FAIL because the new mod files do not exist yet.

- [ ] **Step 3: Add the minimal mod metadata and README**

Create `trash_slot/modinfo.lua`:

```lua
name = "Trash Slot"
description = "Adds a server-authoritative trash slot to the bottom-left of the inventory HUD."
author = "Evan"
version = "0.1.0"

modid = "trash_slot"

api_version = 10
dst_compatible = true
client_only_mod = false
all_clients_require_mod = true

server_filter_tags = { "trashslot" }
```

Create `trash_slot/README.md` with the mod purpose, the `mods/trash_slot` installation path, the all-clients requirement, the replacement/close deletion rules, and a manual checklist covering insertion, retrieval, replacement, HUD close, full inventory, HUD scale, and multiplayer.

- [ ] **Step 4: Run the scaffold validator and verify it passes**

Run the same command. Expected: `Trash Slot scaffold validation passed.`

- [ ] **Step 5: Commit the scaffold**

```powershell
git add -- trash_slot/modinfo.lua trash_slot/README.md trash_slot/tests/validate_scaffold.ps1
git commit -m "feat: scaffold trash slot mod"
```

### Task 2: Implement the server-owned trash state and item transactions

**Files:**
- Create: `trash_slot/scripts/components/trash_slot.lua`
- Create: `trash_slot/scripts/components/trash_slot_replica.lua`
- Create: `trash_slot/scripts/trash_slot_server.lua`
- Create: `trash_slot/tests/validate_server.ps1`

**Interfaces:**
- `player.components.trash_slot:GetItem()` returns the server-owned parked entity or nil.
- `player.components.trash_slot:SetItem(item)` publishes the server state through `player.replica.trash_slot`.
- `TrashSlotServer.TryPlace(player, item)` returns `true` only after safely parking the incoming item and deleting the previous item.
- `TrashSlotServer.TryTake(player)` returns `true` only after moving the stored item to the player's active inventory cursor; otherwise the stored item remains.
- `TrashSlotServer.Clear(player)` permanently deletes the stored item and publishes an empty slot.

- [ ] **Step 1: Write the failing server validator**

Create `trash_slot/tests/validate_server.ps1`:

```powershell
$modRoot = Split-Path -Parent $PSScriptRoot
$serverPath = Join-Path $modRoot 'scripts/trash_slot_server.lua'
$componentPath = Join-Path $modRoot 'scripts/components/trash_slot.lua'
$replicaPath = Join-Path $modRoot 'scripts/components/trash_slot_replica.lua'
foreach ($path in @($serverPath, $componentPath, $replicaPath)) {
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
        throw "Missing server state file: $path"
    }
}

$server = Get-Content -Raw $serverPath
$component = Get-Content -Raw $componentPath
$replica = Get-Content -Raw $replicaPath

foreach ($requiredText in @('TryPlace', 'TryTake', 'Clear', 'IsHolding', 'RemoveItem', 'CanAcceptCount', 'GiveActiveItem')) {
    if (($server + $component) -notmatch [regex]::Escape($requiredText)) {
        throw "Server state is missing: $requiredText"
    }
}
if ($component -notmatch 'AddReplicableComponent|net_entity|SetItem') {
    throw 'Trash component must publish a replicated item reference.'
}
if ($replica -notmatch 'net_entity|GetItem|SetItem') {
    throw 'Trash replica must expose the replicated item reference.'
}
if ($server -match 'DropItem|DropActiveItem') {
    throw 'Trash transactions must never drop items.'
}
if ($server -notmatch 'item:Remove\(\)') {
    throw 'Server deletion must call item:Remove().' 
}

Write-Output 'Server validation passed.'
```

- [ ] **Step 2: Run the validator and verify the expected failure**

Run:

```powershell
pwsh -NoProfile -File .\trash_slot\tests\validate_server.ps1
```

Expected: FAIL because the server files do not exist yet.

- [ ] **Step 3: Implement the replicable player component**

Create `trash_slot/scripts/components/trash_slot_replica.lua` with a `net_entity(inst.GUID, "trash_slot.item", "trash_slot_item_dirty")`, `GetItem()` returning the net entity value, and `SetItem(item)` setting the net entity. Create `trash_slot/scripts/components/trash_slot.lua` with a server-side `item` field, `GetItem()`, `SetItem(item)` that calls `self.inst.replica.trash_slot:SetItem(item)`, `Clear()` that deletes a valid stored item and clears the replica, and `OnRemoveFromEntity()` cleanup. Do not add save data; this slot is intentionally non-persistent.

- [ ] **Step 4: Implement safe parking and replacement**

In `trash_slot/scripts/trash_slot_server.lua`, implement:

```lua
local function IsOwnedInventoryItem(player, item)
    return player ~= nil
        and item ~= nil
        and item:IsValid()
        and item.components ~= nil
        and item.components.inventoryitem ~= nil
        and player.components ~= nil
        and player.components.inventory ~= nil
        and player.components.inventory:IsHolding(item, true)
end

local function ParkItem(player, item)
    local inventory = player.components.inventory
    if not IsOwnedInventoryItem(player, item) then
        return false
    end

    local removed = inventory:RemoveItem(item, true, true)
    if removed ~= item or not item:IsValid() then
        return false
    end

    item.components.inventoryitem:OnPutInInventory(player)
    return true
end
```

`TryPlace` must validate the player and incoming item, park the incoming item, clear and permanently remove the previous stored item, then publish the incoming item. If parking fails, it must leave the previous stored item unchanged.

- [ ] **Step 5: Implement safe retrieval and clear**

`TryTake` must calculate the full stored stack size (`item.components.stackable:StackSize()` or `1`), require `inventory:CanAcceptCount(item, count) >= count`, clear the component, then call `inventory:GiveActiveItem(item)`. If capacity is insufficient, return `false` without changing the component.

`Clear` must call the component clear path and permanently remove the stored entity. It must be idempotent for nil or invalid items.

- [ ] **Step 6: Run the validator and verify it passes**

Run the same validator. Expected: `Server validation passed.`

- [ ] **Step 7: Commit the server transaction layer**

```powershell
git add -- trash_slot/scripts/components/trash_slot.lua trash_slot/scripts/components/trash_slot_replica.lua trash_slot/scripts/trash_slot_server.lua trash_slot/tests/validate_server.ps1
git commit -m "feat: add server-authoritative trash transactions"
```

### Task 3: Register RPCs and connect the client request helper

**Files:**
- Create: `trash_slot/scripts/trash_slot_client.lua`
- Create: `trash_slot/modmain.lua`
- Create: `trash_slot/tests/validate_rpc.ps1`

**Interfaces:**
- `TrashSlotClient.Place(item)`, `TrashSlotClient.Take()`, and `TrashSlotClient.Clear()` send client-to-server requests in the `trash_slot` RPC namespace.
- `modmain.lua` registers `PLACE`, `TAKE`, and `CLEAR` and calls the server module.
- `modmain.lua` registers `AddReplicableComponent("trash_slot")` and adds the server component to each player on the master simulation.

- [ ] **Step 1: Write the failing RPC validator**

Create `trash_slot/tests/validate_rpc.ps1`:

```powershell
$modRoot = Split-Path -Parent $PSScriptRoot
$mainPath = Join-Path $modRoot 'modmain.lua'
$clientPath = Join-Path $modRoot 'scripts/trash_slot_client.lua'
foreach ($path in @($mainPath, $clientPath)) {
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
        throw "Missing RPC file: $path"
    }
}

$main = Get-Content -Raw $mainPath
$client = Get-Content -Raw $clientPath
foreach ($requiredText in @('AddReplicableComponent', 'AddPlayerPostInit', 'AddModRPCHandler', 'PLACE', 'TAKE', 'CLEAR', 'TryPlace', 'TryTake')) {
    if ($main -notmatch [regex]::Escape($requiredText)) {
        throw "modmain.lua is missing: $requiredText"
    }
}
if ($client -notmatch 'SendModRPCToServer' -or $client -notmatch 'GetModRPC') {
    throw 'Client helper must send the trash slot RPCs.'
}
if ($main -match 'require\s*\(\s*["'']scripts/') {
    throw 'Local mod modules must be loaded with GLOBAL.require from the mod scripts environment.'
}
if ($main -notmatch 'local\s+require\s*=\s*GLOBAL\.require') {
    throw 'modmain.lua must define local require = GLOBAL.require.'
}

Write-Output 'RPC validation passed.'
```

- [ ] **Step 2: Run the validator and verify the expected failure**

Run:

```powershell
pwsh -NoProfile -File .\trash_slot\tests\validate_rpc.ps1
```

Expected: FAIL because `modmain.lua` and the client helper do not exist yet.

- [ ] **Step 3: Implement the injected client helper**

Create `trash_slot/scripts/trash_slot_client.lua` as a factory receiving `getModRPC` and `sendModRPCToServer`. Each method must validate an item reference before `PLACE`, and `TAKE`/`CLEAR` must send only their RPC id. Return the methods as a table for the UI layer.

- [ ] **Step 4: Register the server boundary**

Create `trash_slot/modmain.lua` with:

```lua
local GLOBAL = GLOBAL
local MODNAME = "trash_slot"
local require = GLOBAL.require

AddReplicableComponent("trash_slot")

AddPlayerPostInit(function(inst)
    if GLOBAL.TheWorld.ismastersim and inst.components.trash_slot == nil then
        inst:AddComponent("trash_slot")
    end
end)
```

Require `trash_slot_server` and register `PLACE`, `TAKE`, and `CLEAR` handlers. On non-dedicated clients, inject `GetModRPC` and `SendModRPCToServer` into the client factory and pass the resulting client to `TrashSlotUI.Install` after Task 5 adds that module.

- [ ] **Step 5: Run the validator and verify it passes**

Run the same validator. Expected: `RPC validation passed.`

- [ ] **Step 6: Commit the RPC boundary**

```powershell
git add -- trash_slot/modmain.lua trash_slot/scripts/trash_slot_client.lua trash_slot/tests/validate_rpc.ps1
git commit -m "feat: add trash slot RPC boundary"
```

### Task 4: Build the native-looking trash slot widget

**Files:**
- Create: `trash_slot/scripts/widgets/trashslot.lua`
- Create: `trash_slot/tests/validate_widget.ps1`

**Interfaces:**
- `TrashSlot(owner, onPlace, onTake)` creates one native-looking slot.
- `TrashSlot:SetItem(item)` replaces the displayed `ItemTile`.
- `TrashSlot:ClearItem()` removes the displayed tile.
- `TrashSlot:OnControl(control, down)` places the active item or requests retrieval.

- [ ] **Step 1: Write the failing widget validator**

Create `trash_slot/tests/validate_widget.ps1`:

```powershell
$modRoot = Split-Path -Parent $PSScriptRoot
$widgetPath = Join-Path $modRoot 'scripts/widgets/trashslot.lua'
if (-not (Test-Path -LiteralPath $widgetPath -PathType Leaf)) {
    throw 'Missing scripts/widgets/trashslot.lua'
}

$widget = Get-Content -Raw $widgetPath
foreach ($requiredText in @('ItemSlot', 'ItemTile', 'inv_slot.tex', 'SetItem', 'ClearItem', 'OnControl', 'GetActiveItem')) {
    if ($widget -notmatch [regex]::Escape($requiredText)) {
        throw "Trash slot widget is missing: $requiredText"
    }
}
if ($widget -match 'images/.*trash|Asset\(') {
    throw 'The widget must reuse native DST textures instead of adding a custom image asset.'
}

Write-Output 'Widget validation passed.'
```

- [ ] **Step 2: Run the validator and verify the expected failure**

Run:

```powershell
pwsh -NoProfile -File .\trash_slot\tests\validate_widget.ps1
```

Expected: FAIL because the widget does not exist yet.

- [ ] **Step 3: Implement the widget using DST's active-item cursor**

Subclass `ItemSlot` with `ItemSlot._ctor(self, "images/hud.xml", "inv_slot.tex", owner)`. `SetItem` must kill the previous tile and attach `ItemTile(item)` for a valid item. `OnControl` must call the base control handler first, then on `CONTROL_ACCEPT`, `CONTROL_SECONDARY`, or `CONTROL_SPLITSTACK` choose `onPlace(active_item)` when `owner.replica.inventory:GetActiveItem()` is non-nil, otherwise call `onTake()` when the trash item is non-nil. Set the widget's hover text to explain replacement and close deletion. Keep the slot clickable and allow its child tile to display normal stack/durability overlays.

- [ ] **Step 4: Run the validator and verify it passes**

Run the same validator. Expected: `Widget validation passed.`

- [ ] **Step 5: Commit the widget**

```powershell
git add -- trash_slot/scripts/widgets/trashslot.lua trash_slot/tests/validate_widget.ps1
git commit -m "feat: add native trash slot widget"
```

### Task 5: Integrate the slot with the inventory HUD lifecycle

**Files:**
- Create: `trash_slot/scripts/trash_slot_ui.lua`
- Create: `trash_slot/tests/validate_ui.ps1`
- Modify: `trash_slot/modmain.lua`

**Interfaces:**
- `TrashSlotUI.Install(client, addClassPostConstruct)` installs one HUD slot per local player.
- The slot is shown after `Controls:ShowCraftingAndInventory`, hidden and cleared after `Controls:HideCraftingAndInventory`, and refreshed on `trash_slot_item_dirty` and `refreshhudsize`.

- [ ] **Step 1: Write the failing UI validator**

Create `trash_slot/tests/validate_ui.ps1`:

```powershell
$modRoot = Split-Path -Parent $PSScriptRoot
$uiPath = Join-Path $modRoot 'scripts/trash_slot_ui.lua'
$mainPath = Join-Path $modRoot 'modmain.lua'
foreach ($path in @($uiPath, $mainPath)) {
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
        throw "Missing UI integration file: $path"
    }
}

$ui = Get-Content -Raw $uiPath
$main = Get-Content -Raw $mainPath
foreach ($requiredText in @('Install', 'widgets/controls', 'ShowCraftingAndInventory', 'HideCraftingAndInventory', 'ANCHOR_LEFT', 'ANCHOR_BOTTOM', 'refreshhudsize', 'trash_slot_item_dirty')) {
    if (($ui + $main) -notmatch [regex]::Escape($requiredText)) {
        throw "UI integration is missing: $requiredText"
    }
}
if ($ui -match 'widgets/inventorybar|inventory\.maxslots|AddEquipSlot') {
    throw 'UI integration must not modify the vanilla inventory layout.'
}
if ($ui -notmatch 'bottom-left|bottomleft|ANCHOR_LEFT') {
    throw 'UI integration must anchor the slot to the bottom-left.'
}

Write-Output 'UI validation passed.'
```

- [ ] **Step 2: Run the validator and verify the expected failure**

Run:

```powershell
pwsh -NoProfile -File .\trash_slot\tests\validate_ui.ps1
```

Expected: FAIL because the UI module does not exist and `modmain.lua` does not install it.

- [ ] **Step 3: Implement the screen-anchored UI root**

Create `trash_slot/scripts/trash_slot_ui.lua`. In `Install`, add a `Widget("TrashSlotRoot")` directly to `controls`, set `HAnchor` to `ANCHOR_LEFT`, `VAnchor` to `ANCHOR_BOTTOM`, `SCALEMODE_PROPORTIONAL`, and `MAX_HUD_SCALE`, then add `TrashSlot(controls.owner, client.Place, client.Take)` as its child. Use a native-sized position near `(56, 58, 0)`, call `MoveToFront`, and scale the root from `TheFrontEnd:GetHUDScale()` on `refreshhudsize`. Do not add the slot as a child of `controls.inv` or alter inventory slot counts.

- [ ] **Step 4: Hook show/hide and replicated state**

Use `addClassPostConstruct("widgets/controls", function(controls) ...)` and wrap `ShowCraftingAndInventory` and `HideCraftingAndInventory` once. The show wrapper must call the original method, show the slot, and synchronize `owner.replica.trash_slot:GetItem()`. The hide wrapper must record whether the slot is visible, send `client.Clear()` exactly once when it was visible, hide the widget, clear its visual tile, and call the original method exactly once. Listen for `trash_slot_item_dirty` on `controls.owner` and update the tile only when visible. Handle an already-visible inventory during installation and prevent duplicate roots with an installation flag.

- [ ] **Step 5: Connect the UI installer from modmain.lua**

On non-dedicated clients, require `trash_slot_client` and `trash_slot_ui`, construct the injected client helper, and call `TrashSlotUI.Install(TrashSlotClient, AddClassPostConstruct)`. The server path must not require widget modules.

- [ ] **Step 6: Run the validator and verify it passes**

Run the same validator. Expected: `UI validation passed.`

- [ ] **Step 7: Commit HUD integration**

```powershell
git add -- trash_slot/modmain.lua trash_slot/scripts/trash_slot_ui.lua trash_slot/tests/validate_ui.ps1
git commit -m "feat: show trash slot with inventory HUD"
```

### Task 6: Add aggregate validation and finish documentation

**Files:**
- Create: `trash_slot/tests/validate_mod.ps1`
- Modify: `trash_slot/README.md`

**Interfaces:**
- `pwsh -NoProfile -File .\trash_slot\tests\validate_mod.ps1` runs every static validator and checks the new mod's diff.
- README documents installation and the observed static/manual test status without claiming an unobserved live DST result.

- [ ] **Step 1: Write the failing aggregate validator**

Create `trash_slot/tests/validate_mod.ps1`:

```powershell
$modRoot = Split-Path -Parent $PSScriptRoot
$validators = @(
    'validate_scaffold.ps1',
    'validate_server.ps1',
    'validate_rpc.ps1',
    'validate_widget.ps1',
    'validate_ui.ps1'
)

foreach ($validator in $validators) {
    & powershell -NoProfile -File (Join-Path $PSScriptRoot $validator)
    if ($LASTEXITCODE -ne 0) {
        throw "Validator failed: $validator"
    }
}

$modInfo = Get-Content -Raw (Join-Path $modRoot 'modinfo.lua')
if ($modInfo -match 'client_only_mod\s*=\s*true') {
    throw 'Trash Slot must not be client-only.'
}
if ($modInfo -notmatch 'all_clients_require_mod\s*=\s*true') {
    throw 'Trash Slot must be required by all clients.'
}

Write-Output 'Full Trash Slot validation passed.'
```

- [ ] **Step 2: Run it and verify the expected failure**

Run:

```powershell
pwsh -NoProfile -File .\trash_slot\tests\validate_mod.ps1
```

Expected: FAIL until all previous validators and production files exist.

- [ ] **Step 3: Complete README verification instructions**

Document the exact development install path `C:\Program Files (x86)\Steam\steamapps\common\Don't Starve Together\mods\trash_slot`, the requirement that the server and every client enable the mod, and the ten manual checks from the approved design. State that static validation can be run locally and that live DST smoke tests must be observed before claiming in-game success.

- [ ] **Step 4: Run aggregate validation and repository checks**

Run:

```powershell
pwsh -NoProfile -File .\trash_slot\tests\validate_mod.ps1
git diff --check
git status --short
```

Expected: all five validators pass, `git diff --check` reports no errors, and only the new `trash_slot/` history is present; Quick Stack files remain unchanged.

- [ ] **Step 5: Commit the aggregate validation and docs**

```powershell
git add -- trash_slot/README.md trash_slot/tests/validate_mod.ps1
git commit -m "test: document trash slot validation"
```

- [ ] **Step 6: Run the live DST smoke test when available**

Copy or link `trash_slot/` into the DST `mods` directory, enable it for the server and all clients, and check insertion, active-cursor retrieval, replacement deletion, close deletion, full-inventory rejection, HUD scale/resolution placement, item overlays, reopening, and two-player independence. Record only observed results in the README.

## Plan self-review

- Spec coverage: scaffold/metadata is Task 1; server authority, replacement, retrieval, and deletion are Task 2; RPC boundaries are Task 3; native visual rendering is Task 4; detached bottom-left lifecycle is Task 5; aggregate and manual verification are Task 6.
- Placeholder scan: the plan contains no unfinished placeholder text or unspecified implementation step.
- Interface consistency: `TrashSlotServer.TryPlace/TryTake/Clear` are the RPC targets; the client helper exposes `Place/Take/Clear`; `TrashSlotUI.Install` consumes the injected client and `AddClassPostConstruct`; the widget exposes `SetItem/ClearItem` and callbacks used by the UI.
- Isolation check: every new implementation/test/doc path is under `trash_slot/`, and no task modifies Quick Stack files.
