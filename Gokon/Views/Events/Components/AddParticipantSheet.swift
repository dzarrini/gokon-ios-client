import SwiftUI
import SwiftData

struct AddParticipantSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \User.name) private var allUsers: [User]

    @Bindable var event: Event
    let currentUser: User

    @State private var showingError = false
    @State private var errorMessage = ""
    @State private var isAdding = false

    private let eventRepository = EventRepository()

    private var availableUsers: [User] {
        let currentUserFriendIds = Set(currentUser.friends.map { $0.id })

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
                    .disabled(isAdding)
                }
            }
            .alert("Error", isPresented: $showingError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage)
            }
            .overlay {
                if isAdding {
                    Color.black.opacity(0.3)
                        .ignoresSafeArea()
                    ProgressView()
                }
            }
        }
    }

    private func addParticipant(_ user: User) {
        isAdding = true

        Task {
            do {
                // Call API to add participant
                _ = try await eventRepository.addParticipant(
                    eventUUID: event.id,
                    participantUUID: user.id
                )

                // Add locally
                await MainActor.run {
                    event.participants.append(user)

                    let response = EventResponse(user: user, event: event, status: .pending)
                    modelContext.insert(response)

                    isAdding = false
                    dismiss()
                }
            } catch let error as APIError {
                await MainActor.run {
                    errorMessage = error.localizedDescription
                    showingError = true
                    isAdding = false
                }
            } catch {
                await MainActor.run {
                    errorMessage = "Failed to add participant. Please try again."
                    showingError = true
                    isAdding = false
                }
            }
        }
    }
}

#Preview {
    AddParticipantSheet(event: PreviewData.shared.event1, currentUser: PreviewData.shared.user1)
        .modelContainer(PreviewData.shared.container)
}
