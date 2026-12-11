# Changelog

All notable changes to this project. Versions follow CalVer `YYYY.M.N`
(earlier releases used `YYYY.MM.DD.N`; see the GitHub releases for them).

## Unreleased

### Changed
- Releases are no longer cut on every push to `main`: **Actions → Release → Run
  workflow** cuts the next CalVer version `YYYY.M.N` (the first one will be
  `2026.12.12`, above the old `2026.12.11.1`). The release still carries the image,
  `dist-shelly-scripts.zip`, `docker-compose.example.yml` and `env.example`.
- Server dependencies managed with uv (`server/pyproject.toml` + `server/uv.lock`);
  the image installs the locked versions with hash checking. Python 3.15 everywhere.

### Added
- Multi-arch image build on every PR, shared gitleaks / PR-title / Dependabot
  auto-merge workflows, OpenSSF Scorecard, monthly GHCR cleanup (dry run).
