# Technical Governance — `sinfallas/base-flutter` / `sinfallas/flutter-debug` / `sinfallas/flutter-builder`

This document defines the engineering, lifecycle, licensing, security, multi-architecture, and release governance rules for `tecno-consultores/flutter-builder` (`sinfallas/base-flutter` / `sinfallas/flutter-debug` / `sinfallas/flutter-builder`), part of the **QA-11X** / `dockerqa` base image fleet maintained by **Tecno Consultores (`tecno-consultores`)**.

---

## 1. Maintainer & Release Authority

* **Lead Maintainer:** Jesus Palencia (`<sinfallas@gmail.com>`, GitHub `@sinfallas`).
* **Organization:** Tecno Consultores (`tecno-consultores`).
* **Publishing Gate (`QA-GIT-GATE-01`):** Automated agents may author, build, validate locally (`--check`, `--validate-only`, `--local`), and create local commits, but **MUST NEVER** execute Docker Hub pushes, `git push`, or release tagging without explicit operator authorization.

---

## 2. Image Tracks & Multi-Architecture Policy

| Tag / Image | Base OS / Toolchain | Architectures | Channel / Notes |
| :--- | :--- | :--- | :--- |
| `sinfallas/base-flutter:latest`, `:3.50` | `debian:trixie-slim` + Flutter `3.50.4` | `linux/amd64`, `linux/arm64` | Headless QA (`USER 10001:10001`, `MIT`) |
| `sinfallas/flutter-debug:latest`, `:3.50` | `sinfallas/base-flutter:3.50` + Android SDK `36` | `linux/amd64` | Interactive USB Debug (`USER 10001:10001`, `MIT AND LicenseRef-Android-SDK`) |
| `sinfallas/flutter-builder:latest` | `ubuntu:26.04` + Flutter `3.50.4` + Android SDK `36` + Fastlane | `linux/amd64` | APK/AAB Release Builder (`MIT AND LicenseRef-Android-SDK`) |

* **Build Serialization:** Local validations default to `BAKE_JOBS=1` on constrained hosts (`QA_MAX_CONCURRENT_CONTAINERS=1`); operators on multi-core build hosts may override via `-j N`.
* **Pre-Push Verification:** Releases MUST pass Dockerfile IaC validation (`trivy config`), offline functional tests (`example/`), and image vulnerability checks (`Trivy HIGH/CRITICAL = 0`) before pushing multi-arch manifests.

---

## 3. Licensing & Third-Party Software Policy

* **OCI Metadata (`org.opencontainers.image.licenses`):** `MIT (base-flutter) / MIT AND LicenseRef-Android-SDK (flutter-debug, flutter-builder)`.
* **Policy:** All repository definitions (`Dockerfile`, `Dockerfile-base`, `Dockerfile-debug`, `docker-bake*.hcl`, `build*.sh`, `docker-compose.yml`, `example/`, docs) are distributed under the [MIT License (`MIT`)](LICENSE). OCI license metadata distinguishes the three published images accurately:
- `sinfallas/base-flutter`: `org.opencontainers.image.licenses="MIT"` (contains **no** Android SDK components; bundles `Flutter`/`Dart`/`mutation_test` `BSD-3-Clause` and `lcov` `GPL-2.0-or-later`).
- `sinfallas/flutter-debug` & `sinfallas/flutter-builder`: `org.opencontainers.image.licenses="MIT AND LicenseRef-Android-SDK"` (bundled Android SDK/NDK components are governed by the **Google Android Software Development Kit License Agreement**, including Section 3.4 redistribution terms; `/usr/share/doc/*/copyright` and SDK license files are preserved). Running these containers to compile or test your Flutter app imposes no copyleft obligations on your application code or APKs/AABs.

---

## 4. Security, Supply-Chain & Exclusive Packaging Policy

- **Non-Root QA & Debug Images:** `sinfallas/base-flutter` and `sinfallas/flutter-debug` run as `USER 10001:10001` (`appuser`), `HOME=/tmp`, compatible with `--cap-drop=ALL --security-opt=no-new-privileges:true` (and `--network none --read-only` on `base-flutter`), with zero `--privileged` required for USB debugging.
- **Release Builder (`sinfallas/flutter-builder`):** Dedicated CI/CD APK/AAB + Fastlane builder (`ubuntu:26.04`) with memory guardrails (`GRADLE_OPTS` `-Xmx2048m`, `daemon=false`, `workers.max=2`) and preserved OS/SDK license texts.
- **Blocking Trivy Gate:** All three images pass pinned Aqua Trivy IaC and image scans with **0 HIGH/CRITICAL findings**.
- **Exclusive Linux Packaging Policy:** Distribution is strictly OCI/Docker images (Docker Hub) and Launchpad.net PPAs for native tools outside this repo; no ad-hoc `.deb`/`.rpm` packager scripts or distro-packaging CI jobs may be added.
- **Secret Hygiene (`SEC-06`):** No API keys, registry tokens, private keys, or internal host credentials may ever be committed or baked into image layers.

---

## 5. Documentation & Ecosystem Sync

* **Docker Hub Overview:** `DOCKERHUB-base.md, DOCKERHUB-debug.md, DOCKERHUB-builder.md` is the canonical source for Docker Hub repository overview(s).
* **Unified Docs Portal (`docs-11x`):** Cross-project documentation updates for `https://docs-11x.tecnoconsultores.net/qa-11x/docker-images/` are submitted via the `docs-11x` Single-Writer Inbox (`propuestas/`) workflow rather than direct edits from sibling repositories.
* **Fleet Orchestrator:** Registered in `dockerqa/buildqa.sh` (`ALL_REPOS`).
