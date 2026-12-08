# pq-server-recipes

Copy-paste configurations for **hybrid post-quantum TLS key exchange** (X25519MLKEM768) on the servers people
actually run, each with the version it needs, dated sources, and, where it can run on one machine, a recorded run that
shows it working and a negative control that shows the check can tell the difference.

Why: traffic recorded today could be decrypted later by a large quantum computer ("harvest now, decrypt later").
Browsers already offer X25519MLKEM768; many servers don't accept it yet, often because of one old config line. A
hybrid combines X25519 with ML-KEM-768 (FIPS 203) and stays safe while either part holds.

Made by [Everleaf](https://everleaf-app.xyz). MIT licence. Checked with
[pq-site-check](https://github.com/Everleafapp/pq-site-check).

## Recipes

| Server | Needs | Default on? | Recipe | Proof |
|---|---|---|---|---|
| nginx | built with OpenSSL 3.5.0+ | yes, unless `ssl_ecdh_curve` is set | [recipes/nginx](recipes/nginx/README.md) | run here: pass + control |
| Caddy | 2.10.0+ | yes | [recipes/caddy](recipes/caddy/README.md) | run here: pass + control |
| HAProxy | linked to OpenSSL 3.5.0+ or AWS-LC | needs `ssl-default-bind-curves` | [recipes/haproxy](recipes/haproxy/README.md) | run here: pass + control |
| Node.js | 24.5.0+ or 22.20.0+ (bundled OpenSSL 3.5) | yes, unless `ecdhCurve` is set | [recipes/node](recipes/node/README.md) | run here: pass + control |
| Go `crypto/tls` | Go 1.24+ **and** `go 1.24`+ in go.mod | yes, unless `CurvePreferences` is set | [recipes/go](recipes/go/README.md) | run here: pass + 2 controls |
| Java (JSSE) | JDK 27+ (JEP 527); older JDKs: Bouncy Castle JSSE | yes on 27+ | [recipes/java](recipes/java/README.md) | run here: JDK 27, JDK 21, JDK 21 + BC 1.87 |
| AWS ALB / NLB | a `*-PQ-*` security policy | **no**: opt-in per listener | [recipes/aws](recipes/aws/README.md) | documented, not run here |
| AWS CloudFront | nothing (viewer side) | yes | [recipes/aws](recipes/aws/README.md) | documented, not run here |
| Cloudflare | nothing (visitor side); origin needs its own recipe | yes | [recipes/cloudflare](recipes/cloudflare/README.md) | documented, not run here |

"Default on" was checked on 2026-12-08 against the sources in each recipe. Versions move; each recipe says when it
was checked.

## The one-line fixes

```nginx
ssl_ecdh_curve X25519MLKEM768:X25519:prime256v1:secp384r1;          # nginx (OpenSSL 3.5+)
```

```haproxy
ssl-default-bind-curves X25519MLKEM768:X25519:P-256:P-384            # HAProxy global (OpenSSL 3.5+ / AWS-LC)
```

```js
https.createServer({ key, cert, ecdhCurve: "X25519MLKEM768:X25519:P-256:P-384" }, handler); // Node.js 24.5+/22.20+
```

```go
cfg.CurvePreferences = []tls.CurveID{tls.X25519MLKEM768, tls.X25519, tls.CurveP256} // or leave it nil (Go 1.24+)
```

```caddyfile
tls {
	curves x25519mlkem768 x25519 secp256r1    # only if you set curves at all (Caddy 2.10+)
}
```

## What we measured (2026-12-08)

18 cases on one machine, every server on 127.0.0.1 with a throwaway certificate, each checked with pq-site-check
(which offers every group on its own and records what the server accepts). Full table and raw JSON:
[runs/2026-12-08/RESULTS.md](runs/2026-12-08/RESULTS.md).

| Case | Expected | Negotiated | Result |
|---|---|---|---|
| nginx 1.30.8 + OpenSSL 3.6.2, recipe / classical control | hybrid / none | X25519MLKEM768 / X25519 | pass / pass |
| Caddy 2.11.9, default / explicit `curves` / classical control | hybrid / hybrid / none | X25519MLKEM768 ×2 / X25519 | pass ×3 |
| HAProxy 3.2.28 + OpenSSL 3.6.2, recipe / classical control | hybrid / none | X25519MLKEM768 / X25519 | pass / pass |
| Node.js 24.14.1 (OpenSSL 3.5.5), recipe / classical control | hybrid / none | X25519MLKEM768 / X25519 | pass / pass |
| Go 1.27.4, default / explicit / classical / default with `go 1.23` in go.mod | hybrid / hybrid / none / none | X25519MLKEM768 ×2 / X25519 ×2 | pass ×4 |
| Corretto 27.0.1.1, default / `jdk.tls.namedGroups` classical | hybrid / none | X25519MLKEM768 / X25519 | pass / pass |
| Temurin 21.0.13.1, default | none | X25519 | pass |
| Temurin 21 + Bouncy Castle 1.87, default / named groups | hybrid / hybrid | X25519MLKEM768 ×2 | pass / pass |

Things we learned on the way, written into the recipes:

- **Go:** the same code gets no hybrid when the module's `go.mod` still says `go 1.23`, even built with Go 1.27.
- **Caddy:** a site's `curves` only apply to connections whose SNI matches the site; a client without SNI gets the
  default policy.
- **HAProxy:** a plain community 3.2 build against OpenSSL 3.6 accepts the hybrid with the recipe's lines.
- **Bouncy Castle:** inserting its providers at the front broke PKCS#12 key loading in our run; adding them at the
  end and asking for BCJSSE by name worked.

## Run it yourself

```sh
# Build pq-site-check (Go 1.27+)
git clone https://github.com/Everleafapp/pq-site-check && (cd pq-site-check && go build -o ../pq-site-check-bin ./cmd/pq-site-check)

# Point at whatever servers you have; unset ones are skipped
PQ_SITE_CHECK=./pq-site-check-bin NGINX_BIN=$(command -v nginx) CADDY_BIN=$(command -v caddy) NODE=node GO=go \
  sh runs/run-local.sh my-run
```

Then check a real deployment the same way:

```sh
./pq-site-check-bin example.com
```

`node scripts/check.mjs` checks this repository offline: every recipe is dated and sourced, and every recorded run
matches its raw JSON.

## Scope

- Key exchange only. This protects recorded traffic. Certificates stay classical (RSA/ECDSA) for now; a forged
  certificate needs a quantum computer at the time of the connection, so it is the later problem.
- Hybrid, not pure ML-KEM: the classical half keeps today's security if ML-KEM ever has a flaw.
- TLS 1.3 only: TLS 1.2 clients still get a classical group from every server here.

## Licence

MIT, see [LICENSE](LICENSE).
