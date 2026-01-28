import SwiftUI
import SwiftData

struct ParticipantListSection: View {
    @Bindable var event: Event
    let currentUser: User?
    let isOrganizer: Bool
    @State private var showingAddSheet = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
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
                ForEach(event.participants) { participant in
                    HStack(spacing: 12) {
                        if let photoData = participant.photoData,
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
                            Text(participant.name)
                                .font(.subheadline)
                                .fontWeight(.medium)

                            Text("\(participant.age) years • \(participant.gender)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        Spacer()

                        if isOrganizer {
                            Button(role: .destructive) {
                                removeParticipant(participant)
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(.red.opacity(0.6))
                            }
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .sheet(isPresented: $showingAddSheet) {
            if let currentUser = currentUser {
                AddParticipantSheet(event: event, currentUser: currentUser)
            }
        }
    }

    private func removeParticipant(_ participant: User) {
        if let index = event.participants.firstIndex(where: { $0.id == participant.id }) {
            event.participants.remove(at: index)
        }
    }
}

#Preview {
    ParticipantListSection(event: PreviewData.shared.event1, currentUser: PreviewData.shared.user1, isOrganizer: true)
        .modelContainer(PreviewData.shared.container)
        .padding()
}
