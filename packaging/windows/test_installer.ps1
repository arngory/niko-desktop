# Niko's installer on a machine of CI's (an administrator without UAC's question): silent; the service runs and the
# window reaches it; over itself with a window open; not over a file in use, not on a full disk, not where its service
# does not start, and the version before runs on each time; as SYSTEM with --updated, the way InstallUpdate starts one; by the service, asked by the window; removed with the profiles kept; removed with them.
#
#   packaging\windows\test_installer.ps1 -Setup Niko-x.y.z-x64-setup.exe -Broken Niko-9.9.9-x64-setup.exe `
#     -Newer Niko-9.9.8-x64-setup.exe
#
# Broken: a newer version whose niko-daemon.exe installs no service; Newer: one that works (ci.yml makes both).
param([Parameter(Mandatory)][string]$Setup, [Parameter(Mandatory)][string]$Broken,
  [Parameter(Mandatory)][string]$Newer)
$ErrorActionPreference = 'Stop'
if ($env:CI -ne 'true') { throw 'for CI alone: it installs the service on this machine' }
$install = Join-Path $env:ProgramFiles 'Niko'
$state = Join-Path $env:ProgramData 'Niko'
$key = 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\Niko'
$run = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
$rule = 'Niko: devices in a home network'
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
  if (Test-Path "$install\.previous") { throw "the version before stayed ($name)" }
  if (Test-Path "$install\.unfinished") { throw "the mark of an unfinished installation stayed ($name)" }
  if ((Get-Service niko-daemon).Status -ne 'Running') { throw "the service does not run ($name)" }
  # one rule for the service, however often it was installed over itself, and for link-local addresses alone
  $rules = @(Get-NetFirewallRule -DisplayName $rule -ErrorAction SilentlyContinue)
  if ($rules.Count -ne 1) { throw "$($rules.Count) firewall rules ($name)" }
  $program = ($rules[0] | Get-NetFirewallApplicationFilter).Program
  $from = ($rules[0] | Get-NetFirewallAddressFilter).RemoteAddress
  if ($rules[0].Direction -ne 'Inbound' -or $rules[0].Action -ne 'Allow' -or $rules[0].Enabled -ne 'True' -or
    $program -ne "$install\resources\daemon\niko-daemon.exe" -or "$from" -notmatch '^fe80::/(10|ffc0::)$') {
    throw "the firewall rule is another: $($rules[0].Direction) $($rules[0].Action) '$program' from '$from' ($name)"
  }
  $out = Join-Path $temp 'setup-check.out'
  $err = Join-Path $temp 'setup-check.err'
  $check = Start-Process -FilePath "$install\niko.exe" -ArgumentList '--check-daemon' -Wait -PassThru `
    -RedirectStandardOutput $out -RedirectStandardError $err
  Get-Content $out, $err | Write-Host
  if ($check.ExitCode -ne 0 -or (Get-Content $out -Raw) -notmatch 'Niko .*, API \d+, store schema [1-9]') {
    throw "the installed window does not reach the service ($name)"
  }
}

# an update that has to fail: all of the version before in its place, in the list of programs, its service running
function Test-Refused($name, $installer) {
  $before = (Get-ChildItem -Recurse -File $install).Count
  $listed = (Get-ItemProperty $key).DisplayVersion
  $process = Start-Process -FilePath $installer -ArgumentList '/S' -Wait -PassThru
  Write-Host "--- setup /S ($name): exit $($process.ExitCode)"
  if ($process.ExitCode -ne 2) { throw "setup ($name): exit $($process.ExitCode), not 2" }
  $after = (Get-ChildItem -Recurse -File $install).Count
  if ($after -ne $before) { throw "a refused update left $after files of $before ($name)" }
  $now = (Get-ItemProperty $key).DisplayVersion
  if ($now -ne $listed) { throw "the list of programs has $now, not $listed ($name)" }
}

# the uninstaller runs from a copy of itself (Un.exe; Un_A.exe of an older NSIS) and returns at once: its work is waited
# for
function Uninstall($name, $arguments) {
  Start-Process -FilePath "$install\uninstall.exe" -ArgumentList $arguments -Wait
  foreach ($i in 1..120) {
    if (-not (Test-Path $install) -and -not (Test-Path $key) -and -not (Get-Process 'Un', 'Un_*' -ErrorAction SilentlyContinue)) { break }
    Start-Sleep -Milliseconds 500
  }
  if (Test-Path $install) { Get-ChildItem -Recurse $install | Write-Host; throw "files stayed ($name)" }
  if (Test-Path $key) { throw "still in the list of programs ($name)" }
  if (Get-Service niko-daemon -ErrorAction SilentlyContinue) { throw "the service stayed ($name)" }
  if (Get-NetFirewallRule -DisplayName $rule -ErrorAction SilentlyContinue) { throw "the firewall rule stayed ($name)" }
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
  throw "not a product and a version InstallUpdate can read: '$($version.ProductName)' '$($version.FileVersion)'"
}
if ((Get-ItemProperty $key).DisplayVersion -ne $version.FileVersion.Trim()) { throw 'the list of programs has another version' }

# over itself: a window open, a file of another version left behind
Set-Content "$install\left-behind.dll" 'x'
$window = Start-Process -FilePath "$install\niko.exe" -PassThru
# a program that only stands in the folder keeps Windows from renaming it, and an update from nothing
$stands = Start-Process -FilePath cmd.exe -ArgumentList '/k' -WorkingDirectory $install -PassThru
Start-Sleep -Seconds 5
if ($window.HasExited) { throw "the window did not stay open: exit $($window.ExitCode)" }
Install 'over itself'
if (-not $window.WaitForExit(5000)) { throw 'the old window outlived the update' }
if (Test-Path "$install\left-behind.dll") { throw 'a file of the version before stayed' }
Stop-Process $stands

# a file another program holds open: refused, all of the version before in its place and its service running
$held = [IO.File]::Open("$install\niko.exe", 'Open', 'Read', 'Read')
try {
  Test-Refused 'a file in use' $Setup
} finally {
  $held.Close()
}
Test-Installed 'after a file in use'

# the disk fills up while the files are unpacked
$drive = $env:SystemDrive.Substring(0, 1)
$filler = "${drive}:\niko-test-filler"
$size = (Get-ChildItem -Recurse -File $install | Measure-Object -Property Length -Sum).Sum
# room for the installer's own unpacked copy of its data, and for a part of the files
$room = [long]($size * 1.4)
fsutil file createnew $filler ([long](Get-PSDrive $drive).Free - $room) | Write-Host
try {
  if ((Get-PSDrive $drive).Free -gt $size * 1.5) { throw 'the disk was not filled' }
  Test-Refused 'a full disk' $Setup
} finally {
  Remove-Item $filler -ErrorAction SilentlyContinue
}
Test-Installed 'after a full disk'

# a newer version whose service does not start
Test-Refused 'a service that does not start' $Broken
Test-Installed 'after a service that does not start'

# an installer cut short in the middle: a piece in the place of the version set aside, which is what stays
function Set-VersionAside {
  Stop-Service niko-daemon
  Get-Process niko-daemon -ErrorAction SilentlyContinue | Wait-Process -Timeout 20
  New-Item -ItemType Directory "$install\.previous" | Out-Null
  # Windows lets go of the files of a program that has just ended a moment later
  foreach ($entry in Get-ChildItem $install -Exclude '.previous') {
    foreach ($i in 1..40) {
      try { Move-Item $entry.FullName "$install\.previous\"; break } catch { if ($i -eq 40) { throw }; Start-Sleep -Milliseconds 500 }
    }
  }
}
Set-VersionAside
Set-Content "$install\piece.dll" 'x'
Set-Content "$install\.unfinished" ''
$process = Start-Process -FilePath $Broken -ArgumentList '/S' -Wait -PassThru
if ($process.ExitCode -ne 2) { throw "over a piece of an installation: exit $($process.ExitCode)" }
if (Test-Path "$install\piece.dll") { throw 'the piece of an installation stayed' }
Test-Installed 'after an installer cut short'
if (-not (Get-ItemProperty $key).LastError) { throw 'the installer left no word of why it failed' }

# cut short later, its files all written: what is in the place runs, and is what stays, not the one set aside before it
New-Item -ItemType Directory "$install\.previous" | Out-Null
Set-Content "$install\.previous\niko.exe" 'x'
Test-Refused 'over a whole version with an older one set aside' $Broken
Test-Installed 'after an installer cut short at its service'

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

# by the service, as the window's settings ask it to: the same version refused, a newer one installed over the window
function Ask-Update($installer) {
  $out = Join-Path $temp 'update.out'
  $err = Join-Path $temp 'update.err'
  $process = Start-Process -FilePath "$install\niko.exe" -ArgumentList '--install-update', "`"$installer`"" -PassThru `
    -RedirectStandardOutput $out -RedirectStandardError $err
  if (-not $process.WaitForExit(120000)) { throw 'the window did not hear from the service of its update' }
  $said = (Get-Content $out, $err) -join ' '
  Write-Host "--- niko --install-update: $said"
  $said
}
if ((Ask-Update $Setup) -notmatch 'notNewer') { throw 'the service took the version installed for an update' }
Test-Installed 'after an update that is not newer'
Set-Content "$install\left-behind.dll" 'x'
$window = Start-Process -FilePath "$install\niko.exe" -PassThru
# it is up: the update is asked for beside a window that is open
foreach ($i in 1..60) {
  $window.Refresh()
  if ($window.MainWindowHandle -ne 0) { break }
  Start-Sleep -Milliseconds 500
}
if ($window.HasExited -or $window.MainWindowHandle -eq 0) { throw 'the window did not open' }
# the installer ends the windows and stops the service: what this one said may be cut, but not a refusal
if ((Ask-Update $Newer) -match 'notNewer|anotherSigner') { throw 'the service refused the update' }
foreach ($i in 1..240) {
  if ((Get-ItemProperty $key).DisplayVersion -eq '9.9.8' -and -not (Test-Path "$install\.previous") -and
    (Get-Service niko-daemon -ErrorAction SilentlyContinue).Status -eq 'Running') { break }
  Start-Sleep -Milliseconds 500
}
if ((Get-ItemProperty $key).DisplayVersion -ne '9.9.8') { throw 'the service did not install the update' }
if (-not $window.WaitForExit(5000)) { throw 'the old window outlived the update by the service' }
if (Test-Path "$install\left-behind.dll") { throw 'a file of the version before stayed' }
Test-Installed 'updated by the service'

