import SwiftUI
import SwiftData

struct ParticipantListSection: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var event: Event
    let currentUser: User?
    let isOrganizer: Bool
    @State private var showingAddSheet = false
    @State private var showingError = false
    @State private var errorMessage = ""
    @State private var isRemoving = false

    private let eventRepository = EventRepository()

    private var acceptedParticipants: [(User, EventResponse)] {
        participantsWithStatus(.accepted)
    }

    private var pendingParticipants: [(User, EventResponse)] {
        participantsWithStatus(.pending)
    }

    private var declinedParticipants: [(User, EventResponse)] {
        participantsWithStatus(.declined)
    }

    private func participantsWithStatus(_ status: RSVPStatus) -> [(User, EventResponse)] {
        event.participants.compactMap { participant in
            if let response = event.responses.first(where: { $0.user?.id == participant.id && $0.status == status }) {
                return (participant, response)
            }
            return nil
        }
    }

    private func responseFor(_ participant: User) -> EventResponse? {
        event.responses.first(where: { $0.user?.id == participant.id })
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Participants")
                    .font(.headline)

                Spacer()

                if isOrganizer {
                    Button {
                        showingAddSheet = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .foregroundStyle(.blue)
                    }
                }
            }

            if event.participants.isEmpty {
                ContentUnavailableView(
                    "No Participants",
                    systemImage: "person.2.slash",
                    description: Text("Tap the + button to add participants")
                )
                .frame(height: 150)
            } else {
                // Accepted section
                if !acceptedParticipants.isEmpty {
                    RSVPSection(
                        title: "Accepted",
                        status: .accepted,
                        participants: acceptedParticipants,
                        isOrganizer: isOrganizer,
                        onRemove: removeParticipant
                    )
                }

                // Pending section
                if !pendingParticipants.isEmpty {
                    RSVPSection(
                        title: "Pending",
                        status: .pending,
                        participants: pendingParticipants,
                        isOrganizer: isOrganizer,
                        onRemove: removeParticipant
                    )
                }

                // Declined section
                if !declinedParticipants.isEmpty {
                    RSVPSection(
                        title: "Declined",
                        status: .declined,
                        participants: declinedParticipants,
                        isOrganizer: isOrganizer,
                        onRemove: removeParticipant
                    )
                }

                // Show participants without responses (legacy data)
                let participantsWithoutResponse = event.participants.filter { participant in
                    responseFor(participant) == nil
                }
                if !participantsWithoutResponse.isEmpty {
                    RSVPSection(
                        title: "No Response",
                        status: .pending,
                        participants: participantsWithoutResponse.map { ($0, EventResponse(user: $0, event: event)) },
                        isOrganizer: isOrganizer,
                        onRemove: removeParticipant
                    )
                }
            }
        }
        .sheet(isPresented: $showingAddSheet) {
            if let currentUser = currentUser {
                AddParticipantSheet(event: event, currentUser: currentUser)
            }
        }
        .alert("Error", isPresented: $showingError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage)
        }
        .overlay {
            if isRemoving {
                Color.black.opacity(0.3)
                    .ignoresSafeArea()
                ProgressView()
            }
        }
    }

    private func removeParticipant(_ participant: User) {
        isRemoving = true

        Task {
            do {
                // Call API to remove participant
                try await eventRepository.removeParticipant(
                    eventUUID: event.id,
                    participantUUID: participant.id
                )

                // Remove locally
                await MainActor.run {
                    if let response = event.responses.first(where: { $0.user?.id == participant.id }) {
                        modelContext.delete(response)
                    }

                    if let index = event.participants.firstIndex(where: { $0.id == participant.id }) {
                        event.participants.remove(at: index)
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
                    errorMessage = "Failed to remove participant. Please try again."
                    showingError = true
                    isRemoving = false
                }
            }
        }
    }
}

struct RSVPSection: View {
    let title: String
    let status: RSVPStatus
    let participants: [(User, EventResponse)]
    let isOrganizer: Bool
    let onRemove: (User) -> Void

    private var statusColor: Color {
        switch status {
        case .accepted: return .green
        case .pending: return .orange
        case .declined: return .red
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: status.icon)
                    .foregroundStyle(statusColor)
                    .font(.caption)

                Text(title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundStyle(.secondary)

                Text("(\(participants.count))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            ForEach(participants, id: \.0.id) { participant, _ in
                HStack(spacing: 12) {
                    if let photoData = participant.photoData,
                       let uiImage = UIImage(data: photoData) {
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 36, height: 36)
                            .clipShape(Circle())
                    } else {
                        Circle()
                            .fill(Color.gray.opacity(0.3))
                            .frame(width: 36, height: 36)
                            .overlay {
                                Image(systemName: "person.fill")
                                    .font(.caption2)
                                    .foregroundStyle(.gray)
                            }
                    }

                    Text(participant.name)
                        .font(.subheadline)

                    Spacer()

                    if isOrganizer {
                        Button(role: .destructive) {
                            onRemove(participant)
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(.red.opacity(0.6))
                        }
                    }
                }
                .padding(.vertical, 2)
            }
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    ParticipantListSection(event: PreviewData.shared.event1, currentUser: PreviewData.shared.user1, isOrganizer: true)
        .modelContainer(PreviewData.shared.container)
        .padding()
}
