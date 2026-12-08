# Go (crypto/tls)

**Needs:** Go **1.24 or later**. With `tls.Config.CurvePreferences` left nil, Go offers and accepts X25519MLKEM768 by
default. Go 1.26 adds SecP256r1MLKEM768 and SecP384r1MLKEM1024.

If you set `CurvePreferences`, put the hybrid first:

```go
cfg := &tls.Config{
	MinVersion:       tls.VersionTLS12,
	CurvePreferences: []tls.CurveID{tls.X25519MLKEM768, tls.X25519, tls.CurveP256, tls.CurveP384},
}
```

Files: [main.go](main.go), [go.mod](go.mod). `MODE=default` leaves `CurvePreferences` nil, `MODE=classic` is the
classical-only control.

**Watch out:**
- The `go` line in your `go.mod` matters. Defaults that changed in a Go release follow the module's `go` line (GODEBUG
  settings), so a module that still says `go 1.23` keeps `tlsmlkem=0` and gets **no hybrid**, even when built with Go
  1.27. Measured below (`go-default-gomod123`). Raise the `go` line to 1.24 or later.
- Anything built on `crypto/tls` (Caddy, Traefik, many proxies) inherits this, unless it sets its own curve list.

**Proof (run here, 2026-12-08):** Go 1.27.4, module `go 1.24`. `go-default` and `go-explicit` negotiated
X25519MLKEM768; `go-classic` accepted no hybrid; the same default code built from a module with `go 1.23` (`go-default-gomod123`)
accepted no hybrid either. See [runs/2026-12-08](../../runs/2026-12-08/RESULTS.md).

**Sources (checked 2026-12-08):**
- `crypto/tls` `Config.CurvePreferences` and `X25519MLKEM768`: https://pkg.go.dev/crypto/tls#Config
- Go 1.24 release notes (hybrid on by default, `tlsmlkem` GODEBUG): https://go.dev/doc/go1.24#cryptotlspkgcryptotls
- Go 1.26 release notes (SecP256r1MLKEM768, SecP384r1MLKEM1024): https://go.dev/doc/go1.26
