#!/bin/sh
# Run every recipe that can run on one machine, check each with pq-site-check, and write the results.
#
#   PQ_SITE_CHECK=/path/to/pq-site-check \
#   NGINX_BIN=/path/to/nginx CADDY_BIN=/path/to/caddy HAPROXY_BIN=/path/to/haproxy \
#   GO=/path/to/go NODE=node JAVA27=/path/to/jdk27/bin/java JAVA21=/path/to/jdk21/bin/java BC_DIR=/path/to/bc-jars \
#   sh runs/run-local.sh runs/YYYY-MM-DD
#
# Any server variable left empty is skipped (and listed as skipped). Each server listens on 127.0.0.1 only, with a
# throwaway self-signed certificate made in a temporary directory that is deleted afterwards. Every recipe is run
# twice where it makes sense: as written (hybrid expected) and with classical groups only (no hybrid expected), so
# the check is shown to tell the two apart.
set -eu
ROOT=$(cd "$(dirname "$0")/.." && pwd)
OUT=${1:?usage: run-local.sh <output dir>}
mkdir -p "$OUT"
OUT=$(cd "$OUT" && pwd)
PSC=${PQ_SITE_CHECK:?set PQ_SITE_CHECK to a pq-site-check binary}
tmp=$(mktemp -d)
pid=""
stop() { if [ -n "$pid" ]; then kill "$pid" 2>/dev/null || true; wait "$pid" 2>/dev/null || true; pid=""; fi; }
cleanup() { stop; pkill -f "$tmp" 2>/dev/null || true; rm -rf "$tmp"; }
trap cleanup EXIT INT TERM

openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -days 1 -subj /CN=localhost \
  -addext "subjectAltName=DNS:localhost,IP:127.0.0.1" -keyout "$tmp/key.pem" -out "$tmp/cert.pem" >/dev/null 2>&1
openssl pkcs12 -export -in "$tmp/cert.pem" -inkey "$tmp/key.pem" -out "$tmp/server.p12" -passout pass:changeit -name server

: > "$OUT/versions.txt"
: > "$OUT/cases.tsv"
ver() { printf '%s: %s\n' "$1" "$2" >> "$OUT/versions.txt"; }
ver "date (UTC)" "$(date -u +%Y-%m-%dT%H:%MZ)"
ver "pq-site-check" "$("$PSC" -version 2>/dev/null || echo unknown)"
ver "openssl (cert tool)" "$(openssl version)"

wait_port() {
  i=0
  while [ $i -lt 100 ]; do
    if nc -z 127.0.0.1 "$1" 2>/dev/null; then return 0; fi
    i=$((i + 1)); sleep 0.1
  done
  return 1
}

# case <name> <port> <expect: hybrid|classical> <command...>
case_run() {
  name=$1; port=$2; expect=$3; shift 3
  "$@" > "$tmp/$name.log" 2>&1 &
  pid=$!
  if wait_port "$port"; then
    "$PSC" -q -timeout 5s -json "$OUT/$name.json" "${CHECK_HOST:-127.0.0.1}:$port" || true
    printf '%s\t%s\t%s\n' "$name" "$expect" ran >> "$OUT/cases.tsv"
  else
    printf '%s\t%s\t%s\n' "$name" "$expect" "did-not-start" >> "$OUT/cases.tsv"
    sed 's#'"$tmp"'#<tmp>#g' "$tmp/$name.log" | tail -5 > "$OUT/$name.error.txt"
  fi
  stop
}
skip() { printf '%s\t%s\t%s\n' "$1" "$2" skipped >> "$OUT/cases.tsv"; }

# --- nginx: the recipe snippet included as written, then a classical-only control.
if [ -n "${NGINX_BIN:-}" ]; then
  ver nginx "$("$NGINX_BIN" -V 2>&1 | grep -E 'nginx version|built with' | tr '\n' ' ')"
  for v in pq classic; do
    port=18501; [ $v = classic ] && port=18502
    mkdir -p "$tmp/nginx-$v/logs"
    if [ $v = pq ]; then inc="include $ROOT/recipes/nginx/pq-tls.conf;"; else inc="ssl_ecdh_curve X25519:prime256v1;"; fi
    cat > "$tmp/nginx-$v/nginx.conf" <<CFG
