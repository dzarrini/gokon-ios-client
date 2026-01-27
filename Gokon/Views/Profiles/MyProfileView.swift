import SwiftUI
import SwiftData

struct MyProfileView: View {
    @Environment(\.modelContext) private var modelContext

    @Bindable var user: User

    @State private var showingEditSheet = false
    @State private var showingAddFriendSheet = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    FriendHeaderView(user: user)

                    // User ID section
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Your User ID")
                            .font(.headline)

                        HStack {
                            Text(user.id.uuidString)
                                .font(.system(.caption, design: .monospaced))
                                .foregroundStyle(.secondary)
                                .textSelection(.enabled)

                            Spacer()

                            Button {
                                UIPasteboard.general.string = user.id.uuidString
                            } label: {
                                Label("Copy", systemImage: "doc.on.doc")
                                    .font(.caption)
                            }
                        }
                        .padding()
                        .background(Color(.systemGray6))
                        .clipShape(RoundedRectangle(cornerRadius: 8))

                        Text("Share this ID with friends so they can add you")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal)

                    if !user.bio.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("About")
                                .font(.headline)

                            Text(user.bio)
                                .font(.body)
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal)
                    }

                    if !user.interests.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Interests")
                                .font(.headline)
                                .padding(.horizontal)

                            FlowLayout(spacing: 8) {
                                ForEach(user.interests, id: \.self) { interest in
                                    Text(interest)
                                        .font(.subheadline)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 6)
                                        .background(Color.blue.opacity(0.1))
                                        .foregroundStyle(.blue)
                                        .clipShape(Capsule())
                                }
                            }
                            .padding(.horizontal)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    // Friends section
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("My Friends")
                                .font(.headline)
                            Spacer()
                            Button {
                                showingAddFriendSheet = true
                            } label: {
                                Image(systemName: "plus.circle.fill")
                                    .foregroundStyle(.blue)
                            }
                        }
                        .padding(.horizontal)

                        if user.friends.isEmpty {
                            Text("No friends yet. Search for friends by their User ID to add them.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 20)
                                .padding(.horizontal)
                        } else {
                            ForEach(user.friends) { friend in
                                NavigationLink(destination: FriendDetailView(user: friend)) {
                                    HStack(spacing: 12) {
                                        if let photoData = friend.photoData,
                                           let uiImage = UIImage(data: photoData) {
                                            Image(uiImage: uiImage)
                                                .resizable()
                                                .scaledToFill()
                                                .frame(width: 40, height: 40)
                                                .clipShape(Circle())
                                        } else {
                                            Circle()
                                                .fill(Color.gray.opacity(0.3))
                                                .frame(width: 40, height: 40)
                                                .overlay {
                                                    Image(systemName: "person.fill")
                                                        .font(.caption)
                                                        .foregroundStyle(.gray)
                                                }
                                        }

                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(friend.name)
                                                .font(.subheadline)
                                                .fontWeight(.medium)

                                            Text("\(friend.age) years • \(friend.gender)")
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                        }

                                        Spacer()

                                        Image(systemName: "chevron.right")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                .buttonStyle(.plain)
                                .padding()
                                .background(Color(.systemGray6))
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                                .padding(.horizontal)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.vertical)
            }
            .navigationTitle("My Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showingEditSheet = true
                    } label: {
                        Label("Edit", systemImage: "pencil")
                    }
                }
            }
            .sheet(isPresented: $showingEditSheet) {
                EditFriendView(user: user)
            }
            .sheet(isPresented: $showingAddFriendSheet) {
                AddFriendSheet(user: user)
            }
        }
    }
}

#Preview {
    MyProfileView(user: PreviewData.shared.user1)
        .modelContainer(PreviewData.shared.container)
}
