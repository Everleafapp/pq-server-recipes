# Java (javax.net.ssl)

| Runtime | Hybrid TLS 1.3 key exchange | What to do |
|---|---|---|
| JDK 27 and later | **on by default** (JEP 527): X25519MLKEM768 first in the default named groups | nothing, unless you set `jdk.tls.namedGroups` or call `SSLParameters.setNamedGroups` — then keep `X25519MLKEM768` in the list |
| JDK 24–26 | ML-KEM exists as an API (JEP 496), but SunJSSE has no hybrid TLS group | upgrade to 27+, or use Bouncy Castle's JSSE provider |
| JDK 8–21 (and 25 LTS) | none in SunJSSE | Bouncy Castle JSSE provider (BCJSSE) |

File: [PqServer.java](PqServer.java), a small `HttpsServer` that runs as a single-file program (`java PqServer.java`)
with either the JDK's own provider or BCJSSE (`--bc`, jars on the class path).

```sh
# JDK 27+: plain JSSE, defaults
java PqServer.java

# Older JDK: Bouncy Castle 1.87 (bcprov, bctls, bcutil from Maven Central) in ./bc
java -cp 'bc/*' PqServer.java --bc
```

The core of the Bouncy Castle path:

```java
Security.addProvider(new BouncyCastleProvider());
Security.addProvider(new BouncyCastleJsseProvider());
KeyManagerFactory kmf = KeyManagerFactory.getInstance("PKIX", "BCJSSE");
SSLContext ctx = SSLContext.getInstance("TLS", "BCJSSE");
```

**Watch out:**
- Adding the Bouncy Castle providers at position 1 and 2 (as many guides show) made the JDK's PKCS#12 key loading
  fail in our run ("Given final block not properly padded"). Adding them at the end and asking for BCJSSE by name
  worked.
- `-Djdk.tls.namedGroups=...` from an old hardening guide removes the hybrid on JDK 27 too; the `java27-classic`
  control below is that case.
- Application servers (Tomcat, Jetty, Netty with JDK SSL) follow the JDK's defaults; Netty with its own OpenSSL
  (netty-tcnative) or BoringSSL follows that library instead.

**Proof (run here, 2026-12-08):**
- Amazon Corretto 27.0.1.1 (`java27-default`): negotiated X25519MLKEM768 with no configuration.
- Corretto 27 with `-Djdk.tls.namedGroups=x25519,secp256r1` (`java27-classic`): no hybrid.
- Eclipse Temurin 21.0.13.1 (`java21-default`): no hybrid, as expected.
- Temurin 21 + Bouncy Castle 1.87 (`java21-bc-default`): negotiated X25519MLKEM768 and also accepted
  SecP256r1MLKEM768 and SecP384r1MLKEM1024 with no named-group setting; with
  `-Djdk.tls.namedGroups=X25519MLKEM768,x25519,secp256r1` (`java21-bc-namedgroups`) only the listed groups.

See [runs/2026-12-08](../../runs/2026-12-08/RESULTS.md).

**Sources (checked 2026-12-08):**
- JEP 527, Post-Quantum Hybrid Key Exchange for TLS 1.3 (status Closed / Delivered, release 27; default list
  `X25519MLKEM768, x25519, secp256r1, ...`): https://openjdk.org/jeps/527
- JEP 496, ML-KEM (JDK 24): https://openjdk.org/jeps/496
- Bouncy Castle Java 1.81 announcement (JSSE gains ML-KEM and hybrid key exchange, June 2025):
  https://www.bouncycastle.org/resources/bouncy-castle-releases-java-1-81-and-c-net-2-6-1/
- Bouncy Castle 1.87 on Maven Central (bctls-jdk18on): https://repo1.maven.org/maven2/org/bouncycastle/bctls-jdk18on/1.87/
