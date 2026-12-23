# Niko's installer on a machine of CI's (an administrator without UAC's question): silent; the service runs and the
# window reaches it; over itself with a window open; not over a file in use, and the version before runs on; as the
# daemon's InstallUpdate starts it, SYSTEM with --updated; removed with the profiles kept; removed with them.
#
#   packaging\windows\test_installer.ps1 -Setup Niko-x.y.z-x64-setup.exe
param([Parameter(Mandatory)][string]$Setup)
$ErrorActionPreference = 'Stop'
if ($env:CI -ne 'true') { throw 'for CI alone: it installs the service on this machine' }
$install = Join-Path $env:ProgramFiles 'Niko'
$state = Join-Path $env:ProgramData 'Niko'
$key = 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\Niko'
$run = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
$temp = if ($env:RUNNER_TEMP) { $env:RUNNER_TEMP } else { $env:TEMP }

function Install($name) {
  $process = Start-Process -FilePath $Setup -ArgumentList '/S' -Wait -PassThru
  Write-Host "--- setup /S ($name): exit $($process.ExitCode)"
  if ($process.ExitCode -ne 0) {
    # what `service install` says, which a silent installer shows to nobody
    & "$install\resources\daemon\niko-daemon.exe" service install
    throw "setup ($name): exit $($process.ExitCode)"
  }
  Test-Installed $name
}

function Test-Installed($name) {
  if (Test-Path "$install.old") { throw "the version before stayed ($name)" }
  if ((Get-Service niko-daemon).Status -ne 'Running') { throw "the service does not run ($name)" }
  $out = Join-Path $temp 'setup-check.out'
  $err = Join-Path $temp 'setup-check.err'
  $check = Start-Process -FilePath "$install\niko.exe" -ArgumentList '--check-daemon' -Wait -PassThru `
    -RedirectStandardOutput $out -RedirectStandardError $err
  Get-Content $out, $err | Write-Host
  if ($check.ExitCode -ne 0 -or (Get-Content $out -Raw) -notmatch 'Niko .*, API \d+, store schema [1-9]') {
    throw "the installed window does not reach the service ($name)"
  }
}

# the uninstaller runs from a copy of itself and returns at once: its work is waited for
function Uninstall($name, $arguments) {
  Start-Process -FilePath "$install\uninstall.exe" -ArgumentList $arguments -Wait
  foreach ($i in 1..120) {
    if (-not (Test-Path $install) -and -not (Test-Path $key) -and -not (Get-Process 'Un_*' -ErrorAction SilentlyContinue)) { break }
    Start-Sleep -Milliseconds 500
  }
  if (Test-Path $install) { Get-ChildItem -Recurse $install | Write-Host; throw "files stayed ($name)" }
  if (Test-Path $key) { throw "still in the list of programs ($name)" }
  if (Get-Service niko-daemon -ErrorAction SilentlyContinue) { throw "the service stayed ($name)" }
  if (Test-Path "$env:ProgramData\Microsoft\Windows\Start Menu\Programs\Niko.lnk") { throw "the menu entry stayed ($name)" }
}

Install 'new'
$signers = "$install\niko.exe", "$install\resources\daemon\niko-daemon.exe", "$install\uninstall.exe", $Setup |
  ForEach-Object { (Get-AuthenticodeSignature $_).SignerCertificate.Thumbprint } | Sort-Object -Unique
if (@($signers).Count -ne 1) { throw "signed by $(@($signers).Count) certificates: $signers" }
foreach ($file in 'resources\daemon\libcronet.dll', 'msvcp140.dll', 'vcruntime140.dll', 'vcruntime140_1.dll') {
  if (-not (Test-Path "$install\$file")) { throw "not installed: $file" }
}
$version = (Get-Item $Setup).VersionInfo
if ($version.ProductName.Trim() -ne 'Niko' -or $version.FileVersion.Trim() -notmatch '^\d+\.\d+\.\d+$') {
  throw "InstallUpdate would refuse this installer: '$($version.ProductName)' '$($version.FileVersion)'"
}
if ((Get-ItemProperty $key).DisplayVersion -ne $version.FileVersion.Trim()) { throw 'the list of programs has another version' }

# over itself: a window open, a file of another version left behind
Set-Content "$install\left-behind.dll" 'x'
$window = Start-Process -FilePath "$install\niko.exe" -PassThru
Start-Sleep -Seconds 5
if ($window.HasExited) { throw "the window did not stay open: exit $($window.ExitCode)" }
Install 'over itself'
if (-not $window.WaitForExit(5000)) { throw 'the old window outlived the update' }
if (Test-Path "$install\left-behind.dll") { throw 'a file of the version before stayed' }

# a file another program holds open: refused, all of the version before in its place and its service running
$before = (Get-ChildItem -Recurse -File $install).Count
$held = [IO.File]::Open("$install\niko.exe", 'Open', 'Read', 'Read')
try {
  $process = Start-Process -FilePath $Setup -ArgumentList '/S' -Wait -PassThru
  Write-Host "--- setup /S (a file in use): exit $($process.ExitCode)"
  if ($process.ExitCode -ne 2) { throw "over a file in use: exit $($process.ExitCode)" }
} finally {
  $held.Close()
}
if ((Get-ChildItem -Recurse -File $install).Count -ne $before) { throw 'a refused update took files away' }
Test-Installed 'after a refused update'

# as SYSTEM, in the session of services
Set-Content "$install\left-behind.dll" 'x'
$task = 'niko-test-update'
Register-ScheduledTask -TaskName $task -Action (New-ScheduledTaskAction -Execute $Setup -Argument '--updated') `
  -Principal (New-ScheduledTaskPrincipal -UserId 'SYSTEM' -LogonType ServiceAccount -RunLevel Highest) | Out-Null
try {
  Start-ScheduledTask -TaskName $task
  foreach ($i in 1..240) {
    Start-Sleep -Milliseconds 500
    $result = (Get-ScheduledTaskInfo -TaskName $task).LastTaskResult
    # 267009: it runs; 267011: it has not run yet
    if ((Get-ScheduledTask -TaskName $task).State -eq 'Ready' -and $result -notin 267009, 267011) { break }
  }
  Write-Host "--- setup --updated (SYSTEM): exit $result"
  if ($result -ne 0) { throw "the update by SYSTEM: $result" }
} finally {
  Unregister-ScheduledTask -TaskName $task -Confirm:$false
}
if (Test-Path "$install\left-behind.dll") { throw 'the update by SYSTEM did nothing' }
Test-Installed 'updated by SYSTEM'

# a new user has no such key: the window's `reg add` makes it
if (-not (Test-Path $run)) { New-Item -Path $run | Out-Null }
New-ItemProperty -Path $run -Name Niko -Value "`"$install\niko.exe`"" -Force | Out-Null
Uninstall 'the profiles kept' '/S'
if (-not (Test-Path "$state\users")) { throw 'removal took the profiles' }
if ((Get-Item $run).GetValue('Niko')) { throw 'the start with the system stayed' }
Install 'after a removal'
Uninstall 'with the profiles' '/S', '/PURGE'
if (Test-Path $state) { throw 'the profiles stayed after /PURGE' }
Write-Host 'the installer: installed, updated, removed, purged'
