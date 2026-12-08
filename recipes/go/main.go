// Hybrid post-quantum TLS with Go's crypto/tls.
//
// Go 1.24 and later offer X25519MLKEM768 by default when Config.CurvePreferences is nil. If you set
// CurvePreferences yourself, put tls.X25519MLKEM768 first, as below. Go 1.26 adds SecP256r1MLKEM768 and
// SecP384r1MLKEM1024.
//
//	TLS_KEY=key.pem TLS_CERT=cert.pem ADDR=127.0.0.1:8443 go run .
//	MODE=default ... go run .   (CurvePreferences left nil: Go's own defaults)
//	MODE=classic ... go run .   (classical groups only; the negative control in runs/)
package main

import (
	"crypto/tls"
	"log"
	"net/http"
	"os"
)

func env(k, d string) string {
	if v := os.Getenv(k); v != "" {
		return v
	}
	return d
}

func main() {
	cfg := &tls.Config{MinVersion: tls.VersionTLS12}
	switch env("MODE", "explicit") {
	case "explicit":
		cfg.CurvePreferences = []tls.CurveID{tls.X25519MLKEM768, tls.X25519, tls.CurveP256, tls.CurveP384}
	case "classic":
		cfg.CurvePreferences = []tls.CurveID{tls.X25519, tls.CurveP256}
	case "default":
		// nil: Go's defaults, which include X25519MLKEM768 from Go 1.24.
	default:
		log.Fatal("MODE must be explicit, default or classic")
	}
	srv := &http.Server{
		Addr:      env("ADDR", "127.0.0.1:8443"),
		TLSConfig: cfg,
		Handler: http.HandlerFunc(func(w http.ResponseWriter, _ *http.Request) {
			_, _ = w.Write([]byte("ok\n"))
		}),
	}
	log.Fatal(srv.ListenAndServeTLS(env("TLS_CERT", "cert.pem"), env("TLS_KEY", "key.pem")))
}
