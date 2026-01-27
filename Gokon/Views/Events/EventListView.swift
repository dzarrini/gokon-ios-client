import SwiftUI
import SwiftData

struct EventListView: View {
    @Query(sort: \Event.eventDate, order: .forward) private var events: [Event]
    @Environment(\.modelContext) private var modelContext

    @State private var showingCreateSheet = false
    @State private var selectedFilter: EventFilter = .upcoming

    enum EventFilter: String, CaseIterable {
        case all = "All"
        case upcoming = "Upcoming"
        case past = "Past"
    }

    private var filteredEvents: [Event] {
        let now = Date()
        switch selectedFilter {
        case .all:
            return events
        case .upcoming:
            return events.filter { $0.eventDate >= now }
        case .past:
            return events.filter { $0.eventDate < now }
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                if events.isEmpty {
                    ContentUnavailableView(
                        "No Events",
                        systemImage: "calendar",
                        description: Text("Tap the + button to create your first event")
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
                            NavigationLink(destination: EventDetailView(event: event)) {
                                EventRowView(event: event)
                            }
                        }
                        .onDelete(perform: deleteEvents)
                    }
                }
            }
            .navigationTitle("Events")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showingCreateSheet = true
                    } label: {
                        Image(systemName: "plus")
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

    private func deleteEvents(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(filteredEvents[index])
        }
    }
}

#Preview {
    EventListView()
        .modelContainer(PreviewData.shared.container)
}
