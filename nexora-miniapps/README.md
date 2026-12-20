# NEXORA Official Mini-App Repository

Template & initial catalogue for `github.com/margacis2/nexora-miniapps` (proposed repository).

> Note: Repository availability was checked prior to initialization; no live repository existed at `github.com/margacis2/nexora-miniapps`, so this directory provides the complete ready-to-publish registry structure, validation workflows, developer documentation, and initial `.nexora` packages.

## Structure

- `registry/apps.json` — Machine-readable master index with package URLs, SHA-256 digests, versions, permissions, and metadata.
- `categories/*.json` — Category-specific subsets (`productivity`, `utilities`, `entertainment`, `education`, `shopping`, `development`, `web-apps`).
- `apps/` — Source and built packages for community and official mini-apps.
- `developer/` — Package specification, SDK guide, API reference, contribution guidelines, and the animated [Manual Creation & Publishing Guide](developer/MANUAL_CREATION_AND_PUBLISHING_GUIDE.md).
- `.github/workflows/validate.yml` — Automated PR validation for manifest schema, licenses, sizes, and registry consistency.
