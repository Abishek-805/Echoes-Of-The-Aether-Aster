$ErrorActionPreference = 'Stop'
$godot = 'C:\Users\ashek\Documents\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe'
$sourceProject = Split-Path $PSScriptRoot -Parent
. (Join-Path $PSScriptRoot 'qa_isolation.ps1')
$probe = & $godot --headless --path $sourceProject --script res://tests/qa_userdata_probe.gd
$productionDirectory = ($probe | Where-Object { $_ -like 'QA_USER_DIRECTORY=*' } | Select-Object -Last 1).Substring(18)
$before = Get-AsterSaveFingerprint $productionDirectory
$qaProject = New-AsterQAProject $sourceProject
Write-Output "QA_PROJECT=$qaProject"
$tests = Get-ChildItem (Join-Path $sourceProject 'tests') -Filter '*_contract.gd' | Sort-Object Name
$failures = @()
foreach ($test in $tests) {
  Write-Output "RUN $($test.Name)"
  & $godot --headless --path $qaProject --script "res://tests/$($test.Name)"
  if ($LASTEXITCODE -ne 0) { $failures += $test.Name }
}
Write-Output "RUN main scene smoke"
& $godot --headless --path $qaProject --quit-after 240
if ($LASTEXITCODE -ne 0) { $failures += 'main_scene_smoke' }
Write-Output "RESULT failures=$($failures.Count) tests=$($tests.Count)"
Assert-AsterSavesUnchanged $before $productionDirectory
if ($failures.Count) { $failures | ForEach-Object { Write-Output "FAIL $_" }; exit 1 }
