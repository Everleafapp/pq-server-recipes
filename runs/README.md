# Runs

`run-local.sh` starts each runnable recipe on 127.0.0.1 with a throwaway self-signed certificate, checks it with
[pq-site-check](https://github.com/Everleafapp/pq-site-check), and writes one JSON report per case plus
`RESULTS.md`, `results.json`, `versions.txt` and `cases.tsv` into the folder you name. `summarize.mjs` rebuilds the
table from the JSON files and exits 1 if a case did not give the expected answer.

Every recipe has a negative control (the same server with classical groups only), so a pass means the check really
tells hybrid and classical apart on that server.

## 2026-12-08

[RESULTS.md](2026-12-08/RESULTS.md): 18 cases, all as expected. How each piece was obtained (macOS 26 on x86-64):

| Piece | Version | From |
|---|---|---|
| pq-site-check | 0.1.0 (commit c6f8b6e) | built from source with Go 1.27.4 |
| nginx | 1.30.8 | nginx.org source, `./configure --with-http_ssl_module --with-http_v2_module --without-http_rewrite_module --without-http_gzip_module`, linked to OpenSSL 3.6.2 |
| HAProxy | 3.2.28 (community) | haproxy.org source (SHA-256 checked), `make TARGET=osx USE_OPENSSL=1`, linked to OpenSSL 3.6.2 |
| Caddy | 2.11.9 | official release binary (SHA-512 checked against the release checksums) |
| Go | 1.27.4 | official go.dev tarball (SHA-256 checked) |
| Node.js | 24.14.1, bundled OpenSSL 3.5.5 | |
| JDK 27 | Amazon Corretto 27.0.1.1 | corretto.aws (SHA-256 checked) |
| JDK 21 | Eclipse Temurin 21.0.13.1 | Adoptium API (SHA-256 checked) |
| Bouncy Castle | bcprov / bctls / bcutil 1.87 (jdk18on) | Maven Central (SHA-1 checked against the published .sha1) |

Command:

```sh
PQ_SITE_CHECK=... NGINX_BIN=... CADDY_BIN=... HAPROXY_BIN=... GO=... NODE=node JAVA27=... JAVA21=... BC_DIR=... \
  sh runs/run-local.sh runs/2026-12-08
```

The pq-site-check JSON files contain the throwaway test certificate's details (`CN=localhost`); its private key only
existed in a temporary folder during the run.
