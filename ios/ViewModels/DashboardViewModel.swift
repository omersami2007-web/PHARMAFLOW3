import Foundation
import Combine

public class DashboardViewModel: ObservableObject {
    @Published public var currentUser: User? = nil
    
    // Isolated UI Arrays
    @Published public var doctors = [Doctor]()
    @Published public var products = [Product]()
    @Published public var feedbacks = [Feedback]()
    @Published public var reminders = [Reminder]()
    @Published public var alerts = [SmartAlert]()
    @Published public var representatives = [Representative]()
    @Published public var dailyTasks = [DailyTask]()
    @Published public var jointAppraisals = [JointFieldTripAppraisal]()
    
    private let db = LocalDatabase.shared
    private var cancellables = Set<AnyCancellable>()
    private var dataRefreshTimer: Timer? = nil
    
    public init() {
        // Observers user session changes
        PharmaRepository.shared.$currentUser
            .receive(on: DispatchQueue.main)
            .sink { [weak self] user in
                self?.currentUser = user
                self?.reloadData()
            }
            .store(in: &cancellables)
            
        // Periodically refresh dashboard metrics
        dataRefreshTimer = Timer.scheduledTimer(withTimeInterval: 5.0, repeats: true) { [weak self] _ in
            self?.reloadData()
        }
    }
    
    deinit {
        dataRefreshTimer?.invalidate()
    }
    
    // MARK: - Predicate Hierarchy Filtering & Caching
    public func reloadData() {
        guard let user = currentUser else { return }
        
        let allUsers = db.getAllUsers()
        let visibleTLIds = getVisibleTeamLeaderIds(user: user, allUsers: allUsers)
        
        // 1. Doctors
        let rawDocs = db.getAllDoctors()
        if user.role == "Representative" {
            self.doctors = rawDocs.filter { $0.userId == user.uid }
        } else {
            self.doctors = rawDocs.filter { visibleTLIds.contains($0.teamLeaderId) }
        }
        
        // 2. Products
        let rawProds = db.getAllProducts()
        if user.role == "Representative" {
            self.products = rawProds.filter { $0.userId == user.uid }
        } else {
            self.products = rawProds.filter { visibleTLIds.contains($0.teamLeaderId) }
        }
        
        // 3. Feedbacks
        let rawFeedbacks = db.getAllFeedbacks()
        if user.role == "Representative" {
            self.feedbacks = rawFeedbacks.filter { $0.userId == user.uid }
        } else {
            self.feedbacks = rawFeedbacks.filter { visibleTLIds.contains($0.teamLeaderId) }
        }
        
        // 4. Reminders
        let rawReminders = db.getAllReminders()
        if user.role == "Representative" {
            self.reminders = rawReminders.filter { $0.userId == user.uid }
        } else {
            self.reminders = rawReminders.filter { visibleTLIds.contains($0.teamLeaderId) }
        }
        
        // 5. Smart Alerts
        let rawAlerts = db.getAllSmartAlerts()
        if user.role == "Representative" {
            self.alerts = rawAlerts.filter { $0.userId == user.uid }
        } else {
            self.alerts = rawAlerts.filter { visibleTLIds.contains($0.teamLeaderId) }
        }
        
        // 6. Representatives
        let rawReps = db.getAllRepresentatives()
        if user.role == "Representative" {
            self.representatives = rawReps.filter { $0.repId == user.uid || $0.userId == user.uid }
        } else {
            self.representatives = rawReps.filter { visibleTLIds.contains($0.teamLeaderId) }
        }
        
        // 7. Daily Tasks
        let rawTasks = db.getAllDailyTasks()
        if user.role == "Representative" {
            self.dailyTasks = rawTasks.filter { $0.userId == user.uid }
        } else {
            self.dailyTasks = rawTasks.filter { visibleTLIds.contains($0.teamLeaderId) }
        }
        
        // 8. Joint Appraisals
        let rawAppraisals = db.getAllJointAppraisals()
        if user.role == "Representative" {
            self.jointAppraisals = rawAppraisals.filter { item in
                let ids = item.representativeIdsString.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
                return ids.contains(user.uid)
            }
        } else {
            self.jointAppraisals = rawAppraisals.filter { visibleTLIds.contains($0.teamLeaderId) }
        }
    }
    
    private func getVisibleTeamLeaderIds(user: User, allUsers: [User]) -> Set<String> {
        var visibleIds = Set<String>()
        visibleIds.insert(user.teamLeaderId)
        
        switch user.role {
        case "Admin":
            visibleIds.formUnion(allUsers.map { $0.teamLeaderId })
        case "Manager":
            let supervisorUids = Set(allUsers.filter { $0.role == "Supervisor" && $0.managerId == user.uid }.map { $0.uid })
            let teamLeadersUnderSupervisors = allUsers.filter { $0.role == "TeamLeader" && supervisorUids.contains($0.supervisorId) }.map { $0.teamLeaderId }
            visibleIds.formUnion(teamLeadersUnderSupervisors)
            let supervisorTeamLeaderIds = allUsers.filter { $0.role == "Supervisor" && $0.managerId == user.uid }.map { $0.teamLeaderId }
            visibleIds.formUnion(supervisorTeamLeaderIds)
        case "Supervisor":
            let teamLeadersUnderSupervisor = allUsers.filter { $0.role == "TeamLeader" && $0.supervisorId == user.uid }.map { $0.teamLeaderId }
            visibleIds.formUnion(teamLeadersUnderSupervisor)
        default:
            break
        }
        return visibleIds
    }
}
