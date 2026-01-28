import SwiftUI
import SwiftData

struct AddFriendSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \User.name) private var allUsers: [User]

    @Bindable var user: User

    @State private var inviteCodeInput = ""
    @State private var showingError = false
    @State private var errorMessage = ""

    private var matchingUser: User? {
        let currentFriendIds = Set(user.friends.map { $0.id })
        let normalizedInput = inviteCodeInput.uppercased().trimmingCharacters(in: .whitespaces)

        guard !normalizedInput.isEmpty else { return nil }

        return allUsers.first { potentialFriend in
            // Don't show the user themselves
            potentialFriend.id != user.id &&
            // Don't show already added friends
            !currentFriendIds.contains(potentialFriend.id) &&
            // Match by invite code (exact match)
            potentialFriend.inviteCode == normalizedInput
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text("Enter your friend's invite code to add them")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .listRowBackground(Color.clear)
                } header: {
                    Text("Add Friend by Invite Code")
                }

                Section {
                    TextField("Invite Code", text: $inviteCodeInput)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                        .font(.system(.title3, design: .monospaced))
                } header: {
                    Text("Invite Code")
                } footer: {
                    Text("Enter the 6-character code shared by your friend")
                }

                if let foundUser = matchingUser {
                    Section {
                        HStack(spacing: 12) {
                            if let photoData = foundUser.photoData,
                               let uiImage = UIImage(data: photoData) {
                                Image(uiImage: uiImage)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 50, height: 50)
                                    .clipShape(Circle())
                            } else {
                                Circle()
                                    .fill(Color.gray.opacity(0.3))
                                    .frame(width: 50, height: 50)
                                    .overlay {
                                        Image(systemName: "person.fill")
                                            .foregroundStyle(.gray)
                                    }
                            }

                            VStack(alignment: .leading, spacing: 4) {
                                Text(foundUser.name)
                                    .font(.headline)

                                Text("\(foundUser.age) years • \(foundUser.gender)")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }

                            Spacer()
                        }
                        .padding(.vertical, 8)

                        Button {
                            addFriend(foundUser)
                        } label: {
                            HStack {
                                Image(systemName: "person.badge.plus")
                                Text("Add Friend")
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                    } header: {
                        Text("Match Found")
                    }
                } else if !inviteCodeInput.isEmpty {
                    Section {
                        Text("No user found with this code")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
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
            .alert("Error", isPresented: $showingError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage)
            }
        }
    }

    private func addFriend(_ friend: User) {
        // Check if already a friend
        if user.friends.contains(where: { $0.id == friend.id }) {
            errorMessage = "This user is already your friend"
            showingError = true
            return
        }

        // Add friend bidirectionally
        user.friends.append(friend)
        friend.friends.append(user)
        dismiss()
    }
}

#Preview {
    AddFriendSheet(user: PreviewData.shared.user1)
        .modelContainer(PreviewData.shared.container)
}
