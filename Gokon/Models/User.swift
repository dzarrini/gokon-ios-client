import Foundation
import SwiftData

@Model
final class User {
    var id: UUID
    var name: String
    var age: Int
    var gender: String // "Male", "Female", or "Other"
    var bio: String
    var interests: [String]

    @Attribute(.externalStorage)
    var photoData: Data?

    // Relationships
    @Relationship(deleteRule: .nullify)
    var organizedEvents: [Event] = []

    @Relationship(deleteRule: .nullify)
    var participatingEvents: [Event] = []

    @Relationship(deleteRule: .nullify)
    var friends: [User] = []

    // Server-provided invite code for sharing with friends
    var inviteCode: String?

    init(
        id: UUID = UUID(),
        name: String,
        age: Int,
        gender: String,
        bio: String = "",
        interests: [String] = [],
        photoData: Data? = nil,
        inviteCode: String? = nil
    ) {
        self.id = id
        self.name = name
        self.age = age
        self.gender = gender
        self.bio = bio
        self.interests = interests
        self.photoData = photoData
        self.inviteCode = inviteCode
    }
}
