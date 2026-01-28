import Foundation
import SwiftData

enum RSVPStatus: String, Codable, CaseIterable {
    case pending = "Pending"
    case accepted = "Accepted"
    case declined = "Declined"

    var icon: String {
        switch self {
        case .pending: return "questionmark.circle"
        case .accepted: return "checkmark.circle.fill"
        case .declined: return "xmark.circle.fill"
        }
    }

    var color: String {
        switch self {
        case .pending: return "orange"
        case .accepted: return "green"
        case .declined: return "red"
        }
    }
}

@Model
final class EventResponse {
    var id: UUID
    var status: RSVPStatus

    @Relationship(deleteRule: .nullify)
    var user: User?

    @Relationship(deleteRule: .nullify)
    var event: Event?

    init(id: UUID = UUID(), user: User, event: Event, status: RSVPStatus = .pending) {
        self.id = id
        self.user = user
        self.event = event
        self.status = status
    }
}
