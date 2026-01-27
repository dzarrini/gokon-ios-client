import SwiftUI
import PhotosUI
import SwiftData


struct CreateProfileView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var age = 25
    @State private var gender = "Male"
    @State private var bio = ""
    @State private var interestsText = ""
    @State private var photoData: Data?

    @State private var showingError = false
    @State private var errorMessage = ""

    let genderOptions = ["Male", "Female", "Other"]

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    ProfilePhotoPickerView(photoData: $photoData)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .listRowBackground(Color.clear)
                }

                Section("Basic Information") {
                    TextField("Name", text: $name)

                    Stepper("Age: \(age)", value: $age, in: 18...100)

                    Picker("Gender", selection: $gender) {
                        ForEach(genderOptions, id: \.self) { option in
                            Text(option).tag(option)
                        }
                    }
                }

                Section("About") {
                    TextField("Bio", text: $bio, axis: .vertical)
                        .lineLimit(3...6)

                    TextField("Interests (comma separated)", text: $interestsText, axis: .vertical)
                        .lineLimit(2...4)
                }
            }
            .navigationTitle("New Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveProfile()
                    }
                    .disabled(name.isEmpty)
                }
            }
            .alert("Error", isPresented: $showingError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage)
            }
        }
    }

    private func saveProfile() {
        guard !name.isEmpty else {
            errorMessage = "Name is required"
            showingError = true
            return
        }

        let interests = interestsText
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }

        let user = User(
            name: name,
            age: age,
            gender: gender,
            bio: bio,
            interests: interests,
            photoData: photoData
        )

        modelContext.insert(user)
        dismiss()
    }
}

#Preview {
    CreateProfileView()
        .modelContainer(PreviewData.shared.container)
}
