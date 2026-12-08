// Hybrid post-quantum TLS for a Java server using javax.net.ssl.
//
// JDK 27 and later (JEP 527) put X25519MLKEM768 first in the default TLS 1.3 named groups, so plain JSSE needs no
// code change. On JDK 17/21/25 the built-in provider has no hybrid group; Bouncy Castle's JSSE provider (BCJSSE)
// adds one. Single-file launch, no build step:
//
//   java PqServer.java                       # JDK 27+: SunJSSE with its defaults
//   java -cp 'bc/*' PqServer.java --bc       # any JDK 8+: BCJSSE from bcprov/bctls/bcutil jars in ./bc
//   java -Djdk.tls.namedGroups=x25519,secp256r1 PqServer.java    # classical only (negative control)
//
// Environment: KEYSTORE (PKCS#12 file, default server.p12), KEYSTORE_PASSWORD (default "changeit"),
// HOST (default 127.0.0.1), PORT (default 8443).
// The Bouncy Castle classes are loaded by name, so this file compiles and runs without them on the class path.

import com.sun.net.httpserver.HttpsConfigurator;
import com.sun.net.httpserver.HttpsParameters;
import com.sun.net.httpserver.HttpsServer;
import java.io.FileInputStream;
import java.io.OutputStream;
import java.net.InetSocketAddress;
import java.nio.charset.StandardCharsets;
import java.security.KeyStore;
import java.security.Provider;
import java.security.Security;
import javax.net.ssl.KeyManagerFactory;
import javax.net.ssl.SSLContext;
import javax.net.ssl.SSLParameters;

public class PqServer {
  static String env(String k, String d) {
    String v = System.getenv(k);
    return v == null || v.isEmpty() ? d : v;
  }

  public static void main(String[] args) throws Exception {
    boolean bc = args.length > 0 && args[0].equals("--bc");
    char[] pass = env("KEYSTORE_PASSWORD", "changeit").toCharArray();

    KeyStore ks = KeyStore.getInstance("PKCS12");
    try (FileInputStream in = new FileInputStream(env("KEYSTORE", "server.p12"))) {
      ks.load(in, pass);
    }

    SSLContext ctx;
    KeyManagerFactory kmf;
    if (bc) {
      // Added at the end of the provider list: BCJSSE is asked for by name, everything else keeps its JDK provider.
      Security.addProvider(
          (Provider) Class.forName("org.bouncycastle.jce.provider.BouncyCastleProvider").getDeclaredConstructor().newInstance());
      Security.addProvider(
          (Provider) Class.forName("org.bouncycastle.jsse.provider.BouncyCastleJsseProvider").getDeclaredConstructor().newInstance());
      kmf = KeyManagerFactory.getInstance("PKIX", "BCJSSE");
      ctx = SSLContext.getInstance("TLS", "BCJSSE");
    } else {
      kmf = KeyManagerFactory.getInstance(KeyManagerFactory.getDefaultAlgorithm());
      ctx = SSLContext.getInstance("TLS");
    }
    kmf.init(ks, pass);
    ctx.init(kmf.getKeyManagers(), null, null);

    HttpsServer server = HttpsServer.create(new InetSocketAddress(env("HOST", "127.0.0.1"), Integer.parseInt(env("PORT", "8443"))), 0);
    server.setHttpsConfigurator(new HttpsConfigurator(ctx) {
      @Override
      public void configure(HttpsParameters p) {
        SSLParameters sp = ctx.getDefaultSSLParameters();
        sp.setProtocols(new String[] {"TLSv1.3", "TLSv1.2"});
        p.setSSLParameters(sp);
      }
    });
    server.createContext("/", ex -> {
      byte[] body = "ok\n".getBytes(StandardCharsets.UTF_8);
      ex.sendResponseHeaders(200, body.length);
      try (OutputStream os = ex.getResponseBody()) {
        os.write(body);
      }
    });
    server.start();
    System.out.println("listening, provider " + ctx.getProvider().getName() + " " + ctx.getProvider().getVersionStr()
        + ", java " + System.getProperty("java.version"));
  }
}
