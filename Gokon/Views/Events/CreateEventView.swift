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
    @State private var selectedOrganizerId: UUID?

    @State private var showingError = false
    @State private var errorMessage = ""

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
                    Section("Organizer") {
                        Picker("Organizer", selection: $selectedOrganizerId) {
                            Text("None").tag(nil as UUID?)

                            ForEach(users) { user in
                                Text(user.name).tag(user.id as UUID?)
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
                    Button("Create") {
                        createEvent()
                    }
                    .disabled(name.isEmpty)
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

        let organizer = users.first(where: { $0.id == selectedOrganizerId })

        let event = Event(
            name: name,
            eventDate: eventDate,
            location: location,
            notes: notes,
            organizer: organizer
        )

        modelContext.insert(event)
        dismiss()
    }
}

#Preview {
    CreateEventView()
        .modelContainer(PreviewData.shared.container)
}
