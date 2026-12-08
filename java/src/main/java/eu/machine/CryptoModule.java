package eu.machine;

import eu.Sequence;
import eu.VM;
import eu.Value;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.node.ObjectNode;

import javax.crypto.Mac;
import javax.crypto.SecretKeyFactory;
import javax.crypto.spec.PBEKeySpec;
import javax.crypto.spec.SecretKeySpec;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.SecureRandom;
import java.security.spec.KeySpec;
import java.util.Base64;
import java.util.HexFormat;

/**
 * Password hashing (PBKDF2), CSPRNG, and JWT HS256 machine module (IDs 343..347).
 */
public final class CryptoModule implements MachineModule {

    private static final int[] IDS = {343, 344, 345, 346, 347};

    @Override
    public int[] handledIds() {
        return IDS;
    }

    @Override
    public Value execute(int funcId, Value arg, VM vm, int destAbsReg) {
        return switch (funcId) {
            case 343 -> execCryptoHash(arg);
            case 344 -> execCryptoVerify(arg);
            case 345 -> execJwtCreate(arg);
            case 346 -> execJwtVerify(arg);
            case 347 -> execCryptoRandom(arg);
            default -> Value.fromInt(0);
        };
    }

    // =========================================================================
    // NATIVE AUTH & CRYPTO ENGINE (Password Hashing, JWT, Random Tokens)
    // =========================================================================

    public static Value execCryptoHash(Value arg) {
        // arg: {password, salt}
        if (!arg.isSeq() || arg.asSeq().size() < 1) {
            return Value.emptySeq();
        }
        Sequence s = arg.asSeq();
        String password = s.get(0).toUtf8String();
        String salt = (s.size() > 1 && !s.get(1).toUtf8String().isBlank())
                ? s.get(1).toUtf8String()
                : HexFormat.of().formatHex(SecureRandom.getSeed(16));

        try {
            int iterations = 65536;
            KeySpec spec = new PBEKeySpec(password.toCharArray(), salt.getBytes(StandardCharsets.UTF_8), iterations, 256);
            SecretKeyFactory skf = SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256");
            byte[] hash = skf.generateSecret(spec).getEncoded();
            String formatted = "pbkdf2$" + iterations + "$" + salt + "$" + HexFormat.of().formatHex(hash);
            return Value.fromString(formatted);
        } catch (Exception e) {
            return Value.emptySeq();
        }
    }

    public static Value execCryptoVerify(Value arg) {
        // arg: {password, hashString}
        if (!arg.isSeq() || arg.asSeq().size() < 2) {
            return Value.fromInt(0);
        }
        Sequence s = arg.asSeq();
        String password = s.get(0).toUtf8String();
        String hashStr = s.get(1).toUtf8String();

        String[] parts = hashStr.split("\\$");
        if (parts.length != 4 || !parts[0].equals("pbkdf2")) {
            return Value.fromInt(0);
        }

        try {
            int iterations = Integer.parseInt(parts[1]);
            String salt = parts[2];
            byte[] expectedHash = HexFormat.of().parseHex(parts[3]);

            KeySpec spec = new PBEKeySpec(password.toCharArray(), salt.getBytes(StandardCharsets.UTF_8), iterations, 256);
            SecretKeyFactory skf = SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256");
            byte[] actualHash = skf.generateSecret(spec).getEncoded();

            boolean matches = MessageDigest.isEqual(expectedHash, actualHash);
            return Value.fromInt(matches ? 1 : 0);
        } catch (Exception e) {
            return Value.fromInt(0);
        }
    }

    public static Value execCryptoRandom(Value arg) {
        int bytes = (int) Math.max(8, arg.toIntCoerce());
        if (bytes <= 0 || bytes > 1024) bytes = 32;
        byte[] buf = new byte[bytes];
        new SecureRandom().nextBytes(buf);
        return Value.fromString(HexFormat.of().formatHex(buf));
    }

