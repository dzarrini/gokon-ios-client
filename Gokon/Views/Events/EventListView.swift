import SwiftUI
import SwiftData

struct EventListView: View {
    @Query(sort: \Event.eventDate, order: .forward) private var events: [Event]
    @Environment(\.modelContext) private var modelContext

    let currentUser: User?
    var filterType: EventFilterType?

    @State private var showingCreateSheet = false
    @State private var selectedFilter: EventFilter = .upcoming

    enum EventFilter: String, CaseIterable {
        case all = "All"
        case upcoming = "Upcoming"
        case past = "Past"
    }

    enum EventFilterType {
        case organized
        case participating
    }

    private var myEvents: [Event] {
        guard let currentUser = currentUser else { return [] }
        
        // If filterType is specified, filter by organized or participating
        if let filterType = filterType {
            switch filterType {
            case .organized:
                return events.filter { event in
                    event.organizers.contains(where: { $0.id == currentUser.id })
                }
            case .participating:
                return events.filter { event in
                    event.participants.contains(where: { $0.id == currentUser.id })
                }
            }
        }
        
        // Otherwise show all events user is involved in
        return events.filter { event in
            event.organizers.contains(where: { $0.id == currentUser.id }) ||
            event.participants.contains(where: { $0.id == currentUser.id })
        }
    }

    private var filteredEvents: [Event] {
        let now = Date()
        print("The number of Events, ", myEvents.count)
        myEvents.forEach { event in
            print(event.persistentModelID)
        }
        switch selectedFilter {
        case .all:
            return myEvents
        case .upcoming:
            return myEvents.filter { $0.eventDate >= now }
        case .past:
            return myEvents.filter { $0.eventDate < now }
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                if myEvents.isEmpty {
                    ContentUnavailableView(
                        "No Events",
                        systemImage: "calendar",
                        description: Text("Create an event or get invited to one")
                    )
                } else if filteredEvents.isEmpty {
                    ContentUnavailableView(
                        "No \(selectedFilter.rawValue) Events",
                        systemImage: "calendar",
                        description: Text("Try selecting a different filter")
                    )
                } else {
                    List {
                        ForEach(filteredEvents) { event in
                            NavigationLink(destination: EventDetailView(event: event, currentUser: currentUser)) {
                                EventRowView(event: event, currentUser: currentUser)
                            }
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                if isOrganizer(of: event) {
                                    Button(role: .destructive) {
                                        modelContext.delete(event)
                                    } label: {
                                        Label("Delete", systemImage: "trash")
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Events")
            .toolbar {
                if let currentUser = currentUser {
                    ToolbarItem(placement: .primaryAction) {
                        Button {
                            showingCreateSheet = true
                        } label: {
                            Image(systemName: "plus")
                        }
                    }
                    
                    ToolbarItem(placement: .topBarTrailing) {
                        SyncButton(userUUID: currentUser.id)
                    }
                }

                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        Picker("Filter", selection: $selectedFilter) {
                            ForEach(EventFilter.allCases, id: \.self) { filter in
                                Text(filter.rawValue).tag(filter)
                            }
                        }
                    } label: {
                        Label(selectedFilter.rawValue, systemImage: "line.3.horizontal.decrease.circle")
                    }
                }
            }
            .sheet(isPresented: $showingCreateSheet) {
                CreateEventView()
            }
        }
    }

    private func isOrganizer(of event: Event) -> Bool {
        guard let currentUser = currentUser else { return false }
        return event.organizers.contains(where: { $0.id == currentUser.id })
    }
}

#Preview {
    EventListView(currentUser: PreviewData.shared.user2)
        .modelContainer(PreviewData.shared.container)
}
