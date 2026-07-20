import Foundation
import Combine

public class PharmaRepository: ObservableObject {
    public static let shared = PharmaRepository()
    
    @Published public var currentUser: User? = nil
    
    private let db = LocalDatabase.shared
    private var activeTeamLeaderIds = Set<String>()
    
    private init() {
        checkSessionSync()
    }
    
    // MARK: - Session Persistence Checking
    private func checkSessionSync() {
        let defaults = UserDefaults.standard
        if let savedEmail = defaults.string(forKey: "logged_in_user_email") {
            if let user = db.getUser(email: savedEmail) {
                if user.accountStatus == "Suspended" {
                    logout()
                    return
                }
                self.currentUser = user
                startRealtimeListeners(user: user)
            }
        }
    }
    
    // MARK: - Login Flow
    public func login(email: String, passwordPlain: String, completion: @escaping (Result<User, Error>) -> Void) {
        let cleanEmail = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        
        // Simulating authentication through local database caching for demonstration.
        // In a full Supabase integration, this delegates to Supabase Auth:
        // Supabase.instance.client.auth.signInWithPassword(email: cleanEmail, password: passwordPlain)
        if let user = db.getUser(email: cleanEmail) {
            if user.accountStatus == "Suspended" {
                completion(.failure(NSError(domain: "PharmaFlow", code: 403, userInfo: [NSLocalizedDescriptionKey: "Your account is suspended. Contact Admin."])))
                return
            }
            
            // Device Binding check
            let currentDeviceId = UIDevice.current.identifierForVendor?.uuidString ?? "SIMULATOR"
            if !user.deviceId.isEmpty && user.deviceId != currentDeviceId {
                completion(.failure(NSError(domain: "PharmaFlow", code: 401, userInfo: [NSLocalizedDescriptionKey: "Lockout: Device binding mismatch. Contact Admin."])))
                return
            }
            
            self.currentUser = user
            let defaults = UserDefaults.standard
            defaults.set(cleanEmail, forKey: "logged_in_user_email")
            startRealtimeListeners(user: user)
            completion(.success(user))
        } else {
            // Default sandbox user for mock compliance
            let newUser = User(
                uid: cleanEmail,
                email: cleanEmail,
                teamLeaderId: "TL_DEMO",
                teamLeaderUsername: "Demo Team Leader",
                accountStatus: "Active",
                deviceId: UIDevice.current.identifierForVendor?.uuidString ?? "SIMULATOR",
                deviceModel: UIDevice.current.model,
                androidVersion: "iOS \(UIDevice.current.systemVersion)",
                firstLoginDate: Int64(Date().timeIntervalSince1970 * 1000),
                expirationDate: Int64(Date().timeIntervalSince1970 * 1000) + (30 * 24 * 3600 * 1000),
                isSubscribed: true,
                userId: cleanEmail,
                createdBy: "SYSTEM",
                createdDate: Int64(Date().timeIntervalSince1970 * 1000),
                lastModifiedDate: Int64(Date().timeIntervalSince1970 * 1000),
                role: "TeamLeader",
                supervisorId: "",
                managerId: "",
                passwordHash: "",
                needsPasswordReset: false,
                fcmToken: ""
            )
            db.saveUser(user: newUser)
            self.currentUser = newUser
            let defaults = UserDefaults.standard
            defaults.set(cleanEmail, forKey: "logged_in_user_email")
            startRealtimeListeners(user: newUser)
            completion(.success(newUser))
        }
    }
    
    // MARK: - Logout Flow
    public func logout() {
        stopRealtimeListeners()
        let defaults = UserDefaults.standard
        defaults.removeObject(forKey: "logged_in_user_email")
        self.currentUser = nil
    }
    
    // MARK: - Hierarchy graph Validation
    public func validateHierarchy(usersList: [User]) -> String? {
        var managerUids = Set<String>()
        var supervisorUids = Set<String>()
        var teamLeaderUids = Set<String>()
        var repUids = Set<String>()
        
        for u in usersList {
            switch u.role {
            case "Manager": managerUids.insert(u.uid)
            case "Supervisor": supervisorUids.insert(u.uid)
            case "TeamLeader": teamLeaderUids.insert(u.uid)
            case "Representative": repUids.insert(u.uid)
            default: break
            }
        }
        
        for u in usersList {
            if u.role == "Supervisor" && !u.managerId.isEmpty {
                if !managerUids.contains(u.managerId) {
                    return "Supervisor \(u.email) links to a non-existent Manager ID."
                }
            }
            if u.role == "TeamLeader" && !u.supervisorId.isEmpty {
                if !supervisorUids.contains(u.supervisorId) {
                    return "Team Leader \(u.email) links to a non-existent Supervisor ID."
                }
            }
            if u.role == "Representative" {
                let hasValidTL = usersList.contains { $0.role == "TeamLeader" && $0.teamLeaderId == u.teamLeaderId }
                if !hasValidTL {
                    return "Medical Representative \(u.email) links to an invalid or missing Team Leader."
                }
            }
            
            // Check for circular dependency loops
            var current = u
            var visited = Set<String>()
            while true {
                visited.insert(current.uid)
                if current.role == "TeamLeader" && !current.supervisorId.isEmpty {
                    if visited.contains(current.supervisorId) {
                        return "Circular dependency loop detected involving \(current.email)."
                    }
                    if let nextUser = usersList.first(where: { $0.uid == current.supervisorId }) {
                        current = nextUser
                    } else {
                        break
                    }
                } else if current.role == "Supervisor" && !current.managerId.isEmpty {
                    if visited.contains(current.managerId) {
                        return "Circular dependency loop detected involving \(current.email)."
                    }
                    if let nextUser = usersList.first(where: { $0.uid == current.managerId }) {
                        current = nextUser
                    } else {
                        break
                    }
                } else {
                    break
                }
            }
        }
        return nil
    }
    
