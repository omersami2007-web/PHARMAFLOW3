import SwiftUI

public struct AdminPanelView: View {
    @Environment(\.presentationMode) var presentationMode
    @StateObject private var viewModel = DashboardViewModel()
    
    // Register form states
    @State private var email = ""
    @State private var username = ""
    @State private var tempPassword = ""
    @State private var expirationDays = "30"
    @State private var role = "TeamLeader" // TeamLeader, Supervisor, Manager, Representative
    @State private var selectedSupervisorId = ""
    @State private var selectedManagerId = ""
    @State private var selectedTeamLeaderId = ""
    
    @State private var errorText: String? = nil
    @State private var successText: String? = nil
    @State private var allUsers = [User]()
    
    @Environment(\.colorScheme) var colorScheme
    
    private var isDark: Bool {
        colorScheme == .dark
    }
    
    private var cosmicBlue: Color {
        .pharmaPrimary
    }
    private var cosmicTeal: Color {
        .pharmaSecondary
    }
    private var cosmicGold: Color {
        .pharmaPrimaryContainer
    }
    private var cardBg: Color {
        isDark ? Color.pharmaSurfaceContainerDark : Color.white
    }
    private var cardBorderColor: Color {
        isDark ? Color.white.opacity(0.1) : Color.pharmaOutlineVariant.opacity(0.3)
    }
    private var textColor: Color {
        isDark ? Color.white : Color.pharmaOnSurface
    }
    private var textMutedColor: Color {
        isDark ? Color.pharmaOnSurfaceVariantDark : Color.pharmaOnSurfaceVariant
    }
    private var inputBg: Color {
        isDark ? Color.white.opacity(0.05) : Color.pharmaBackground
    }
    
    public init() {}
    
