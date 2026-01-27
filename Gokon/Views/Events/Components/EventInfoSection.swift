import SwiftUI

struct EventInfoSection: View {
    let event: Event

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                Image(systemName: "calendar")
                    .foregroundStyle(.blue)
                    .frame(width: 24)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Date & Time")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Text(event.eventDate, style: .date)
                        .font(.body)

                    Text(event.eventDate, style: .time)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }

            if !event.location.isEmpty {
                HStack(spacing: 12) {
                    Image(systemName: "mappin.and.ellipse")
                        .foregroundStyle(.red)
                        .frame(width: 24)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Location")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        Text(event.location)
                            .font(.body)
                    }
                }
            }

            if !event.organizers.isEmpty {
                HStack(spacing: 12) {
                    Image(systemName: "person.fill")
                        .foregroundStyle(.green)
                        .frame(width: 24)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(event.organizers.count == 1 ? "Organizer" : "Organizers")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        ForEach(event.organizers) { organizer in
                            Text(organizer.name)
                                .font(.body)
                        }
                    }
                }
            }

            if !event.notes.isEmpty {
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: "note.text")
                        .foregroundStyle(.orange)
                        .frame(width: 24)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Notes")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        Text(event.notes)
                            .font(.body)
                    }
                }
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

#Preview {
    EventInfoSection(event: PreviewData.shared.event1)
        .padding()
}
