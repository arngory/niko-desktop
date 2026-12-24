# The signed files of a release as a user gets them (release.yml, job windows; ci.yml, job installer): Certificate on the
# programs, the installed window reaches its service, the portable one a daemon of its own, each through its own way.
param([Parameter(Mandatory)][string]$Release, [Parameter(Mandatory)][string]$Version,
  [string]$Certificate = "$PSScriptRoot\niko-codesign.pem")
$ErrorActionPreference = 'Stop'
$pem = Get-Content $Certificate -Raw
$want = [Security.Cryptography.X509Certificates.X509Certificate2]::CreateFromPem($pem).Thumbprint

function Expect-Signed($file) {
  $signature = Get-AuthenticodeSignature $file
  # the certificate is the project's own and no root of this machine knows it; a changed file is HashMismatch
  if ($signature.SignerCertificate.Thumbprint -ne $want) { throw "not signed with ${Certificate}: $file" }
  if ($signature.Status -notin 'Valid', 'UnknownError', 'NotTrusted') { throw "${file}: $($signature.Status)" }
}

function Expect-Daemon($window, $name) {
  $out = "$env:RUNNER_TEMP\release-$name.out"
  $err = "$env:RUNNER_TEMP\release-$name.err"
  $process = Start-Process $window '--check-daemon' -Wait -PassThru -RedirectStandardOutput $out -RedirectStandardError $err
  Write-Host "--- $name, exit $($process.ExitCode)"
  Get-Content $out, $err | Write-Host
  if ($process.ExitCode -ne 0 -or (Get-Content $out -Raw) -notmatch 'Niko .*, API \d+, store schema [1-9]') {
    throw "the window does not reach its daemon ($name)"
  }
}

# the portable one first: no service is on this machine yet
$folder = "$env:RUNNER_TEMP\portable"
Expand-Archive "$Release\Niko-$Version-x64-portable.zip" $folder
$portable = "$folder\Niko-$Version"
Expect-Signed "$portable\niko.exe"
Expect-Signed "$portable\resources\daemon\niko-daemon.exe"
Expect-Daemon "$portable\niko.exe" 'portable'

$setup = "$Release\Niko-$Version-x64-setup.exe"
Expect-Signed $setup
$process = Start-Process $setup '/S' -Wait -PassThru
if ($process.ExitCode -ne 0) { throw "the installer: exit $($process.ExitCode)" }
$installed = Join-Path $env:ProgramFiles 'Niko'
Expect-Signed "$installed\niko.exe"
Expect-Signed "$installed\resources\daemon\niko-daemon.exe"
if ((Get-Service niko-daemon).Status -ne 'Running') { throw 'the service does not run' }
Expect-Daemon "$installed\niko.exe" 'installed'