# a new user has no such key: the window's `reg add` makes it
if (-not (Test-Path $run)) { New-Item -Path $run | Out-Null }
New-ItemProperty -Path $run -Name Niko -Value "`"$install\niko.exe`"" -Force | Out-Null
Uninstall 'the profiles kept' '/S'
if (-not (Test-Path "$state\users")) { throw 'removal took the profiles' }
if ((Get-Item $run).GetValue('Niko')) { throw 'the start with the system stayed' }
Install 'after a removal'
Uninstall 'with the profiles' '/S', '/PURGE'
if (Test-Path $state) { throw 'the profiles stayed after /PURGE' }

# a folder the user chose: refused where the user could change it, taken in a drive's root
$refused = Join-Path $env:USERPROFILE 'Niko'
$process = Start-Process -FilePath $Setup -ArgumentList '/S', "/D=$refused" -Wait -PassThru
if ($process.ExitCode -ne 2 -or (Test-Path $refused) -or (Test-Path $key)) { throw "installed into ${refused}: $($process.ExitCode)" }
$install = "$env:SystemDrive\Niko"
$process = Start-Process -FilePath $Setup -ArgumentList '/S', "/D=$install" -Wait -PassThru
if ($process.ExitCode -ne 0) { throw "setup into ${install}: exit $($process.ExitCode)" }
Test-Installed 'in a folder of the user''s choice'
Install 'over itself there'
Uninstall 'from there' '/S', '/PURGE'

# without the service, and still without it after an update
$install = Join-Path $env:ProgramFiles 'Niko'
foreach ($arguments in @('/S', '/NOSERVICE'), @('/S')) {
  $process = Start-Process -FilePath $Setup -ArgumentList $arguments -Wait -PassThru
  if ($process.ExitCode -ne 0) { throw "setup $arguments without the service: exit $($process.ExitCode)" }
  if (Get-Service niko-daemon -ErrorAction SilentlyContinue) { throw "the service is there ($arguments)" }
}
Uninstall 'without the service' '/S'
Write-Host 'the installer: installed, updated, removed, purged, put elsewhere, without the service'
