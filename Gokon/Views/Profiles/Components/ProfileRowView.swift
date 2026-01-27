import SwiftUI

struct ProfileRowView: View {
    let user: User

    var body: some View {
        HStack(spacing: 12) {
            // Profile photo
            if let photoData = user.photoData,
               let uiImage = UIImage(data: photoData) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 50, height: 50)
                    .clipShape(Circle())
            } else {
                Circle()
                    .fill(Color.gray.opacity(0.3))
                    .frame(width: 50, height: 50)
                    .overlay {
                        Image(systemName: "person.fill")
                            .foregroundStyle(.gray)
                    }
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(user.name)
                    .font(.headline)

                HStack(spacing: 8) {
                    Text("\(user.age) years old")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    Text("•")
                        .foregroundStyle(.secondary)

                    Text(user.gender)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()
        }
    }
}

#Preview {
    List {
        ProfileRowView(user: PreviewData.shared.user1)
        ProfileRowView(user: PreviewData.shared.user2)
    }
}
