import SwiftUI
import SwiftData

struct AddFriendSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \User.name) private var allUsers: [User]

    @Bindable var user: User

    @State private var searchText = ""

    private var availableUsers: [User] {
        let currentFriendIds = Set(user.friends.map { $0.id })

        return allUsers.filter { potentialFriend in
            // Don't show the user themselves
            potentialFriend.id != user.id &&
            // Don't show already added friends
            !currentFriendIds.contains(potentialFriend.id) &&
            // Filter by search text (search in ID or name)
            (searchText.isEmpty ||
             potentialFriend.id.uuidString.lowercased().contains(searchText.lowercased()) ||
             potentialFriend.name.lowercased().contains(searchText.lowercased()))
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                if availableUsers.isEmpty {
                    ContentUnavailableView(
                        "No Users Found",
                        systemImage: "person.2.slash",
                        description: Text(searchText.isEmpty ? "All users are already friends" : "No users match your search")
                    )
                } else {
                    List {
                        ForEach(availableUsers) { potentialFriend in
                            Button {
                                addFriend(potentialFriend)
                            } label: {
                                HStack(spacing: 12) {
                                    if let photoData = potentialFriend.photoData,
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
                                        Text(potentialFriend.name)
                                            .font(.subheadline)
                                            .fontWeight(.medium)
                                            .foregroundStyle(.primary)

                                        Text("\(potentialFriend.age) years • \(potentialFriend.gender)")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)

                                        Text("ID: \(potentialFriend.id.uuidString.prefix(8))...")
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                    }

                                    Spacer()

                                    Image(systemName: "plus.circle.fill")
                                        .foregroundStyle(.blue)
                                }
                            }
                        }
                    }
                    .searchable(text: $searchText, prompt: "Search by name or User ID")
                }
            }
            .navigationTitle("Add Friend")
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

    private func addFriend(_ friend: User) {
        user.friends.append(friend)
        dismiss()
    }
}

#Preview {
    AddFriendSheet(user: PreviewData.shared.user1)
        .modelContainer(PreviewData.shared.container)
}
