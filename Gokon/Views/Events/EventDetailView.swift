import SwiftUI
import SwiftData


struct EventDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @Bindable var event: Event
    let currentUser: User?

    @State private var showingEditSheet = false
    @State private var showingDeleteAlert = false

    private var isOrganizer: Bool {
        guard let currentUser = currentUser else { return false }
        return event.organizers.contains(where: { $0.id == currentUser.id })
    }

    private var isParticipant: Bool {
        guard let currentUser = currentUser else { return false }
        return event.participants.contains(where: { $0.id == currentUser.id })
    }

    private var currentUserResponse: EventResponse? {
        guard let currentUser = currentUser else { return nil }
        return event.responses.first(where: { $0.user?.id == currentUser.id })
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                EventInfoSection(event: event)
                    .padding(.horizontal)

                // RSVP section for participants
                if isParticipant {
                    RSVPResponseSection(
                        currentResponse: currentUserResponse,
                        onRespond: updateResponse
                    )
                    .padding(.horizontal)
                }

                ParticipantListSection(event: event, currentUser: currentUser, isOrganizer: isOrganizer)
                    .padding(.horizontal)
            }
            .padding(.vertical)
        }
        .navigationTitle(event.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if isOrganizer {
                ToolbarItem(placement: .primaryAction) {
                    Menu {
                        Button {
                            showingEditSheet = true
                        } label: {
                            Label("Edit", systemImage: "pencil")
                        }

                        Button(role: .destructive) {
                            showingDeleteAlert = true
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
        }
        .sheet(isPresented: $showingEditSheet) {
            EditEventView(event: event)
        }
        .alert("Delete Event", isPresented: $showingDeleteAlert) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) {
                deleteEvent()
            }
        } message: {
            Text("Are you sure you want to delete this event? This action cannot be undone.")
        }
    }

    private func deleteEvent() {
        modelContext.delete(event)
        dismiss()
    }

    private func updateResponse(_ status: RSVPStatus) {
        guard let currentUser = currentUser else { return }

        if let response = currentUserResponse {
            response.status = status
        } else {
            // Create a new response if one doesn't exist
            let response = EventResponse(user: currentUser, event: event, status: status)
            modelContext.insert(response)
        }
    }
}

struct RSVPResponseSection: View {
    let currentResponse: EventResponse?
    let onRespond: (RSVPStatus) -> Void

    private var currentStatus: RSVPStatus {
        currentResponse?.status ?? .pending
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Your Response")
                .font(.headline)

            HStack(spacing: 12) {
                RSVPButton(
                    title: "Accept",
                    icon: "checkmark.circle.fill",
                    color: .green,
                    isSelected: currentStatus == .accepted
                ) {
                    // Toggle: if already accepted, set to pending; otherwise accept
                    onRespond(currentStatus == .accepted ? .pending : .accepted)
                }

                RSVPButton(
                    title: "Decline",
                    icon: "xmark.circle.fill",
                    color: .red,
                    isSelected: currentStatus == .declined
                ) {
                    // Toggle: if already declined, set to pending; otherwise decline
                    onRespond(currentStatus == .declined ? .pending : .declined)
                }
            }

            switch currentStatus {
            case .accepted:
                Text("You have accepted this event. Tap again to undo.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            case .declined:
                Text("You have declined this event. Tap again to undo.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            case .pending:
                Text("Please respond to this event invitation")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

struct RSVPButton: View {
    let title: String
    let icon: String
    let color: Color
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                Image(systemName: icon)
                Text(title)
            }
            .font(.subheadline)
            .fontWeight(.medium)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(isSelected ? color.opacity(0.2) : Color(.systemGray5))
            .foregroundStyle(isSelected ? color : .primary)
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(isSelected ? color : .clear, lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    NavigationStack {
        EventDetailView(event: PreviewData.shared.event1, currentUser: PreviewData.shared.user2)
            .modelContainer(PreviewData.shared.container)
    }
}
