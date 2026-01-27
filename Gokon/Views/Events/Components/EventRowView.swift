import SwiftUI

struct EventRowView: View {
    let event: Event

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
        VStack(alignment: .leading, spacing: 8) {
            Text(event.name)
                .font(.headline)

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

                if !event.groups.isEmpty {
                    Label("\(event.groups.count)", systemImage: "rectangle.3.group")
                        .font(.caption)
                        .foregroundStyle(.green)
                }
            }
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    List {
        EventRowView(event: PreviewData.shared.event1)
    }
}
