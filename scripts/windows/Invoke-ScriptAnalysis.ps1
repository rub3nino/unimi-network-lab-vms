#Requires -Version 5.1
<#
.SYNOPSIS
    Run PSScriptAnalyzer on scripts/windows (used by CI and local checks).
#>
[CmdletBinding()]
param(
    [ValidateSet('Error', 'Warning', 'Information', 'ParseError')]
    [string[]]$FailOnSeverity = @('Error')
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$target = $PSScriptRoot

Import-Module PSScriptAnalyzer -ErrorAction Stop
$results = @(Invoke-ScriptAnalyzer -Path $target -Recurse -Severity @('Error', 'Warning', 'Information'))

if ($results.Count -gt 0) {
    $results | Format-Table -AutoSize | Out-String | Write-Host
}

$fail = @($results | Where-Object { $FailOnSeverity -contains $_.Severity.ToString() })
if ($fail.Count -gt 0) {
    Write-Error ("PSScriptAnalyzer failed with {0} finding(s) at severity: {1}" -f $fail.Count, ($FailOnSeverity -join ', '))
    exit 1
}

Write-Host ("PSScriptAnalyzer OK ({0} informational/warning findings below fail threshold)" -f $results.Count)
exit 0
