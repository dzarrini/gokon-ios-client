import SwiftUI
import SwiftData


struct GroupAssignmentView: View {
    @Environment(\.modelContext) private var modelContext

    @Bindable var event: Event

    @State private var selectedUser: User?
    @State private var selectedGroup: Group?
    @State private var showingCreateGroupSheet = false
    @State private var newGroupName = ""
    @State private var showingDeleteAlert = false
    @State private var groupToDelete: Group?

    private var unassignedParticipants: [User] {
        event.participants.filter { participant in
            !event.groups.contains { group in
                group.members.contains { $0.id == participant.id }
            }
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Instructions
                VStack(spacing: 8) {
                    HStack {
                        Image(systemName: "info.circle.fill")
                            .foregroundStyle(.blue)
                        Text("Tap a person, then tap a group to assign")
                            .font(.subheadline)
                    }

                    if let selectedUser = selectedUser {
                        HStack {
                            if let photoData = selectedUser.photoData,
                               let uiImage = UIImage(data: photoData) {
                                Image(uiImage: uiImage)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 24, height: 24)
                                    .clipShape(Circle())
                            } else {
                                Circle()
                                    .fill(Color.gray.opacity(0.3))
                                    .frame(width: 24, height: 24)
                            }

                            Text(selectedUser.name)
                                .font(.subheadline)
                                .fontWeight(.medium)

                            Text("selected")
                                .font(.caption)
                                .foregroundStyle(.secondary)

                            Spacer()

                            Button("Clear") {
                                self.selectedUser = nil
                            }
                            .font(.caption)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color.blue.opacity(0.1))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                }
                .padding(.horizontal)

                // Unassigned participants
                if !unassignedParticipants.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Unassigned Participants (\(unassignedParticipants.count))")
                            .font(.headline)
                            .padding(.horizontal)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(unassignedParticipants) { participant in
                                    Button {
                                        selectedUser = participant
                                    } label: {
                                        VStack(spacing: 8) {
                                            if let photoData = participant.photoData,
                                               let uiImage = UIImage(data: photoData) {
                                                Image(uiImage: uiImage)
                                                    .resizable()
                                                    .scaledToFill()
                                                    .frame(width: 60, height: 60)
                                                    .clipShape(Circle())
                                            } else {
                                                Circle()
                                                    .fill(Color.gray.opacity(0.3))
                                                    .frame(width: 60, height: 60)
                                                    .overlay {
                                                        Image(systemName: "person.fill")
                                                            .foregroundStyle(.gray)
                                                    }
                                            }

                                            Text(participant.name)
                                                .font(.caption)
                                                .foregroundStyle(.primary)
                                                .lineLimit(1)
                                        }
                                        .frame(width: 80)
                                        .padding(.vertical, 8)
                                        .background(selectedUser?.id == participant.id ? Color.blue.opacity(0.2) : Color.clear)
                                        .clipShape(RoundedRectangle(cornerRadius: 8))
                                    }
                                }
                            }
                            .padding(.horizontal)
                        }
                    }
                }

                // Groups
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Groups (\(event.groups.count))")
                            .font(.headline)

                        Spacer()

                        Button {
                            showingCreateGroupSheet = true
                        } label: {
                            Label("New Group", systemImage: "plus.circle.fill")
                                .font(.subheadline)
                        }
                    }
                    .padding(.horizontal)

                    if event.groups.isEmpty {
                        ContentUnavailableView(
                            "No Groups",
                            systemImage: "rectangle.3.group",
                            description: Text("Tap 'New Group' to create a group")
                        )
                        .frame(height: 200)
                    } else {
                        VStack(spacing: 12) {
                            ForEach(event.groups.sorted(by: { $0.groupNumber < $1.groupNumber })) { group in
                                GroupCardView(
                                    group: group,
                                    isSelected: selectedGroup?.id == group.id,
                                    onTap: {
                                        handleGroupTap(group)
                                    },
                                    onRemoveMember: { member in
                                        removeMemberFromGroup(member, from: group)
                                    }
                                )
                                .contextMenu {
                                    Button(role: .destructive) {
                                        groupToDelete = group
                                        showingDeleteAlert = true
                                    } label: {
                                        Label("Delete Group", systemImage: "trash")
                                    }
                                }
                            }
                        }
                        .padding(.horizontal)
                    }
                }
            }
            .padding(.vertical)
        }
        .navigationTitle("Group Assignment")
        .navigationBarTitleDisplayMode(.inline)
        .alert("New Group", isPresented: $showingCreateGroupSheet) {
            TextField("Group Name", text: $newGroupName)
            Button("Cancel", role: .cancel) {
                newGroupName = ""
            }
            Button("Create") {
                createGroup()
            }
        } message: {
            Text("Enter a name for the new group")
        }
        .alert("Delete Group", isPresented: $showingDeleteAlert) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) {
                if let group = groupToDelete {
                    deleteGroup(group)
                }
            }
        } message: {
            Text("Are you sure you want to delete this group? Members will be unassigned.")
        }
    }

    private func handleGroupTap(_ group: Group) {
        if let user = selectedUser {
            assignUserToGroup(user, to: group)
            selectedUser = nil
            selectedGroup = nil
        } else {
            selectedGroup = group
        }
    }

    private func assignUserToGroup(_ user: User, to group: Group) {
        // Remove from any existing group
        for existingGroup in event.groups {
            if let index = existingGroup.members.firstIndex(where: { $0.id == user.id }) {
                existingGroup.members.remove(at: index)
            }
        }

        // Add to new group
        if !group.members.contains(where: { $0.id == user.id }) {
            group.members.append(user)
        }
    }

    private func removeMemberFromGroup(_ member: User, from group: Group) {
        if let index = group.members.firstIndex(where: { $0.id == member.id }) {
            group.members.remove(at: index)
        }
    }

    private func createGroup() {
        guard !newGroupName.isEmpty else { return }

        let nextGroupNumber = (event.groups.map { $0.groupNumber }.max() ?? 0) + 1

        let group = Group(
            name: newGroupName,
            groupNumber: nextGroupNumber,
            event: event
        )

        event.groups.append(group)
        modelContext.insert(group)

        newGroupName = ""
    }

    private func deleteGroup(_ group: Group) {
        if let index = event.groups.firstIndex(where: { $0.id == group.id }) {
            event.groups.remove(at: index)
            modelContext.delete(group)
        }
        groupToDelete = nil
    }
}

#Preview {
    NavigationStack {
        GroupAssignmentView(event: PreviewData.shared.event1)
            .modelContainer(PreviewData.shared.container)
    }
}
