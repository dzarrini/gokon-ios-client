import SwiftUI
import SwiftData


struct GroupCardView: View {
    let group: Group
    let isSelected: Bool
    let onTap: () -> Void
    let onRemoveMember: (User) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(group.name)
                    .font(.headline)
                    .foregroundStyle(isSelected ? .white : .primary)

                Spacer()

                Text("\(group.members.count)")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(isSelected ? .white : .secondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(isSelected ? Color.white.opacity(0.3) : Color.gray.opacity(0.2))
                    .clipShape(Capsule())
            }

            if group.members.isEmpty {
                Text("No members")
                    .font(.caption)
                    .foregroundStyle(isSelected ? .white.opacity(0.7) : .secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 20)
            } else {
                VStack(spacing: 8) {
                    ForEach(group.members) { member in
                        HStack(spacing: 10) {
                            if let photoData = member.photoData,
                               let uiImage = UIImage(data: photoData) {
                                Image(uiImage: uiImage)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 32, height: 32)
                                    .clipShape(Circle())
                            } else {
                                Circle()
                                    .fill(isSelected ? Color.white.opacity(0.3) : Color.gray.opacity(0.3))
                                    .frame(width: 32, height: 32)
                                    .overlay {
                                        Image(systemName: "person.fill")
                                            .font(.system(size: 12))
                                            .foregroundStyle(isSelected ? .white : .gray)
                                    }
                            }

                            VStack(alignment: .leading, spacing: 2) {
                                Text(member.name)
                                    .font(.subheadline)
                                    .foregroundStyle(isSelected ? .white : .primary)

                                Text("\(member.age) • \(member.gender)")
                                    .font(.caption)
                                    .foregroundStyle(isSelected ? .white.opacity(0.8) : .secondary)
                            }

                            Spacer()

                            Button {
                                onRemoveMember(member)
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(isSelected ? .white.opacity(0.6) : .red.opacity(0.6))
                            }
                        }
                    }
                }
            }
        }
        .padding()
        .background(isSelected ? Color.blue : Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(isSelected ? Color.blue.opacity(0.5) : Color.clear, lineWidth: 2)
        )
        .contentShape(RoundedRectangle(cornerRadius: 12))
        .onTapGesture {
            onTap()
        }
    }
}

#Preview {
    VStack(spacing: 16) {
        GroupCardView(
            group: PreviewData.shared.group1,
            isSelected: false,
            onTap: {},
            onRemoveMember: { _ in }
        )

        GroupCardView(
            group: PreviewData.shared.group2,
            isSelected: true,
            onTap: {},
            onRemoveMember: { _ in }
        )
    }
    .padding()
    .modelContainer(PreviewData.shared.container)
}
