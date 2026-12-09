[CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Medium')]
param()

$ErrorActionPreference = 'Stop'

$sourceRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$destination = 'H:\Program Files (x86)\World of Warcraft\_retail_\Interface\AddOns\EllesmereUITheCrazyGeekToolbox'
$expectedDestination = [System.IO.Path]::GetFullPath('H:\Program Files (x86)\World of Warcraft\_retail_\Interface\AddOns\EllesmereUITheCrazyGeekToolbox')
$tocName = 'EllesmereUITheCrazyGeekToolbox.toc'
$directories = @('Core', 'Integration', 'Locales', 'Media', 'Modules')

if ($destination -ne $expectedDestination) {
    throw "Destination path does not match the approved test AddOns folder: $destination"
}
if (-not (Test-Path -LiteralPath (Join-Path $sourceRoot $tocName) -PathType Leaf)) {
    throw "Source TOC was not found in $sourceRoot"
}
if (-not (Test-Path -LiteralPath $destination -PathType Container)) {
    throw "Retail test addon folder does not exist: $destination"
}

$items = @($tocName) + $directories
foreach ($item in $items) {
    $sourcePath = Join-Path $sourceRoot $item
    if (-not (Test-Path -LiteralPath $sourcePath)) {
        throw "Expected addon source item is missing: $sourcePath"
    }

    Copy-Item -LiteralPath $sourcePath -Destination $destination -Recurse -Force -WhatIf:$WhatIfPreference
}

if (-not $WhatIfPreference) {
    Write-Host "Addon files copied to: $destination"
}
