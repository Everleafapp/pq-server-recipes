# Cloudflare

**Documented, not run here.** Cloudflare is a managed service; check your own hostname with pq-site-check.

## Visitors to Cloudflare

Every site and API served through Cloudflare over TLS 1.3 offers X25519MLKEM768 to clients that support it
(Cloudflare has offered hybrid key agreement since October 2022, first with a pre-standard draft group). Nothing to
configure. The connection is only hybrid if the visitor's client supports it.

## Cloudflare to your origin

Cloudflare also speaks hybrid key agreement to origins. Per its docs (page updated 2026-12-04), "automatic key
exchange" is on for all zones: Cloudflare learns which group your origin prefers and, if it is X25519MLKEM768, sends
that key share first; otherwise it falls back (an origin without PQ support still works). So the origin side is only
hybrid if **your origin server** supports it: use the nginx, Caddy, HAProxy, Node.js, Go or Java recipe here.

An optional "post-quantum hybrid" compliance requirement makes Cloudflare refuse origins without a hybrid group
(HTTP 525), including `fetch()` from Workers on that zone. Turn it on only after your origins pass.

The older per-zone Origin Post-Quantum Encryption API is marked deprecated in the same docs.

## Cloudflare Tunnel

Tunnels can carry the origin connection with post-quantum key agreement; see Cloudflare's Zero Trust PQC docs.

## Sources (checked 2026-12-08)

- Post-quantum cryptography overview (page updated 2026-12-07): https://developers.cloudflare.com/ssl/post-quantum-cryptography/
- PQC to your origin (page updated 2026-12-04): https://developers.cloudflare.com/ssl/post-quantum-cryptography/pqc-to-origin/
- PQC support by software (page updated 2026-06-24): https://developers.cloudflare.com/ssl/post-quantum-cryptography/pqc-support/
