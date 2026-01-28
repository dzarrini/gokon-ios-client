import SwiftUI
import SwiftData

struct AddParticipantSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \User.name) private var allUsers: [User]

    @Bindable var event: Event
    let currentUser: User

    private var availableUsers: [User] {
        // Get current user's friend IDs
        let currentUserFriendIds = Set(currentUser.friends.map { $0.id })

        // Filter to show only the current user (themselves) and their friends
        // who are not already participants
        return allUsers.filter { user in
            (user.id == currentUser.id || currentUserFriendIds.contains(user.id)) &&
            !event.participants.contains(where: { $0.id == user.id })
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                if availableUsers.isEmpty {
                    ContentUnavailableView(
                        "No One to Add",
                        systemImage: "person.2.slash",
                        description: Text("You and all your friends are already participants.")
                    )
                } else {
                    List {
                        ForEach(availableUsers) { user in
                            Button {
                                addParticipant(user)
                            } label: {
                                HStack(spacing: 12) {
                                    if let photoData = user.photoData,
                                       let uiImage = UIImage(data: photoData) {
                                        Image(uiImage: uiImage)
                                            .resizable()
                                            .scaledToFill()
                                            .frame(width: 40, height: 40)
                                            .clipShape(Circle())
                                    } else {
                                        Circle()
                                            .fill(Color.gray.opacity(0.3))
                                            .frame(width: 40, height: 40)
                                            .overlay {
                                                Image(systemName: "person.fill")
                                                    .font(.caption)
                                                    .foregroundStyle(.gray)
                                            }
                                    }

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(user.name)
                                            .font(.subheadline)
                                            .fontWeight(.medium)
                                            .foregroundStyle(.primary)

                                        Text("\(user.age) years • \(user.gender)")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }

                                    Spacer()

                                    Image(systemName: "plus.circle.fill")
                                        .foregroundStyle(.blue)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Add Participant")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
    }

    private func addParticipant(_ user: User) {
        event.participants.append(user)

        // Create an EventResponse with pending status
        let response = EventResponse(user: user, event: event, status: .pending)
        modelContext.insert(response)

        dismiss()
    }
}

#Preview {
    AddParticipantSheet(event: PreviewData.shared.event1, currentUser: PreviewData.shared.user1)
        .modelContainer(PreviewData.shared.container)
}
