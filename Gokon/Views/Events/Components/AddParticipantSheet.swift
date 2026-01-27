import SwiftUI
import SwiftData

struct AddParticipantSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \User.name) private var allUsers: [User]

    @Bindable var event: Event

    private var availableUsers: [User] {
        // Get all friends of all organizers
        var organizerFriends: Set<UUID> = []
        for organizer in event.organizers {
            for friend in organizer.friends {
                organizerFriends.insert(friend.id)
            }
        }

        // Filter to show only friends of organizers who are not already participants
        return allUsers.filter { user in
            organizerFriends.contains(user.id) &&
            !event.participants.contains(where: { $0.id == user.id })
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                if availableUsers.isEmpty {
                    ContentUnavailableView(
                        "No Available Friends",
                        systemImage: "person.2.slash",
                        description: Text("Organizers can only add their friends. All friends are already participants, or organizers have no friends.")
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
        dismiss()
    }
}

#Preview {
    AddParticipantSheet(event: PreviewData.shared.event1)
        .modelContainer(PreviewData.shared.container)
}
