# Contributing to `sinfallas/base-flutter` / `sinfallas/flutter-debug` / `sinfallas/flutter-builder`

Thank you for contributing to `tecno-consultores/flutter-builder`. Every contribution must follow the **QA-11X Rule Zero** workflow and the governance rules in [GOVERNANCE.md](GOVERNANCE.md).

---

## 1. Prerequisites

* Non-root workstation user (build scripts refuse to run as `root`).
* Docker Engine + `docker buildx` (no language toolchains need to be installed on your host).
* For `--arm64-check` on `x86_64` hosts: QEMU `binfmt_misc` support.

---

## 2. Local Development & Validation Workflow

All validation runs inside ephemeral containers:

```bash
# 1. Lint build scripts with ShellCheck in Rule Zero Docker
docker run --rm --restart=no --network none --read-only \
  --cap-drop=ALL --security-opt=no-new-privileges:true \
  -u "$(id -u):$(id -g)" -v "$(pwd):/workspace:ro" -w /workspace \
  sinfallas/base-bash-qa:latest shellcheck -x build*.sh

# 2. Verify bake definitions, offline Trivy IaC scan, and functional example/ suite
./build-base.sh --check && ./build-base.sh --validate-only
./build-debug.sh --check && ./build-debug.sh --validate-only
./build.sh --check && ./build.sh --validate-only
```

---

## 3. Rules for Changes

1. **Co-Evolve Examples (`QA-TEST-SYNC-01`):** Any new tool, version bump, or security hardening MUST include automated assertions in `example/` and `build*.sh`.
2. **Pin & Verify Downloads:** Pin explicit versions/commits and verify external binaries with SHA-256/SHA-512 checksums before installation.
3. **Documentation Sync:** Keep `README*.md`, `DOCKERHUB-base.md, DOCKERHUB-debug.md, DOCKERHUB-builder.md`, and `CHANGELOG.md` synchronized on every change.
4. **No Distro Packagers:** Never introduce ad-hoc `.deb`/`.rpm` packaging scripts; distribution is strictly Docker/OCI (and Launchpad.net for native tools outside this repo).
5. **License:** All repository contributions are licensed under `MIT` with `SPDX-License-Identifier: MIT` headers where applicable. Do not strip `/usr/share/doc/*/copyright` or Android SDK license files from images.
6. **Pull Requests:** Use clear Conventional Commit titles (e.g., `fix(security): rebuild image for CVE remediation`, `docs(governance): update policy`) and attach `--check` and `--validate-only` verification evidence.
