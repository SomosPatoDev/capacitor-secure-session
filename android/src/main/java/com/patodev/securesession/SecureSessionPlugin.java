package com.patodev.securesession;

import com.getcapacitor.JSObject;
import com.getcapacitor.Plugin;
import com.getcapacitor.PluginCall;
import com.getcapacitor.PluginMethod;
import com.getcapacitor.annotation.CapacitorPlugin;
import java.io.IOException;
import java.security.GeneralSecurityException;

@CapacitorPlugin(name = "SecureSession")
public class SecureSessionPlugin extends Plugin {

    private SecureStore store;

    @Override
    public void load() {
        store = new SecureStore(getContext());
    }

    @PluginMethod
    public void get(PluginCall call) {
        String key = key(call);
        if (key == null) return;
        try {
            String value = store.get(key);
            JSObject result = new JSObject();
            result.put("value", value == null ? JSObject.NULL : value);
            call.resolve(result);
        } catch (GeneralSecurityException | IOException e) {
            call.reject("secure storage unavailable", "UNAVAILABLE");
        }
    }

    @PluginMethod
    public void set(PluginCall call) {
        String key = key(call);
        if (key == null) return;
        String value = call.getString("value");
        if (value == null) {
            call.reject("value is required", "INVALID");
            return;
        }
        try {
            store.set(key, value);
            call.resolve();
        } catch (GeneralSecurityException | IOException e) {
            call.reject("secure storage unavailable", "UNAVAILABLE");
        }
    }

    @PluginMethod
    public void remove(PluginCall call) {
        String key = key(call);
        if (key == null) return;
        try {
            store.remove(key);
            call.resolve();
        } catch (GeneralSecurityException e) {
            call.reject("secure storage unavailable", "UNAVAILABLE");
        }
    }

    private static String key(PluginCall call) {
        String key = call.getString("key");
        if (key == null || key.isEmpty()) {
            call.reject("key is required", "INVALID");
            return null;
        }
        return key;
    }
}
