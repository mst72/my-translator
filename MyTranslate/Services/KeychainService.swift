import Foundation
import Security

struct KeychainService {
    static let shared = KeychainService()

    private let service: String
    private let account = "ai.apiKey"

    private init(service: String = Bundle.main.bundleIdentifier ?? Constants.App.appName) {
        self.service = service
    }

    private var baseQuery: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
    }

    func readAPIKey() -> String {
        var query = baseQuery
        query[kSecReturnData as String] = kCFBooleanTrue
        query[kSecMatchLimit as String] = kSecMatchLimitOne

        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        guard status == errSecSuccess,
              let data = item as? Data,
              let apiKey = String(data: data, encoding: .utf8) else {
            return ""
        }
        return apiKey
    }

    func saveAPIKey(_ apiKey: String) {
        if apiKey.isEmpty {
            deleteAPIKey()
            return
        }

        let data = Data(apiKey.utf8)
        let attributesToUpdate = [kSecValueData as String: data]

        let updateStatus = SecItemUpdate(
            baseQuery as CFDictionary,
            attributesToUpdate as CFDictionary
        )

        guard updateStatus == errSecItemNotFound else { return }

        var addQuery = baseQuery
        addQuery[kSecValueData as String] = data
        _ = SecItemAdd(addQuery as CFDictionary, nil)
    }

    func deleteAPIKey() {
        _ = SecItemDelete(baseQuery as CFDictionary)
    }

    func readOrLegacy(_ legacyValue: String) -> String {
        let value = readAPIKey()
        return value.isEmpty ? legacyValue : value
    }

    @discardableResult
    func migrateLegacyAPIKeyIfNeeded(_ legacyValue: String) -> Bool {
        guard !legacyValue.isEmpty else { return false }
        guard readAPIKey().isEmpty else { return false }
        saveAPIKey(legacyValue)
        return !readAPIKey().isEmpty
    }
}