daemon off;
master_process off;
error_log $tmp/nginx-$v/logs/error.log;
pid $tmp/nginx-$v/nginx.pid;
events { worker_connections 64; }
http {
  access_log off;
  client_body_temp_path $tmp/nginx-$v; proxy_temp_path $tmp/nginx-$v; fastcgi_temp_path $tmp/nginx-$v;
  uwsgi_temp_path $tmp/nginx-$v; scgi_temp_path $tmp/nginx-$v;
  server {
    listen 127.0.0.1:$port ssl;
    ssl_certificate $tmp/cert.pem;
    ssl_certificate_key $tmp/key.pem;
    $inc
  }
}
CFG
    exp=hybrid; [ $v = classic ] && exp=classical
    case_run "nginx-$v" $port $exp "$NGINX_BIN" -p "$tmp/nginx-$v" -c "$tmp/nginx-$v/nginx.conf"
  done
else skip nginx-pq hybrid; skip nginx-classic classical; fi

# --- Caddy: defaults, the recipe's explicit curves, and a classical-only control.
if [ -n "${CADDY_BIN:-}" ]; then
  ver caddy "$("$CADDY_BIN" version)"
  for v in default explicit classic; do
    case $v in default) port=18503; tlsblk="";; explicit) port=18504; tlsblk="curves x25519mlkem768 x25519 secp256r1 secp384r1";; classic) port=18505; tlsblk="curves x25519 secp256r1";; esac
    cat > "$tmp/Caddyfile-$v" <<CFG
{
	admin off
	auto_https disable_redirects
	storage file_system $tmp/caddy-$v
}
https://localhost:$port {
	bind 127.0.0.1
	tls $tmp/cert.pem $tmp/key.pem {
		$tlsblk
	}
	respond "ok"
}
CFG
    exp=hybrid; [ $v = classic ] && exp=classical
    # Caddy applies a site's tls options to connections whose SNI matches the site, so check by name, not by IP.
    CHECK_HOST=localhost
    case_run "caddy-$v" $port $exp env HOME="$tmp" XDG_DATA_HOME="$tmp" XDG_CONFIG_HOME="$tmp" "$CADDY_BIN" run --adapter caddyfile --config "$tmp/Caddyfile-$v"
    CHECK_HOST=
  done
else for v in default explicit; do skip caddy-$v hybrid; done; skip caddy-classic classical; fi

# --- HAProxy: the recipe's global lines, then a classical-only control.
if [ -n "${HAPROXY_BIN:-}" ]; then
  ver haproxy "$("$HAPROXY_BIN" -vv 2>&1 | grep -E '^HAProxy version|Running on SSL library' | sed 's/ - https.*//' | tr '\n' ' ')"
  cat "$tmp/cert.pem" "$tmp/key.pem" > "$tmp/haproxy.pem"
  for v in pq classic; do
    port=18506; [ $v = classic ] && port=18507
    if [ $v = pq ]; then glob=$(grep -v '^#' "$ROOT/recipes/haproxy/pq-tls.cfg"); else glob="ssl-default-bind-curves X25519:P-256"; fi
    cat > "$tmp/haproxy-$v.cfg" <<CFG
global
$glob
defaults
  mode http
  timeout client 5s
  timeout connect 5s
  timeout server 5s
frontend fe
  bind 127.0.0.1:$port ssl crt $tmp/haproxy.pem
  http-request return status 200 content-type text/plain string ok
CFG
    exp=hybrid; [ $v = classic ] && exp=classical
    case_run "haproxy-$v" $port $exp "$HAPROXY_BIN" -db -f "$tmp/haproxy-$v.cfg"
  done
else skip haproxy-pq hybrid; skip haproxy-classic classical; fi

