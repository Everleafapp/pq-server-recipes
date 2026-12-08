# Caddy

**Needs:** Caddy **2.10.0 or later**. X25519MLKEM768 is on by default; nothing to configure.

Only if your Caddyfile sets `curves`, keep `x25519mlkem768` in the list, first:

```caddyfile
example.com {
	tls {
		curves x25519mlkem768 x25519 secp256r1 secp384r1
	}
}
```

File: [Caddyfile](Caddyfile).

**Watch out:** a `tls { curves ... }` block belongs to that site, and Caddy picks the site's TLS policy by SNI. A
client that sends no SNI (for example one connecting to a bare IP address) gets Caddy's default policy instead. We hit
this in our own test: checking `127.0.0.1` showed the hybrid even with a classical-only `curves` line, because the
default policy was used. The runs below check by name (`localhost`) for that reason.

**Proof (run here, 2026-12-08):** the official Caddy v2.11.9 macOS amd64 release binary (SHA-512 checked against the
release's checksums file). `caddy-default` (no `curves`) and `caddy-explicit` (the list above) negotiated
X25519MLKEM768; `caddy-classic` (`curves x25519 secp256r1`) accepted no hybrid. See
[runs/2026-12-08](../../runs/2026-12-08/RESULTS.md).

**Sources (checked 2026-12-08):**
- Caddy v2.10.0 release (adds X25519MLKEM768, on by default): https://github.com/caddyserver/caddy/releases/tag/v2.10.0
- Caddyfile `tls` directive, `curves`: https://caddyserver.com/docs/caddyfile/directives/tls
- Cloudflare's PQC support table (Caddy: default in 2.10.0+; page updated 2026-06-24):
  https://developers.cloudflare.com/ssl/post-quantum-cryptography/pqc-support/
