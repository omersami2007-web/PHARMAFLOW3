import Foundation

// MARK: - User model representing active sessions and hierarchies
public struct User: Identifiable, Codable {
    public var id: String { uid }
    public let uid: String
    public let email: String
    public let teamLeaderId: String
    public let teamLeaderUsername: String
    public let accountStatus: String
    public let deviceId: String
    public let deviceModel: String
    public let androidVersion: String
    public let firstLoginDate: Int64
    public let expirationDate: Int64
    public let isSubscribed: Bool
    public let userId: String
    public let createdBy: String
    public let createdDate: Int64
    public var lastModifiedDate: Int64
    public let role: String
    public let supervisorId: String
    public let managerId: String
    public let passwordHash: String
    public let needsPasswordReset: Bool
    public var fcmToken: String
    
    public init(
        uid: String,
        email: String,
        teamLeaderId: String,
        teamLeaderUsername: String,
        accountStatus: String = "Active",
        deviceId: String = "",
        deviceModel: String = "",
        androidVersion: String = "",
        firstLoginDate: Int64 = 0,
        expirationDate: Int64 = 0,
        isSubscribed: Bool = true,
        userId: String = "",
        createdBy: String = "SYSTEM",
        createdDate: Int64 = 0,
        lastModifiedDate: Int64 = 0,
        role: String = "TeamLeader",
        supervisorId: String = "",
        managerId: String = "",
        passwordHash: String = "",
        needsPasswordReset: Bool = false,
        fcmToken: String = ""
    ) {
        self.uid = uid
        self.email = email
        self.teamLeaderId = teamLeaderId
        self.teamLeaderUsername = teamLeaderUsername
        self.accountStatus = accountStatus
        self.deviceId = deviceId
        self.deviceModel = deviceModel
        self.androidVersion = androidVersion
        self.firstLoginDate = firstLoginDate
        self.expirationDate = expirationDate
        self.isSubscribed = isSubscribed
        self.userId = userId
        self.createdBy = createdBy
        self.createdDate = createdDate
        self.lastModifiedDate = lastModifiedDate
        self.role = role
        self.supervisorId = supervisorId
        self.managerId = managerId
        self.passwordHash = passwordHash
        self.needsPasswordReset = needsPasswordReset
        self.fcmToken = fcmToken
    }
}

// MARK: - Doctor Entity representation
public struct Doctor: Identifiable, Codable {
    public let id: Int
    public let name: String
    public let specialty: String
    public let email: String
    public let phone: String
    public let representative: String
    public let area: String
    public let classification: String
    public let priority: String
    public let tags: String
    public let productsListString: String
    public let userId: String
    public let teamLeaderId: String
    public let teamLeaderUsername: String
    public let createdBy: String
    public let createdDate: Int64
    public var lastModifiedDate: Int64
    public var syncStatus: String
}

// MARK: - Product Entity representation
public struct Product: Identifiable, Codable {
    public let id: Int
    public let name: String
    public let sku: String
    public let price: Double
    public let category: String
    public let userId: String
    public let teamLeaderId: String
    public let teamLeaderUsername: String
    public let createdBy: String
    public let createdDate: Int64
    public var lastModifiedDate: Int64
    public var syncStatus: String
}

// MARK: - Representative Entity representation
public struct Representative: Identifiable, Codable {
    public let id: Int
    public let repId: String
    public let repName: String
    public let userId: String
    public let teamLeaderId: String
    public let teamLeaderUsername: String
    public let createdBy: String
    public let createdDate: Int64
    public var lastModifiedDate: Int64
    public var syncStatus: String
}

public struct RepresentativeWithDocCount: Identifiable, Codable {
    public var id: Int { representative.id }
    public let representative: Representative
    public let doctorCount: Int
}

// MARK: - Clinical Feedback representation
public struct Feedback: Identifiable, Codable {
    public let id: Int
    public let doctorId: Int
    public let productId: Int
    public let rating: Int
    public let comments: String
    public let prescriptionQty: Int
    public let supportActivity: String
    public let voiceNotes: String
    public let quickNotes: String
    public let status: String
    public let userId: String
    public let teamLeaderId: String
    public let teamLeaderUsername: String
    public let createdBy: String
    public let createdDate: Int64
    public var lastModifiedDate: Int64
    public var syncStatus: String
}

// MARK: - Follow-Up Reminder representation
public struct Reminder: Identifiable, Codable {
    public let id: Int
    public let title: String
    public let description: String
    public let type: String
    public let doctorId: Int
    public let doctorName: String
    public let supportType: String
    public var status: String
    public let dueDate: Int64
    public let alertTime: Int64
    public var notifiedOneDayBefore: Bool
    public var notifiedOnDueDate: Bool
    public var notifiedOverdue: Bool
    public let userId: String
    public let teamLeaderId: String
    public let createdDate: Int64
    public var lastModifiedDate: Int64
    public var syncStatus: String
}

// MARK: - Smart Alerts representation
public struct SmartAlert: Identifiable, Codable {
    public let id: Int
    public let title: String
    public let description: String
    public let type: String
    public let doctorId: Int
    public let doctorName: String
    public let productId: Int
    public let productName: String
    public var isRead: Bool
    public let userId: String
    public let teamLeaderId: String
    public let createdDate: Int64
    public var syncStatus: String
}

// MARK: - Audit Logs
public struct AuditLog: Identifiable, Codable {
    public let id: Int
    public let action: String
    public let details: String
    public let userEmail: String
    public let createdDate: Int64
    public let teamLeaderId: String
}

// MARK: - Daily Tasks
public struct DailyTask: Identifiable, Codable {
    public let id: Int
    public let title: String
    public let description: String
    public let date: Int64
    public var status: String
    public let userId: String
    public let teamLeaderId: String
    public let teamLeaderUsername: String
    public let createdBy: String
    public let createdDate: Int64
    public var completedBy: String?
    public var completedDate: Int64?
    public var lastModifiedDate: Int64
    public var syncStatus: String = "SYNCED"
}

// MARK: - Joint Field Trip Appraisals
public struct JointFieldTripAppraisal: Identifiable, Codable {
    public let id: Int
    public let representativeIdsString: String
    public let representativeNamesString: String
    public let performanceRating: Float
    public let totalFieldCalls: Int
    public let pharmaciesAudited: Int
    public let managerialFieldNotes: String
    public let createdBy: String
    public let createdDate: Int64
    public let teamLeaderId: String
}
