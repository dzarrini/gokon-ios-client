import SwiftUI
import SwiftData

struct FriendListView: View {
    let currentUser: User?

    @Environment(\.modelContext) private var modelContext
    @State private var showingAddFriendSheet = false
    @State private var showingError = false
    @State private var errorMessage = ""
    @State private var isRemoving = false

    private let userRepository = UserRepository()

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
                        description: Text("Tap the + button to add friends using their invite code")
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
                if let currentUser = currentUser {
                    ToolbarItem(placement: .primaryAction) {
                        Button {
                            showingAddFriendSheet = true
                        } label: {
                            Image(systemName: "plus")
                        }
                    }
                    
                    ToolbarItem(placement: .topBarTrailing) {
                        SyncButton(userUUID: currentUser.id)
                    }
                }
            }
            .refreshable {
                // Pull-to-refresh sync
                if let currentUser = currentUser {
                    try? await SyncService.shared.syncSnapshot(
                        userUUID: currentUser.id,
                        context: modelContext
                    )
                }
            }
            .sheet(isPresented: $showingAddFriendSheet) {
                if let currentUser = currentUser {
                    AddFriendSheet(user: currentUser)
                }
            }
            .alert("Error", isPresented: $showingError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage)
            }
        }
    }

    private func removeFriend(_ friend: User) {
        guard let currentUser = currentUser else { return }

        isRemoving = true

        Task {
            do {
                // Call API to remove friend
                try await userRepository.removeFriend(friendUUID: friend.id)

                // Remove locally
                await MainActor.run {
                    if let index = currentUser.friends.firstIndex(where: { $0.id == friend.id }) {
                        currentUser.friends.remove(at: index)
                    }
                    if let index = friend.friends.firstIndex(where: { $0.id == currentUser.id }) {
                        friend.friends.remove(at: index)
                    }
                    isRemoving = false
                }
            } catch let error as APIError {
                await MainActor.run {
                    errorMessage = error.localizedDescription
                    showingError = true
                    isRemoving = false
                }
            } catch {
                await MainActor.run {
                    errorMessage = "Failed to remove friend. Please try again."
                    showingError = true
                    isRemoving = false
                }
            }
        }
    }
}

#Preview {
    FriendListView(currentUser: PreviewData.shared.user2)
        .modelContainer(PreviewData.shared.container)
}
