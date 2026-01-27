import Foundation
import SwiftData

@Model
final class Event {
    var id: UUID
    var name: String
    var eventDate: Date
    var location: String
    var notes: String

    // Relationships
    @Relationship(deleteRule: .nullify, inverse: \User.organizedEvents)
    var organizer: User?

    @Relationship(deleteRule: .nullify, inverse: \User.participatingEvents)
    var participants: [User]

    @Relationship(deleteRule: .cascade, inverse: \Group.event)
    var groups: [Group]

    init(
        id: UUID = UUID(),
        name: String,
        eventDate: Date,
        location: String = "",
        notes: String = "",
        organizer: User? = nil,
        participants: [User] = [],
        groups: [Group] = []
    ) {
        self.id = id
        self.name = name
        self.eventDate = eventDate
        self.location = location
        self.notes = notes
        self.organizer = organizer
        self.participants = participants
        self.groups = groups
    }
}
