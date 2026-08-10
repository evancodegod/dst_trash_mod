$modRoot = Split-Path -Parent $PSScriptRoot
$widgetPath = Join-Path $modRoot 'scripts/widgets/trashslot.lua'
if (-not (Test-Path -LiteralPath $widgetPath -PathType Leaf)) {
    throw 'Missing scripts/widgets/trashslot.lua'
}

$widget = Get-Content -Raw $widgetPath
foreach ($requiredText in @('ItemSlot', 'ItemTile', 'inv_slot.tex', 'SetItem', 'ClearItem', 'OnControl', 'GetActiveItem', 'SetClickable(true)', 'SetTile(ItemTile(item))')) {
    if ($widget -notmatch [regex]::Escape($requiredText)) {
        throw "Trash slot widget is missing: $requiredText"
    }
}
if ($widget -match 'images/.*trash|Asset\(') {
    throw 'The widget must reuse native DST textures instead of adding a custom image asset.'
}
if ($widget -match 'SetHoverText') {
    throw 'The trash slot must not create hover text.'
}

Write-Output 'Widget validation passed.'
