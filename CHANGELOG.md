# Changelog

## 0.1.0 (2026-12-08)

First release.

- Recipes for hybrid post-quantum TLS (X25519MLKEM768): nginx, Caddy, HAProxy, Node.js, Go, Java (JDK 27 and
  Bouncy Castle on older JDKs), AWS ALB/NLB/CloudFront and Cloudflare, each with version requirements and dated sources.
- `runs/run-local.sh`: runs every local recipe plus a classical-only control and checks each with pq-site-check.
- First recorded run (2026-12-08): 18 cases, all as expected.
- `scripts/check.mjs`: offline checks that every recipe is sourced and dated and that recorded runs match their JSON.
