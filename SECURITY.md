# Security

Please report vulnerabilities to **leaf@everleaf-app.xyz**. Do not open a public issue for a vulnerability.

Status: **beta, not audited.** These are configuration examples. They cover the TLS key exchange only.

What they do not cover:

- **Certificates and authentication.** X25519MLKEM768 protects recorded traffic against later decryption. The server
  certificate is still classical (RSA/ECDSA); post-quantum certificates need support from certificate authorities and
  browsers that is not generally available yet.
- **Everything else in your TLS setup** (cipher suites, protocol versions, OCSP, HSTS). Keep your existing hardening;
  the snippets only touch the key-exchange group list and the minimum version.

`runs/run-local.sh` only listens on 127.0.0.1 and deletes its throwaway keys when it exits. It does not contact any
outside host.
