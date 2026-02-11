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

    // MARK: - Snapshot Sync

    func getSnapshot(uuid: UUID) async throws -> SnapshotResponse {
        try await apiClient.request(endpoint: .getSnapshot(uuid: uuid))
    }

    @MainActor
    func syncSnapshotToSwiftData(
        snapshot: SnapshotResponse,
        currentUserUUID: UUID,
        context: ModelContext
    ) throws {
        // 1. Sync the current user profile
        print(currentUserUUID)
        let currentUser = syncUserFromDTO(snapshot.profile, into: context)

        // 2. Sync friends
        var syncedFriends: [User] = []
        for friendDTO in snapshot.friends {
            let friend = syncUserFromDTO(friendDTO, into: context)
            syncedFriends.append(friend)
        }
        
        // Update the current user's friends relationship
        currentUser.friends = syncedFriends

        // 3. Sync organized events
        var syncedOrganizedEvents: [Event] = []
        for eventDTO in snapshot.organizedEvents {
            let event = syncEventFromDTO(eventDTO, context: context)
            syncedOrganizedEvents.append(event)
        }
        currentUser.organizedEvents = syncedOrganizedEvents

        // 4. Sync participating events
        var syncedParticipatingEvents: [Event] = []
        for eventDTO in snapshot.participatingEvents {
            let event = syncEventFromDTO(eventDTO, context: context)
            syncedParticipatingEvents.append(event)
        }
        currentUser.participatingEvents = syncedParticipatingEvents

        // Save the context
        try context.save()
    }

    @MainActor
    private func syncEventFromDTO(_ dto: EventDTO, context: ModelContext) -> Event {
        // First, sync all users (organizers and participants)
        let organizerUsers = dto.organizers.map { syncUserFromDTO($0, into: context) }
        let participantUsers = dto.participants.map { syncUserFromDTO($0, into: context) }
        
        // Try to find existing event
        let descriptor = FetchDescriptor<Event>(
            predicate: #Predicate { $0.id == dto.uuid }
        )

        let event: Event
        if let existingEvent = try? context.fetch(descriptor).first {
            // Update existing event
            existingEvent.name = dto.name
            existingEvent.eventDate = dto.eventDate
            existingEvent.location = dto.location
            existingEvent.notes = dto.notes
            existingEvent.organizers = organizerUsers
            existingEvent.participants = participantUsers
            event = existingEvent
        } else {
            // Create new event
            event = Event(
                id: dto.uuid,
                name: dto.name,
                eventDate: dto.eventDate,
                location: dto.location,
                notes: dto.notes,
                organizers: organizerUsers,
                participants: participantUsers
            )
            context.insert(event)
        }
        
        // Sync RSVP responses
        syncEventResponses(dto.responses, for: event, context: context)
        
        return event
    }
    
    @MainActor
    private func syncEventResponses(_ responseDTOs: [EventResponseDTO], for event: Event, context: ModelContext) {
        // Get existing responses for this event
        var existingResponses = event.responses
        
        // Update or create responses
        for responseDTO in responseDTOs {
            // Find the user for this response
            let userDescriptor = FetchDescriptor<User>(
                predicate: #Predicate { $0.id == responseDTO.userUuid }
            )
            
            guard let user = try? context.fetch(userDescriptor).first else {
                continue // Skip if user not found
            }
            
            // Find existing response for this user
            if let existingResponse = existingResponses.first(where: { $0.user?.id == user.id }) {
                // Update status
                if let status = RSVPStatus(rawValue: responseDTO.status) {
                    existingResponse.status = status
                }
            } else {
                // Create new response
                if let status = RSVPStatus(rawValue: responseDTO.status) {
                    let newResponse = EventResponse(
                        id: responseDTO.uuid,
                        user: user,
                        event: event,
                        status: status
                    )
                    context.insert(newResponse)
                }
            }
        }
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
