import Foundation
import SwiftData

@MainActor
class PreviewData {
    static let shared = PreviewData()

    let container: ModelContainer

    // Sample users
    let user1: User
    let user2: User
    let user3: User
    let user4: User
    let user5: User
    let user6: User

    // Sample event
    let event1: Event

    init() {
        let schema = Schema([User.self, Event.self, EventResponse.self])
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true)

        do {
            container = try ModelContainer(for: schema, configurations: [configuration])

            // Create sample users
            user1 = User(
                name: "Alex Johnson",
                age: 28,
                gender: "Male",
                bio: "Software engineer who loves hiking and photography",
                interests: ["Technology", "Hiking", "Photography", "Coffee"]
            )

            user2 = User(
                name: "Sarah Chen",
                age: 26,
                gender: "Female",
                bio: "Graphic designer with a passion for art and travel",
                interests: ["Design", "Art", "Travel", "Yoga"]
            )

            user3 = User(
                name: "Michael Brown",
                age: 30,
                gender: "Male",
                bio: "Marketing manager and food enthusiast",
                interests: ["Cooking", "Wine", "Marketing", "Sports"]
            )

            user4 = User(
                name: "Emma Wilson",
                age: 27,
                gender: "Female",
                bio: "Teacher who enjoys reading and baking",
                interests: ["Reading", "Baking", "Education", "Music"]
            )

            user5 = User(
                name: "David Lee",
                age: 29,
                gender: "Male",
                bio: "Finance analyst and gym enthusiast",
                interests: ["Fitness", "Finance", "Gaming", "Movies"]
            )

            user6 = User(
                name: "Olivia Martinez",
                age: 25,
                gender: "Female",
                bio: "Content creator and social media enthusiast",
                interests: ["Social Media", "Writing", "Fashion", "Travel"]
            )

            // Create sample event
            event1 = Event(
                name: "Spring Mixer 2026",
                eventDate: Date().addingTimeInterval(7 * 24 * 60 * 60), // 1 week from now
                location: "Cafe Lumiere, Downtown",
                notes: "Casual meet and greet event",
                organizers: [user1],
                participants: [user1, user2, user3, user5, user6]
            )

            // Setup bidirectional friend relationships
            user1.friends = [user2, user3, user4]
            user2.friends = [user1, user5]
            user3.friends = [user1, user6]
            user4.friends = [user1]
            user5.friends = [user2]
            user6.friends = [user3]

            // Create sample event responses
            let response1 = EventResponse(user: user1, event: event1, status: .accepted)
            let response2 = EventResponse(user: user2, event: event1, status: .accepted)
            let response3 = EventResponse(user: user3, event: event1, status: .pending)
            let response5 = EventResponse(user: user5, event: event1, status: .declined)
            let response6 = EventResponse(user: user6, event: event1, status: .pending)

            // Insert into context
            container.mainContext.insert(user1)
            container.mainContext.insert(user2)
            container.mainContext.insert(user3)
            container.mainContext.insert(user4)
            container.mainContext.insert(user5)
            container.mainContext.insert(user6)
            container.mainContext.insert(event1)
            container.mainContext.insert(response1)
            container.mainContext.insert(response2)
            container.mainContext.insert(response3)
            container.mainContext.insert(response5)
            container.mainContext.insert(response6)

        } catch {
            fatalError("Failed to create preview container: \(error.localizedDescription)")
        }
    }
}
