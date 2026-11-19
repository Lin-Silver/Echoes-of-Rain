# Local, offline playtest of the Web build (Chapter 1). Called by playtest_web.bat.
#  - Refuses to start if 127.0.0.1:8070 is already in use (says by which process;
#    stops nothing it did not start).
#  - Starts ONE local server for the build folder and waits until it really
#    serves index.html; only then opens Chrome with the project-local profile
#    (build\playtest-profile: your normal profile is untouched; saves made
#    while playing stay in it and are never deleted by this script).
#  - On exit stops only the server process it started (by its process id).
# AI free talk is offline in this build (no gateway runs).
param([string]$Build = "build\playtest-web", [int]$Port = 8070, [switch]$NoBrowser)  # -NoBrowser: checks only
$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot
$Web = Join-Path $Root $Build
$ProfileDir = Join-Path $Root "build\playtest-profile"
$Chrome = Join-Path $env:ProgramFiles "Google\Chrome\Application\chrome.exe"
$Url = "http://127.0.0.1:$Port/"

if (-not (Test-Path (Join-Path $Web "index.pck"))) { Write-Host "No playtest build at $Web."; exit 1 }
$busy = Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue | Select-Object -First 1
if ($busy) {
  $who = (Get-Process -Id $busy.OwningProcess -ErrorAction SilentlyContinue).ProcessName
  Write-Host "Port $Port is already in use by process $($busy.OwningProcess) ($who). Nothing was started or stopped."
  Write-Host "If that is an earlier playtest server, close its window first; if not, pass another port: playtest_web.bat <port>"
  exit 2
}
$py = (Get-Command python -ErrorAction SilentlyContinue).Source
if (-not $py) { Write-Host "python not found on PATH."; exit 1 }
$server = Start-Process -FilePath $py -ArgumentList @("-m", "http.server", "$Port", "--bind", "127.0.0.1", "--directory", "`"$Web`"") -WindowStyle Minimized -PassThru
$ready = $false
for ($i = 0; $i -lt 40 -and -not $ready; $i++) {
  Start-Sleep -Milliseconds 250
  if ($server.HasExited) { break }
  try { $r = Invoke-WebRequest -Uri ($Url + "index.html") -UseBasicParsing -TimeoutSec 2; $ready = $r.StatusCode -eq 200 } catch { }
}
if (-not $ready) {
  if (-not $server.HasExited) { Stop-Process -Id $server.Id -Force }
  Write-Host "The local server did not start serving $Url (nothing opened)."
  exit 1
}
Write-Host "Serving $Web at $Url (server process $($server.Id))."
if ($NoBrowser) {
  Write-Host "(-NoBrowser: not opening a browser)"
} elseif (Test-Path $Chrome) {
  Start-Process -FilePath $Chrome -ArgumentList @("--user-data-dir=`"$ProfileDir`"", "--no-first-run", "--no-default-browser-check", $Url) | Out-Null
} else {
  Write-Host "Chrome not found at $Chrome. Open $Url in a browser profile of your choice."
}
Write-Host ""
Read-Host "Playing at $Url - press Enter here when you are done to stop this server"
if (-not $server.HasExited) { Stop-Process -Id $server.Id -Force }
Write-Host "Local server (process $($server.Id)) stopped. Your playtest profile and saves are kept."
