import SwiftUI
import SwiftData


struct GroupAssignmentSection: View {
    let event: Event

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Groups")
                    .font(.headline)

                Spacer()

                NavigationLink(destination: GroupAssignmentView(event: event)) {
                    HStack(spacing: 4) {
                        Text("Manage")
                        Image(systemName: "chevron.right")
                    }
                    .font(.subheadline)
                    .foregroundStyle(.blue)
                }
            }

            if event.groups.isEmpty {
                ContentUnavailableView(
                    "No Groups",
                    systemImage: "rectangle.3.group",
                    description: Text("Tap 'Manage' to create and assign groups")
                )
                .frame(height: 120)
            } else {
                VStack(spacing: 8) {
                    ForEach(event.groups.sorted(by: { $0.groupNumber < $1.groupNumber })) { group in
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(group.name)
                                    .font(.subheadline)
                                    .fontWeight(.medium)

                                Text("\(group.members.count) members")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            Spacer()

                            if !group.members.isEmpty {
                                HStack(spacing: -8) {
                                    ForEach(Array(group.members.prefix(3)), id: \.id) { member in
                                        if let photoData = member.photoData,
                                           let uiImage = UIImage(data: photoData) {
                                            Image(uiImage: uiImage)
                                                .resizable()
                                                .scaledToFill()
                                                .frame(width: 28, height: 28)
                                                .clipShape(Circle())
                                                .overlay(Circle().stroke(Color(.systemBackground), lineWidth: 2))
                                        } else {
                                            Circle()
                                                .fill(Color.gray.opacity(0.3))
                                                .frame(width: 28, height: 28)
                                                .overlay(Circle().stroke(Color(.systemBackground), lineWidth: 2))
                                                .overlay {
                                                    Image(systemName: "person.fill")
                                                        .font(.system(size: 10))
                                                        .foregroundStyle(.gray)
                                                }
                                        }
                                    }

                                    if group.members.count > 3 {
                                        Circle()
                                            .fill(Color.blue.opacity(0.2))
                                            .frame(width: 28, height: 28)
                                            .overlay(Circle().stroke(Color(.systemBackground), lineWidth: 2))
                                            .overlay {
                                                Text("+\(group.members.count - 3)")
                                                    .font(.system(size: 10))
                                                    .foregroundStyle(.blue)
                                            }
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color.blue.opacity(0.05))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                }
            }
        }
    }
}

#Preview {
    GroupAssignmentSection(event: PreviewData.shared.event1)
        .modelContainer(PreviewData.shared.container)
        .padding()
}
