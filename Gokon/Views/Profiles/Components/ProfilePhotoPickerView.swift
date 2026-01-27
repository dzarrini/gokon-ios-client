import SwiftUI
import PhotosUI

struct ProfilePhotoPickerView: View {
    @Binding var photoData: Data?
    @State private var selectedItem: PhotosPickerItem?

    var body: some View {
        VStack {
            if let photoData = photoData,
               let uiImage = UIImage(data: photoData) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 120, height: 120)
                    .clipShape(Circle())
            } else {
                Circle()
                    .fill(Color.gray.opacity(0.3))
                    .frame(width: 120, height: 120)
                    .overlay {
                        Image(systemName: "person.fill")
                            .font(.system(size: 50))
                            .foregroundStyle(.gray)
                    }
            }

            PhotosPicker(
                selection: $selectedItem,
                matching: .images
            ) {
                Text(photoData == nil ? "Add Photo" : "Change Photo")
                    .font(.subheadline)
                    .foregroundStyle(.blue)
            }
        }
        .onChange(of: selectedItem) { oldValue, newValue in
            Task {
                if let data = try? await newValue?.loadTransferable(type: Data.self) {
                    photoData = data
                }
            }
        }
    }
}

#Preview {
    @Previewable @State var photoData: Data? = nil
    ProfilePhotoPickerView(photoData: $photoData)
}
