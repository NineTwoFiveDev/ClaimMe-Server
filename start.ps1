<#
Windows version of start.sh. Starts the Paper server in server\ with Aikar's G1GC flags.

  start.bat                    start with a 4G heap
  start.bat -Memory 6G         heap size (default 4G); Xms = Xmx as Paper recommends
  start.bat -Restart           restart automatically after a crash or /restart, until stopped with Ctrl+C
  start.bat -AcceptEula        accepts the Minecraft EULA (https://aka.ms/MinecraftEULA) on first start
  start.bat -Java C:\path\to\java.exe   Java to use (default: java on PATH, else %JAVA_HOME%\bin\java.exe)

The MEMORY, RESTART=true, EULA=true and JAVA environment variables work too, as with start.sh.
#>
[CmdletBinding()]
param(
  [string]$Memory = $(if ($env:MEMORY) { $env:MEMORY } else { '4G' }),
  [switch]$Restart,
  [switch]$AcceptEula,
  [string]$Java = $env:JAVA
)
. (Join-Path $PSScriptRoot 'scripts\lib.ps1')

$javaVersion = [int]$Versions['JAVA_VERSION']
$mc = $Versions['MINECRAFT_VERSION']
if ($env:RESTART -eq 'true') { $Restart = $true }
if ($env:EULA -eq 'true') { $AcceptEula = $true }

if (-not (Test-Path -LiteralPath (Join-Path $ServerDir 'paper.jar'))) {
  Stop-WithError 'server\paper.jar is missing. Run setup.bat first.'
}
$javaExe = Find-Java $Java
if (-not $javaExe) { Stop-WithError "Java $javaVersion is required. $(Get-JavaHint)" }
$have = Get-JavaMajor $javaExe
if ($have -lt $javaVersion) {
  Stop-WithError "Minecraft $mc needs Java $javaVersion or newer; $javaExe is Java $have. $(Get-JavaHint)"
}

Set-Location -LiteralPath $ServerDir
$eula = Join-Path $ServerDir 'eula.txt'
if (-not ((Test-Path -LiteralPath $eula) -and (Select-String -LiteralPath $eula -Pattern '^eula=true' -Quiet))) {
  if ($AcceptEula) {
    Write-TextFile $eula "eula=true`n"
  } else {
    Stop-WithError 'Accept the Minecraft EULA (https://aka.ms/MinecraftEULA) by running: start.bat -AcceptEula'
  }
}

# Aikar's flags: https://docs.papermc.io/paper/aikars-flags
$flags = @(
  "-Xms$Memory", "-Xmx$Memory",
  '-XX:+AlwaysPreTouch', '-XX:+DisableExplicitGC', '-XX:+ParallelRefProcEnabled', '-XX:+PerfDisableSharedMem',
  '-XX:+UnlockExperimentalVMOptions', '-XX:+UseG1GC', '-XX:G1HeapRegionSize=8M', '-XX:G1HeapWastePercent=5',
  '-XX:G1MaxNewSizePercent=40', '-XX:G1MixedGCCountTarget=4', '-XX:G1MixedGCLiveThresholdPercent=90',
  '-XX:G1NewSizePercent=30', '-XX:G1RSetUpdatingPauseTimePercent=5', '-XX:G1ReservePercent=20',
  '-XX:InitiatingHeapOccupancyPercent=15', '-XX:MaxGCPauseMillis=200', '-XX:MaxTenuringThreshold=1',
  '-XX:SurvivorRatio=32', '-Dusing.aikars.flags=https://mcflags.emc.gs', '-Daikars.new.flags=true'
)

while ($true) {
  # Run java directly (not through a pipe) so the server console stays interactive.
  & $javaExe @flags -jar paper.jar --nogui
  $status = $LASTEXITCODE
  if (-not $Restart) { exit $status }
  Write-Host "Server stopped (exit $status). Restarting in 5 seconds, press Ctrl+C to stop."
  Start-Sleep -Seconds 5
}
