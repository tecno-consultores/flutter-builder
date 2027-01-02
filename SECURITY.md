# Security Policy — `sinfallas/base-flutter` / `sinfallas/flutter-debug` / `sinfallas/flutter-builder`

## 1. Supported Image Tracks

Security rebuilds and Trivy CVE updates are provided exclusively for active image tracks:

| Tag / Image | Base OS / Toolchain | Architectures | Status |
| :--- | :--- | :--- | :--- |
| `sinfallas/base-flutter:latest`, `:3.50` | `debian:trixie-slim` + Flutter `3.50.4` | `linux/amd64`, `linux/arm64` | Headless QA (`USER 10001:10001`, `MIT`) |
| `sinfallas/flutter-debug:latest`, `:3.50` | `sinfallas/base-flutter:3.50` + Android SDK `36` | `linux/amd64` | Interactive USB Debug (`USER 10001:10001`, `MIT AND LicenseRef-Android-SDK`) |
| `sinfallas/flutter-builder:latest` | `ubuntu:26.04` + Flutter `3.50.4` + Android SDK `36` + Fastlane | `linux/amd64` | APK/AAB Release Builder (`MIT AND LicenseRef-Android-SDK`) |

Retired tracks moved under `EOL/` (where applicable) receive no security rebuilds.

---

## 2. Hardening Baseline

- **Non-Root QA & Debug Images:** `sinfallas/base-flutter` and `sinfallas/flutter-debug` run as `USER 10001:10001` (`appuser`), `HOME=/tmp`, compatible with `--cap-drop=ALL --security-opt=no-new-privileges:true` (and `--network none --read-only` on `base-flutter`), with zero `--privileged` required for USB debugging.
- **Release Builder (`sinfallas/flutter-builder`):** Dedicated CI/CD APK/AAB + Fastlane builder (`ubuntu:26.04`) with memory guardrails (`GRADLE_OPTS` `-Xmx2048m`, `daemon=false`, `workers.max=2`) and preserved OS/SDK license texts.
- **Blocking Trivy Gate:** All three images pass pinned Aqua Trivy IaC and image scans with **0 HIGH/CRITICAL findings**.
- **Secret Hygiene (`SEC-06`):** No secrets, private keys, or credentials are stored in source files, build arguments, or image layers.

---

## 3. Reporting a Vulnerability

If you discover a security vulnerability, CVE regression, or supply-chain concern in `sinfallas/base-flutter` / `sinfallas/flutter-debug` / `sinfallas/flutter-builder`:

1. **Do NOT open a public issue** containing active exploit details.
2. Report privately via [GitHub Security Advisories](https://github.com/tecno-consultores/flutter-builder/security/advisories/new) or contact the maintainer directly at `sinfallas@gmail.com`.
3. Include the affected image tag/digest (`docker inspect`), architecture (`amd64`/`arm64`), reproduction command, and Trivy/SBOM output if applicable.
4. Confirmed `CRITICAL` and `HIGH` vulnerabilities with upstream fixes are rebuilt and certified as soon as fixed base packages are published.
