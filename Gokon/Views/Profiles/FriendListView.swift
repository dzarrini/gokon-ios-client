import SwiftUI
import SwiftData

struct FriendListView: View {
    @Query(sort: \User.name) private var users: [User]
    @Environment(\.modelContext) private var modelContext

    // Get all users except the first one (current user)
    private var otherUsers: [User] {
        Array(users.dropFirst())
    }

    var body: some View {
        NavigationStack {
            ZStack {
                if users.count <= 1 {
                    ContentUnavailableView(
                        "No Other Users",
                        systemImage: "person.2",
                        description: Text("No other users have created profiles yet")
                    )
                } else {
                    List {
                        ForEach(otherUsers) { user in
                            NavigationLink(destination: FriendDetailView(user: user)) {
                                FriendRowView(user: user)
                            }
                        }
                    }
                }
            }
            .navigationTitle("All Users")
        }
    }
}

#Preview {
    FriendListView()
        .modelContainer(PreviewData.shared.container)
}
