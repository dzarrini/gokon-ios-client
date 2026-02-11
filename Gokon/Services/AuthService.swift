import Foundation

actor AuthService {
    static let shared = AuthService()

    private enum Keys {
        static let authToken = "auth_token"
        static let userUUID = "user_uuid"
        static let inviteCode = "invite_code"
    }

    private init() {}

    // MARK: - Auth Token

    var authToken: String? {
        try? KeychainHelper.readString(forKey: Keys.authToken)
    }

    var isAuthenticated: Bool {
        KeychainHelper.exists(forKey: Keys.authToken)
    }

    func saveAuthToken(_ token: String) throws {
        try KeychainHelper.save(token, forKey: Keys.authToken)
    }

    func clearAuthToken() throws {
        try KeychainHelper.delete(forKey: Keys.authToken)
    }

    // MARK: - User UUID

    var userUUID: UUID? {
        guard let uuidString = try? KeychainHelper.readString(forKey: Keys.userUUID) else {
            return nil
        }
        return UUID(uuidString: uuidString)
    }
    
    // Synchronous version for use in @Query predicates
    nonisolated func getUserUUIDSync() -> UUID? {
        guard let uuidString = try? KeychainHelper.readString(forKey: Keys.userUUID) else {
            return nil
        }
        return UUID(uuidString: uuidString)
    }

    func saveUserUUID(_ uuid: UUID) throws {
        try KeychainHelper.save(uuid.uuidString, forKey: Keys.userUUID)
    }

    func clearUserUUID() throws {
        try KeychainHelper.delete(forKey: Keys.userUUID)
    }

    // MARK: - Invite Code

    var inviteCode: String? {
        try? KeychainHelper.readString(forKey: Keys.inviteCode)
    }

    func saveInviteCode(_ code: String) throws {
        try KeychainHelper.save(code, forKey: Keys.inviteCode)
    }

    func clearInviteCode() throws {
        try KeychainHelper.delete(forKey: Keys.inviteCode)
    }

    // MARK: - Full Logout

    func clearAll() throws {
        try clearAuthToken()
        try clearUserUUID()
        try clearInviteCode()
    }

    // MARK: - Save All Auth Data

    func saveAuthData(token: String, userUUID: UUID, inviteCode: String) throws {
        try saveAuthToken(token)
        try saveUserUUID(userUUID)
        try saveInviteCode(inviteCode)
    }
}