    public var body: some View {
        NavigationView {
            ZStack {
                (isDark ? Color.pharmaBackgroundDark : Color.pharmaBackground)
                    .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // Header Bar
                    HStack {
                        Text("Personnel Control Room")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundColor(textColor)
                        Spacer()
                        Button(action: { presentationMode.wrappedValue.dismiss() }) {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(textMutedColor)
                                .font(.system(size: 22))
                        }
                    }
                    .padding()
                    
                    ScrollView {
                        VStack(spacing: 24) {
                            // Register New User Card
                            VStack(spacing: 16) {
                                Text("Register New Account")
                                    .font(.system(size: 15, weight: .bold))
                                    .foregroundColor(textColor)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                
                                Group {
                                    CustomField(placeholder: "Email Address", text: $email)
                                    CustomField(placeholder: "Username", text: $username)
                                    CustomField(placeholder: "Temporary Password", text: $tempPassword, isSecure: true)
                                    Picker("Subscription Duration", selection: $expirationDays) {
                                        Text("1 Month").tag("30")
                                        Text("2 Months").tag("60")
                                        Text("3 Months").tag("90")
                                        Text("6 Months").tag("180")
                                        Text("1 Year").tag("365")
                                    }
                                    .pickerStyle(MenuPickerStyle())
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.vertical, 6)
                                    .padding(.horizontal, 10)
                                    .background(inputBg)
                                    .cornerRadius(8)
                                }
                                
                                // Role Buttons Selection Grid
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("Account Role")
                                        .font(.system(size: 11))
                                        .foregroundColor(textMutedColor)
                                    HStack(spacing: 8) {
                                        RoleButton(title: "Manager", isSelected: role == "Manager") { role = "Manager" }
                                        RoleButton(title: "Supervisor", isSelected: role == "Supervisor") { role = "Supervisor" }
                                    }
                                    HStack(spacing: 8) {
                                        RoleButton(title: "Team Leader", isSelected: role == "TeamLeader") { role = "TeamLeader" }
                                        RoleButton(title: "Medical Rep", isSelected: role == "Representative") { role = "Representative" }
                                    }
                                }
                                
                                // Dynamic Parent Link Pickers based on role
                                if role == "Supervisor" {
                                    let managers = allUsers.filter { $0.role == "Manager" }
                                    ParentPicker(title: "Link to Manager", selections: managers.map { ($0.uid, $0.teamLeaderUsername) }, selectedId: $selectedManagerId)
                                } else if role == "TeamLeader" {
                                    let supervisors = allUsers.filter { $0.role == "Supervisor" }
                                    ParentPicker(title: "Link to Supervisor", selections: supervisors.map { ($0.uid, $0.teamLeaderUsername) }, selectedId: $selectedSupervisorId)
                                } else if role == "Representative" {
                                    let teamLeaders = allUsers.filter { $0.role == "TeamLeader" }
                                    ParentPicker(title: "Link to Team Leader", selections: teamLeaders.map { ($0.teamLeaderId, $0.teamLeaderUsername) }, selectedId: $selectedTeamLeaderId)
                                }
                                
                                if let error = errorText {
                                    Text(error)
                                        .font(.system(size: 11))
                                        .foregroundColor(.red)
                                }
                                
                                if let success = successText {
                                    Text(success)
                                        .font(.system(size: 11))
                                        .foregroundColor(cosmicTeal)
                                }
                                
                                Button(action: registerUser) {
                                    Text("Register User")
                                        .font(.system(size: 14, weight: .bold))
                                        .foregroundColor(.white)
                                        .frame(maxWidth: .infinity)
                                        .padding()
                                        .background(cosmicTeal)
                                        .cornerRadius(10)
                                }
                            }
                            .padding()
                            .background(cardBg)
                            .cornerRadius(15)
                            .overlay(RoundedRectangle(cornerRadius: 15).stroke(cardBorderColor, lineWidth: 1))
                            .padding(.horizontal)
                            
                            // Existing users list section
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Existing Personnel Records (\(allUsers.count))")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(textColor.opacity(0.8))
                                    .padding(.horizontal)
                                
                                ForEach(allUsers) { user in
                                    VStack(alignment: .leading, spacing: 10) {
                                        HStack {
                                            VStack(alignment: .leading, spacing: 4) {
                                                Text(user.teamLeaderUsername)
                                                    .font(.system(size: 14, weight: .bold))
                                                    .foregroundColor(textColor)
                                                Text(user.email)
                                                    .font(.system(size: 11))
                                                    .foregroundColor(textMutedColor)
                                                Text("Role: \(user.role) | Status: \(user.accountStatus)")
                                                    .font(.system(size: 10, weight: .bold))
                                                    .foregroundColor(cosmicTeal)
                                            }
                                            Spacer()
                                            
                                            // Suspend / Activate Action
                                            Button(action: {
                                                toggleStatus(for: user)
                                            }) {
                                                Text(user.accountStatus == "Active" ? "Suspend" : "Activate")
                                                    .font(.system(size: 10, weight: .bold))
                                                    .foregroundColor(.white)
                                                    .padding(.horizontal, 10)
                                                    .padding(.vertical, 6)
                                                    .background(user.accountStatus == "Active" ? Color.red.opacity(0.7) : cosmicTeal.opacity(0.7))
                                                    .cornerRadius(6)
                                            }
                                        }
                                        
                                        Divider().background(cardBorderColor)
                                        
                                        // Reset Device Binding Action
                                        Button(action: {
                                            PharmaRepository.shared.resetDeviceBinding(uid: user.uid) { result in
                                                if case .success = result {
                                                    successText = "Reset hardware lock for \(user.email) successfully."
                                                    loadUsers()
                                                }
                                            }
                                        }) {
                                            HStack {
                                                Image(systemName: "iphone.radiowaves.left.and.right")
                                                Text("Reset Device Binding")
                                                    .font(.system(size: 10, weight: .bold))
                                            }
                                            .foregroundColor(.white)
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 8)
                                            .background(cosmicGold)
                                            .cornerRadius(6)
                                        }
                                    }
                                    .padding()
                                    .background(cardBg)
                                    .cornerRadius(12)
                                    .padding(.horizontal)
                                }
                            }
                        }
                        .padding(.vertical, 10)
                    }
                }
            }
            .navigationBarHidden(true)
            .onAppear(perform: loadUsers)
        }
    }
    
    private func loadUsers() {
        self.allUsers = LocalDatabase.shared.getAllUsers()
    }
    
    private func registerUser() {
        guard !email.isEmpty, !username.isEmpty, !tempPassword.isEmpty else {
            errorText = "Please fill in email, username, and temp password."
            return
        }
        
        errorText = nil
        successText = nil
        
        let days = Int(expirationDays) ?? 30
        
        PharmaRepository.shared.createOrUpdateTeamLeader(
            email: email,
            username: username,
            status: "Active",
            expirationDays: days,
            tempPasswordPlain: tempPassword,
            role: role,
            supervisorId: selectedSupervisorId,
            managerId: selectedManagerId,
            teamLeaderId: selectedTeamLeaderId
        ) { result in
            DispatchQueue.main.async {
                switch result {
                case .success:
                    self.successText = "User registered successfully!"
                    self.email = ""
                    self.username = ""
                    self.tempPassword = ""
                    self.selectedTeamLeaderId = ""
                    self.selectedSupervisorId = ""
                    self.selectedManagerId = ""
                    self.loadUsers()
                case .failure(let error):
                    self.errorText = error.localizedDescription
                }
            }
        }
    }
    
    private func toggleStatus(for user: User) {
        let newStatus = user.accountStatus == "Active" ? "Suspended" : "Active"
        Firestore.firestore().collection("users").document(user.uid).updateData([
            "accountStatus": newStatus
        ]) { _ in
            self.loadUsers()
        }
    }
}

