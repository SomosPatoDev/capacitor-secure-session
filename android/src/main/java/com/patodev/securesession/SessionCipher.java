package com.patodev.securesession;

import java.nio.ByteBuffer;
import java.nio.charset.StandardCharsets;
import java.security.GeneralSecurityException;
import java.util.Arrays;
import javax.crypto.Cipher;
import javax.crypto.SecretKey;
import javax.crypto.spec.GCMParameterSpec;

/** Layout: version (1 byte) | IV (12 bytes) | ciphertext + tag. The entry name is bound as AAD. */
final class SessionCipher {

    static final byte VERSION = 1;
    static final int IV_LENGTH = 12;
    static final int TAG_BITS = 128;
    private static final String TRANSFORMATION = "AES/GCM/NoPadding";

    private SessionCipher() {}

    static byte[] seal(SecretKey key, String name, String value) throws GeneralSecurityException {
        Cipher cipher = Cipher.getInstance(TRANSFORMATION);
        cipher.init(Cipher.ENCRYPT_MODE, key);
        byte[] iv = cipher.getIV();
        if (iv == null || iv.length != IV_LENGTH) throw new GeneralSecurityException("unexpected IV");
        cipher.updateAAD(name.getBytes(StandardCharsets.UTF_8));
        byte[] sealed = cipher.doFinal(value.getBytes(StandardCharsets.UTF_8));
        return ByteBuffer.allocate(1 + IV_LENGTH + sealed.length).put(VERSION).put(iv).put(sealed).array();
    }

    static String open(SecretKey key, String name, byte[] blob) throws GeneralSecurityException {
        if (blob.length < 1 + IV_LENGTH + TAG_BITS / 8 || blob[0] != VERSION) {
            throw new GeneralSecurityException("unknown format");
        }
        Cipher cipher = Cipher.getInstance(TRANSFORMATION);
        cipher.init(Cipher.DECRYPT_MODE, key, new GCMParameterSpec(TAG_BITS, Arrays.copyOfRange(blob, 1, 1 + IV_LENGTH)));
        cipher.updateAAD(name.getBytes(StandardCharsets.UTF_8));
        byte[] plain = cipher.doFinal(blob, 1 + IV_LENGTH, blob.length - 1 - IV_LENGTH);
        return new String(plain, StandardCharsets.UTF_8);
    }
}
