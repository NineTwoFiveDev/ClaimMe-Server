<#
Windows version of setup.sh. Prepares server\: downloads the pinned Paper jar and third-party plugins, builds the
ClaimMe plugins, and copies the config templates from config\ (never overwriting files that already exist).

  setup.bat                    everything
  setup.bat -SkipBuild         downloads and configs only, no plugin builds
  setup.bat -ForceConfig       also overwrite existing configs with the templates in config\

Or from PowerShell: powershell -ExecutionPolicy Bypass -File scripts\setup.ps1 [-SkipBuild] [-ForceConfig]
#>
[CmdletBinding()]
param(
  [switch]$SkipBuild,
  [switch]$ForceConfig
)
. (Join-Path $PSScriptRoot 'lib.ps1')

$plugins = Join-Path $ServerDir 'plugins'
New-Item -ItemType Directory -Force -Path $plugins | Out-Null

$mc = $Versions['MINECRAFT_VERSION']; $build = $Versions['PAPER_BUILD']; $paperSha = $Versions['PAPER_SHA256']
Write-Log "Paper $mc build $build"
Get-Download "https://fill-data.papermc.io/v1/objects/$paperSha/paper-$mc-$build.jar" (Join-Path $ServerDir 'paper.jar') $paperSha

Write-Log 'Third-party plugins (plugins.lock)'
foreach ($line in Get-Content -LiteralPath (Join-Path $RepoRoot 'plugins.lock')) {
  $line = $line.Trim()
  if ($line -eq '' -or $line.StartsWith('#')) { continue }
  $name, $sha, $url = $line -split '\s+', 3
  # Drop older versions of the same plugin, e.g. PlaceholderAPI-2.11.6.jar when installing 2.11.7.
  $base = $name.Substring(0, $name.LastIndexOf('-'))
  Get-ChildItem -LiteralPath $plugins -Filter "$base-*.jar" -File |
    Where-Object { $_.Name -ne $name -and $_.Name -match ('^' + [regex]::Escape($base) + '-[0-9]') } |
    Remove-Item
  Get-Download $url (Join-Path $plugins $name) $sha
}

# Plugins our own builds replace. Only the jars go; their data folders stay in server\plugins\ so
# `/basics import essentials` can read EssentialsX's homes and warps.
foreach ($retired in 'Vault', 'EssentialsX', 'EssentialsXChat', 'EssentialsXSpawn', 'LuckPerms') {
  Get-ChildItem -LiteralPath $plugins -File |
    Where-Object { $_.Name -like "$retired-*.jar" -or $_.Name -eq "$retired.jar" } |
    ForEach-Object {
      Remove-Item -LiteralPath $_.FullName
      Write-Host "    removed retired plugin $($_.Name)"
    }
}

if ($SkipBuild) {
  Write-Log 'Skipping plugin builds (-SkipBuild)'
} else {
  & (Join-Path $PSScriptRoot 'build-plugins.ps1')
  if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}

Write-Log 'Config templates'
$configRoot = (Resolve-Path (Join-Path $RepoRoot 'config')).Path
Get-ChildItem -LiteralPath $configRoot -Recurse -File | Where-Object { $_.Name -ne 'README.md' } | ForEach-Object {
  $rel = $_.FullName.Substring($configRoot.Length).TrimStart('\', '/')
  $dest = Join-Path $ServerDir $rel
  if ((Test-Path -LiteralPath $dest) -and -not $ForceConfig) {
    Write-Host "    kept existing: $rel"
  } else {
    New-Item -ItemType Directory -Force -Path (Split-Path $dest -Parent) | Out-Null
    Copy-Item -LiteralPath $_.FullName -Destination $dest -Force
    Write-Host "    installed: $rel"
  }
}

Write-Log 'Done. Start the server with start.bat'
