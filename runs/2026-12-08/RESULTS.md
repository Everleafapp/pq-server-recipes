# Local run

Each server ran on 127.0.0.1 with a throwaway self-signed certificate and was checked with pq-site-check, which
offers each key-exchange group on its own and records which ones the server accepts. `expected` is what the
recipe should give: `hybrid` (X25519MLKEM768 accepted and negotiated) or `classical` (no hybrid accepted, the
negative control). The raw pq-site-check JSON for each case is next to this file.

| case | expected | negotiated group | X25519MLKEM768 accepted | groups accepted alone | result |
|---|---|---|---|---|---|
| nginx-pq | hybrid | X25519MLKEM768 | yes | X25519MLKEM768, X25519, CurveP256 | pass |
| nginx-classic | classical | X25519 | no | X25519, CurveP256 | pass |
| caddy-default | hybrid | X25519MLKEM768 | yes | X25519MLKEM768, X25519, CurveP256 | pass |
| caddy-explicit | hybrid | X25519MLKEM768 | yes | X25519MLKEM768, X25519, CurveP256 | pass |
| caddy-classic | classical | X25519 | no | X25519, CurveP256 | pass |
| haproxy-pq | hybrid | X25519MLKEM768 | yes | X25519MLKEM768, X25519, CurveP256 | pass |
| haproxy-classic | classical | X25519 | no | X25519, CurveP256 | pass |
| node-pq | hybrid | X25519MLKEM768 | yes | X25519MLKEM768, X25519, CurveP256 | pass |
| node-classic | classical | X25519 | no | X25519, CurveP256 | pass |
| go-default | hybrid | X25519MLKEM768 | yes | X25519MLKEM768, X25519, CurveP256 | pass |
| go-explicit | hybrid | X25519MLKEM768 | yes | X25519MLKEM768, X25519, CurveP256 | pass |
| go-classic | classical | X25519 | no | X25519, CurveP256 | pass |
| go-default-gomod123 | classical | X25519 | no | X25519, CurveP256 | pass |
| java27-default | hybrid | X25519MLKEM768 | yes | X25519MLKEM768, X25519, CurveP256 | pass |
| java27-classic | classical | X25519 | no | X25519, CurveP256 | pass |
| java21-default | classical | X25519 | no | X25519, CurveP256 | pass |
| java21-bc-default | hybrid | X25519MLKEM768 | yes | X25519MLKEM768, SecP256r1MLKEM768, SecP384r1MLKEM1024, X25519, CurveP256 | pass |
| java21-bc-namedgroups | hybrid | X25519MLKEM768 | yes | X25519MLKEM768, X25519, CurveP256 | pass |

## Versions

```text
date (UTC): 2026-12-08T00:52Z
pq-site-check: 0.1.0
openssl (cert tool): OpenSSL 3.6.2 7 Apr 2026 (Library: OpenSSL 3.6.2 7 Apr 2026)
nginx: nginx version: nginx/1.30.8 built with OpenSSL 3.6.2 7 Apr 2026 
caddy: v2.11.9 h1:bhZtcRKQOq0fuLvEgCdPYvUxXyGn9kzjG4lh2332DTE=
haproxy: HAProxy version 3.2.28-4a1fa39 2026/11/26 Running on SSL library version : OpenSSL 3.6.2 7 Apr 2026 
node: v24.14.1 (OpenSSL 3.5.5)
go: go version go1.27.4 darwin/amd64
java (27): openjdk version "27.0.1.1" 2026-11-17 OpenJDK Runtime Environment Corretto-27.0.1.1.4 (build 27.0.1.1+4-FR) 
java (21): openjdk version "21.0.13.1" 2026-11-17 LTS OpenJDK Runtime Environment Temurin-21.0.13.1+2 (build 21.0.13.1+2-LTS) 
bouncy castle: bcprov-jdk18on-1.87.jar bctls-jdk18on-1.87.jar bcutil-jdk18on-1.87.jar
```
