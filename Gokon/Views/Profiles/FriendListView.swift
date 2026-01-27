import SwiftUI
import SwiftData

struct FriendListView: View {
    @Query(sort: \User.name) private var users: [User]
    @Environment(\.modelContext) private var modelContext

    @State private var showingCreateSheet = false

    var body: some View {
        NavigationStack {
            ZStack {
                if users.isEmpty {
                    ContentUnavailableView(
                        "No Friends",
                        systemImage: "person.2",
                        description: Text("Tap the + button to add your first friend")
                    )
                } else {
                    List {
                        ForEach(users) { user in
                            NavigationLink(destination: FriendDetailView(user: user)) {
                                FriendRowView(user: user)
                            }
                        }
                        .onDelete(perform: deleteFriends)
                    }
                }
            }
            .navigationTitle("Friends")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showingCreateSheet = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }

                if !users.isEmpty {
                    ToolbarItem(placement: .topBarLeading) {
                        EditButton()
                    }
                }
            }
            .sheet(isPresented: $showingCreateSheet) {
                CreateFriendView()
            }
        }
    }

    private func deleteFriends(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(users[index])
        }
    }
}

#Preview {
    FriendListView()
        .modelContainer(PreviewData.shared.container)
}
