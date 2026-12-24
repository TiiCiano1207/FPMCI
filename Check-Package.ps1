param([string]$PackageRoot=$PSScriptRoot)
. ([IO.Path]::Combine($PSScriptRoot,'PowerShell-Compat.ps1'))
$ErrorActionPreference='Stop'
function PackageSHA256([string]$Path){return (Get-AC8FileHash -LiteralPath $Path).Hash}
foreach($name in @('Keybinding-Settings.ps1','optional-mods/AC8EnhancedHUD/Scripts/main.lua','optional-mods/AC8EnhancedHUD/Scripts/enhanced_hud.dll','optional-mods/AC8EnhancedHUD/config.ini','Keybindings.schema.json','Keybindings.ini','Keybindings-GUI.ps1','Keybindings-GUI.xaml','Mod-Mode.ps1','Disable-Mod.cmd','Enable-Mod.cmd','PowerShell-Compat.ps1','validation-status.json','payload-manifest.json','package-info.json','Launch-Offline.ps1','Install-Common.ps1','Run-Console.ps1','Gui-Core.ps1','Discover-Installations.ps1','Gui-Worker.ps1','Launcher-GUI.ps1','Launcher-GUI.xaml','CreeperUX-Theme.ps1','ui/creeperux/tokens.json','ui/creeperux/fonts/chakra-petch-600-latin.ttf','ui/creeperux/fonts/share-tech-mono-400-latin.ttf','Start-GUI.cmd','Cleanup-Core.ps1','Backup-Retention.ps1','ExtraMods-Settings.ps1','Recover-Cleanup.ps1','Recover-Cleanup.cmd','MouseAim-Settings.ps1','FrameGeneration.ps1','FrameGeneration.ini','Runtime-Settings.ps1','MouseAim-Settings.ini','Feature-Settings.ps1','MissileGuidance.ps1','MissileGuidance.ini','features.ini','Choose-Features.ps1','game-path.txt','steam-path.txt','tools/analyze_experiment.py','models/f15e-shadow-v2.json')){
 if(!(Test-Path -LiteralPath (Join-Path $PackageRoot $name) -PathType Leaf)){throw "Incomplete package: missing $name. Extract a complete release package."}
}
$validation=Get-Content -LiteralPath (Join-Path $PackageRoot 'validation-status.json') -Raw | ConvertFrom-Json
if($validation.deploymentAllowed -ne $true){throw 'Package is gated off by validation-status.json.'}
$payload=[IO.Path]::GetFullPath((Join-Path $PackageRoot 'payload'))
$ue4ss=Join-Path $payload 'Game\Binaries\Win64\ue4ss\UE4SS.dll'
$expectedUE4SS='680A026890ABB4D0DF2211251F8DEFC1681A584275F1521DCC0FE30AF480006F'
if(!(Test-Path -LiteralPath $ue4ss -PathType Leaf)){throw 'Incomplete package: missing the pinned UE4SS runtime.'}
if(![string]::Equals((PackageSHA256 $ue4ss),$expectedUE4SS,[StringComparison]::OrdinalIgnoreCase)){throw 'Incompatible UE4SS runtime: the mouse-flight bridge requires the pinned runtime.'}
$aceDir=Join-Path $PackageRoot 'ue4ss-mods/AcePilotsMod'
if(Test-Path -LiteralPath (Join-Path $aceDir 'acepilots_hook-26002268.dll')){
 $variant=Join-Path $aceDir 'acepilots_hook-27079173.dll'
 if(!(Test-Path -LiteralPath $variant -PathType Leaf) -or (PackageSHA256 $variant) -ne 'BC7B46A9DE3DBF6D0DCFB0FB4160AA492B189A004597957CCBB42C9953BEC11B'){throw 'Missing or incompatible Ace Pilots module for 27079173 / 27524536.'}
}
$manifest=Get-Content -LiteralPath (Join-Path $PackageRoot 'payload-manifest.json') -Raw | ConvertFrom-Json
$actual=@(Get-ChildItem -LiteralPath $payload -File -Recurse)
if($actual.Count -ne $manifest.Count){throw 'Payload file count differs from manifest.'}
$seenPaths=@{}
foreach($item in $manifest){
 $file=[IO.Path]::GetFullPath((Join-Path $payload $item.Path))
 if(!$file.StartsWith($payload+[IO.Path]::DirectorySeparatorChar,[StringComparison]::OrdinalIgnoreCase)){throw 'Payload path escaped package.'}
 if($seenPaths.ContainsKey($file)){throw 'Duplicate payload manifest path.'};$seenPaths[$file]=$true
 if(!(Test-Path -LiteralPath $file -PathType Leaf) -or (PackageSHA256 $file) -ne $item.SHA256){throw "Payload hash mismatch: $($item.Path)"}
}
. (Join-Path $PackageRoot 'MouseAim-Settings.ps1')
. (Join-Path $PackageRoot 'Feature-Settings.ps1')
$null=Read-MouseSettings (Join-Path $PackageRoot 'MouseAim-Settings.ini')
. (Join-Path $PackageRoot 'FrameGeneration.ps1')
$null=Read-AC8FrameGeneration (Join-Path $PackageRoot 'FrameGeneration.ini')
$null=Read-AC8MissileGuidance (Join-Path $PackageRoot 'MissileGuidance.ini')
$null=Read-AC8FuseSettings (Join-Path $PackageRoot 'ProximityFuse.ini')
$null=Read-FeatureSettings (Join-Path $PackageRoot 'features.ini')
. (Join-Path $PSScriptRoot 'Keybinding-Settings.ps1')
$null=Read-AC8Keybindings (Join-Path $PackageRoot 'Keybindings.ini')
Write-Host 'PACKAGE CHECK passed: required files, pinned mouse-flight runtime, deployment gate, payload hashes and settings. No game started.'
