import Foundation
import SwiftData

actor UserRepository {
    private let apiClient = APIClient.shared
    private let authService = AuthService.shared

    // MARK: - Create User

    func createUser(
        name: String,
        age: Int,
        gender: String,
        bio: String,
        interests: [String],
        photoData: Data?
    ) async throws -> (uuid: UUID, inviteCode: String) {
        let request = CreateUserRequest(
            name: name,
            age: age,
            gender: gender,
            bio: bio,
            interests: interests
        )

        let response: CreateUserResponse = try await apiClient.request(
            endpoint: .createUser,
            body: request
        )

        // Save auth data to keychain
        try await authService.saveAuthData(
            token: response.token,
            userUUID: response.uuid,
            inviteCode: response.inviteCode
        )

        // Upload photo if provided
        if let photoData = photoData {
            _ = try? await apiClient.uploadPhoto(
                endpoint: .uploadPhoto(uuid: response.uuid),
                imageData: photoData
            )
        }

        return (response.uuid, response.inviteCode)
    }

    // MARK: - Add Friend

    func addFriend(inviteCode: String) async throws -> UserDTO {
        let request = AddFriendRequest(inviteCode: inviteCode)
        guard let userUUID = await authService.userUUID else {
            throw APIError.unauthorized
        }

        let response: AddFriendResponse = try await apiClient.request(
            endpoint: .addFriend(uuid: userUUID),
            body: request
        )

        return response.friend
    }

    // MARK: - Remove Friend

    func removeFriend(friendUUID: UUID) async throws {
        try await apiClient.requestVoid(
            endpoint: .removeFriend(uuid: friendUUID)
        )
    }

    // MARK: - Update Profile

    func updateProfile(
        uuid: UUID,
        name: String,
        age: Int,
        gender: String,
        bio: String,
        interests: [String],
        photoData: Data?
    ) async throws {
        let request = UpdateProfileRequest(
            name: name,
            age: age,
            gender: gender,
            bio: bio,
            interests: interests
        )

        try await apiClient.requestVoid(
            endpoint: .updateProfile(uuid: uuid),
            body: request
        )

        // Upload new photo if provided
        if let photoData = photoData {
            _ = try? await apiClient.uploadPhoto(
                endpoint: .uploadPhoto(uuid: uuid),
                imageData: photoData
            )
        }
    }

    // MARK: - Get Profile

    func getProfile(uuid: UUID) async throws -> UserDTO {
        try await apiClient.request(endpoint: .getProfile(uuid: uuid))
    }

    // MARK: - SwiftData Sync Helpers

    @MainActor
    func syncUserFromDTO(_ dto: UserDTO, into context: ModelContext) -> User {
        // Try to find existing user
        let descriptor = FetchDescriptor<User>(
            predicate: #Predicate { $0.id == dto.uuid }
        )

        if let existingUser = try? context.fetch(descriptor).first {
            // Update existing user
            existingUser.name = dto.name
            existingUser.age = dto.age
            existingUser.gender = dto.gender
            existingUser.bio = dto.bio
            existingUser.interests = dto.interests
            existingUser.inviteCode = dto.inviteCode
            return existingUser
        } else {
            // Create new user
            let user = User(
                id: dto.uuid,
                name: dto.name,
                age: dto.age,
                gender: dto.gender,
                bio: dto.bio,
                interests: dto.interests,
                inviteCode: dto.inviteCode
            )
            context.insert(user)
            return user
        }
    }
}
