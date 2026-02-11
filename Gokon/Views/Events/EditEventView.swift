import SwiftUI
import SwiftData

struct EditEventView: View {
    @Environment(\.dismiss) private var dismiss
    @Query private var allUsers: [User]

    @Bindable var event: Event

    @State private var name: String
    @State private var eventDate: Date
    @State private var location: String
    @State private var notes: String
    @State private var selectedOrganizerIds: Set<UUID>

    @State private var showingError = false
    @State private var errorMessage = ""
    @State private var isSaving = false

    private let eventRepository = EventRepository()
    
    private var currentUser: User? {
        guard let userUUID = AuthService.shared.getUserUUIDSync() else {
            return nil
        }
        return allUsers.first { $0.id == userUUID }
    }
    
    private var availableOrganizers: [User] {
        guard let currentUser else { return [] }
        return [currentUser] + currentUser.friends
    }

    init(event: Event) {
        self.event = event
        _name = State(initialValue: event.name)
        _eventDate = State(initialValue: event.eventDate)
        _location = State(initialValue: event.location)
        _notes = State(initialValue: event.notes)
        _selectedOrganizerIds = State(initialValue: Set(event.organizers.map { $0.id }))
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Event Details") {
                    TextField("Event Name", text: $name)

                    DatePicker("Date & Time", selection: $eventDate, in: Date()...)

                    TextField("Location", text: $location)

                    TextField("Notes", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
                }

                if !availableOrganizers.isEmpty {
                    Section("Organizers") {
                        ForEach(availableOrganizers) { user in
                            Button {
                                if selectedOrganizerIds.contains(user.id) {
                                    selectedOrganizerIds.remove(user.id)
                                } else {
                                    selectedOrganizerIds.insert(user.id)
                                }
                            } label: {
                                HStack {
                                    Text(user.name)
                                        .foregroundStyle(.primary)
                                    Spacer()
                                    if selectedOrganizerIds.contains(user.id) {
                                        Image(systemName: "checkmark")
                                            .foregroundStyle(.blue)
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Edit Event")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    if isSaving {
                        ProgressView()
                    } else {
                        Button("Save") {
                            saveChanges()
                        }
                        .disabled(name.isEmpty)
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

    private func saveChanges() {
        guard !name.isEmpty else {
            errorMessage = "Event name is required"
            showingError = true
            return
        }

        isSaving = true
        let organizerUUIDs = Array(selectedOrganizerIds)

        Task {
            do {
                // Call API to update event
                try await eventRepository.updateEvent(
                    eventUUID: event.id,
                    name: name,
                    eventDate: eventDate,
                    location: location,
                    notes: notes,
                    organizerUUIDs: organizerUUIDs
                )

                // Update local SwiftData
                await MainActor.run {
                    event.name = name
                    event.eventDate = eventDate
                    event.location = location
                    event.notes = notes
                    event.organizers = availableOrganizers.filter { selectedOrganizerIds.contains($0.id) }
                    isSaving = false
                    dismiss()
                }
            } catch let error as APIError {
                await MainActor.run {
                    errorMessage = error.localizedDescription
                    showingError = true
                    isSaving = false
                }
            } catch {
                await MainActor.run {
                    errorMessage = "Failed to save event. Please try again."
                    showingError = true
                    isSaving = false
                }
            }
        }
    }
}

#Preview {
    EditEventView(event: PreviewData.shared.event1)
        .modelContainer(PreviewData.shared.container)
}
