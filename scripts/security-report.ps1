# Copyright 2026 Wolfgang Preier and the Seda Authors
# SPDX-License-Identifier: Apache-2.0

[CmdletBinding()]
param(
    [string]$OutputDirectory
)

$ErrorActionPreference = "Stop"
$root = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$stamp = (Get-Date).ToUniversalTime().ToString("yyyyMMddTHHmmssZ")
if (-not $OutputDirectory) {
    $OutputDirectory = Join-Path $root "security-reports\$stamp"
}
New-Item -ItemType Directory -Force -Path $OutputDirectory | Out-Null
Set-Location $root

$script:Failed = $false
$summary = Join-Path $OutputDirectory "SUMMARY.md"
$cargoWithMsvc = Join-Path $PSScriptRoot "cargo-with-msvc.ps1"
@"
# Seda security report

Generated: ``$stamp``

"@ | Set-Content -Encoding utf8 $summary

function Add-Result {
    param([string]$Name, [string]$Result)
    "- ${Name}: **${Result}**" | Add-Content -Encoding utf8 $summary
}

function Invoke-Logged {
    param([string]$Name, [scriptblock]$Command)
    $log = Join-Path $OutputDirectory "$Name.log"
    & $Command *> $log
    if ($LASTEXITCODE -eq 0) {
        Add-Result $Name "PASS"
    } else {
        Add-Result $Name "FAIL"
        $script:Failed = $true
    }
}

& rustc --version --verbose *> (Join-Path $OutputDirectory "environment.txt")
& cargo --version --verbose *>> (Join-Path $OutputDirectory "environment.txt")
& git rev-parse HEAD *>> (Join-Path $OutputDirectory "environment.txt")
& git status --short --branch *>> (Join-Path $OutputDirectory "environment.txt")

Invoke-Logged "fmt" { & $cargoWithMsvc fmt --all -- --check }
$previousRustFlags = $env:RUSTFLAGS
$env:RUSTFLAGS = "-D warnings"
Invoke-Logged "clippy" { & $cargoWithMsvc clippy --all-targets --all-features }
$env:RUSTFLAGS = $previousRustFlags
Invoke-Logged "tests" { & $cargoWithMsvc test --all-targets --all-features }

$dependencyTree = Join-Path $OutputDirectory "dependency-tree.txt"
$metadataError = Join-Path $OutputDirectory "cargo-metadata.stderr"
$metadataJson = Join-Path $OutputDirectory "cargo-metadata.json"
& cargo tree --all-features --edges normal,build,dev *> $dependencyTree
& cargo metadata --format-version 1 --all-features 2> $metadataError |
    Set-Content -Encoding utf8 $metadataJson

$pattern = '(^|[^[:alnum:]_])(rustls[-_]pemfile|chrono|openssl|md5|sha-?1|rc4|3des|des|rsa|ecdsa)([^[:alnum:]_]|$)|tls[[:space:]]*1\.[01]|sslv[23]'
$codeScan = Join-Path $OutputDirectory "forbidden-code-scan.txt"
& git grep -nEI $pattern -- "*.rs" "Cargo.toml" *> $codeScan
if ($LASTEXITCODE -eq 0) {
    Add-Result "forbidden-code-scan" "FAIL"
    $script:Failed = $true
} elseif ($LASTEXITCODE -eq 1) {
    Add-Result "forbidden-code-scan" "PASS"
} else {
    Add-Result "forbidden-code-scan" "ERROR"
    $script:Failed = $true
}

$documentationScan = Join-Path $OutputDirectory "documentation-crypto-references.txt"
& git grep -nEI $pattern -- "*.md" *> $documentationScan
Add-Result "documentation-crypto-reference-list" "REVIEW"

& cargo audit --version *> (Join-Path $OutputDirectory "cargo-audit-version.txt")
if ($LASTEXITCODE -eq 0) {
    $auditError = Join-Path $OutputDirectory "cargo-audit.stderr"
    $auditJson = Join-Path $OutputDirectory "cargo-audit.json"
    & cargo audit --json 2> $auditError | Set-Content -Encoding utf8 $auditJson
    if ($LASTEXITCODE -eq 0) {
        Add-Result "cargo-audit" "PASS"
    } else {
        Add-Result "cargo-audit" "FAIL"
        $script:Failed = $true
    }
} else {
    Add-Result "cargo-audit" "MISSING"
    $script:Failed = $true
}

& cargo deny --version *> (Join-Path $OutputDirectory "cargo-deny-version.txt")
if ($LASTEXITCODE -eq 0) {
    Invoke-Logged "cargo-deny" { & cargo deny check }
} else {
    Add-Result "cargo-deny" "MISSING"
    $script:Failed = $true
}

$cyclonedxVersion = Join-Path $OutputDirectory "cargo-cyclonedx-version.txt"
& cargo cyclonedx --version *> $cyclonedxVersion
if ($LASTEXITCODE -eq 0) {
    $sbomName = "seda-sbom-$stamp"
    $cyclonedxLog = Join-Path $OutputDirectory "cargo-cyclonedx.log"
    & cargo cyclonedx --format json --all --all-features --target all `
        --override-filename $sbomName *> $cyclonedxLog
    if ($LASTEXITCODE -eq 0) {
        Move-Item "$root\$sbomName.json" (Join-Path $OutputDirectory "seda.cdx.json")
        Add-Result "cyclonedx-sbom" "PASS"
    } else {
        Add-Result "cyclonedx-sbom" "FAIL"
        $script:Failed = $true
    }
} else {
    Add-Result "cyclonedx-sbom" "MISSING"
    $script:Failed = $true
}

@"

Machine-readable dependency inventory: ``cargo-metadata.json``.
Standard SBOM (when the tool is installed): ``seda.cdx.json``.
"@ | Add-Content -Encoding utf8 $summary

Write-Host "Security report: $OutputDirectory"
if ($script:Failed) { exit 1 }
