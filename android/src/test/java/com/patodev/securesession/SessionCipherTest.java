package com.patodev.securesession;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertNotEquals;
import static org.junit.Assert.assertThrows;

import java.nio.charset.StandardCharsets;
import java.security.GeneralSecurityException;
import java.util.Arrays;
import javax.crypto.KeyGenerator;
import javax.crypto.SecretKey;
import org.junit.Before;
import org.junit.Test;

public class SessionCipherTest {

    private SecretKey key;

    @Before
    public void setUp() throws GeneralSecurityException {
        KeyGenerator generator = KeyGenerator.getInstance("AES");
        generator.init(256);
        key = generator.generateKey();
    }

    @Test
    public void roundTrips() throws GeneralSecurityException {
        String value = "{\"access_token\":\"çã\"}";
        assertEquals(value, SessionCipher.open(key, "sb-session", SessionCipher.seal(key, "sb-session", value)));
    }

    @Test
    public void neverStoresThePlaintext() throws GeneralSecurityException {
        byte[] blob = SessionCipher.seal(key, "sb-session", "segredo-da-sessao");
        assertEquals(-1, new String(blob, StandardCharsets.ISO_8859_1).indexOf("segredo"));
        assertEquals(SessionCipher.VERSION, blob[0]);
    }

    @Test
    public void usesAFreshIvEachTime() throws GeneralSecurityException {
        byte[] a = SessionCipher.seal(key, "k", "v");
        byte[] b = SessionCipher.seal(key, "k", "v");
        assertNotEquals(Arrays.toString(Arrays.copyOfRange(a, 1, 13)), Arrays.toString(Arrays.copyOfRange(b, 1, 13)));
    }

    @Test
    public void refusesAnotherName() throws GeneralSecurityException {
        byte[] blob = SessionCipher.seal(key, "a", "v");
        assertThrows(GeneralSecurityException.class, () -> SessionCipher.open(key, "b", blob));
    }

    @Test
    public void refusesTampering() throws GeneralSecurityException {
        byte[] blob = SessionCipher.seal(key, "k", "valor");
        blob[blob.length - 1] ^= 1;
        assertThrows(GeneralSecurityException.class, () -> SessionCipher.open(key, "k", blob));
    }

    @Test
    public void refusesAnotherKey() throws GeneralSecurityException {
        byte[] blob = SessionCipher.seal(key, "k", "v");
        KeyGenerator generator = KeyGenerator.getInstance("AES");
        generator.init(256);
        SecretKey other = generator.generateKey();
        assertThrows(GeneralSecurityException.class, () -> SessionCipher.open(other, "k", blob));
    }

    @Test
    public void refusesUnknownFormats() {
        assertThrows(GeneralSecurityException.class, () -> SessionCipher.open(key, "k", new byte[] { 1, 2, 3 }));
        byte[] wrongVersion = new byte[40];
        wrongVersion[0] = 9;
        assertThrows(GeneralSecurityException.class, () -> SessionCipher.open(key, "k", wrongVersion));
    }
}
