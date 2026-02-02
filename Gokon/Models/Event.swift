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
    var organizers: [User]

    var participants: [User]

    var responses: [EventResponse] = []

    init(
        id: UUID = UUID(),
        name: String,
        eventDate: Date,
        location: String = "",
        notes: String = "",
        organizers: [User] = [],
        participants: [User] = []
    ) {
        self.id = id
        self.name = name
        self.eventDate = eventDate
        self.location = location
        self.notes = notes
        self.organizers = organizers
        self.participants = participants
    }
}
