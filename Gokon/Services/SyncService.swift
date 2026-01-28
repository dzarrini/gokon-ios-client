import Foundation
import SwiftData

actor SyncService {
    static let shared = SyncService()

    private let apiClient = APIClient.shared
    private let authService = AuthService.shared
    private let userRepository = UserRepository()

    private init() {}

    // MARK: - Snapshot Sync

    func syncSnapshot(context: ModelContext) async throws {
        guard let userUUID = await authService.userUUID else {
            throw APIError.unauthorized
        }

        let snapshot: SnapshotResponse = try await apiClient.request(
            endpoint: .getSnapshot(uuid: userUUID)
        )

        await MainActor.run {
            syncSnapshotToSwiftData(snapshot, context: context)
        }
    }

    @MainActor
    private func syncSnapshotToSwiftData(_ snapshot: SnapshotResponse, context: ModelContext) {
        // 1. Sync current user
        let currentUser = syncUser(snapshot.user, context: context)

        // 2. Sync friends
        var syncedFriends: [User] = []
        for friendDTO in snapshot.friends {
            let friend = syncUser(friendDTO, context: context)
            syncedFriends.append(friend)
        }

        // Update friend relationships
        currentUser.friends = syncedFriends
        for friend in syncedFriends {
            if !friend.friends.contains(where: { $0.id == currentUser.id }) {
                friend.friends.append(currentUser)
            }
        }

        // 3. Sync events
        for eventDTO in snapshot.events {
            syncEvent(eventDTO, currentUser: currentUser, context: context)
        }

        // Clean up: Remove events that no longer exist on server
        let serverEventUUIDs = Set(snapshot.events.map { $0.uuid })
        let allEventsDescriptor = FetchDescriptor<Event>()
        if let allEvents = try? context.fetch(allEventsDescriptor) {
            for event in allEvents {
                if !serverEventUUIDs.contains(event.id) {
                    // Only delete if user is participant or organizer
                    let isUserEvent = event.organizers.contains(where: { $0.id == currentUser.id }) ||
                                     event.participants.contains(where: { $0.id == currentUser.id })
                    if isUserEvent {
                        context.delete(event)
                    }
                }
            }
        }
    }

    @MainActor
    private func syncUser(_ dto: UserDTO, context: ModelContext) -> User {
        let descriptor = FetchDescriptor<User>(
            predicate: #Predicate { $0.id == dto.uuid }
        )

        if let existingUser = try? context.fetch(descriptor).first {
            existingUser.name = dto.name
            existingUser.age = dto.age
            existingUser.gender = dto.gender
            existingUser.bio = dto.bio
            existingUser.interests = dto.interests
            existingUser.inviteCode = dto.inviteCode
            return existingUser
        } else {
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

    @MainActor
    private func syncEvent(_ dto: EventDTO, currentUser: User, context: ModelContext) {
        // Find or create event
        let eventDescriptor = FetchDescriptor<Event>(
            predicate: #Predicate { $0.id == dto.uuid }
        )

        let event: Event
        if let existingEvent = try? context.fetch(eventDescriptor).first {
            // Update existing event
            existingEvent.name = dto.name
            existingEvent.eventDate = dto.eventDate
            existingEvent.location = dto.location
            existingEvent.notes = dto.notes
            event = existingEvent
        } else {
            // Create new event
            event = Event(
                id: dto.uuid,
                name: dto.name,
                eventDate: dto.eventDate,
                location: dto.location,
                notes: dto.notes
            )
            context.insert(event)
        }

        // Sync organizers
        var organizers: [User] = []
        for organizerUUID in dto.organizers {
            let userDescriptor = FetchDescriptor<User>(
                predicate: #Predicate { $0.id == organizerUUID }
            )
            if let user = try? context.fetch(userDescriptor).first {
                organizers.append(user)
            }
        }
        event.organizers = organizers

        // Sync participants and their RSVP responses
        var participants: [User] = []
        for participantDTO in dto.participants {
            // Find or create participant user
            let userDescriptor = FetchDescriptor<User>(
                predicate: #Predicate { $0.id == participantDTO.uuid }
            )

            let participant: User
            if let existingUser = try? context.fetch(userDescriptor).first {
                participant = existingUser
            } else {
                participant = User(
                    id: participantDTO.uuid,
                    name: participantDTO.name,
                    age: participantDTO.age,
                    gender: participantDTO.gender
                )
                context.insert(participant)
            }
            participants.append(participant)

            // Sync RSVP response
            syncEventResponse(
                for: participant,
                event: event,
                status: participantDTO.rsvpStatus,
                context: context
            )
        }
        event.participants = participants
    }

    @MainActor
    private func syncEventResponse(
        for user: User,
        event: Event,
        status: String,
        context: ModelContext
    ) {
        let rsvpStatus = RSVPStatus(rawValue: status) ?? .pending

        // Find existing response
        if let existingResponse = event.responses.first(where: { $0.user?.id == user.id }) {
            existingResponse.status = rsvpStatus
        } else {
            // Create new response
            let response = EventResponse(user: user, event: event, status: rsvpStatus)
            context.insert(response)
        }
    }

    // MARK: - Auth Check

    func isAuthenticated() async -> Bool {
        await authService.isAuthenticated
    }

    func getUserUUID() async -> UUID? {
        await authService.userUUID
    }
}
