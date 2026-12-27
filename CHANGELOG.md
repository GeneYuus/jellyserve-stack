# Changelog

All notable changes to `jellyserve-stack` are documented in this file.

## [1.0.0] - 2026-12-27
### Added
- Turnkey Docker Compose stack with modular profiles (`core`, `arr`, `usenet`, `debrid`, `ops`).
- Strict **Jellyfin Gatekeeper** architecture mediated by **Media Medic** (`:3090`).
- Cross-platform bootstrap scripts (`scripts/setup.sh`, `scripts/setup.ps1`) and 6-point E2E smoke test verifiers (`scripts/verify.sh`, `scripts/verify.ps1`).
- Portable, secret-free instant-import hook scripts for SABnzbd and RDT-Client (`scripts/hooks/`).
- Optional GPU hardware acceleration Compose overrides (`compose.gpu-intel.yml`, `compose.gpu-nvidia.yml`) and local source build override (`compose.build-local.yml`).
- GitHub Actions validation workflow (`.github/workflows/validate.yml`) enforcing Compose validity, script syntax, and zero-secret/zero-private-IP hygiene.
- Ready-to-use GHCR multi-arch publish workflow template for `media-medic` (`docs/media-medic-ghcr-publish.yml`).
