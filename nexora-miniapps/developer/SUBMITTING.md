# Submitting a Mini-App to NEXORA

1. **JSON-only web-shell apps:** Open a new issue using the **Submit Web-Shell Mini-App** template (`submit-miniapp.yml`) or use **Create Mini-App > Share to Community Registry** inside NEXORA.
2. **Apps containing code (HTML/CSS/JS):** Fork this repo and open a Pull Request under `apps/<slug>/` with `manifest.json`, `LICENSE`, and `README.md`.
3. **Security Rules:**
   - HTTPS-only `startUrl`; host must be inside `allowedHosts`.
   - No IP addresses, `localhost`, or URL shorteners.
   - `bridge: false` and `exposeBridge: false` on all web-shell apps.
   - `payments` is reserved and rejected in v0.1.1.
   - Every community submission requires maintainer review; nothing auto-merges.
