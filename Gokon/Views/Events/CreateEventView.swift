import SwiftUI
import SwiftData

struct CreateEventView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \User.name) private var users: [User]

    @State private var name = ""
    @State private var eventDate = Date()
    @State private var location = ""
    @State private var notes = ""
    @State private var selectedOrganizerIds: Set<UUID> = []

    @State private var showingError = false
    @State private var errorMessage = ""
    @State private var isCreating = false

    private let eventRepository = EventRepository()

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

                if !users.isEmpty {
                    Section("Organizers") {
                        ForEach(users) { user in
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
            .navigationTitle("New Event")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    if isCreating {
                        ProgressView()
                    } else {
                        Button("Create") {
                            createEvent()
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

    private func createEvent() {
        guard !name.isEmpty else {
            errorMessage = "Event name is required"
            showingError = true
            return
        }

        isCreating = true
        let organizerUUIDs = Array(selectedOrganizerIds)

        Task {
            do {
                // Call API to create event
                let eventUUID = try await eventRepository.createEvent(
                    name: name,
                    eventDate: eventDate,
                    location: location,
                    notes: notes,
                    organizerUUIDs: organizerUUIDs
                )

                // Create local SwiftData event
                await MainActor.run {
                    let organizers = users.filter { selectedOrganizerIds.contains($0.id) }

                    let event = Event(
                        id: eventUUID,
                        name: name,
                        eventDate: eventDate,
                        location: location,
                        notes: notes,
                        organizers: organizers
                    )

                    modelContext.insert(event)
                    isCreating = false
                    dismiss()
                }
            } catch let error as APIError {
                await MainActor.run {
                    errorMessage = error.localizedDescription
                    showingError = true
                    isCreating = false
                }
            } catch {
                await MainActor.run {
                    errorMessage = "Failed to create event. Please try again."
                    showingError = true
                    isCreating = false
                }
            }
        }
    }
}

#Preview {
    CreateEventView()
        .modelContainer(PreviewData.shared.container)
}