    public static Value execJwtCreate(Value arg) {
        // arg: {payloadJson, secretKey, expirySecs}
        if (!arg.isSeq() || arg.asSeq().size() < 2) {
            return Value.emptySeq();
        }
        Sequence s = arg.asSeq();
        String payloadJson = s.get(0).toUtf8String();
        String secretKey = s.get(1).toUtf8String();
        long expirySecs = (s.size() > 2) ? s.get(2).toIntCoerce() : 3600;

        try {
            long now = System.currentTimeMillis() / 1000L;
            JsonNode root;
            if (payloadJson.trim().startsWith("{")) {
                root = JsonModule.MAPPER.readTree(payloadJson);
            } else {
                root = JsonModule.MAPPER.createObjectNode().put("sub", payloadJson);
            }
            if (root instanceof ObjectNode obj) {
                if (!obj.has("iat")) obj.put("iat", now);
                if (expirySecs > 0 && !obj.has("exp")) obj.put("exp", now + expirySecs);
                payloadJson = JsonModule.MAPPER.writeValueAsString(obj);
            }

            String headerB64 = Base64.getUrlEncoder().withoutPadding().encodeToString("{\"alg\":\"HS256\",\"typ\":\"JWT\"}".getBytes(StandardCharsets.UTF_8));
            String payloadB64 = Base64.getUrlEncoder().withoutPadding().encodeToString(payloadJson.getBytes(StandardCharsets.UTF_8));
            String dataToSign = headerB64 + "." + payloadB64;

            Mac mac = Mac.getInstance("HmacSHA256");
            mac.init(new SecretKeySpec(secretKey.getBytes(StandardCharsets.UTF_8), "HmacSHA256"));
            byte[] sigBytes = mac.doFinal(dataToSign.getBytes(StandardCharsets.UTF_8));
            String sigB64 = Base64.getUrlEncoder().withoutPadding().encodeToString(sigBytes);

            return Value.fromString(dataToSign + "." + sigB64);
        } catch (Exception e) {
            return Value.emptySeq();
        }
    }

    public static Value execJwtVerify(Value arg) {
        // arg: {token, secretKey}
        if (!arg.isSeq() || arg.asSeq().size() < 2) {
            Sequence err = new Sequence(2);
            err.add(Value.fromInt(0));
            err.add(Value.fromString("Ungültige Argumente"));
            return Value.fromSeq(err);
        }
        Sequence s = arg.asSeq();
        String token = s.get(0).toUtf8String();
        String secretKey = s.get(1).toUtf8String();

        String[] parts = token.split("\\.");
        if (parts.length != 3) {
            Sequence err = new Sequence(2);
            err.add(Value.fromInt(0));
            err.add(Value.fromString("Ungültiges JWT Token-Format"));
            return Value.fromSeq(err);
        }

        try {
            String dataToSign = parts[0] + "." + parts[1];
            Mac mac = Mac.getInstance("HmacSHA256");
            mac.init(new SecretKeySpec(secretKey.getBytes(StandardCharsets.UTF_8), "HmacSHA256"));
            byte[] expectedSig = mac.doFinal(dataToSign.getBytes(StandardCharsets.UTF_8));
            byte[] actualSig = Base64.getUrlDecoder().decode(parts[2]);

            if (!MessageDigest.isEqual(expectedSig, actualSig)) {
                Sequence err = new Sequence(2);
                err.add(Value.fromInt(0));
                err.add(Value.fromString("Signatur ungültig"));
                return Value.fromSeq(err);
            }

            String payloadJson = new String(Base64.getUrlDecoder().decode(parts[1]), StandardCharsets.UTF_8);
            JsonNode root = JsonModule.MAPPER.readTree(payloadJson);
            if (root.has("exp")) {
                long exp = root.get("exp").asLong();
                long now = System.currentTimeMillis() / 1000L;
                if (exp < now) {
                    Sequence err = new Sequence(2);
                    err.add(Value.fromInt(0));
                    err.add(Value.fromString("Token ist abgelaufen"));
                    return Value.fromSeq(err);
                }
            }

            Sequence ok = new Sequence(2);
            ok.add(Value.fromInt(1));
            ok.add(Value.fromString(payloadJson));
            return Value.fromSeq(ok);
        } catch (Exception e) {
            Sequence err = new Sequence(2);
            err.add(Value.fromInt(0));
            err.add(Value.fromString(e.getMessage() != null ? e.getMessage() : e.toString()));
            return Value.fromSeq(err);
        }
    }


}
