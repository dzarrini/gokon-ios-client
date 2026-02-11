import Foundation
import SwiftData

actor EventRepository {
    private let apiClient = APIClient.shared
    private let authService = AuthService.shared

    // MARK: - Create Event

    func createEvent(
        name: String,
        eventDate: Date,
        location: String,
        notes: String,
        organizerUUIDs: [UUID]
    ) async throws -> UUID {
        guard let userUUID = await authService.userUUID else {
            throw APIError.unauthorized
        }

        let request = CreateEventRequest(
            name: name,
            eventDate: eventDate,
            location: location,
            notes: notes,
            organizers: organizerUUIDs
        )

        let response: CreateEventResponse = try await apiClient.request(
            endpoint: .createEvent(userUUID: userUUID),
            body: request
        )

        return response.uuid
    }

    // MARK: - Update Event

    func updateEvent(
        eventUUID: UUID,
        name: String,
        eventDate: Date,
        location: String,
        notes: String,
        organizerUUIDs: [UUID]
    ) async throws {
        let request = UpdateEventRequest(
            name: name,
            eventDate: eventDate,
            location: location,
            notes: notes,
            organizers: organizerUUIDs
        )

        try await apiClient.requestVoid(
            endpoint: .updateEvent(eventUUID: eventUUID),
            body: request
        )
    }

    // MARK: - Delete Event

    func deleteEvent(eventUUID: UUID) async throws {
        try await apiClient.requestVoid(
            endpoint: .deleteEvent(eventUUID: eventUUID)
        )
    }

    // MARK: - Get Event

    func getEvent(eventUUID: UUID) async throws -> EventDTO {
        try await apiClient.request(endpoint: .getEvent(eventUUID: eventUUID))
    }

    // MARK: - Add Participant

    func addParticipant(eventUUID: UUID, participantUUID: UUID) async throws -> UserDTO {
        let request = AddParticipantRequest(participantUUID: participantUUID)

        let response: AddParticipantResponse = try await apiClient.request(
            endpoint: .addParticipant(eventUUID: eventUUID),
            body: request
        )

        return response.participant
    }

    // MARK: - Remove Participant

    func removeParticipant(eventUUID: UUID, participantUUID: UUID) async throws {
        try await apiClient.requestVoid(
            endpoint: .removeParticipant(eventUUID: eventUUID, participantUUID: participantUUID)
        )
    }

    // MARK: - Update RSVP

    func updateRSVP(eventUUID: UUID, status: RSVPStatus) async throws {
        let request = UpdateRSVPRequest(status: status.rawValue)

        try await apiClient.requestVoid(
            endpoint: .updateRSVP(eventUUID: eventUUID),
            body: request
        )
    }

    // MARK: - SwiftData Sync Helpers

    @MainActor
    func syncEventFromDTO(_ dto: EventDTO, context: ModelContext) -> Event {
        // First, sync all users (organizers and participants)
        var organizerUsers: [User] = []
        for organizerDTO in dto.organizers {
            let descriptor = FetchDescriptor<User>(
                predicate: #Predicate { $0.id == organizerDTO.uuid }
            )
            
            if let existingUser = try? context.fetch(descriptor).first {
                // Update existing user
                existingUser.name = organizerDTO.name
                existingUser.age = organizerDTO.age
                existingUser.gender = organizerDTO.gender
                existingUser.bio = organizerDTO.bio
                existingUser.interests = organizerDTO.interests
                existingUser.inviteCode = organizerDTO.inviteCode
                organizerUsers.append(existingUser)
            } else {
                // Create new user
                let user = User(
                    id: organizerDTO.uuid,
                    name: organizerDTO.name,
                    age: organizerDTO.age,
                    gender: organizerDTO.gender,
                    bio: organizerDTO.bio,
                    interests: organizerDTO.interests,
                    inviteCode: organizerDTO.inviteCode
                )
                context.insert(user)
                organizerUsers.append(user)
            }
        }
        
        var participantUsers: [User] = []
        for participantDTO in dto.participants {
            let descriptor = FetchDescriptor<User>(
                predicate: #Predicate { $0.id == participantDTO.uuid }
            )
            
            if let existingUser = try? context.fetch(descriptor).first {
                // Update existing user
                existingUser.name = participantDTO.name
                existingUser.age = participantDTO.age
                existingUser.gender = participantDTO.gender
                existingUser.bio = participantDTO.bio
                existingUser.interests = participantDTO.interests
                existingUser.inviteCode = participantDTO.inviteCode
                participantUsers.append(existingUser)
            } else {
                // Create new user
                let user = User(
                    id: participantDTO.uuid,
                    name: participantDTO.name,
                    age: participantDTO.age,
                    gender: participantDTO.gender,
                    bio: participantDTO.bio,
                    interests: participantDTO.interests,
                    inviteCode: participantDTO.inviteCode
                )
                context.insert(user)
                participantUsers.append(user)
            }
        }
        
        // Find or create the event
        let descriptor = FetchDescriptor<Event>(
            predicate: #Predicate { $0.id == dto.uuid }
        )

        let event: Event
        if let existingEvent = try? context.fetch(descriptor).first {
            existingEvent.name = dto.name
            existingEvent.eventDate = dto.eventDate
            existingEvent.location = dto.location
            existingEvent.notes = dto.notes
            existingEvent.organizers = organizerUsers
            existingEvent.participants = participantUsers
            event = existingEvent
        } else {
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
        
        return event
    }
}
