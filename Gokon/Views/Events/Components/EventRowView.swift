import SwiftUI
import SwiftData

struct EventRowView: View {
    let event: Event
    let currentUser: User?

    private var userResponse: EventResponse? {
        guard let currentUser = currentUser else { return nil }
        return event.responses.first(where: { $0.user?.id == currentUser.id })
    }

    private var rsvpStatus: RSVPStatus? {
        // Only show status if user is a participant (not just organizer)
        guard let currentUser = currentUser,
              event.participants.contains(where: { $0.id == currentUser.id }) else {
            return nil
        }
        return userResponse?.status ?? .pending
    }

    private var statusColor: Color {
        switch rsvpStatus {
        case .accepted: return .green
        case .declined: return .red
        case .pending: return .orange
        case .none: return .clear
        }
    }

    private var genderDistribution: (male: Int, female: Int, other: Int) {
        var male = 0
        var female = 0
        var other = 0

        for participant in event.participants {
            switch participant.gender {
            case "Male":
                male += 1
            case "Female":
                female += 1
            default:
                other += 1
            }
        }

        return (male, female, other)
    }

    var body: some View {
        HStack(spacing: 12) {
            // RSVP status indicator
            if let status = rsvpStatus {
                RoundedRectangle(cornerRadius: 2)
                    .fill(statusColor)
                    .frame(width: 4)
            }

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(event.name)
                        .font(.headline)

                    Spacer()

                    // RSVP badge
                    if let status = rsvpStatus {
                        HStack(spacing: 4) {
                            Image(systemName: status.icon)
                                .font(.caption)
                            Text(status.rawValue)
                                .font(.caption)
                        }
                        .foregroundStyle(statusColor)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(statusColor.opacity(0.15))
                        .clipShape(Capsule())
                    }
                }

                HStack(spacing: 4) {
                    Image(systemName: "calendar")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Text(event.eventDate, style: .date)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                if !event.location.isEmpty {
                    HStack(spacing: 4) {
                        Image(systemName: "mappin.and.ellipse")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        Text(event.location)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }

                HStack(spacing: 12) {
                    Label("\(event.participants.count)", systemImage: "person.2.fill")
                        .font(.caption)
                        .foregroundStyle(.blue)

                    if event.participants.count > 0 {
                        let distribution = genderDistribution
                        HStack(spacing: 8) {
                            if distribution.male > 0 {
                                Text("M: \(distribution.male)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            if distribution.female > 0 {
                                Text("F: \(distribution.female)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            if distribution.other > 0 {
                                Text("O: \(distribution.other)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }

                    Spacer()
                }
            }
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    List {
        EventRowView(event: PreviewData.shared.event1, currentUser: PreviewData.shared.user2)
    }
    .modelContainer(PreviewData.shared.container)
}
