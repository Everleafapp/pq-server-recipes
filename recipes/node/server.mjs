// Hybrid post-quantum TLS with Node.js' built-in https module.
// Node.js 24.5.0+ and 22.20.0+ bundle OpenSSL 3.5 and offer X25519MLKEM768 by default; `ecdhCurve` below only makes
// the order explicit. Check your runtime with: node -p process.versions.openssl
//
//   TLS_KEY=key.pem TLS_CERT=cert.pem PORT=8443 node server.mjs
//   CLASSIC=1 ... node server.mjs      (classical groups only; used as the negative control in runs/)
import { readFileSync } from "node:fs";
import https from "node:https";

const classic = process.env.CLASSIC === "1";
const server = https.createServer(
  {
    key: readFileSync(process.env.TLS_KEY ?? "key.pem"),
    cert: readFileSync(process.env.TLS_CERT ?? "cert.pem"),
    minVersion: "TLSv1.2",
    ecdhCurve: classic ? "X25519:P-256" : "X25519MLKEM768:X25519:P-256:P-384",
  },
  (_req, res) => {
    res.end("ok\n");
  },
);
server.listen(Number(process.env.PORT ?? 8443), process.env.HOST ?? "127.0.0.1");
