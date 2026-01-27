import Foundation
import SwiftData

@Model
final class Group {
    var id: UUID
    var name: String
    var groupNumber: Int

    // Relationships
    @Relationship(deleteRule: .nullify)
    var event: Event?

    @Relationship(deleteRule: .nullify, inverse: \User.groups)
    var members: [User]

    init(
        id: UUID = UUID(),
        name: String,
        groupNumber: Int,
        event: Event? = nil,
        members: [User] = []
    ) {
        self.id = id
        self.name = name
        self.groupNumber = groupNumber
        self.event = event
        self.members = members
    }
}
