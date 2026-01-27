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
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button(role: .destructive) {
                                    removeFriend(friend)
                                } label: {
                                    Label("Remove", systemImage: "person.badge.minus")
                                }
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

    private func removeFriend(_ friend: User) {
        guard let currentUser = currentUser else { return }

        // Remove bidirectionally
        if let index = currentUser.friends.firstIndex(where: { $0.id == friend.id }) {
            currentUser.friends.remove(at: index)
        }
        if let index = friend.friends.firstIndex(where: { $0.id == currentUser.id }) {
            friend.friends.remove(at: index)
        }
    }
}

#Preview {
    FriendListView()
        .modelContainer(PreviewData.shared.container)
}
