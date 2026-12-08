# Node.js

**Needs:** Node.js **24.5.0+** or **22.20.0+** (they bundle OpenSSL 3.5; `node -p process.versions.openssl` prints
3.5.x or later). The hybrid is on by default for `https`/`tls` servers; nothing to configure.

If you pass `ecdhCurve` yourself, keep the hybrid in it, first:

```js
https.createServer({
  key, cert,
  minVersion: "TLSv1.2",
  ecdhCurve: "X25519MLKEM768:X25519:P-256:P-384",
}, handler);
```

File: [server.mjs](server.mjs) (`CLASSIC=1` gives the classical-only control).

**Watch out:** Node.js builds that link a shared system OpenSSL (some distribution packages, `--shared-openssl`) use
that library instead; if it is older than 3.5 there is no hybrid. Check `process.versions.openssl`.

**Proof (run here, 2026-12-08):** Node.js v24.14.1 (bundled OpenSSL 3.5.5). `node-pq` negotiated X25519MLKEM768;
`node-classic` (`ecdhCurve: "X25519:P-256"`) accepted no hybrid. See [runs/2026-12-08](../../runs/2026-12-08/RESULTS.md).

**Sources (checked 2026-12-08):**
- Node.js `tls.createSecureContext`, `ecdhCurve`: https://nodejs.org/api/tls.html#tlscreatesecurecontextoptions
- Cloudflare's PQC support table (Node.js: default in 24.5.0+ and 22.20.0+, bundled OpenSSL 3.5; page updated
  2026-06-24): https://developers.cloudflare.com/ssl/post-quantum-cryptography/pqc-support/
