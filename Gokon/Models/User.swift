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

    // A short, shareable invite code derived from the user's ID
    var inviteCode: String {
        // Generate a 6-character code from the UUID
        let hash = id.uuidString.utf8.reduce(0) { $0 &+ Int($1) }
        let characters = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789" // Excluding similar characters (0/O, 1/I/L)
        var code = ""
        var value = abs(hash)
        for _ in 0..<6 {
            let index = value % characters.count
            code.append(characters[characters.index(characters.startIndex, offsetBy: index)])
            value /= characters.count
        }
        return code
    }

    init(
        id: UUID = UUID(),
        name: String,
        age: Int,
        gender: String,
        bio: String = "",
        interests: [String] = [],
        photoData: Data? = nil
    ) {
        self.id = id
        self.name = name
        self.age = age
        self.gender = gender
        self.bio = bio
        self.interests = interests
        self.photoData = photoData
    }
}
