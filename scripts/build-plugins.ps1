<#
Windows version of build-plugins.sh. Builds NineTwoFivePermissions, NineTwoFiveBanking, NineTwoFiveBasics, ClaimMe,
ClaimMarket and ClaimMeRTP from source with each repo's gradlew.bat and installs their jars into server\plugins\.

Sources are looked up in this order, per plugin:
  1. $env:PERMISSIONS_SRC, BANKING_SRC, BASICS_SRC, CLAIMME_SRC, CLAIMMARKET_SRC, CLAIMMERTP_SRC (a path to a checkout)
  2. a sibling checkout next to this repo: ..\NineTwoFivePermissions, ..\NineTwoFiveBanking, ..\NineTwoFiveBasics,
     ..\ClaimMe, ..\ClaimMarket, ..\ClaimMeRTP
  3. a clone into .work\src\ from GitHub (needs Git for Windows and access to the private repos)

NineTwoFiveBanking is also found under its first name, NoneTwoFiveBanking. A plugin whose repo has no Gradle build
is skipped with a notice. CLAIMME_EDITION in versions.env picks the premium or lite ClaimMe jar.
#>
[CmdletBinding()]
param()
. (Join-Path $PSScriptRoot 'lib.ps1')

$GithubBase = if ($env:GITHUB_BASE) { $env:GITHUB_BASE } else { 'https://github.com/NineTwoFiveDev' }
$plugins = Join-Path $ServerDir 'plugins'
New-Item -ItemType Directory -Force -Path $plugins | Out-Null

# The Gradle builds compile with Java 21 toolchains and run on the JDK found here.
$java = Find-Java $env:JAVA
if (-not $java) { Stop-WithError "Building the plugins needs a JDK. $(Get-JavaHint)" }
if (-not $env:JAVA_HOME) {
  # gradlew.bat uses JAVA_HOME, else java on PATH. Set JAVA_HOME when java was found some other way, but not
  # from a launcher shim such as Oracle's javapath folder, which has no JDK around it.
  $home_ = Split-Path (Split-Path $java -Parent) -Parent
  if (Test-Path -LiteralPath (Join-Path $home_ 'bin\java.exe')) { $env:JAVA_HOME = $home_ }
}
$javaMajor = Get-JavaMajor $java
if ($javaMajor -lt [int]$Versions['JAVA_VERSION']) {
  Write-Warn "$java is Java $javaMajor; the plugins build with Java $($Versions['JAVA_VERSION']). $(Get-JavaHint)"
}
$haveGit = [bool](Get-Command git -ErrorAction SilentlyContinue)

# Prints the checkout path to use for a plugin, or $null when there is none.
function Find-Source([string[]]$Names, [string]$EnvVar) {
  $fromEnv = [Environment]::GetEnvironmentVariable($EnvVar)
  if ($fromEnv) { return $fromEnv }
  foreach ($repo in $Names) {
    $sibling = Join-Path (Split-Path $RepoRoot -Parent) $repo
    if (Test-Path -LiteralPath (Join-Path $sibling '.git')) { return (Resolve-Path -LiteralPath $sibling).Path }
  }
  # The clone always lives under the first name, whichever name it was cloned from.
  $dest = Join-Path $RepoRoot ".work\src\$($Names[0])"
  if (Test-Path -LiteralPath (Join-Path $dest '.git')) {
    if ($haveGit) {
      if ((Invoke-Native git @('-C', $dest, 'pull', '--ff-only', '--quiet')) -ne 0) {
        Write-Warn "could not update $dest; building what is there"
      }
    }
    return $dest
  }
  if (-not $haveGit) {
    Write-Warn 'git is not installed (https://git-scm.com/download/win), so the plugin sources cannot be cloned'
    return $null
  }
  New-Item -ItemType Directory -Force -Path (Join-Path $RepoRoot '.work\src') | Out-Null
  foreach ($repo in $Names) {
    if ((Invoke-Native git @('clone', '--quiet', "$GithubBase/$repo.git", $dest)) -eq 0) { return $dest }
  }
  return $null
}