// MARK: - Custom Input Field
struct CustomField: View {
    let placeholder: String
    @Binding var text: String
    var isSecure: Bool = false
    
    @Environment(\.colorScheme) var colorScheme
    
    private var isDark: Bool {
        colorScheme == .dark
    }
    
    var body: some View {
        Group {
            if isSecure {
                SecureField("", text: $text)
            } else {
                TextField("", text: $text)
            }
        }
        .placeholder(when: text.isEmpty) {
            Text(placeholder)
                .foregroundColor(isDark ? Color.white.opacity(0.3) : Color.black.opacity(0.3))
                .font(.system(size: 13))
        }
        .padding()
        .background(isDark ? Color.pharmaSurfaceContainerDark : Color.white)
        .cornerRadius(10)
        .foregroundColor(isDark ? .white : .pharmaOnSurface)
        .font(.system(size: 13))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(isDark ? Color.white.opacity(0.15) : Color.pharmaOutlineVariant.opacity(0.3), lineWidth: 1)
        )
    }
}

// MARK: - Role Button
struct RoleButton: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void
    
    @Environment(\.colorScheme) var colorScheme
    
    private var isDark: Bool {
        colorScheme == .dark
    }
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(isSelected ? .white : (isDark ? .white : .pharmaOnSurface))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(isSelected ? Color.pharmaPrimary.opacity(0.3) : (isDark ? Color.white.opacity(0.04) : Color.white))
                .cornerRadius(6)
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(isSelected ? Color.pharmaPrimary : (isDark ? Color.white.opacity(0.15) : Color.pharmaOutlineVariant.opacity(0.3)), lineWidth: 1)
                )
        }
    }
}

// MARK: - Parent linking Picker
struct ParentPicker: View {
    let title: String
    let selections: [(id: String, name: String)]
    @Binding var selectedId: String
    
    @Environment(\.colorScheme) var colorScheme
    
    private var isDark: Bool {
        colorScheme == .dark
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 11))
                .foregroundColor(isDark ? Color.white.opacity(0.6) : Color.pharmaOnSurfaceVariant.opacity(0.6))
            
            Picker("", selection: $selectedId) {
                Text("None").tag("")
                ForEach(selections, id: \.id) { item in
                    Text(item.name).tag(item.id)
                }
            }
            .pickerStyle(MenuPickerStyle())
            .padding(.vertical, 6)
            .padding(.horizontal, 10)
            .background(isDark ? Color.white.opacity(0.05) : Color.white)
            .cornerRadius(8)
            .foregroundColor(isDark ? .white : .pharmaOnSurface)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(isDark ? Color.white.opacity(0.15) : Color.pharmaOutlineVariant.opacity(0.3), lineWidth: 1)
            )
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// Placeholder Extension
extension View {
    func placeholder<Content: View>(
        when shouldShow: Bool,
        alignment: Alignment = .leading,
        @ViewBuilder placeholder: () -> Content) -> some View {

        ZStack(alignment: alignment) {
            placeholder().opacity(shouldShow ? 1 : 0)
            self
        }
    }
}
