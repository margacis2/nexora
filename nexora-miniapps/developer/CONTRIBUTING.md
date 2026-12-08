# Contributing Mini-Apps to NEXORA

Community mini-apps are submitted via Pull Request to `github.com/margacis2/nexora-miniapps` (proposed official registry repository).

## Submission Checklist

- [ ] App source placed under `apps/<app-slug>/` with `manifest.json`, `LICENSE`, and `README.md`.
- [ ] Valid open-source license matching `manifest.json` (`MIT`, `Apache-2.0`, `BSD-3-Clause`, `GPL-3.0`, etc.).
- [ ] No trackers, ads, obfuscated payloads, or undeclared network requests.
- [ ] Built `.nexora` package under size budget (`<= 10 MB` recommended for lightweight mini-apps).
- [ ] Entry added to `registry/apps.json` (maintainers verify SHA-256 and sign official releases).

## Automated Validation

Every Pull Request runs `.github/workflows/validate.yml` to check:
- Manifest JSON schema & semantic version rules.
- ZIP path traversal & size checks.
- License file presence & registry consistency.
- Basic static security patterns (disallowed `eval`, hidden remote beacons when `network: false`).
