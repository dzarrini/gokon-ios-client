import SwiftUI
import PhotosUI
import SwiftData

struct CreateFirstUserView: View {
    @Environment(\.modelContext) private var modelContext

    @State private var name = ""
    @State private var age = 25
    @State private var gender = "Male"
    @State private var bio = ""
    @State private var interestsText = ""
    @State private var photoData: Data?

    @State private var showingError = false
    @State private var errorMessage = ""
    @State private var isLoading = false

    private let userRepository = UserRepository()
    let genderOptions = ["Male", "Female", "Other"]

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

                Section {
                    Button {
                        createProfile()
                    } label: {
                        if isLoading {
                            ProgressView()
                                .frame(maxWidth: .infinity)
                        } else {
                            Text("Create My Profile")
                                .frame(maxWidth: .infinity)
                        }
                    }
                    .disabled(name.isEmpty || isLoading)
                }
            }
            .navigationTitle("Create Your Profile")
            .navigationBarTitleDisplayMode(.inline)
            .alert("Error", isPresented: $showingError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage)
            }
        }
    }

    private func createProfile() {
        guard !name.isEmpty else {
            errorMessage = "Name is required"
            showingError = true
            return
        }

        let interests = interestsText
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }

        isLoading = true

        Task {
            do {
                // Call API to create user
                let (uuid, inviteCode) = try await userRepository.createUser(
                    name: name,
                    age: age,
                    gender: gender,
                    bio: bio,
                    interests: interests,
                    photoData: photoData
                )

                // Create local SwiftData user
                await MainActor.run {
                    let user = User(
                        id: uuid,
                        name: name,
                        age: age,
                        gender: gender,
                        bio: bio,
                        interests: interests,
                        photoData: photoData,
                        inviteCode: inviteCode
                    )
                    modelContext.insert(user)
                    isLoading = false
                }
            } catch let error as APIError {
                await MainActor.run {
                    errorMessage = error.localizedDescription
                    showingError = true
                    isLoading = false
                }
            } catch {
                await MainActor.run {
                    errorMessage = "Failed to create profile. Please try again."
                    showingError = true
                    isLoading = false
                }
            }
        }
    }
}

#Preview {
    CreateFirstUserView()
        .modelContainer(PreviewData.shared.container)
}
