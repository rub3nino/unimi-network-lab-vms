# Shared helpers for UniMi network-lab Windows import scripts.
# Dot-source from Import-*.ps1 — do not execute directly.

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Get-RepoRoot {
    $here = $PSScriptRoot
    if (-not $here) { $here = Split-Path -Parent $MyInvocation.MyCommand.Path }
    return (Resolve-Path (Join-Path $here '..\..')).Path
}

function Get-VmsJsonPath {
    return (Join-Path (Get-RepoRoot) 'vms.json')
}

function Get-VmProfile {
    param(
        [Parameter(Mandatory = $true)]
        [string]$VmId
    )
    $jsonPath = Get-VmsJsonPath
    if (-not (Test-Path -LiteralPath $jsonPath)) {
        throw "Missing profile file: $jsonPath"
    }
    $data = Get-Content -LiteralPath $jsonPath -Raw | ConvertFrom-Json
    $vm = $data.vms.$VmId
    if (-not $vm) {
        $known = ($data.vms.PSObject.Properties.Name) -join ', '
        throw "Unknown VM id '$VmId'. Known: $known"
    }
    return $vm
}

function Test-IsAdministrator {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Require-Command {
    param([Parameter(Mandatory = $true)][string]$Name)
    if (-not (Get-Command $Name -ErrorAction SilentlyContinue)) {
        throw "Required command not found: $Name"
    }
}

function Resolve-OvaPath {
    param([Parameter(Mandatory = $true)][string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) {
        throw "OVA not found: $Path"
    }
    return (Resolve-Path -LiteralPath $Path).Path
}

function Write-Info {
    param([string]$Message)
    Write-Host "==> $Message"
}

function Write-WarnMsg {
    param([string]$Message)
    Write-Warning $Message
}

function Find-VmdkInDirectory {
    param(
        [Parameter(Mandatory = $true)][string]$Directory,
        [Parameter(Mandatory = $true)][string]$ExpectedName
    )
    $direct = Join-Path $Directory $ExpectedName
    if (Test-Path -LiteralPath $direct) {
        return (Resolve-Path -LiteralPath $direct).Path
    }
    $match = Get-ChildItem -LiteralPath $Directory -Recurse -Filter $ExpectedName -File -ErrorAction SilentlyContinue |
        Select-Object -First 1
    if ($match) { return $match.FullName }

    $any = Get-ChildItem -LiteralPath $Directory -Recurse -Filter '*.vmdk' -File -ErrorAction SilentlyContinue |
        Select-Object -First 1
    if ($any) {
        Write-WarnMsg "Expected disk '$ExpectedName' not found; using $($any.FullName)"
        return $any.FullName
    }
    throw "No VMDK found under $Directory (expected '$ExpectedName')"
}

function Expand-OvaArchive {
    param(
        [Parameter(Mandatory = $true)][string]$OvaPath,
        [Parameter(Mandatory = $true)][string]$Destination
    )
    # OVA is a tar archive. Prefer tar.exe (Windows 10+), else 7z if present.
    New-Item -ItemType Directory -Force -Path $Destination | Out-Null
    if (Get-Command tar -ErrorAction SilentlyContinue) {
        Write-Info "Extracting OVA with tar → $Destination"
        & tar -xf $OvaPath -C $Destination
        if ($LASTEXITCODE -ne 0) { throw "tar extraction failed (exit $LASTEXITCODE)" }
        return
    }
    if (Get-Command 7z -ErrorAction SilentlyContinue) {
        Write-Info "Extracting OVA with 7z → $Destination"
        & 7z x -y "-o$Destination" $OvaPath | Out-Null
        return
    }
    throw "Need tar.exe (Windows 10+) or 7-Zip (7z) to extract the .ova"
}
