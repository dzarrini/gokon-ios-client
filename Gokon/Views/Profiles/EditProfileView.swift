import SwiftUI
import PhotosUI
import SwiftData

struct EditProfileView: View {
    @Environment(\.dismiss) private var dismiss

    @Bindable var user: User

    @State private var name: String
    @State private var age: Int
    @State private var gender: String
    @State private var bio: String
    @State private var interestsText: String
    @State private var photoData: Data?

    @State private var showingError = false
    @State private var errorMessage = ""
    @State private var isSaving = false

    private let userRepository = UserRepository()
    let genderOptions = ["Male", "Female", "Other"]

    init(user: User) {
        self.user = user
        _name = State(initialValue: user.name)
        _age = State(initialValue: user.age)
        _gender = State(initialValue: user.gender)
        _bio = State(initialValue: user.bio)
        _interestsText = State(initialValue: user.interests.joined(separator: ", "))
        _photoData = State(initialValue: user.photoData)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    FriendPhotoPickerView(photoData: $photoData)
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
            .navigationTitle("Edit Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    if isSaving {
                        ProgressView()
                    } else {
                        Button("Save") {
                            saveChanges()
                        }
                        .disabled(name.isEmpty)
                    }
                }
            }
            .alert("Error", isPresented: $showingError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage)
            }
        }
    }

    private func saveChanges() {
        guard !name.isEmpty else {
            errorMessage = "Name is required"
            showingError = true
            return
        }

        let interests = interestsText
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }

        isSaving = true

        Task {
            do {
                // Call API to update profile
                try await userRepository.updateProfile(
                    uuid: user.id,
                    name: name,
                    age: age,
                    gender: gender,
                    bio: bio,
                    interests: interests,
                    photoData: photoData
                )

                // Update local SwiftData
                await MainActor.run {
                    user.name = name
                    user.age = age
                    user.gender = gender
                    user.bio = bio
                    user.interests = interests
                    user.photoData = photoData
                    isSaving = false
                    dismiss()
                }
            } catch let error as APIError {
                await MainActor.run {
                    errorMessage = error.localizedDescription
                    showingError = true
                    isSaving = false
                }
            } catch {
                await MainActor.run {
                    errorMessage = "Failed to save profile. Please try again."
                    showingError = true
                    isSaving = false
                }
            }
        }
    }
}

#Preview {
    EditProfileView(user: PreviewData.shared.user1)
        .modelContainer(PreviewData.shared.container)
}
