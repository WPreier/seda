# Seda Security Policy

## Scope and trust boundary

Seda is a static in-memory **HTTP** backend. It does not terminate TLS, parse
certificates, or manage private keys. Public TLS belongs at the companion
[SeDat](https://github.com/WPreier/sedat) edge; Seda must remain on loopback or
an explicitly trusted private network.

Do not introduce TLS or cryptographic implementations into Seda without a new
threat model and architecture decision. `deny.toml` blocks obsolete algorithms
and TLS/PKI crates that do not belong in this HTTP-only process. If PEM support
ever becomes necessary, use the `rustls-pki-types` PEM APIs. If time handling
becomes necessary, evaluate `time` or `jiff` against the required MSRV and
feature set.

The embedded SeDat documents correctly reject TLS 1.0/1.1, SSLv2/3, and an
OpenSSL hard dependency. Their TLS 1.2/1.3 guidance is not replaced by this
Seda audit; any edge-policy migration belongs in the SeDat repository and
requires separate compatibility testing.

## Reproducible security report

The report covers first-party checks, the complete Cargo graph, RustSec
advisories, license/source/banned-crate policy, and a CycloneDX SBOM.

Install the independently versioned tools:

```bash
cargo install --locked cargo-audit --version 0.23.0
cargo install --locked cargo-deny --version 0.22.3
cargo install --locked cargo-cyclonedx --version 0.5.10
```

Run on Linux:

```bash
./scripts/security-report.sh
```

Run on Windows from a Developer PowerShell (or after loading the MSVC
environment):

```powershell
.\scripts\security-report.ps1
```

Reports are written below `security-reports/<UTC timestamp>/` and intentionally
ignored by Git. Each report includes:

- `SUMMARY.md`, toolchain/commit identity, formatting, Clippy, and test results;
- `dependency-tree.txt` and `cargo-metadata.json` for all direct and transitive
  normal/build/dev dependencies;
- `cargo-audit.json` (RustSec), `cargo-deny.log`, and source-policy scans;
- `seda.cdx.json`, a CycloneDX JSON SBOM.

A missing scanner or SBOM generator makes the script fail. Review every
documentation crypto reference listed by the report; policy documents
intentionally name prohibited algorithms.

## Update and review policy

- Run the report before every release and after every dependency change.
- Review direct dependencies and notable transitive/native-code additions.
- Do not ignore RustSec advisories, yanked crates, unknown registries, unknown
  Git sources, or banned crates without a documented, time-limited exception.
- Keep `Cargo.lock` committed. Verify lockfile changes in code review.
- Dynamic loading is outside Seda's design and must not be added.

## Reporting a vulnerability

Report vulnerabilities privately to <preier@ppc.at>. Do not publish exploit
details before a fixed release is available.
