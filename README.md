# capacitor-secure-session

Store auth sessions on Android encrypted with a key from the Android Keystore, without a plaintext fallback.

Most Capacitor apps keep the session (for example a Supabase or Firebase refresh token) in `@capacitor/preferences`,
which is plain `SharedPreferences`. Several secure storage plugins exist, but some quietly fall back to plaintext when
the Keystore fails, and others depend on the deprecated `androidx.security:security-crypto`. This plugin does one
thing: keep small strings encrypted, and fail loudly when that isn't possible.

## Install

```bash
npm install github:SomosPatoDev/capacitor-secure-session#v0.1.0
npx cap sync android
```

Requires Capacitor 9 and Android 8.0 (API 26) or later.

## Usage

```ts
import { SecureSession } from '@somospatodev/capacitor-secure-session';

await SecureSession.set({ key: 'session', value: json });
const { value } = await SecureSession.get({ key: 'session' });
await SecureSession.remove({ key: 'session' });
```

### With Supabase

```ts
import { createClient } from '@supabase/supabase-js';
import { SecureSession } from '@somospatodev/capacitor-secure-session';

const storage = {
  getItem: async (key: string) => {
    try {
      return (await SecureSession.get({ key })).value;
    } catch {
      return null;
    }
  },
  setItem: (key: string, value: string) => SecureSession.set({ key, value }),
  removeItem: (key: string) => SecureSession.remove({ key }),
};

const supabase = createClient(url, publishableKey, { auth: { storage, persistSession: true } });
```

If you are moving away from `@capacitor/preferences`, read the old value once, save it here and remove it from
Preferences.

## How it works

- Values are encrypted with AES-256-GCM. The key is generated inside the Android Keystore and never leaves it.
- The entry name is used as associated data, so a file copied under another name won't decrypt.
- Each entry is a file in `noBackupFilesDir`, written atomically. These files are excluded from Android backups;
  restored on another device they would be useless anyway, since the key stays behind.
- If the Keystore can't be used, `set` rejects with `UNAVAILABLE` and nothing is written.
- If a stored value can't be decrypted (key invalidated, file modified), it is deleted and `get` returns `null`. For
  a session, that means the user signs in again.
- Error messages never include keys, values or exception details.

It is meant for small values such as tokens and sessions, not for large data.

## Platforms

| Platform | Status |
| --- | --- |
| Android | Supported |
| iOS | Planned (Keychain) |
| Web | Not implemented. Use the browser storage your auth library already provides. |

## Tests

`SessionCipherTest` covers the encryption format and failure cases on a regular JVM:

```bash
./scripts/test-jvm.sh
```

Inside an app that uses the plugin you can also run it through Gradle:

```bash
cd android && ./gradlew :somospatodev-capacitor-secure-session:testDebugUnitTest
```

The Keystore itself is only available on a device or emulator.

## License

[MIT](LICENSE)
