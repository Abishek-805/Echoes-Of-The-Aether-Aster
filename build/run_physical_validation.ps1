param(
  [string]$Godot = 'C:\Users\ashek\Documents\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe',
  [int]$TimeoutSeconds = 120
)
$ErrorActionPreference = 'Stop'
$projectPath = Split-Path $PSScriptRoot -Parent
. (Join-Path $PSScriptRoot 'qa_isolation.ps1')
$probe = & $Godot --headless --path $projectPath --script res://tests/qa_userdata_probe.gd
$productionDirectory = ($probe | Where-Object { $_ -like 'QA_USER_DIRECTORY=*' } | Select-Object -Last 1).Substring(18)
$before = Get-AsterSaveFingerprint $productionDirectory
$sourceProject = $projectPath
$projectPath = New-AsterQAProject $sourceProject
$failures = @()
$runners = Get-ChildItem (Join-Path $sourceProject 'tests') -Filter '*runner.tscn' | Sort-Object Name
foreach ($runner in $runners) {
  Write-Output "RUN $($runner.Name)"
  $stdoutPath = [IO.Path]::GetTempFileName()
  $stderrPath = [IO.Path]::GetTempFileName()
  try {
    $arguments = @('--headless', '--path', ('"' + $projectPath + '"'), '--scene', ('res://tests/' + $runner.Name))
    $process = Start-Process -FilePath $Godot -ArgumentList $arguments -PassThru -WindowStyle Hidden -RedirectStandardOutput $stdoutPath -RedirectStandardError $stderrPath
    $deadline = [DateTime]::UtcNow.AddSeconds($TimeoutSeconds)
    while (-not $process.WaitForExit(1000)) {
      if ([DateTime]::UtcNow -gt $deadline) {
        $process.Kill()
        $process.WaitForExit()
        $failures += $runner.Name + ': timed out'
        break
      }
    }
    $output = Get-Content -LiteralPath $stdoutPath -Raw
    $errors = Get-Content -LiteralPath $stderrPath -Raw
    Write-Output $output
    if ($errors) { Write-Output $errors }
    # Exit zero alone cannot prove that a scene's async checks finished.
    if ($process.ExitCode -ne 0 -or $output -notmatch 'failures=0' -or $errors -match 'SCRIPT ERROR|ERROR:') {
      $failures += $runner.Name + ': missing completion or runtime error'
    }
  } finally {
    Remove-Item -LiteralPath $stdoutPath, $stderrPath -Force
  }
}
Write-Output "PHYSICAL_RESULT failures=$($failures.Count) runners=$($runners.Count)"
Assert-AsterSavesUnchanged $before $productionDirectory
if ($failures.Count) {
  $failures | ForEach-Object { Write-Output "FAIL $_" }
  exit 1
}
