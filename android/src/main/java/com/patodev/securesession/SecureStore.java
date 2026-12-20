package com.patodev.securesession;

import android.content.Context;
import android.security.keystore.KeyGenParameterSpec;
import android.security.keystore.KeyProperties;
import android.util.AtomicFile;
import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.security.GeneralSecurityException;
import java.security.KeyStore;
import java.security.MessageDigest;
import javax.crypto.KeyGenerator;
import javax.crypto.SecretKey;

final class SecureStore {

    private static final String KEYSTORE = "AndroidKeyStore";
    private static final String ALIAS = "patodev.secure-session.v1";

    private final File dir;

    SecureStore(Context context) {
        dir = new File(context.getNoBackupFilesDir(), "secure-session");
    }

    synchronized String get(String name) throws GeneralSecurityException, IOException {
        AtomicFile file = file(name);
        if (!file.getBaseFile().exists()) return null;
        byte[] blob = file.readFully();
        try {
            return SessionCipher.open(key(), name, blob);
        } catch (GeneralSecurityException e) {
            file.delete();
            return null;
        }
    }

    synchronized void set(String name, String value) throws GeneralSecurityException, IOException {
        byte[] blob = SessionCipher.seal(key(), name, value);
        if (!dir.isDirectory() && !dir.mkdirs()) throw new IOException("cannot create store");
        AtomicFile file = file(name);
        FileOutputStream out = file.startWrite();
        try {
            out.write(blob);
            file.finishWrite(out);
        } catch (IOException e) {
            file.failWrite(out);
            throw e;
        }
    }

    synchronized void remove(String name) throws GeneralSecurityException {
        file(name).delete();
    }

    private AtomicFile file(String name) throws GeneralSecurityException {
        byte[] digest = MessageDigest.getInstance("SHA-256").digest(name.getBytes(StandardCharsets.UTF_8));
        StringBuilder hex = new StringBuilder(digest.length * 2);
        for (byte b : digest) hex.append(String.format("%02x", b));
        return new AtomicFile(new File(dir, hex.toString()));
    }

    private static SecretKey key() throws GeneralSecurityException {
        try {
            KeyStore store = KeyStore.getInstance(KEYSTORE);
            store.load(null);
            KeyStore.Entry entry = store.getEntry(ALIAS, null);
            if (entry instanceof KeyStore.SecretKeyEntry) return ((KeyStore.SecretKeyEntry) entry).getSecretKey();
        } catch (IOException e) {
            throw new GeneralSecurityException("keystore unavailable", e);
        }
        KeyGenerator generator = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, KEYSTORE);
        generator.init(
            new KeyGenParameterSpec.Builder(ALIAS, KeyProperties.PURPOSE_ENCRYPT | KeyProperties.PURPOSE_DECRYPT)
                .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                .setKeySize(256)
                .build()
        );
        return generator.generateKey();
    }
}
