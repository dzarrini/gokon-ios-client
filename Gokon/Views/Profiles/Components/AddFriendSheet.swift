import SwiftUI
import SwiftData

struct AddFriendSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @Bindable var user: User

    @State private var inviteCodeInput = ""
    @State private var showingError = false
    @State private var errorMessage = ""
    @State private var isLoading = false
    @State private var foundFriend: UserDTO?

    private let userRepository = UserRepository()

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
                    HStack {
                        TextField("Invite Code", text: $inviteCodeInput)
                            .textInputAutocapitalization(.characters)
                            .autocorrectionDisabled()
                            .font(.system(.title3, design: .monospaced))
                            .onChange(of: inviteCodeInput) { _, _ in
                                foundFriend = nil
                            }

                        if isLoading {
                            ProgressView()
                        } else {
                            Button("Search") {
                                searchFriend()
                            }
                            .disabled(inviteCodeInput.trimmingCharacters(in: .whitespaces).count < 6)
                        }
                    }
                } header: {
                    Text("Invite Code")
                } footer: {
                    Text("Enter the 6-character code shared by your friend")
                }

                if let friend = foundFriend {
                    Section {
                        HStack(spacing: 12) {
                            Circle()
                                .fill(Color.gray.opacity(0.3))
                                .frame(width: 50, height: 50)
                                .overlay {
                                    Image(systemName: "person.fill")
                                        .foregroundStyle(.gray)
                                }

                            VStack(alignment: .leading, spacing: 4) {
                                Text(friend.name)
                                    .font(.headline)

                                Text("\(friend.age) years \u{2022} \(friend.gender)")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }

                            Spacer()
                        }
                        .padding(.vertical, 8)

                        Button {
                            addFriend(friend)
                        } label: {
                            HStack {
                                if isLoading {
                                    ProgressView()
                                } else {
                                    Image(systemName: "person.badge.plus")
                                    Text("Add Friend")
                                }
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(isLoading)
                    } header: {
                        Text("Match Found")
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
                    .disabled(isLoading)
                }
            }
            .alert("Error", isPresented: $showingError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage)
            }
        }
    }

    private func searchFriend() {
        let normalizedInput = inviteCodeInput.uppercased().trimmingCharacters(in: .whitespaces)
        guard normalizedInput.count >= 6 else { return }

        isLoading = true

        Task {
            do {
                let friend = try await userRepository.addFriend(inviteCode: normalizedInput)
                await MainActor.run {
                    foundFriend = friend
                    isLoading = false
                }
            } catch let error as APIError {
                await MainActor.run {
                    if case .notFound = error {
                        errorMessage = "No user found with this invite code"
                    } else {
                        errorMessage = error.localizedDescription
                    }
                    showingError = true
                    isLoading = false
                }
            } catch {
                await MainActor.run {
                    errorMessage = "Failed to search. Please try again."
                    showingError = true
                    isLoading = false
                }
            }
        }
    }

    private func addFriend(_ friendDTO: UserDTO) {
        isLoading = true

        Task {
            do {
                // The addFriend API already added the friend on the server
                // Now sync locally
                await MainActor.run {
                    // Create or update friend in local SwiftData
                    let descriptor = FetchDescriptor<User>(
                        predicate: #Predicate { $0.id == friendDTO.uuid }
                    )

                    let friend: User
                    if let existingUser = try? modelContext.fetch(descriptor).first {
                        friend = existingUser
                    } else {
                        friend = User(
                            id: friendDTO.uuid,
                            name: friendDTO.name,
                            age: friendDTO.age,
                            gender: friendDTO.gender,
                            bio: friendDTO.bio,
                            interests: friendDTO.interests,
                            inviteCode: friendDTO.inviteCode
                        )
                        user.friends.append(friend)
                        modelContext.insert(user)
                    }

                    // Add friend bidirectionally
                    if !user.friends.contains(where: { $0.id == friend.id }) {
                        user.friends.append(friend)
                    }
                    if !friend.friends.contains(where: { $0.id == user.id }) {
                        friend.friends.append(user)
                    }

                    isLoading = false
                    dismiss()
                }
            }
        }
    }
}

#Preview {
    AddFriendSheet(user: PreviewData.shared.user1)
        .modelContainer(PreviewData.shared.container)
}