    // MARK: - Admin resets device binding
    public func resetDeviceBinding(uid: String, completion: @escaping (Result<Void, Error>) -> Void) {
        if var user = db.getUser(email: uid) {
            user = User(
                uid: user.uid,
                email: user.email,
                teamLeaderId: user.teamLeaderId,
                teamLeaderUsername: user.teamLeaderUsername,
                accountStatus: user.accountStatus,
                deviceId: "",
                deviceModel: "",
                androidVersion: user.androidVersion,
                firstLoginDate: user.firstLoginDate,
                expirationDate: user.expirationDate,
                isSubscribed: user.isSubscribed,
                userId: user.userId,
                createdBy: user.createdBy,
                createdDate: user.createdDate,
                lastModifiedDate: Int64(Date().timeIntervalSince1970 * 1000),
                role: user.role,
                supervisorId: user.supervisorId,
                managerId: user.managerId,
                passwordHash: user.passwordHash,
                needsPasswordReset: user.needsPasswordReset,
                fcmToken: user.fcmToken
            )
            db.saveUser(user: user)
            completion(.success(()))
        } else {
            completion(.failure(NSError(domain: "PharmaFlow", code: 404, userInfo: [NSLocalizedDescriptionKey: "User not found locally."])))
        }
    }

    // MARK: - Reset User Password
    public func resetUserPassword(uid: String, newPasswordPlain: String, completion: @escaping (Result<Void, Error>) -> Void) {
        let emailKey = uid.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if var localUser = self.db.getUser(email: emailKey) {
            localUser = User(
                uid: localUser.uid,
                email: localUser.email,
                teamLeaderId: localUser.teamLeaderId,
                teamLeaderUsername: localUser.teamLeaderUsername,
                accountStatus: localUser.accountStatus,
                role: localUser.role,
                supervisorId: localUser.supervisorId,
                managerId: localUser.managerId,
                passwordHash: newPasswordPlain,
                needsPasswordReset: false
            )
            self.db.saveUser(user: localUser)
            completion(.success(()))
        } else {
            completion(.failure(NSError(domain: "PharmaFlow", code: 404, userInfo: [NSLocalizedDescriptionKey: "User not found locally."])))
        }
    }
    
    // MARK: - Create/Update Team Leader
    public func createOrUpdateTeamLeader(
        email: String,
        username: String,
        status: String,
        expirationDays: Int,
        tempPasswordPlain: String,
        role: String,
        supervisorId: String,
        managerId: String,
        teamLeaderId: String,
        completion: @escaping (Result<Void, Error>) -> Void
    ) {
        let cleanEmail = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let expDate = Int64(Date().timeIntervalSince1970 * 1000) + Int64(expirationDays * 24 * 3600 * 1000)
        
        var finalSupervisorId = supervisorId
        var finalManagerId = managerId
        
        let allUsers = db.getAllUsers()
        if role == "TeamLeader" && !supervisorId.isEmpty {
            if let sup = allUsers.first(where: { $0.uid == supervisorId }) {
                finalManagerId = sup.managerId
            }
        } else if role == "Representative" && !teamLeaderId.isEmpty {
            if let tl = allUsers.first(where: { $0.role == "TeamLeader" && $0.teamLeaderId == teamLeaderId }) {
                finalSupervisorId = tl.supervisorId
                finalManagerId = tl.managerId
            }
        }
        
        let newUser = User(
            uid: cleanEmail,
            email: cleanEmail,
            teamLeaderId: role == "Representative" ? teamLeaderId : "LEAD_\(cleanEmail.uppercased().prefix(8))",
            teamLeaderUsername: username,
            accountStatus: status,
            expirationDate: expDate,
            role: role,
            supervisorId: finalSupervisorId,
            managerId: finalManagerId,
            passwordHash: tempPasswordPlain,
            needsPasswordReset: true
        )
        
        // Validate hierarchy locally before saving
        var mutableUsersList = allUsers
        if let idx = mutableUsersList.firstIndex(where: { $0.uid == cleanEmail }) {
            mutableUsersList[idx] = newUser
        } else {
            mutableUsersList.append(newUser)
        }
        
        if let validationErr = validateHierarchy(usersList: mutableUsersList) {
            completion(.failure(NSError(domain: "PharmaFlow", code: 400, userInfo: [NSLocalizedDescriptionKey: validationErr])))
            return
        }
        
        self.db.saveUser(user: newUser)
        completion(.success(()))
    }
    
    // MARK: - Local listeners setup (Simulated Real-time sync)
    private func stopRealtimeListeners() {
        activeTeamLeaderIds.removeAll()
    }
    
    private func startRealtimeListeners(user: User) {
        stopRealtimeListeners()
        print("PharmaRepository: Offline caching and local SQLite database active.")
    }
}
