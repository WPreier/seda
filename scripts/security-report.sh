#!/usr/bin/env bash
# Copyright 2026 Wolfgang Preier and the Seda Authors
# SPDX-License-Identifier: Apache-2.0

set -u -o pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
STAMP="$(date -u +%Y%m%dT%H%M%SZ)"
OUT="${1:-"$ROOT/security-reports/$STAMP"}"
mkdir -p "$OUT"
cd "$ROOT"

failed=0
summary="$OUT/SUMMARY.md"
printf '# Seda security report\n\nGenerated: `%s`\n\n' "$STAMP" >"$summary"

record() {
    local name="$1"
    local result="$2"
    printf -- '- %s: **%s**\n' "$name" "$result" >>"$summary"
}

run_logged() {
    local name="$1"
    shift
    if "$@" >"$OUT/$name.log" 2>&1; then
        record "$name" PASS
    else
        record "$name" FAIL
        failed=1
    fi
}

{
    rustc --version --verbose
    cargo --version --verbose
    git rev-parse HEAD
    git status --short --branch
} >"$OUT/environment.txt" 2>&1

run_logged fmt cargo fmt --all -- --check
run_logged clippy cargo clippy --all-targets --all-features -- -D warnings
run_logged tests cargo test --all-targets --all-features

cargo tree --all-features --edges normal,build,dev >"$OUT/dependency-tree.txt" 2>&1
cargo metadata --format-version 1 --all-features >"$OUT/cargo-metadata.json" \
    2>"$OUT/cargo-metadata.stderr"

code_pattern='(^|[^[:alnum:]_])(rustls[-_]pemfile|chrono|openssl|md5|sha-?1|rc4|3des|des|rsa|ecdsa)([^[:alnum:]_]|$)|tls[[:space:]]*1\.[01]|sslv[23]'
if git grep -nEI "$code_pattern" -- '*.rs' Cargo.toml >"$OUT/forbidden-code-scan.txt" 2>&1; then
    record forbidden-code-scan FAIL
    failed=1
elif [[ $? -eq 1 ]]; then
    record forbidden-code-scan PASS
else
    record forbidden-code-scan ERROR
    failed=1
fi

# Documentation references are retained for human review because policy documents
# intentionally name prohibited algorithms while explaining their migration.
git grep -nEI "$code_pattern" -- '*.md' >"$OUT/documentation-crypto-references.txt" 2>&1 || true
record documentation-crypto-reference-list REVIEW

if cargo audit --version >"$OUT/cargo-audit-version.txt" 2>&1; then
    if cargo audit --json >"$OUT/cargo-audit.json" 2>"$OUT/cargo-audit.stderr"; then
        record cargo-audit PASS
    else
        record cargo-audit FAIL
        failed=1
    fi
else
    record cargo-audit MISSING
    failed=1
fi

if cargo deny --version >"$OUT/cargo-deny-version.txt" 2>&1; then
    run_logged cargo-deny cargo deny check
else
    record cargo-deny MISSING
    failed=1
fi

if cargo cyclonedx --version >"$OUT/cargo-cyclonedx-version.txt" 2>&1; then
    sbom_name="seda-sbom-$STAMP"
    if cargo cyclonedx --format json --all --all-features --target all \
        --override-filename "$sbom_name" >"$OUT/cargo-cyclonedx.log" 2>&1; then
        mv "$ROOT/$sbom_name.json" "$OUT/seda.cdx.json"
        record cyclonedx-sbom PASS
    else
        record cyclonedx-sbom FAIL
        failed=1
    fi
else
    record cyclonedx-sbom MISSING
    failed=1
fi

printf '\nMachine-readable dependency inventory: `cargo-metadata.json`.\n' >>"$summary"
printf 'Standard SBOM (when the tool is installed): `seda.cdx.json`.\n' >>"$summary"

printf 'Security report: %s\n' "$OUT"
exit "$failed"
