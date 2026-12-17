import java.nio.file.*;
import java.nio.charset.StandardCharsets;
import java.security.*;
import java.util.Base64;

public class GenerateProductionKey {

    static String pem(String type, byte[] data) {
        String encoded = Base64.getMimeEncoder(
            64, new byte[]{'\n'}
        ).encodeToString(data);

        return "-----BEGIN " + type + "-----\n"
            + encoded + "\n"
            + "-----END " + type + "-----\n";
    }

    public static void main(String[] args) throws Exception {
        KeyPairGenerator generator =
            KeyPairGenerator.getInstance("RSA");

        generator.initialize(2048, new SecureRandom());

        KeyPair pair = generator.generateKeyPair();

        Path secretDir = Paths.get(
            System.getProperty("user.home"),
            "FunkEngine-Secrets"
        );

        Files.createDirectories(secretDir);

        Path privateFile =
            secretDir.resolve("funk-engine-private.pem");

        Path publicFile =
            Paths.get("funk-engine-public.pem")
                 .toAbsolutePath();

        if (Files.exists(privateFile) ||
            Files.exists(publicFile)) {
            throw new IllegalStateException(
                "Ya existen archivos de claves. No se sobrescribirán."
            );
        }

        String privatePem =
            pem("PRIVATE KEY", pair.getPrivate().getEncoded());

        String publicPem =
            pem("PUBLIC KEY", pair.getPublic().getEncoded());

        Files.writeString(
            privateFile,
            privatePem,
            StandardCharsets.US_ASCII
        );

        Files.writeString(
            publicFile,
            publicPem,
            StandardCharsets.US_ASCII
        );

        System.out.println("RSA-2048 generado correctamente.");
        System.out.println("CLAVE PUBLICA:");
        System.out.println(publicPem);
        System.out.println("Clave privada guardada localmente.");
    }
}