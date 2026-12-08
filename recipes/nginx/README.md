# nginx

**Needs:** nginx built against **OpenSSL 3.5.0 or later** (any nginx version that has `ssl_ecdh_curve` with a list,
which is every current release). `nginx -V` prints the OpenSSL it was built with.

With OpenSSL 3.5+, nginx's default (`ssl_ecdh_curve auto`) already offers X25519MLKEM768 first. Use the snippet
when you set `ssl_ecdh_curve` yourself, or to make the order explicit:

```nginx
# inside server { } or http { }
ssl_protocols TLSv1.2 TLSv1.3;
ssl_ecdh_curve X25519MLKEM768:X25519:prime256v1:secp384r1;
```

File: [pq-tls.conf](pq-tls.conf) (`include` it).

**Common trap:** an old `ssl_ecdh_curve secp384r1;` or `X25519:prime256v1` line from a hardening guide switches the
hybrid off even on OpenSSL 3.5. The negative control in the run below is exactly that.

**Debian/Ubuntu:** the distribution nginx uses the system OpenSSL. Check the version your distribution ships before
counting on this; older stable releases ship OpenSSL 3.0.x, which has no ML-KEM.

**Proof (run here, 2026-12-08):** nginx 1.30.8 built from source against OpenSSL 3.6.2. `nginx-pq` (this snippet)
negotiated X25519MLKEM768; `nginx-classic` (`ssl_ecdh_curve X25519:prime256v1`) accepted no hybrid. See
[runs/2026-12-08](../../runs/2026-12-08/RESULTS.md).

**Sources (checked 2026-12-08):**
- OpenSSL 3.5.0 NEWS (ML-KEM, hybrid group in the default list): https://github.com/openssl/openssl/blob/openssl-3.5/NEWS.md
- nginx `ssl_ecdh_curve`: https://nginx.org/en/docs/http/ngx_http_ssl_module.html#ssl_ecdh_curve
- Cloudflare's PQC support table (nginx: default when compiled with OpenSSL 3.5+; page updated 2026-06-24):
  https://developers.cloudflare.com/ssl/post-quantum-cryptography/pqc-support/
