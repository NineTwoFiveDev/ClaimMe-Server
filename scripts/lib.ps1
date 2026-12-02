# Shared helpers for the Windows (PowerShell) scripts. Dot-sourced, not run. Mirrors lib.sh.
# Works on Windows PowerShell 5.1 (built into Windows 10/11) and PowerShell 7+.
Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'
# Invoke-WebRequest is many times slower with its progress bar on 5.1.
$ProgressPreference = 'SilentlyContinue'
# Windows PowerShell 5.1 defaults to TLS 1.0/1.1, which GitHub and PaperMC refuse.
try {
  [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
} catch { }

$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$ServerDir = if ($env:SERVER_DIR) { $env:SERVER_DIR } else { Join-Path $RepoRoot 'server' }

function Write-Log([string]$Message)  { Write-Host '==> ' -ForegroundColor Cyan -NoNewline; Write-Host $Message }
function Write-Warn([string]$Message) { Write-Host 'warn: ' -ForegroundColor Yellow -NoNewline; Write-Host $Message }
function Stop-WithError([string]$Message) {
  Write-Host 'error: ' -ForegroundColor Red -NoNewline
  Write-Host $Message
  exit 1
}

# Reads KEY=VALUE lines from versions.env into a hashtable. Tolerates CRLF line endings and comments.
function Read-Versions {
  $versions = @{}
  foreach ($line in Get-Content -LiteralPath (Join-Path $RepoRoot 'versions.env')) {
    $line = $line.Trim()
    if ($line -eq '' -or $line.StartsWith('#')) { continue }
    $eq = $line.IndexOf('=')
    if ($eq -lt 1) { continue }
    $versions[$line.Substring(0, $eq).Trim()] = $line.Substring($eq + 1).Trim().Trim('"', "'")
  }
  return $versions
}
$Versions = Read-Versions

# Runs a native program without PowerShell 5.1 turning its stderr output into a terminating error.
# Returns the exit code.
function Invoke-Native([string]$Program, [string[]]$Arguments) {
  $saved = $ErrorActionPreference
  $ErrorActionPreference = 'Continue'
  try {
    & $Program @Arguments 2>&1 | ForEach-Object { Write-Host "$_" }
    return $LASTEXITCODE
  } finally {
    $ErrorActionPreference = $saved
  }
}

function Get-Sha256([string]$Path) {
  return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}

# Downloads url to dest and checks its SHA-256; skips the download when dest already has the right hash.
function Get-Download([string]$Url, [string]$Dest, [string]$Sha) {
  $name = Split-Path $Dest -Leaf
  if ((Test-Path -LiteralPath $Dest) -and (Get-Sha256 $Dest) -eq $Sha) {
    Write-Host "    up to date: $name"
    return
  }
  Write-Host "    downloading $name"
  $part = "$Dest.part"
  for ($attempt = 1; ; $attempt++) {
    try {
      Invoke-WebRequest -Uri $Url -OutFile $part -UseBasicParsing
      break
    } catch {
      if ($attempt -ge 4) { Remove-Item -LiteralPath $part -ErrorAction SilentlyContinue; Stop-WithError "download failed for ${name}: $($_.Exception.Message)" }
      Start-Sleep -Seconds (2 * $attempt)
    }
  }
  $got = Get-Sha256 $part
  if ($got -ne $Sha) {
    Remove-Item -LiteralPath $part
    Stop-WithError "checksum mismatch for ${name}: expected $Sha, got $got"
  }
  Move-Item -LiteralPath $part -Destination $Dest -Force
}

# Finds the java to use: the one given, else java on PATH, else %JAVA_HOME%\bin\java.exe. Returns $null if none.
function Find-Java([string]$Java) {
  if ($Java) {
    $cmd = Get-Command $Java -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    return $null
  }
  $cmd = Get-Command java -ErrorAction SilentlyContinue
  if ($cmd) { return $cmd.Source }
  if ($env:JAVA_HOME) {
    $candidate = Join-Path $env:JAVA_HOME 'bin\java.exe'
    if (Test-Path -LiteralPath $candidate) { return $candidate }
  }
  return $null
}

# Major version of the given java, e.g. 21 (or 8 for "1.8.0_402"). 0 when it can't be read.
function Get-JavaMajor([string]$Java) {
  $saved = $ErrorActionPreference
  $ErrorActionPreference = 'Continue'
  try {
    $out = & $Java -version 2>&1 | ForEach-Object { "$_" }
  } finally {
    $ErrorActionPreference = $saved
  }
  foreach ($line in $out) {
    if ($line -match 'version "(\d+)(?:\.(\d+))?') {
      if ($Matches[1] -eq '1' -and $Matches[2]) { return [int]$Matches[2] }
      return [int]$Matches[1]
    }
  }
  return 0
}

# How to get the required JDK on Windows, for error messages.
function Get-JavaHint {
  $v = $Versions['JAVA_VERSION']
  return "Install Java $v (for example: winget install EclipseAdoptium.Temurin.$v.JDK), then open a new terminal. " +
    "Or point -Java / the JAVA environment variable at its java.exe."
}

# Writes text as UTF-8 without a byte order mark (PowerShell 5.1's -Encoding UTF8 adds one).
function Write-TextFile([string]$Path, [string]$Text) {
  [IO.File]::WriteAllText($Path, $Text, (New-Object Text.UTF8Encoding($false)))
}
