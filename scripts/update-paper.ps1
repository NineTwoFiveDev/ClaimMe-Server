<#
Windows version of update-paper.sh. Moves versions.env to the newest stable Paper build of MINECRAFT_VERSION
(or of the version given).

  powershell -ExecutionPolicy Bypass -File scripts\update-paper.ps1          newest build of the current version
  powershell -ExecutionPolicy Bypass -File scripts\update-paper.ps1 26.3     switch Minecraft version
                                                                             (also set JAVA_VERSION=25 for 26.x)
#>
[CmdletBinding()]
param([string]$Version)
. (Join-Path $PSScriptRoot 'lib.ps1')

if (-not $Version) { $Version = $Versions['MINECRAFT_VERSION'] }
try {
  $json = (Invoke-WebRequest -Uri "https://fill.papermc.io/v3/projects/paper/versions/$Version/builds/latest" -UseBasicParsing).Content
} catch {
  Stop-WithError "Paper has no builds for $Version"
}
# Same lookups as update-paper.sh: the first id, channel and sha256 in the response.
$build = if ($json -match '"id":\s*([0-9]+)') { $Matches[1] } else { '' }
$channel = if ($json -match '"channel":\s*"([A-Z]+)"') { $Matches[1] } else { '' }
$sha = if ($json -match '"sha256":\s*"([0-9a-f]+)"') { $Matches[1] } else { '' }
if (-not $build -or -not $sha) { Stop-WithError 'could not read the build info from the Paper API' }
if ($channel -ne 'STABLE') { Write-Warn "latest $Version build is $channel, not STABLE" }

$file = Join-Path $RepoRoot 'versions.env'
$text = [IO.File]::ReadAllText($file)
$text = $text -replace '(?m)^MINECRAFT_VERSION=[^\r\n]*', "MINECRAFT_VERSION=$Version"
$text = $text -replace '(?m)^PAPER_BUILD=[^\r\n]*', "PAPER_BUILD=$build"
$text = $text -replace '(?m)^PAPER_SHA256=[^\r\n]*', "PAPER_SHA256=$sha"
Write-TextFile $file $text
Write-Log "versions.env -> Paper $Version build $build. Run setup.bat -SkipBuild to download it."
