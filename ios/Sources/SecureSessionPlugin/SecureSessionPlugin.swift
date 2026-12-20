import Foundation
import Capacitor

@objc(SecureSessionPlugin)
public class SecureSessionPlugin: CAPPlugin, CAPBridgedPlugin {
    public let identifier = "SecureSessionPlugin"
    public let jsName = "SecureSession"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "get", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "set", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "remove", returnType: CAPPluginReturnPromise)
    ]

    private static let service = (Bundle.main.bundleIdentifier ?? "app") + ".secure-session"
    private static let installedFlag = service + ".installed"
    private let store = KeychainStore(service: service)

    override public func load() {
        // Keychain items survive uninstalling the app; a fresh install must not restore an old session.
        let defaults = UserDefaults.standard
        if !defaults.bool(forKey: Self.installedFlag), (try? store.removeAll()) != nil {
            defaults.set(true, forKey: Self.installedFlag)
        }
    }

    @objc func get(_ call: CAPPluginCall) {
        guard let key = key(call) else { return }
        do {
            let value = try store.get(key)
            call.resolve(["value": value ?? NSNull()])
        } catch {
            call.reject("secure storage unavailable", "UNAVAILABLE")
        }
    }

    @objc func set(_ call: CAPPluginCall) {
        guard let key = key(call) else { return }
        guard let value = call.getString("value") else {
            call.reject("value is required", "INVALID")
            return
        }
        do {
            try store.set(key, value)
            call.resolve()
        } catch {
            call.reject("secure storage unavailable", "UNAVAILABLE")
        }
    }

    @objc func remove(_ call: CAPPluginCall) {
        guard let key = key(call) else { return }
        do {
            try store.remove(key)
            call.resolve()
        } catch {
            call.reject("secure storage unavailable", "UNAVAILABLE")
        }
    }

    private func key(_ call: CAPPluginCall) -> String? {
        guard let key = call.getString("key"), !key.isEmpty else {
            call.reject("key is required", "INVALID")
            return nil
        }
        return key
    }
}
