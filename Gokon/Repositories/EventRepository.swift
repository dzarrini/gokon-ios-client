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

    func addParticipant(eventUUID: UUID, participantUUID: UUID) async throws -> ParticipantDTO {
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
        let descriptor = FetchDescriptor<Event>(
            predicate: #Predicate { $0.id == dto.uuid }
        )

        if let existingEvent = try? context.fetch(descriptor).first {
            existingEvent.name = dto.name
            existingEvent.eventDate = dto.eventDate
            existingEvent.location = dto.location
            existingEvent.notes = dto.notes
            return existingEvent
        } else {
            let event = Event(
                id: dto.uuid,
                name: dto.name,
                eventDate: dto.eventDate,
                location: dto.location,
                notes: dto.notes
            )
            context.insert(event)
            return event
        }
    }
}
