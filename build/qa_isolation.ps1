# A separate project configuration gives every QA process its own user:// root.
# Resource junctions reuse source/imports without copying the asset library.
function New-AsterQAProject([string]$Source) {
  $id = [Guid]::NewGuid().ToString('N')
  $target = Join-Path ([IO.Path]::GetTempPath()) "aster-qa-$id"
  New-Item -ItemType Directory -Path $target | Out-Null
  foreach ($entry in Get-ChildItem -LiteralPath $Source -Force) {
    if ($entry.Name -in @('.git', 'build', 'graphify-out')) { continue }
    $destination = Join-Path $target $entry.Name
    if ($entry.PSIsContainer) {
      New-Item -ItemType Junction -Path $destination -Target $entry.FullName | Out-Null
    } else {
      Copy-Item -LiteralPath $entry.FullName -Destination $destination
    }
  }
  $projectFile = Join-Path $target 'project.godot'
  $config = [IO.File]::ReadAllText($projectFile)
  $config = $config -replace '(?m)^config/use_custom_user_dir=.*\r?\n?', ''
  $config = $config -replace '(?m)^config/custom_user_dir_name=.*\r?\n?', ''
  $config = $config.Replace('[application]', "[application]`nconfig/use_custom_user_dir=true`nconfig/custom_user_dir_name=`"Echoes_Aster_QA/$id`"")
  [IO.File]::WriteAllText($projectFile, $config)
  Write-Output $target
}

function Get-AsterSaveFingerprint([string]$Directory) {
  $result = @{}
  if (Test-Path -LiteralPath $Directory) {
    foreach ($file in Get-ChildItem -LiteralPath $Directory -File -Recurse) {
      $relative = $file.FullName.Substring($Directory.Length)
      if ($relative -match '^[/\\]logs[/\\]') { continue }
      $result[$relative] = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash
    }
  }
  return $result
}

function Assert-AsterSavesUnchanged($Before, [string]$Directory) {
  $after = Get-AsterSaveFingerprint $Directory
  if ($Before.Count -ne $after.Count) { throw 'QA changed the production user-data file set.' }
  foreach ($key in $Before.Keys) {
    if ($after[$key] -ne $Before[$key]) { throw "QA changed production user-data: $key" }
  }
  Write-Output 'PRODUCTION_SAVE_PROTECTION unchanged=true'
}
