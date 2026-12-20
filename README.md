# capacitor-secure-session

Store auth sessions encrypted on the device, in the Android Keystore and the iOS Keychain, without a plaintext
fallback.

Most Capacitor apps keep the session (for example a Supabase or Firebase refresh token) in `@capacitor/preferences`,
which is plain `SharedPreferences`. Several secure storage plugins exist, but some quietly fall back to plaintext when
the Keystore fails, and others depend on the deprecated `androidx.security:security-crypto`. This plugin does one
thing: keep small strings encrypted, and fail loudly when that isn't possible.

## Install

```bash
npm install github:SomosPatoDev/capacitor-secure-session#v0.2.0
npx cap sync
```

Requires Capacitor 9, Android 8.0 (API 26) or later and iOS 16 or later. On iOS it works with both Swift Package
Manager and CocoaPods.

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

### Android

- Values are encrypted with AES-256-GCM. The key is generated inside the Android Keystore and never leaves it.
- The entry name is used as associated data, so a file copied under another name won't decrypt.
- Each entry is a file in `noBackupFilesDir`, written atomically. These files are excluded from Android backups;
  restored on another device they would be useless anyway, since the key stays behind.
- If the Keystore can't be used, `set` rejects with `UNAVAILABLE` and nothing is written.
- If a stored value can't be decrypted (key invalidated, file modified), it is deleted and `get` returns `null`. For
  a session, that means the user signs in again.
### iOS

- Each entry is a generic password item in the Keychain, under the service `<bundle id>.secure-session`.
- Items use `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly`: readable in the background after the first unlock
  (so token refresh keeps working), never synced to iCloud, never included in backups restored to another device.
- Keychain items outlive the app. On the first launch after a fresh install the plugin deletes its own items, so a
  reinstalled app starts signed out.
- If the Keychain returns an error, calls reject with `UNAVAILABLE`. Values that can't be read back as text are
  deleted and `get` returns `null`.

### Both

It is meant for small values such as tokens and sessions, not for large data. Error messages never include keys,
values or exception details.

## Platforms

| Platform | Status |
| --- | --- |
| Android | Supported |
| iOS | Supported |
| Web | Not implemented. Use the browser storage your auth library already provides. |

## Tests

On Android, `SessionCipherTest` covers the encryption format and failure cases on a regular JVM:

```bash
./scripts/test-jvm.sh
```

Inside an app that uses the plugin you can also run it through Gradle:

```bash
cd android && ./gradlew :somospatodev-capacitor-secure-session:testDebugUnitTest
```

The Keystore itself is only available on a device or emulator.

On macOS, `KeychainStoreTests` run on an iOS simulator against an in-memory keychain (a test bundle without a host
app has no Keychain access):

```bash
xcodebuild test -scheme CapacitorSecureSession -destination 'platform=iOS Simulator,name=iPhone 16'
```

## License

[MIT](LICENSE)