# --- Node.js: recipe as written, then CLASSIC=1.
if [ -n "${NODE:-}" ]; then
  ver node "$("$NODE" -v) (OpenSSL $("$NODE" -p process.versions.openssl))"
  case_run node-pq 18508 hybrid env TLS_KEY="$tmp/key.pem" TLS_CERT="$tmp/cert.pem" PORT=18508 "$NODE" "$ROOT/recipes/node/server.mjs"
  case_run node-classic 18509 classical env CLASSIC=1 TLS_KEY="$tmp/key.pem" TLS_CERT="$tmp/cert.pem" PORT=18509 "$NODE" "$ROOT/recipes/node/server.mjs"
else skip node-pq hybrid; skip node-classic classical; fi

# --- Go: Go's defaults, the explicit list, and classical only.
if [ -n "${GO:-}" ]; then
  ver go "$("$GO" version)"
  (cd "$ROOT/recipes/go" && GOFLAGS=-mod=mod "$GO" build -o "$tmp/go-server" .)
  for v in default explicit classic; do
    case $v in default) port=18510;; explicit) port=18511;; classic) port=18512;; esac
    exp=hybrid; [ $v = classic ] && exp=classical
    case_run "go-$v" $port $exp env MODE=$v ADDR=127.0.0.1:$port TLS_KEY="$tmp/key.pem" TLS_CERT="$tmp/cert.pem" "$tmp/go-server"
  done
  # Same code, but the module says `go 1.23`: Go keeps the pre-1.24 default (GODEBUG tlsmlkem=0), so no hybrid.
  mkdir -p "$tmp/go123" && cp "$ROOT/recipes/go/main.go" "$tmp/go123/" && printf 'module pqrecipe\n\ngo 1.23\n' > "$tmp/go123/go.mod"
  (cd "$tmp/go123" && "$GO" build -o "$tmp/go-server-123" .)
  case_run go-default-gomod123 18518 classical env MODE=default ADDR=127.0.0.1:18518 TLS_KEY="$tmp/key.pem" TLS_CERT="$tmp/cert.pem" "$tmp/go-server-123"
else for v in default explicit; do skip go-$v hybrid; done; skip go-classic classical; skip go-default-gomod123 classical; fi

# --- Java: JDK 27 defaults, JDK 27 classical control, JDK 21 defaults (no hybrid expected), JDK 21 + Bouncy Castle.
JAVA_SRC="$ROOT/recipes/java/PqServer.java"
if [ -n "${JAVA27:-}" ]; then
  ver "java (27)" "$("$JAVA27" -version 2>&1 | head -2 | tr '\n' ' ')"
  case_run java27-default 18513 hybrid env KEYSTORE="$tmp/server.p12" PORT=18513 "$JAVA27" "$JAVA_SRC"
  case_run java27-classic 18514 classical env KEYSTORE="$tmp/server.p12" PORT=18514 "$JAVA27" -Djdk.tls.namedGroups=x25519,secp256r1 "$JAVA_SRC"
else skip java27-default hybrid; skip java27-classic classical; fi
if [ -n "${JAVA21:-}" ]; then
  ver "java (21)" "$("$JAVA21" -version 2>&1 | head -2 | tr '\n' ' ')"
  case_run java21-default 18515 classical env KEYSTORE="$tmp/server.p12" PORT=18515 "$JAVA21" "$JAVA_SRC"
  if [ -n "${BC_DIR:-}" ]; then
    ver "bouncy castle" "$(ls "$BC_DIR" | tr '\n' ' ')"
    case_run java21-bc-default 18516 hybrid env KEYSTORE="$tmp/server.p12" PORT=18516 "$JAVA21" -cp "$BC_DIR/*" "$JAVA_SRC" --bc
    case_run java21-bc-namedgroups 18517 hybrid env KEYSTORE="$tmp/server.p12" PORT=18517 "$JAVA21" -cp "$BC_DIR/*" \
      -Djdk.tls.namedGroups=X25519MLKEM768,x25519,secp256r1 "$JAVA_SRC" --bc
  else skip java21-bc-default hybrid; skip java21-bc-namedgroups hybrid; fi
else skip java21-default classical; skip java21-bc-default hybrid; skip java21-bc-namedgroups hybrid; fi

"${NODE:-node}" "$ROOT/runs/summarize.mjs" "$OUT"