# Replaces server\plugins\<prefix>*.jar with the given jar.
function Install-Jar([IO.FileInfo]$Jar, [string]$Prefix) {
  try {
    Get-ChildItem -LiteralPath $plugins -File | Where-Object { $_.Name -like "$Prefix*.jar" } | Remove-Item
    Copy-Item -LiteralPath $Jar.FullName -Destination $plugins
  } catch {
    Stop-WithError "could not replace $Prefix*.jar in server\plugins (is the server still running? stop it first): $($_.Exception.Message)"
  }
  Write-Host "    installed $($Jar.Name)"
}

# Builds one plugin. Names: repo name and its alternatives. Glob: jar name pattern inside Libs.
function Build-Plugin([string[]]$Names, [string]$EnvVar, [string]$Task, [string]$Glob, [string]$Prefix, [string]$Libs = 'build\libs') {
  $repo = $Names[0]
  Write-Log $repo
  $src = Find-Source $Names $EnvVar
  if (-not $src) { Write-Warn "${repo}: no source found and the clone failed; skipping"; return }
  $gradlew = Join-Path $src 'gradlew.bat'
  if (-not (Test-Path -LiteralPath $gradlew)) { Write-Warn "${repo}: $src has no Gradle build yet (plugin not written); skipping"; return }
  Push-Location -LiteralPath $src
  try {
    $code = Invoke-Native $gradlew @('--quiet', $Task)
  } finally {
    Pop-Location
  }
  if ($code -ne 0) { Stop-WithError "${repo}: gradlew $Task failed (exit $code)" }
  # Newest matching jar, ignoring the thin/sources/javadoc jars the builds also produce.
  $libsDir = Join-Path $src $Libs
  $jar = $null
  if (Test-Path -LiteralPath $libsDir) {
    $jar = Get-ChildItem -LiteralPath $libsDir -File |
      Where-Object { $_.Name -like $Glob -and $_.Name -notmatch '-(thin|sources|javadoc)\.jar$' } |
      Sort-Object LastWriteTime -Descending | Select-Object -First 1
  }
  if (-not $jar) { Stop-WithError "${repo}: build finished but no jar matching $Libs\$Glob" }
  Install-Jar $jar $Prefix
}

# Permissions and the economy first: Basics, ClaimMe and ClaimMarket read limits, prefixes and balances from them.
# The [0-9] keeps the thin NineTwoFivePermissions-API jar from matching.
Build-Plugin @('NineTwoFivePermissions') PERMISSIONS_SRC ':plugin:shadowJar' 'NineTwoFivePermissions-[0-9]*.jar' 'NineTwoFivePermissions-' 'plugin\build\libs'
Build-Plugin @('NineTwoFiveBanking', 'NoneTwoFiveBanking') BANKING_SRC ':plugin:shadowJar' 'NineTwoFiveBanking-*.jar' 'NineTwoFiveBanking-' 'plugin\build\libs'
Build-Plugin @('NineTwoFiveBasics') BASICS_SRC 'shadowJar' 'NineTwoFiveBasics-*.jar' 'NineTwoFiveBasics-'
switch ($Versions['CLAIMME_EDITION']) {
  'premium' { Build-Plugin @('ClaimMe') CLAIMME_SRC 'premiumJar' 'ClaimMe-Premium-*.jar' 'ClaimMe-' }
  'lite'    { Build-Plugin @('ClaimMe') CLAIMME_SRC 'liteJar' 'ClaimMe-Lite-*.jar' 'ClaimMe-' }
  default   { Stop-WithError "CLAIMME_EDITION must be premium or lite, not $($Versions['CLAIMME_EDITION'])" }
}
Build-Plugin @('ClaimMarket') CLAIMMARKET_SRC 'shadowJar' 'ClaimMarket-*.jar' 'ClaimMarket-'
# Keep in step with the ClaimMeRTP line at the bottom of build-plugins.sh.
Build-Plugin @('ClaimMeRTP') CLAIMMERTP_SRC 'build' 'ClaimMeRTP*.jar' 'ClaimMeRTP'
exit 0
