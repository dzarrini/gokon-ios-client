import SwiftUI
import SwiftData

struct EditEventView: View {
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \User.name) private var users: [User]

    @Bindable var event: Event

    @State private var name: String
    @State private var eventDate: Date
    @State private var location: String
    @State private var notes: String
    @State private var selectedOrganizerId: UUID?

    @State private var showingError = false
    @State private var errorMessage = ""

    init(event: Event) {
        self.event = event
        _name = State(initialValue: event.name)
        _eventDate = State(initialValue: event.eventDate)
        _location = State(initialValue: event.location)
        _notes = State(initialValue: event.notes)
        _selectedOrganizerId = State(initialValue: event.organizer?.id)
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
            .navigationTitle("Edit Event")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveChanges()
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

    private func saveChanges() {
        guard !name.isEmpty else {
            errorMessage = "Event name is required"
            showingError = true
            return
        }

        event.name = name
        event.eventDate = eventDate
        event.location = location
        event.notes = notes
        event.organizer = users.first(where: { $0.id == selectedOrganizerId })

        dismiss()
    }
}

#Preview {
    EditEventView(event: PreviewData.shared.event1)
        .modelContainer(PreviewData.shared.container)
}
