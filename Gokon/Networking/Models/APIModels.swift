import Foundation

// MARK: - User Models

struct CreateUserRequest: Codable {
    let name: String
    let age: Int
    let gender: String
    let bio: String
    let interests: [String]
}

struct CreateUserResponse: Codable {
    let token: String
    let uuid: UUID
    let inviteCode: String
}

struct UserDTO: Codable {
    let uuid: UUID
    let name: String
    let age: Int
    let gender: String
    let bio: String
    let interests: [String]
    let inviteCode: String
    let photoURL: String?
}

struct UpdateProfileRequest: Codable {
    let name: String
    let age: Int
    let gender: String
    let bio: String
    let interests: [String]
}

struct PhotoUploadResponse: Codable {
    let photoURL: String
}

// MARK: - Friend Models

struct AddFriendRequest: Codable {
    let inviteCode: String
}

struct AddFriendResponse: Codable {
    let friend: UserDTO
}

// MARK: - Event Models

struct EventDTO: Codable {
    let uuid: UUID
    let name: String
    let eventDate: Date
    let location: String
    let notes: String
    let organizers: [UUID]
    let participants: [ParticipantDTO]
}

struct ParticipantDTO: Codable {
    let uuid: UUID
    let name: String
    let age: Int
    let gender: String
    let photoURL: String?
    let rsvpStatus: String
}

struct CreateEventRequest: Codable {
    let name: String
    let eventDate: Date
    let location: String
    let notes: String
    let organizers: [UUID]
}

struct CreateEventResponse: Codable {
    let uuid: UUID
}

struct UpdateEventRequest: Codable {
    let name: String
    let eventDate: Date
    let location: String
    let notes: String
    let organizers: [UUID]
}

// MARK: - Participant Models

struct AddParticipantRequest: Codable {
    let participantUUID: UUID
}

struct AddParticipantResponse: Codable {
    let participant: ParticipantDTO
}

// MARK: - RSVP Models

struct UpdateRSVPRequest: Codable {
    let status: String
}

struct UpdateRSVPResponse: Codable {
    let status: String
}

// MARK: - Snapshot Models

struct SnapshotResponse: Codable {
    let user: UserDTO
    let friends: [UserDTO]
    let events: [EventDTO]
}

// MARK: - Generic API Response

struct APIResponse<T: Codable>: Codable {
    let success: Bool
    let data: T?
    let error: String?
}

// MARK: - Empty Response

struct EmptyResponse: Codable {}
