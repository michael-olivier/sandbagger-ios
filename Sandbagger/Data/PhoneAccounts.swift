import Foundation
import Security

/// Accounts made with Sign Up. They live in this phone's Keychain until there is a server.
@MainActor
struct PhoneAccounts {
    private struct Account: Codable {
        let username: String
        let password: String
    }

    /// UI and unit tests keep accounts in memory instead.
    let isTemporary: Bool
    private var temporary: [String: Account] = [:]
    private static let service = "com.michaelolivier.sandbagger.demo-accounts"

    init(isTemporary: Bool) { self.isTemporary = isTemporary }

    func exists(_ username: String) -> Bool { account(username) != nil }

    /// The username as it was first typed, when the password is right.
    func logIn(_ username: String, _ password: String) -> String? {
        account(username).flatMap { $0.password == password ? $0.username : nil }
    }

    mutating func create(_ username: String, _ password: String) -> Bool {
        guard !exists(username) else { return false }
        let account = Account(username: username, password: password)
        if isTemporary {
            temporary[username.lowercased()] = account
            return true
        }
        guard let data = try? JSONEncoder().encode(account) else { return false }
        var item = query(username)
        item[kSecValueData as String] = data
        item[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        return SecItemAdd(item as CFDictionary, nil) == errSecSuccess
    }

    private func account(_ username: String) -> Account? {
        if isTemporary { return temporary[username.lowercased()] }
        var item = query(username)
        item[kSecReturnData as String] = true
        var found: CFTypeRef?
        guard SecItemCopyMatching(item as CFDictionary, &found) == errSecSuccess, let data = found as? Data else { return nil }
        return try? JSONDecoder().decode(Account.self, from: data)
    }

    private func query(_ username: String) -> [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: Self.service,
         kSecAttrAccount as String: username.lowercased()]
    }
}
