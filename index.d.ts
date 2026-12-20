export interface SecureSessionPlugin {
  /** Returns `null` when nothing is stored or the stored value can no longer be decrypted. */
  get(options: { key: string }): Promise<{ value: string | null }>;
  /** Rejects with code `UNAVAILABLE` if the Keystore can't be used. Nothing is written in that case. */
  set(options: { key: string; value: string }): Promise<void>;
  remove(options: { key: string }): Promise<void>;
}

export declare const SecureSession: SecureSessionPlugin;
