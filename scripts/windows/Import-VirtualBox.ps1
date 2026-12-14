#Requires -Version 5.1
<#
.SYNOPSIS
    Import a UniMi networking-course OVA into VirtualBox on Windows.

.DESCRIPTION
    Uses VBoxManage import. Does not embed passwords or download URLs.
    Obtain the .ova from official UniMi course channels (Ariel / teacher instructions).

.PARAMETER OvaPath
    Local path to the .ova file.

.PARAMETER VmId
    Profile id from vms.json: labreti2019 or reti-e-cloud.

.PARAMETER Name
    VirtualBox VM name (defaults to profile display_name).

.PARAMETER Start
    Start the VM after import.

.PARAMETER DryRun
    Print planned commands without executing them.

.EXAMPLE
    .\Import-VirtualBox.ps1 -OvaPath D:\isos\labreti2019.ova -VmId labreti2019
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$OvaPath,

    [Parameter(Mandatory = $true)]
    [ValidateSet('labreti2019', 'reti-e-cloud')]
    [string]$VmId,

    [string]$Name,

    [switch]$Start,

    [switch]$DryRun
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

. (Join-Path $PSScriptRoot 'Common.ps1')

$profile = Get-VmProfile -VmId $VmId
if (-not $Name) { $Name = [string]$profile.display_name }
$OvaPath = Resolve-OvaPath -Path $OvaPath

Write-Info "VM profile: $VmId ($($profile.guest_os))"
Write-Info "Target VirtualBox name: $Name"
Write-Info "Suggested resources: $($profile.vcpu) vCPU / $($profile.memory_mb) MiB"
Write-Info "Login user (no password in repo): $($profile.login_user)"

if ($DryRun) {
    Write-Host @"
DRY-RUN plan:
  VBoxManage import `"$OvaPath`" --vsys 0 --vmname `"$Name`"
  VBoxManage modifyvm `"$Name`" --cpus $($profile.vcpu) --memory $($profile.memory_mb)
"@
    exit 0
}

Require-Command -Name 'VBoxManage'

$existing = & VBoxManage showvminfo $Name 2>$null
if ($LASTEXITCODE -eq 0) {
    throw "A VirtualBox VM named '$Name' already exists. Pass -Name or remove the old VM."
}

Write-Info 'Importing OVA (may take several minutes)…'
& VBoxManage import $OvaPath --vsys 0 --vmname $Name
if ($LASTEXITCODE -ne 0) { throw "VBoxManage import failed (exit $LASTEXITCODE)" }

Write-Info 'Applying recommended CPU/RAM from vms.json'
& VBoxManage modifyvm $Name --cpus $profile.vcpu --memory $profile.memory_mb
if ($LASTEXITCODE -ne 0) { throw "VBoxManage modifyvm failed (exit $LASTEXITCODE)" }

Write-Info 'Import complete.'
& VBoxManage showvminfo $Name | Select-String -Pattern '^(Name:|Guest OS:|Memory size:|Number of CPUs:|Firmware:|NIC 1:)'

if ($Start) {
    Write-Info 'Starting VM…'
    & VBoxManage startvm $Name --type gui
}
else {
    Write-Info "Start when ready: VBoxManage startvm `"$Name`" --type gui"
}

Write-Info "Login: $($profile.login_user) (password from course material)"
Write-WarnMsg 'If VirtualBox reports VT-x / AMD-V errors, disable Hyper-V / Memory Integrity conflicts or enable virtualization in firmware. See docs/en/troubleshooting.md.'
