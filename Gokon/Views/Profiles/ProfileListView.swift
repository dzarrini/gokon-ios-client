import SwiftUI
import SwiftData

struct ProfileListView: View {
    @Query(sort: \User.name) private var users: [User]
    @Environment(\.modelContext) private var modelContext

    @State private var showingCreateSheet = false

    var body: some View {
        NavigationStack {
            ZStack {
                if users.isEmpty {
                    ContentUnavailableView(
                        "No Profiles",
                        systemImage: "person.2",
                        description: Text("Tap the + button to create your first profile")
                    )
                } else {
                    List {
                        ForEach(users) { user in
                            NavigationLink(destination: ProfileDetailView(user: user)) {
                                ProfileRowView(user: user)
                            }
                        }
                        .onDelete(perform: deleteProfiles)
                    }
                }
            }
            .navigationTitle("Profiles")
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
                CreateProfileView()
            }
        }
    }

    private func deleteProfiles(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(users[index])
        }
    }
}

#Preview {
    ProfileListView()
        .modelContainer(PreviewData.shared.container)
}
