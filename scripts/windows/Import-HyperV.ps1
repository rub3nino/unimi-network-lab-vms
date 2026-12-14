#Requires -Version 5.1
<#
.SYNOPSIS
    Convert a UniMi networking-course OVA and create a Generation 1 Hyper-V VM.

.DESCRIPTION
    Extracts the OVA, converts VMDK → VHDX with qemu-img, and creates a Gen 1 VM
    (legacy BIOS). Untested end-to-end by the author in every Windows SKU —
    commands follow Microsoft Hyper-V and qemu-img documentation.

    WSL is NOT a substitute for these full Linux VMs (no nested VirtualBox/KVM
    lab topology as shipped). See docs/en/windows-hyperv.md.

.PARAMETER OvaPath
    Local path to the .ova file.

.PARAMETER VmId
    Profile id from vms.json: labreti2019 or reti-e-cloud.

.PARAMETER Name
    Hyper-V VM name (defaults to profile display_name).

.PARAMETER WorkDir
    Working directory for extract/convert.

.PARAMETER SwitchName
    Existing Hyper-V virtual switch name (default: Default Switch if present).

.PARAMETER UseLegacyNetworkAdapter
    Attach a legacy network adapter instead of a synthetic one.

.PARAMETER Start
    Start the VM after creation.

.PARAMETER DryRun
    Print planned actions only.

.EXAMPLE
    .\Import-HyperV.ps1 -OvaPath D:\isos\reti.ova -VmId reti-e-cloud -SwitchName 'Default Switch'
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$OvaPath,

    [Parameter(Mandatory = $true)]
    [ValidateSet('labreti2019', 'reti-e-cloud')]
    [string]$VmId,

    [string]$Name,

    [string]$WorkDir,

    [string]$SwitchName,

    [switch]$UseLegacyNetworkAdapter,

    [switch]$KeepExtract,

    [switch]$Start,

    [switch]$DryRun
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

. (Join-Path $PSScriptRoot 'Common.ps1')

$profile = Get-VmProfile -VmId $VmId
if (-not $Name) { $Name = [string]$profile.display_name }

$repoRoot = Get-RepoRoot
if (-not $WorkDir) {
    $WorkDir = Join-Path $repoRoot "work\$Name"
}
$extractDir = Join-Path $WorkDir 'extract'
$vhdxPath = Join-Path $WorkDir "$Name.vhdx"

Write-Info "VM profile: $VmId ($($profile.guest_os))"
Write-Info "Hyper-V name: $Name (Generation 1 = legacy BIOS)"
Write-Info "Resources: $($profile.vcpu) vCPU / $($profile.memory_mb) MiB"
Write-Info "Login user (no password in repo): $($profile.login_user)"
Write-WarnMsg 'Hyper-V path: conversion and Gen 1 create are scripted; full GUI validation is marked untested by the author where noted in docs.'

if ($DryRun) {
    Write-Host @"
DRY-RUN plan:
  1. Require elevated PowerShell (administrator)
  2. Expand OVA → $extractDir
  3. Locate disk '$($profile.disk_vmdk_name)' (quote paths with spaces)
  4. qemu-img convert -p -f vmdk -O vhdx <vmdk> $vhdxPath
  5. New-VM -Name $Name -Generation 1 -MemoryBytes $($profile.memory_mb * 1MB) -VHDPath $vhdxPath
  6. Set-VMProcessor -VMName $Name -Count $($profile.vcpu)
  7. Connect to switch (Default Switch or -SwitchName)
  Note: Prefer Gen 1. Gen 2 is UEFI and often fails to boot these images.
"@
    exit 0
}

if (-not (Test-IsAdministrator)) {
    throw 'Import-HyperV.ps1 must run in an elevated PowerShell session (Run as administrator).'
}

$OvaPath = Resolve-OvaPath -Path $OvaPath

Require-Command -Name 'qemu-img'
Require-Command -Name 'Get-VM'

if (Get-VM -Name $Name -ErrorAction SilentlyContinue) {
    throw "A Hyper-V VM named '$Name' already exists. Choose -Name or remove the old VM."
}

New-Item -ItemType Directory -Force -Path $WorkDir | Out-Null
$hasVmdk = $false
if (Test-Path -LiteralPath $extractDir) {
    $hasVmdk = [bool](Get-ChildItem -LiteralPath $extractDir -Recurse -Filter '*.vmdk' -File -ErrorAction SilentlyContinue | Select-Object -First 1)
}
if (-not $hasVmdk) {
    if (Test-Path -LiteralPath $extractDir) {
        Remove-Item -LiteralPath $extractDir -Recurse -Force
    }
    Expand-OvaArchive -OvaPath $OvaPath -Destination $extractDir
}
else {
    Write-Info "Reusing previous extract: $extractDir"
}

$vmdk = Find-VmdkInDirectory -Directory $extractDir -ExpectedName ([string]$profile.disk_vmdk_name)
Write-Info "Disk: $vmdk"
& qemu-img info $vmdk

if (-not (Test-Path -LiteralPath $vhdxPath)) {
    Write-Info 'Converting VMDK → VHDX (may take several minutes)…'
    & qemu-img convert -p -f vmdk -O vhdx $vmdk $vhdxPath
    if ($LASTEXITCODE -ne 0) { throw "qemu-img convert failed (exit $LASTEXITCODE)" }
}
else {
    Write-Info "VHDX already exists, skipping convert: $vhdxPath"
}

$memoryBytes = [int64]$profile.memory_mb * 1MB
Write-Info 'Creating Generation 1 Hyper-V VM…'
$vm = New-VM -Name $Name -Generation 1 -MemoryStartupBytes $memoryBytes -VHDPath $vhdxPath
Set-VMProcessor -VMName $Name -Count ([int]$profile.vcpu)

# Network
if (-not $SwitchName) {
    $default = Get-VMSwitch -Name 'Default Switch' -ErrorAction SilentlyContinue
    if ($default) { $SwitchName = 'Default Switch' }
}
if ($SwitchName) {
    if ($UseLegacyNetworkAdapter) {
        Write-Info "Adding legacy network adapter on switch '$SwitchName'"
        # Remove default synthetic adapter then add legacy
        Get-VMNetworkAdapter -VMName $Name | Remove-VMNetworkAdapter -Confirm:$false
        Add-VMNetworkAdapter -VMName $Name -IsLegacy $true -SwitchName $SwitchName
    }
    else {
        Write-Info "Connecting synthetic adapter to '$SwitchName' (Ubuntu includes Hyper-V drivers on modern kernels)"
        Connect-VMNetworkAdapter -VMName $Name -SwitchName $SwitchName
    }
}
else {
    Write-WarnMsg 'No virtual switch specified/found. Attach one later with Connect-VMNetworkAdapter.'
}

if (-not $KeepExtract) {
    Write-Info 'Removing extract directory (VHDX kept).'
    Remove-Item -LiteralPath $extractDir -Recurse -Force -ErrorAction SilentlyContinue
}

if ($Start) {
    Start-VM -Name $Name
    Write-Info "VM started. Connect with: vmconnect.exe localhost `"$Name`""
}
else {
    Write-Info "Created. Start with: Start-VM -Name `"$Name`""
}

Write-Info "Login: $($profile.login_user) (password from course material)"
Write-Info "VHDX: $vhdxPath"
