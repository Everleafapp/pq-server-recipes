# HAProxy

**Needs:** HAProxy linked against a TLS library with the hybrid groups: **OpenSSL 3.5.0+** or **AWS-LC**.
`haproxy -vv` shows it on the `Running on SSL library version` line.

```haproxy
global
  ssl-default-bind-curves X25519MLKEM768:X25519:P-256:P-384
  ssl-default-bind-options ssl-min-ver TLSv1.2
  # For connections from HAProxy to your backends, the same list:
  # ssl-default-server-curves X25519MLKEM768:X25519:P-256:P-384
```

File: [pq-tls.cfg](pq-tls.cfg). A per-listener `curves` on a `bind` line overrides the global default; check those too.

**Which builds:** HAProxy's own guide (updated 2026-12-03) says its post-quantum setup needs HAProxy Enterprise or the
HAProxy Community "performance packages" (built with AWS-LC), Enterprise 3.2+ or Community 3.3+. Our run shows a
plain **community HAProxy 3.2.28 built from source against OpenSSL 3.6.2** also negotiates X25519MLKEM768 with the
lines above. Distribution packages link against the system OpenSSL; if that is older than 3.5, there is no hybrid.

**Proof (run here, 2026-12-08):** `haproxy-pq` (these lines) negotiated X25519MLKEM768; `haproxy-classic`
(`ssl-default-bind-curves X25519:P-256`) accepted no hybrid. See [runs/2026-12-08](../../runs/2026-12-08/RESULTS.md).

**Sources (checked 2026-12-08):**
- HAProxy guide, "How to enable post-quantum cryptography and TLS termination with HAProxy" (first published July,
  updated 2026-12-03): https://www.haproxy.com/blog/how-to-enable-post-quantum-cryptography-and-tls-termination-with-haproxy
- HAProxy configuration manual, `ssl-default-bind-curves`: https://docs.haproxy.org/3.2/configuration.html#ssl-default-bind-curves
- OpenSSL 3.5.0 NEWS: https://github.com/openssl/openssl/blob/openssl-3.5/NEWS.md
