import SwiftUI
import SwiftData

struct FriendListView: View {
    @Query(sort: \User.name) private var users: [User]

    @State private var showingAddFriendSheet = false

    // Current user is the first user
    private var currentUser: User? {
        users.first
    }

    private var friends: [User] {
        currentUser?.friends ?? []
    }

    var body: some View {
        NavigationStack {
            ZStack {
                if friends.isEmpty {
                    ContentUnavailableView(
                        "No Friends Yet",
                        systemImage: "person.2",
                        description: Text("Tap the + button to search and add friends by their User ID")
                    )
                } else {
                    List {
                        ForEach(friends) { friend in
                            NavigationLink(destination: FriendDetailView(user: friend)) {
                                FriendRowView(user: friend)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Friends")
            .toolbar {
                if let _ = currentUser {
                    ToolbarItem(placement: .primaryAction) {
                        Button {
                            showingAddFriendSheet = true
                        } label: {
                            Image(systemName: "plus")
                        }
                    }
                }
            }
            .sheet(isPresented: $showingAddFriendSheet) {
                if let currentUser = currentUser {
                    AddFriendSheet(user: currentUser)
                }
            }
        }
    }
}

#Preview {
    FriendListView()
        .modelContainer(PreviewData.shared.container)
}
