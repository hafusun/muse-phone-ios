import Foundation
import Security

/// User-configurable OpenAI-compatible API settings for Muse Phone.
/// The API key lives in the Keychain; everything else in UserDefaults.
struct MuseAPISettings: Sendable, Equatable {
    var baseURL: String
    var model: String
    var apiKey: String
    var maxActions: Int

    static let defaultBaseURL = "https://api.meta.ai/v1"
    static let defaultModel = "muse-spark-1.3"
    static let defaultMaxActions = 20

    var isUsable: Bool {
        !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !model.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && chatCompletionsURL != nil
    }

    /// Accepts a base URL with or without a trailing `/v1` or a full
    /// `/chat/completions` suffix and normalizes it to the endpoint.
    var chatCompletionsURL: URL? {
        var raw = baseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        while raw.hasSuffix("/") { raw.removeLast() }
        if raw.isEmpty { raw = Self.defaultBaseURL }
        if !raw.hasSuffix("/chat/completions") { raw += "/chat/completions" }
        guard let url = URL(string: raw),
              let scheme = url.scheme, ["https", "http"].contains(scheme),
              url.host != nil else { return nil }
        return url
    }

    static func load() -> MuseAPISettings {
        let defaults = UserDefaults.standard
        return MuseAPISettings(
            baseURL: defaults.string(forKey: "muse.baseURL") ?? defaultBaseURL,
            model: defaults.string(forKey: "muse.model") ?? defaultModel,
            apiKey: KeychainStore.read(account: "muse.apiKey") ?? "",
            maxActions: {
                let saved = defaults.integer(forKey: "muse.maxActions")
                return saved > 0 ? min(max(saved, 1), 100) : defaultMaxActions
            }()
        )
    }

    func save() {
        let defaults = UserDefaults.standard
        defaults.set(baseURL.trimmingCharacters(in: .whitespacesAndNewlines), forKey: "muse.baseURL")
        defaults.set(model.trimmingCharacters(in: .whitespacesAndNewlines), forKey: "muse.model")
        defaults.set(min(max(maxActions, 1), 100), forKey: "muse.maxActions")
        let key = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        if key.isEmpty {
            KeychainStore.delete(account: "muse.apiKey")
        } else {
            KeychainStore.write(key, account: "muse.apiKey")
        }
    }
}

enum KeychainStore {
    private static let service = "com.hafusun.musephone"

    static func read(account: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static func write(_ value: String, account: String) {
        delete(account: account)
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecValueData as String: Data(value.utf8),
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly,
        ]
        SecItemAdd(query as CFDictionary, nil)
    }

    static func delete(account: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
        SecItemDelete(query as CFDictionary)
    }
}
