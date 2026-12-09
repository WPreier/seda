# Seda Security Policy

## Scope and trust boundary

Seda is a static in-memory **HTTP** backend. It does not terminate TLS, parse
certificates, or manage private keys. Public TLS belongs at the companion
[SeDat](https://github.com/WPreier/sedat) edge; Seda must remain on loopback or
an explicitly trusted private network.

Do not introduce TLS or cryptographic implementations into Seda without a new
threat model and architecture decision. New RSA, ECDSA, OpenSSL, `chrono`, or
`rustls-pemfile` dependencies are denied by [`deny.toml`](deny.toml). If PEM
support ever becomes necessary, use the `rustls-pki-types` PEM APIs. If time
handling becomes necessary, evaluate `time` or `jiff` against the required
MSRV and feature set.

## Cryptographic direction for the Seda/SeDat stack

Seda currently contains no RSA or ECDSA implementation. Existing RSA/ECDSA
certificates, if any, are an **edge concern in SeDat** and must be migrated
without pretending that Ed25519 and X25519 are interchangeable:

- Ed25519 is a signature algorithm for certificates/signatures.
- X25519 is an ephemeral key-agreement group.
- TLS 1.3 defines the transport protocol; it does not by itself choose the
  certificate signature algorithm.

Migration path:

1. **Inventory and observe:** SeDat must report negotiated TLS versions,
   key-agreement groups, certificate signature algorithms, ACME issuer support,
   and incompatible clients. Seda stays HTTP-only.
2. **TLS 1.3 / X25519:** make TLS 1.3 mandatory at the edge and prefer X25519.
   Remove TLS 1.2 only after an explicit compatibility window and test evidence.
3. **Ed25519 certificates:** issue and canary Ed25519 certificates where the
   ACME CA and complete client population support them. Remove RSA/ECDSA
   certificates after compatibility evidence; do not silently fall back.
4. **Post-quantum roadmap:** adopt a standardized hybrid TLS 1.3 group combining
   X25519 with ML-KEM (for example the ecosystem-standardized
   X25519+ML-KEM-768 group) only after production support lands in rustls,
   ACME/WebPKI, browsers, and operational tooling. Never add bespoke crypto.

Until that migration is completed, the embedded SeDat documents are a
point-in-time reference, not proof of the deployed edge policy. The SeDat
repository must carry the implementation, compatibility tests, and rollout.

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
