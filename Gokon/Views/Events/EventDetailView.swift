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

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                EventInfoSection(event: event)
                    .padding(.horizontal)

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
}

#Preview {
    NavigationStack {
        EventDetailView(event: PreviewData.shared.event1, currentUser: PreviewData.shared.user1)
            .modelContainer(PreviewData.shared.container)
    }
}
