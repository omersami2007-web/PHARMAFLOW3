import Foundation
import SQLite3

public class LocalDatabase {
    public static let shared = LocalDatabase()
    private var db: OpaquePointer?
    
    private init() {
        openDatabase()
        createTables()
    }
    
    private func openDatabase() {
        let fileManager = FileManager.default
        guard let documentsURL = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first else {
            print("LocalDatabase: Document directory not found")
            return
        }
        let dbURL = documentsURL.appendingPathComponent("pharmaflow.sqlite")
        
        if sqlite3_open(dbURL.path, &db) != SQLITE_OK {
            print("LocalDatabase: Error opening database")
        } else {
            print("LocalDatabase: Opened database at \(dbURL.path)")
        }
    }
    
    private func execSQL(_ sql: String) -> Bool {
        var statement: OpaquePointer?
        if sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK {
            if sqlite3_step(statement) == SQLITE_DONE {
                sqlite3_finalize(statement)
                return true
            }
        }
        if let err = sqlite3_errmsg(db) {
            print("LocalDatabase: SQL exec error: \(String(cString: err))")
        }
        sqlite3_finalize(statement)
        return false
    }
    
    private func createTables() {
        // 1. Users Table
        _ = execSQL("""
            CREATE TABLE IF NOT EXISTS users (
                uid TEXT PRIMARY KEY,
                email TEXT,
                teamLeaderId TEXT,
                teamLeaderUsername TEXT,
                accountStatus TEXT,
                role TEXT,
                supervisorId TEXT,
                managerId TEXT,
                passwordHash TEXT,
                needsPasswordReset INTEGER,
                fcmToken TEXT
            );
        """)
        
        // 2. Doctors Table
        _ = execSQL("""
            CREATE TABLE IF NOT EXISTS doctors (
                id INTEGER PRIMARY KEY,
                name TEXT,
                specialty TEXT,
                email TEXT,
                phone TEXT,
                representative TEXT,
                area TEXT,
                classification TEXT,
                priority TEXT,
                tags TEXT,
                productsListString TEXT,
                userId TEXT,
                teamLeaderId TEXT,
                teamLeaderUsername TEXT,
                createdBy TEXT,
                createdDate INTEGER,
                lastModifiedDate INTEGER,
                syncStatus TEXT
            );
        """)
        
        // 3. Products Table
        _ = execSQL("""
            CREATE TABLE IF NOT EXISTS products (
                id INTEGER PRIMARY KEY,
                name TEXT,
                sku TEXT,
                price REAL,
                category TEXT,
                userId TEXT,
                teamLeaderId TEXT,
                teamLeaderUsername TEXT,
                createdBy TEXT,
                createdDate INTEGER,
                lastModifiedDate INTEGER,
                syncStatus TEXT
            );
        """)
        
        // 4. Representatives Table
        _ = execSQL("""
            CREATE TABLE IF NOT EXISTS representatives (
                id INTEGER PRIMARY KEY,
                repId TEXT,
                repName TEXT,
                userId TEXT,
                teamLeaderId TEXT,
                teamLeaderUsername TEXT,
                createdBy TEXT,
                createdDate INTEGER,
                lastModifiedDate INTEGER,
                syncStatus TEXT
            );
        """)
        
        // 5. Feedbacks Table
        _ = execSQL("""
            CREATE TABLE IF NOT EXISTS feedbacks (
                id INTEGER PRIMARY KEY,
                doctorId INTEGER,
                productId INTEGER,
                rating INTEGER,
                comments TEXT,
                prescriptionQty INTEGER,
                supportActivity TEXT,
                voiceNotes TEXT,
                quickNotes TEXT,
                status TEXT,
                userId TEXT,
                teamLeaderId TEXT,
                teamLeaderUsername TEXT,
                createdBy TEXT,
                createdDate INTEGER,
                lastModifiedDate INTEGER,
                syncStatus TEXT
            );
        """)
        
        // 6. Reminders Table
        _ = execSQL("""
            CREATE TABLE IF NOT EXISTS reminders (
                id INTEGER PRIMARY KEY,
                title TEXT,
                description TEXT,
                type TEXT,
                doctorId INTEGER,
                doctorName TEXT,
                supportType TEXT,
                status TEXT,
                dueDate INTEGER,
                alertTime INTEGER,
                notifiedOneDayBefore INTEGER,
                notifiedOnDueDate INTEGER,
                notifiedOverdue INTEGER,
                userId TEXT,
                teamLeaderId TEXT,
                createdDate INTEGER,
                lastModifiedDate INTEGER,
                syncStatus TEXT
            );
        """)
        
        // 7. Smart Alerts Table
        _ = execSQL("""
            CREATE TABLE IF NOT EXISTS smart_alerts (
                id INTEGER PRIMARY KEY,
                title TEXT,
                description TEXT,
                type TEXT,
                doctorId INTEGER,
                doctorName TEXT,
                productId INTEGER,
                productName TEXT,
                isRead INTEGER,
                userId TEXT,
                teamLeaderId TEXT,
                createdDate INTEGER,
                syncStatus TEXT
            );
        """)
        
        // 8. Daily Tasks Table
        _ = execSQL("""
            CREATE TABLE IF NOT EXISTS daily_tasks (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                title TEXT,
                description TEXT,
                date INTEGER,
                status TEXT,
                userId TEXT,
                teamLeaderId TEXT,
                teamLeaderUsername TEXT,
                createdBy TEXT,
                createdDate INTEGER,
                completedBy TEXT,
                completedDate INTEGER,
                lastModifiedDate INTEGER,
                syncStatus TEXT
            );
        """)
        
        // 9. Joint Field Trip Appraisals
        _ = execSQL("""
            CREATE TABLE IF NOT EXISTS joint_appraisals (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                representativeIdsString TEXT,
                representativeNamesString TEXT,
                performanceRating REAL,
                totalFieldCalls INTEGER,
                pharmaciesAudited INTEGER,
                managerialFieldNotes TEXT,
                createdBy TEXT,
                createdDate INTEGER,
                teamLeaderId TEXT
            );
        """)
    }

    // MARK: - Users CRUD
    public func saveUser(user: User) {
        let sql = """
            INSERT OR REPLACE INTO users (uid, email, teamLeaderId, teamLeaderUsername, accountStatus, role, supervisorId, managerId, passwordHash, needsPasswordReset, fcmToken)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
        """
        var stmt: OpaquePointer?
        if sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK {
            sqlite3_bind_text(stmt, 1, (user.uid as NSString).utf8String, -1, nil)
            sqlite3_bind_text(stmt, 2, (user.email as NSString).utf8String, -1, nil)
            sqlite3_bind_text(stmt, 3, (user.teamLeaderId as NSString).utf8String, -1, nil)
            sqlite3_bind_text(stmt, 4, (user.teamLeaderUsername as NSString).utf8String, -1, nil)
            sqlite3_bind_text(stmt, 5, (user.accountStatus as NSString).utf8String, -1, nil)
            sqlite3_bind_text(stmt, 6, (user.role as NSString).utf8String, -1, nil)
            sqlite3_bind_text(stmt, 7, (user.supervisorId as NSString).utf8String, -1, nil)
            sqlite3_bind_text(stmt, 8, (user.managerId as NSString).utf8String, -1, nil)
            sqlite3_bind_text(stmt, 9, (user.passwordHash as NSString).utf8String, -1, nil)
            sqlite3_bind_int(stmt, 10, user.needsPasswordReset ? 1 : 0)
            sqlite3_bind_text(stmt, 11, (user.fcmToken as NSString).utf8String, -1, nil)
            
            if sqlite3_step(stmt) != SQLITE_DONE {
                print("LocalDatabase: Failed to insert user")
            }
        }
        sqlite3_finalize(stmt)
    }

    public func getUser(email: String) -> User? {
        let sql = "SELECT * FROM users WHERE email = ?;"
        var stmt: OpaquePointer?
        var user: User? = nil
        
        if sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK {
            sqlite3_bind_text(stmt, 1, (email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() as NSString).utf8String, -1, nil)
            if sqlite3_step(stmt) == SQLITE_ROW {
                let uid = String(cString: sqlite3_column_text(stmt, 0))
                let email = String(cString: sqlite3_column_text(stmt, 1))
                let teamLeaderId = String(cString: sqlite3_column_text(stmt, 2))
                let teamLeaderUsername = String(cString: sqlite3_column_text(stmt, 3))
                let accountStatus = String(cString: sqlite3_column_text(stmt, 4))
                let role = String(cString: sqlite3_column_text(stmt, 5))
                let supervisorId = String(cString: sqlite3_column_text(stmt, 6))
                let managerId = String(cString: sqlite3_column_text(stmt, 7))
                let passwordHash = String(cString: sqlite3_column_text(stmt, 8))
                let needsPasswordReset = sqlite3_column_int(stmt, 9) != 0
                let fcmToken = String(cString: sqlite3_column_text(stmt, 10))
                
                user = User(
                    uid: uid,
                    email: email,
                    teamLeaderId: teamLeaderId,
                    teamLeaderUsername: teamLeaderUsername,
                    accountStatus: accountStatus,
                    role: role,
                    supervisorId: supervisorId,
                    managerId: managerId,
                    passwordHash: passwordHash,
                    needsPasswordReset: needsPasswordReset,
                    fcmToken: fcmToken
                )
            }
        }
        sqlite3_finalize(stmt)
        return user
    }

    public func deleteUser(uid: String) {
        _ = execSQL("DELETE FROM users WHERE uid = '\(uid)';")
    }

    public func getAllUsers() -> [User] {
        let sql = "SELECT * FROM users;"
        var stmt: OpaquePointer?
        var result = [User]()
        
        if sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK {
            while sqlite3_step(stmt) == SQLITE_ROW {
                let uid = String(cString: sqlite3_column_text(stmt, 0))
                let email = String(cString: sqlite3_column_text(stmt, 1))
                let teamLeaderId = String(cString: sqlite3_column_text(stmt, 2))
                let teamLeaderUsername = String(cString: sqlite3_column_text(stmt, 3))
                let accountStatus = String(cString: sqlite3_column_text(stmt, 4))
                let role = String(cString: sqlite3_column_text(stmt, 5))
                let supervisorId = String(cString: sqlite3_column_text(stmt, 6))
                let managerId = String(cString: sqlite3_column_text(stmt, 7))
                let passwordHash = String(cString: sqlite3_column_text(stmt, 8))
                let needsPasswordReset = sqlite3_column_int(stmt, 9) != 0
                let fcmToken = String(cString: sqlite3_column_text(stmt, 10))
                
                result.append(User(
                    uid: uid,
                    email: email,
                    teamLeaderId: teamLeaderId,
                    teamLeaderUsername: teamLeaderUsername,
                    accountStatus: accountStatus,
                    role: role,
                    supervisorId: supervisorId,
                    managerId: managerId,
                    passwordHash: passwordHash,
                    needsPasswordReset: needsPasswordReset,
                    fcmToken: fcmToken
                ))
            }
        }
        sqlite3_finalize(stmt)
        return result
    }

    // MARK: - Doctors Database Access
    public func insertDoctor(_ doc: Doctor) {
        let sql = """
            INSERT OR REPLACE INTO doctors (id, name, specialty, email, phone, representative, area, classification, priority, tags, productsListString, userId, teamLeaderId, teamLeaderUsername, createdBy, createdDate, lastModifiedDate, syncStatus)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
        """
        var stmt: OpaquePointer?
        if sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK {
            sqlite3_bind_int(stmt, 1, Int32(doc.id))
            sqlite3_bind_text(stmt, 2, (doc.name as NSString).utf8String, -1, nil)
            sqlite3_bind_text(stmt, 3, (doc.specialty as NSString).utf8String, -1, nil)
            sqlite3_bind_text(stmt, 4, (doc.email as NSString).utf8String, -1, nil)
            sqlite3_bind_text(stmt, 5, (doc.phone as NSString).utf8String, -1, nil)
            sqlite3_bind_text(stmt, 6, (doc.representative as NSString).utf8String, -1, nil)
            sqlite3_bind_text(stmt, 7, (doc.area as NSString).utf8String, -1, nil)
            sqlite3_bind_text(stmt, 8, (doc.classification as NSString).utf8String, -1, nil)
            sqlite3_bind_text(stmt, 9, (doc.priority as NSString).utf8String, -1, nil)
            sqlite3_bind_text(stmt, 10, (doc.tags as NSString).utf8String, -1, nil)
            sqlite3_bind_text(stmt, 11, (doc.productsListString as NSString).utf8String, -1, nil)
            sqlite3_bind_text(stmt, 12, (doc.userId as NSString).utf8String, -1, nil)
            sqlite3_bind_text(stmt, 13, (doc.teamLeaderId as NSString).utf8String, -1, nil)
            sqlite3_bind_text(stmt, 14, (doc.teamLeaderUsername as NSString).utf8String, -1, nil)
            sqlite3_bind_text(stmt, 15, (doc.createdBy as NSString).utf8String, -1, nil)
            sqlite3_bind_int64(stmt, 16, doc.createdDate)
            sqlite3_bind_int64(stmt, 17, doc.lastModifiedDate)
            sqlite3_bind_text(stmt, 18, (doc.syncStatus as NSString).utf8String, -1, nil)
            
            sqlite3_step(stmt)
        }
        sqlite3_finalize(stmt)
    }

    public func getDoctors(teamLeaderId: String) -> [Doctor] {
        let sql = "SELECT * FROM doctors WHERE teamLeaderId = ? AND syncStatus != 'PENDING_DELETION';"
        var stmt: OpaquePointer?
        var result = [Doctor]()
        if sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK {
            sqlite3_bind_text(stmt, 1, (teamLeaderId as NSString).utf8String, -1, nil)
            while sqlite3_step(stmt) == SQLITE_ROW {
                result.append(parseDoctor(stmt!))
            }
        }
        sqlite3_finalize(stmt)
        return result
    }

    public func getAllDoctors() -> [Doctor] {
        let sql = "SELECT * FROM doctors WHERE syncStatus != 'PENDING_DELETION';"
        var stmt: OpaquePointer?
        var result = [Doctor]()
        if sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK {
            while sqlite3_step(stmt) == SQLITE_ROW {
                result.append(parseDoctor(stmt!))
            }
        }
        sqlite3_finalize(stmt)
        return result
    }

    public func deleteAllDoctors(teamLeaderId: String) {
        _ = execSQL("DELETE FROM doctors WHERE teamLeaderId = '\(teamLeaderId)';")
    }

    private func parseDoctor(_ stmt: OpaquePointer) -> Doctor {
        return Doctor(
            id: Int(sqlite3_column_int(stmt, 0)),
            name: String(cString: sqlite3_column_text(stmt, 1)),
            specialty: String(cString: sqlite3_column_text(stmt, 2)),
            email: String(cString: sqlite3_column_text(stmt, 3)),
            phone: String(cString: sqlite3_column_text(stmt, 4)),
            representative: String(cString: sqlite3_column_text(stmt, 5)),
            area: String(cString: sqlite3_column_text(stmt, 6)),
            classification: String(cString: sqlite3_column_text(stmt, 7)),
            priority: String(cString: sqlite3_column_text(stmt, 8)),
            tags: String(cString: sqlite3_column_text(stmt, 9)),
            productsListString: String(cString: sqlite3_column_text(stmt, 10)),
            userId: String(cString: sqlite3_column_text(stmt, 11)),
            teamLeaderId: String(cString: sqlite3_column_text(stmt, 12)),
            teamLeaderUsername: String(cString: sqlite3_column_text(stmt, 13)),
            createdBy: String(cString: sqlite3_column_text(stmt, 14)),
            createdDate: sqlite3_column_int64(stmt, 15),
            lastModifiedDate: sqlite3_column_int64(stmt, 16),
            syncStatus: String(cString: sqlite3_column_text(stmt, 17))
        )
    }

    // MARK: - Products Database Access
    public func insertProduct(_ prod: Product) {
        let sql = """
            INSERT OR REPLACE INTO products (id, name, sku, price, category, userId, teamLeaderId, teamLeaderUsername, createdBy, createdDate, lastModifiedDate, syncStatus)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
        """
        var stmt: OpaquePointer?
        if sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK {
            sqlite3_bind_int(stmt, 1, Int32(prod.id))
            sqlite3_bind_text(stmt, 2, (prod.name as NSString).utf8String, -1, nil)
            sqlite3_bind_text(stmt, 3, (prod.sku as NSString).utf8String, -1, nil)
            sqlite3_bind_double(stmt, 4, prod.price)
            sqlite3_bind_text(stmt, 5, (prod.category as NSString).utf8String, -1, nil)
            sqlite3_bind_text(stmt, 6, (prod.userId as NSString).utf8String, -1, nil)
            sqlite3_bind_text(stmt, 7, (prod.teamLeaderId as NSString).utf8String, -1, nil)
            sqlite3_bind_text(stmt, 8, (prod.teamLeaderUsername as NSString).utf8String, -1, nil)
            sqlite3_bind_text(stmt, 9, (prod.createdBy as NSString).utf8String, -1, nil)
            sqlite3_bind_int64(stmt, 10, prod.createdDate)
            sqlite3_bind_int64(stmt, 11, prod.lastModifiedDate)
            sqlite3_bind_text(stmt, 12, (prod.syncStatus as NSString).utf8String, -1, nil)
            sqlite3_step(stmt)
        }
        sqlite3_finalize(stmt)
    }

    public func getProducts(teamLeaderId: String) -> [Product] {
        let sql = "SELECT * FROM products WHERE teamLeaderId = ? AND syncStatus != 'PENDING_DELETION';"
        var stmt: OpaquePointer?
        var result = [Product]()
        if sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK {
            sqlite3_bind_text(stmt, 1, (teamLeaderId as NSString).utf8String, -1, nil)
            while sqlite3_step(stmt) == SQLITE_ROW {
                result.append(parseProduct(stmt!))
            }
        }
        sqlite3_finalize(stmt)
        return result
    }

    public func getAllProducts() -> [Product] {
        let sql = "SELECT * FROM products WHERE syncStatus != 'PENDING_DELETION';"
        var stmt: OpaquePointer?
        var result = [Product]()
        if sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK {
            while sqlite3_step(stmt) == SQLITE_ROW {
                result.append(parseProduct(stmt!))
            }
        }
        sqlite3_finalize(stmt)
        return result
    }

    public func deleteAllProducts(teamLeaderId: String) {
        _ = execSQL("DELETE FROM products WHERE teamLeaderId = '\(teamLeaderId)';")
    }

    private func parseProduct(_ stmt: OpaquePointer) -> Product {
        return Product(
            id: Int(sqlite3_column_int(stmt, 0)),
            name: String(cString: sqlite3_column_text(stmt, 1)),
            sku: String(cString: sqlite3_column_text(stmt, 2)),
            price: sqlite3_column_double(stmt, 3),
            category: String(cString: sqlite3_column_text(stmt, 4)),
            userId: String(cString: sqlite3_column_text(stmt, 5)),
            teamLeaderId: String(cString: sqlite3_column_text(stmt, 6)),
            teamLeaderUsername: String(cString: sqlite3_column_text(stmt, 7)),
            createdBy: String(cString: sqlite3_column_text(stmt, 8)),
            createdDate: sqlite3_column_int64(stmt, 9),
            lastModifiedDate: sqlite3_column_int64(stmt, 10),
            syncStatus: String(cString: sqlite3_column_text(stmt, 11))
        )
    }

    // MARK: - Representatives Database Access
    public func insertRepresentative(_ rep: Representative) {
        let sql = """
            INSERT OR REPLACE INTO representatives (id, repId, repName, userId, teamLeaderId, teamLeaderUsername, createdBy, createdDate, lastModifiedDate, syncStatus)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
        """
        var stmt: OpaquePointer?
        if sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK {
            sqlite3_bind_int(stmt, 1, Int32(rep.id))
            sqlite3_bind_text(stmt, 2, (rep.repId as NSString).utf8String, -1, nil)
            sqlite3_bind_text(stmt, 3, (rep.repName as NSString).utf8String, -1, nil)
            sqlite3_bind_text(stmt, 4, (rep.userId as NSString).utf8String, -1, nil)
            sqlite3_bind_text(stmt, 5, (rep.teamLeaderId as NSString).utf8String, -1, nil)
            sqlite3_bind_text(stmt, 6, (rep.teamLeaderUsername as NSString).utf8String, -1, nil)
            sqlite3_bind_text(stmt, 7, (rep.createdBy as NSString).utf8String, -1, nil)
            sqlite3_bind_int64(stmt, 8, rep.createdDate)
            sqlite3_bind_int64(stmt, 9, rep.lastModifiedDate)
            sqlite3_bind_text(stmt, 10, (rep.syncStatus as NSString).utf8String, -1, nil)
            sqlite3_step(stmt)
        }
        sqlite3_finalize(stmt)
    }

    public func getRepresentatives(teamLeaderId: String) -> [Representative] {
        let sql = "SELECT * FROM representatives WHERE teamLeaderId = ? AND syncStatus != 'PENDING_DELETION';"
        var stmt: OpaquePointer?
        var result = [Representative]()
        if sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK {
            sqlite3_bind_text(stmt, 1, (teamLeaderId as NSString).utf8String, -1, nil)
            while sqlite3_step(stmt) == SQLITE_ROW {
                result.append(parseRepresentative(stmt!))
            }
        }
        sqlite3_finalize(stmt)
        return result
    }

    public func getAllRepresentatives() -> [Representative] {
        let sql = "SELECT * FROM representatives WHERE syncStatus != 'PENDING_DELETION';"
        var stmt: OpaquePointer?
        var result = [Representative]()
        if sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK {
            while sqlite3_step(stmt) == SQLITE_ROW {
                result.append(parseRepresentative(stmt!))
            }
        }
        sqlite3_finalize(stmt)
        return result
    }

    public func deleteAllRepresentatives(teamLeaderId: String) {
        _ = execSQL("DELETE FROM representatives WHERE teamLeaderId = '\(teamLeaderId)';")
    }

    private func parseRepresentative(_ stmt: OpaquePointer) -> Representative {
        return Representative(
            id: Int(sqlite3_column_int(stmt, 0)),
            repId: String(cString: sqlite3_column_text(stmt, 1)),
            repName: String(cString: sqlite3_column_text(stmt, 2)),
            userId: String(cString: sqlite3_column_text(stmt, 3)),
            teamLeaderId: String(cString: sqlite3_column_text(stmt, 4)),
            teamLeaderUsername: String(cString: sqlite3_column_text(stmt, 5)),
            createdBy: String(cString: sqlite3_column_text(stmt, 6)),
            createdDate: sqlite3_column_int64(stmt, 7),
            lastModifiedDate: sqlite3_column_int64(stmt, 8),
            syncStatus: String(cString: sqlite3_column_text(stmt, 9))
        )
    }

    // MARK: - Feedbacks Database Access
    public func insertFeedback(_ fb: Feedback) {
        let sql = """
            INSERT OR REPLACE INTO feedbacks (id, doctorId, productId, rating, comments, prescriptionQty, supportActivity, voiceNotes, quickNotes, status, userId, teamLeaderId, teamLeaderUsername, createdBy, createdDate, lastModifiedDate, syncStatus)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
        """
        var stmt: OpaquePointer?
        if sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK {
            sqlite3_bind_int(stmt, 1, Int32(fb.id))
            sqlite3_bind_int(stmt, 2, Int32(fb.doctorId))
            sqlite3_bind_int(stmt, 3, Int32(fb.productId))
            sqlite3_bind_int(stmt, 4, Int32(fb.rating))
            sqlite3_bind_text(stmt, 5, (fb.comments as NSString).utf8String, -1, nil)
            sqlite3_bind_int(stmt, 6, Int32(fb.prescriptionQty))
            sqlite3_bind_text(stmt, 7, (fb.supportActivity as NSString).utf8String, -1, nil)
            sqlite3_bind_text(stmt, 8, (fb.voiceNotes as NSString).utf8String, -1, nil)
            sqlite3_bind_text(stmt, 9, (fb.quickNotes as NSString).utf8String, -1, nil)
            sqlite3_bind_text(stmt, 10, (fb.status as NSString).utf8String, -1, nil)
            sqlite3_bind_text(stmt, 11, (fb.userId as NSString).utf8String, -1, nil)
            sqlite3_bind_text(stmt, 12, (fb.teamLeaderId as NSString).utf8String, -1, nil)
            sqlite3_bind_text(stmt, 13, (fb.teamLeaderUsername as NSString).utf8String, -1, nil)
            sqlite3_bind_text(stmt, 14, (fb.createdBy as NSString).utf8String, -1, nil)
            sqlite3_bind_int64(stmt, 15, fb.createdDate)
            sqlite3_bind_int64(stmt, 16, fb.lastModifiedDate)
            sqlite3_bind_text(stmt, 17, (fb.syncStatus as NSString).utf8String, -1, nil)
            sqlite3_step(stmt)
        }
        sqlite3_finalize(stmt)
    }

    public func getFeedbacks(teamLeaderId: String) -> [Feedback] {
        let sql = "SELECT * FROM feedbacks WHERE teamLeaderId = ? AND syncStatus != 'PENDING_DELETION';"
        var stmt: OpaquePointer?
        var result = [Feedback]()
        if sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK {
            sqlite3_bind_text(stmt, 1, (teamLeaderId as NSString).utf8String, -1, nil)
            while sqlite3_step(stmt) == SQLITE_ROW {
                result.append(parseFeedback(stmt!))
            }
        }
        sqlite3_finalize(stmt)
        return result
    }

    public func getAllFeedbacks() -> [Feedback] {
        let sql = "SELECT * FROM feedbacks WHERE syncStatus != 'PENDING_DELETION';"
        var stmt: OpaquePointer?
        var result = [Feedback]()
        if sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK {
            while sqlite3_step(stmt) == SQLITE_ROW {
                result.append(parseFeedback(stmt!))
            }
        }
        sqlite3_finalize(stmt)
        return result
    }

    public func deleteAllFeedbacks(teamLeaderId: String) {
        _ = execSQL("DELETE FROM feedbacks WHERE teamLeaderId = '\(teamLeaderId)';")
    }

    private func parseFeedback(_ stmt: OpaquePointer) -> Feedback {
        return Feedback(
            id: Int(sqlite3_column_int(stmt, 0)),
            doctorId: Int(sqlite3_column_int(stmt, 1)),
            productId: Int(sqlite3_column_int(stmt, 2)),
            rating: Int(sqlite3_column_int(stmt, 3)),
            comments: String(cString: sqlite3_column_text(stmt, 4)),
            prescriptionQty: Int(sqlite3_column_int(stmt, 5)),
            supportActivity: String(cString: sqlite3_column_text(stmt, 6)),
            voiceNotes: String(cString: sqlite3_column_text(stmt, 7)),
            quickNotes: String(cString: sqlite3_column_text(stmt, 8)),
            status: String(cString: sqlite3_column_text(stmt, 9)),
            userId: String(cString: sqlite3_column_text(stmt, 10)),
            teamLeaderId: String(cString: sqlite3_column_text(stmt, 11)),
            teamLeaderUsername: String(cString: sqlite3_column_text(stmt, 12)),
            createdBy: String(cString: sqlite3_column_text(stmt, 13)),
            createdDate: sqlite3_column_int64(stmt, 14),
            lastModifiedDate: sqlite3_column_int64(stmt, 15),
            syncStatus: String(cString: sqlite3_column_text(stmt, 16))
        )
    }

    // MARK: - Reminders Database Access
    public func insertReminder(_ rem: Reminder) {
        let sql = """
            INSERT OR REPLACE INTO reminders (id, title, description, type, doctorId, doctorName, supportType, status, dueDate, alertTime, notifiedOneDayBefore, notifiedOnDueDate, notifiedOverdue, userId, teamLeaderId, createdDate, lastModifiedDate, syncStatus)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
        """
        var stmt: OpaquePointer?
        if sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK {
            sqlite3_bind_int(stmt, 1, Int32(rem.id))
            sqlite3_bind_text(stmt, 2, (rem.title as NSString).utf8String, -1, nil)
            sqlite3_bind_text(stmt, 3, (rem.description as NSString).utf8String, -1, nil)
            sqlite3_bind_text(stmt, 4, (rem.type as NSString).utf8String, -1, nil)
            sqlite3_bind_int(stmt, 5, Int32(rem.doctorId))
            sqlite3_bind_text(stmt, 6, (rem.doctorName as NSString).utf8String, -1, nil)
            sqlite3_bind_text(stmt, 7, (rem.supportType as NSString).utf8String, -1, nil)
            sqlite3_bind_text(stmt, 8, (rem.status as NSString).utf8String, -1, nil)
            sqlite3_bind_int64(stmt, 9, rem.dueDate)
            sqlite3_bind_int64(stmt, 10, rem.alertTime)
            sqlite3_bind_int(stmt, 11, rem.notifiedOneDayBefore ? 1 : 0)
            sqlite3_bind_int(stmt, 12, rem.notifiedOnDueDate ? 1 : 0)
            sqlite3_bind_int(stmt, 13, rem.notifiedOverdue ? 1 : 0)
            sqlite3_bind_text(stmt, 14, (rem.userId as NSString).utf8String, -1, nil)
            sqlite3_bind_text(stmt, 15, (rem.teamLeaderId as NSString).utf8String, -1, nil)
            sqlite3_bind_int64(stmt, 16, rem.createdDate)
            sqlite3_bind_int64(stmt, 17, rem.lastModifiedDate)
            sqlite3_bind_text(stmt, 18, (rem.syncStatus as NSString).utf8String, -1, nil)
            sqlite3_step(stmt)
        }
        sqlite3_finalize(stmt)
    }

    public func getReminders(teamLeaderId: String) -> [Reminder] {
        let sql = "SELECT * FROM reminders WHERE teamLeaderId = ? AND syncStatus != 'PENDING_DELETION' ORDER BY dueDate ASC;"
        var stmt: OpaquePointer?
        var result = [Reminder]()
        if sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK {
            sqlite3_bind_text(stmt, 1, (teamLeaderId as NSString).utf8String, -1, nil)
            while sqlite3_step(stmt) == SQLITE_ROW {
                result.append(parseReminder(stmt!))
            }
        }
        sqlite3_finalize(stmt)
        return result
    }

    public func getAllReminders() -> [Reminder] {
        let sql = "SELECT * FROM reminders WHERE syncStatus != 'PENDING_DELETION' ORDER BY dueDate ASC;"
        var stmt: OpaquePointer?
        var result = [Reminder]()
        if sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK {
            while sqlite3_step(stmt) == SQLITE_ROW {
                result.append(parseReminder(stmt!))
            }
        }
        sqlite3_finalize(stmt)
        return result
    }

    public func deleteAllReminders(teamLeaderId: String) {
        _ = execSQL("DELETE FROM reminders WHERE teamLeaderId = '\(teamLeaderId)';")
    }

    private func parseReminder(_ stmt: OpaquePointer) -> Reminder {
        return Reminder(
            id: Int(sqlite3_column_int(stmt, 0)),
            title: String(cString: sqlite3_column_text(stmt, 1)),
            description: String(cString: sqlite3_column_text(stmt, 2)),
            type: String(cString: sqlite3_column_text(stmt, 3)),
            doctorId: Int(sqlite3_column_int(stmt, 4)),
            doctorName: String(cString: sqlite3_column_text(stmt, 5)),
            supportType: String(cString: sqlite3_column_text(stmt, 6)),
            status: String(cString: sqlite3_column_text(stmt, 7)),
            dueDate: sqlite3_column_int64(stmt, 8),
            alertTime: sqlite3_column_int64(stmt, 9),
            notifiedOneDayBefore: sqlite3_column_int(stmt, 10) != 0,
            notifiedOnDueDate: sqlite3_column_int(stmt, 11) != 0,
            notifiedOverdue: sqlite3_column_int(stmt, 12) != 0,
            userId: String(cString: sqlite3_column_text(stmt, 13)),
            teamLeaderId: String(cString: sqlite3_column_text(stmt, 14)),
            createdDate: sqlite3_column_int64(stmt, 15),
            lastModifiedDate: sqlite3_column_int64(stmt, 16),
            syncStatus: String(cString: sqlite3_column_text(stmt, 17))
        )
    }

    // MARK: - Smart Alerts Access
    public func insertSmartAlert(_ alert: SmartAlert) {
        let sql = """
            INSERT OR REPLACE INTO smart_alerts (id, title, description, type, doctorId, doctorName, productId, productName, isRead, userId, teamLeaderId, createdDate, syncStatus)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
        """
        var stmt: OpaquePointer?
        if sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK {
            sqlite3_bind_int(stmt, 1, Int32(alert.id))
            sqlite3_bind_text(stmt, 2, (alert.title as NSString).utf8String, -1, nil)
            sqlite3_bind_text(stmt, 3, (alert.description as NSString).utf8String, -1, nil)
            sqlite3_bind_text(stmt, 4, (alert.type as NSString).utf8String, -1, nil)
            sqlite3_bind_int(stmt, 5, Int32(alert.doctorId))
            sqlite3_bind_text(stmt, 6, (alert.doctorName as NSString).utf8String, -1, nil)
            sqlite3_bind_int(stmt, 7, Int32(alert.productId))
            sqlite3_bind_text(stmt, 8, (alert.productName as NSString).utf8String, -1, nil)
            sqlite3_bind_int(stmt, 9, alert.isRead ? 1 : 0)
            sqlite3_bind_text(stmt, 10, (alert.userId as NSString).utf8String, -1, nil)
            sqlite3_bind_text(stmt, 11, (alert.teamLeaderId as NSString).utf8String, -1, nil)
            sqlite3_bind_int64(stmt, 12, alert.createdDate)
            sqlite3_bind_text(stmt, 13, (alert.syncStatus as NSString).utf8String, -1, nil)
            sqlite3_step(stmt)
        }
        sqlite3_finalize(stmt)
    }

    public func getSmartAlerts(teamLeaderId: String) -> [SmartAlert] {
        let sql = "SELECT * FROM smart_alerts WHERE teamLeaderId = ? AND syncStatus != 'PENDING_DELETION' ORDER BY createdDate DESC;"
        var stmt: OpaquePointer?
        var result = [SmartAlert]()
        if sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK {
            sqlite3_bind_text(stmt, 1, (teamLeaderId as NSString).utf8String, -1, nil)
            while sqlite3_step(stmt) == SQLITE_ROW {
                result.append(parseSmartAlert(stmt!))
            }
        }
        sqlite3_finalize(stmt)
        return result
    }

    public func getAllSmartAlerts() -> [SmartAlert] {
        let sql = "SELECT * FROM smart_alerts WHERE syncStatus != 'PENDING_DELETION' ORDER BY createdDate DESC;"
        var stmt: OpaquePointer?
        var result = [SmartAlert]()
        if sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK {
            while sqlite3_step(stmt) == SQLITE_ROW {
                result.append(parseSmartAlert(stmt!))
            }
        }
        sqlite3_finalize(stmt)
        return result
    }

    public func deleteAllSmartAlerts(teamLeaderId: String) {
        _ = execSQL("DELETE FROM smart_alerts WHERE teamLeaderId = '\(teamLeaderId)';")
    }

    private func parseSmartAlert(_ stmt: OpaquePointer) -> SmartAlert {
        return SmartAlert(
            id: Int(sqlite3_column_int(stmt, 0)),
            title: String(cString: sqlite3_column_text(stmt, 1)),
            description: String(cString: sqlite3_column_text(stmt, 2)),
            type: String(cString: sqlite3_column_text(stmt, 3)),
            doctorId: Int(sqlite3_column_int(stmt, 4)),
            doctorName: String(cString: sqlite3_column_text(stmt, 5)),
            productId: Int(sqlite3_column_int(stmt, 6)),
            productName: String(cString: sqlite3_column_text(stmt, 7)),
            isRead: sqlite3_column_int(stmt, 8) != 0,
            userId: String(cString: sqlite3_column_text(stmt, 9)),
            teamLeaderId: String(cString: sqlite3_column_text(stmt, 10)),
            createdDate: sqlite3_column_int64(stmt, 11),
            syncStatus: String(cString: sqlite3_column_text(stmt, 12))
        )
    }

    // MARK: - Daily Tasks Database Access
    public func insertDailyTask(_ task: DailyTask) {
        let sql = """
            INSERT OR REPLACE INTO daily_tasks (id, title, description, date, status, userId, teamLeaderId, teamLeaderUsername, createdBy, createdDate, completedBy, completedDate, lastModifiedDate, syncStatus)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
        """
        var stmt: OpaquePointer?
        if sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK {
            if task.id == 0 {
                sqlite3_bind_null(stmt, 1)
            } else {
                sqlite3_bind_int(stmt, 1, Int32(task.id))
            }
            sqlite3_bind_text(stmt, 2, (task.title as NSString).utf8String, -1, nil)
            sqlite3_bind_text(stmt, 3, (task.description as NSString).utf8String, -1, nil)
            sqlite3_bind_int64(stmt, 4, task.date)
            sqlite3_bind_text(stmt, 5, (task.status as NSString).utf8String, -1, nil)
            sqlite3_bind_text(stmt, 6, (task.userId as NSString).utf8String, -1, nil)
            sqlite3_bind_text(stmt, 7, (task.teamLeaderId as NSString).utf8String, -1, nil)
            sqlite3_bind_text(stmt, 8, (task.teamLeaderUsername as NSString).utf8String, -1, nil)
            sqlite3_bind_text(stmt, 9, (task.createdBy as NSString).utf8String, -1, nil)
            sqlite3_bind_int64(stmt, 10, task.createdDate)
            
            if let compBy = task.completedBy {
                sqlite3_bind_text(stmt, 11, (compBy as NSString).utf8String, -1, nil)
            } else {
                sqlite3_bind_null(stmt, 11)
            }
            
            if let compDate = task.completedDate {
                sqlite3_bind_int64(stmt, 12, compDate)
            } else {
                sqlite3_bind_null(stmt, 12)
            }
            
            sqlite3_bind_int64(stmt, 13, task.lastModifiedDate)
            sqlite3_bind_text(stmt, 14, (task.syncStatus as NSString).utf8String, -1, nil)
            sqlite3_step(stmt)
        }
        sqlite3_finalize(stmt)
    }

    public func getDailyTasks(teamLeaderId: String) -> [DailyTask] {
        let sql = "SELECT * FROM daily_tasks WHERE teamLeaderId = ? AND syncStatus != 'PENDING_DELETION' ORDER BY date DESC;"
        var stmt: OpaquePointer?
        var result = [DailyTask]()
        if sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK {
            sqlite3_bind_text(stmt, 1, (teamLeaderId as NSString).utf8String, -1, nil)
            while sqlite3_step(stmt) == SQLITE_ROW {
                result.append(parseDailyTask(stmt!))
            }
        }
        sqlite3_finalize(stmt)
        return result
    }

    public func getAllDailyTasks() -> [DailyTask] {
        let sql = "SELECT * FROM daily_tasks WHERE syncStatus != 'PENDING_DELETION' ORDER BY date DESC;"
        var stmt: OpaquePointer?
        var result = [DailyTask]()
        if sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK {
            while sqlite3_step(stmt) == SQLITE_ROW {
                result.append(parseDailyTask(stmt!))
            }
        }
        sqlite3_finalize(stmt)
        return result
    }

    private func parseDailyTask(_ stmt: OpaquePointer) -> DailyTask {
        let idVal = Int(sqlite3_column_int(stmt, 0))
        let titleVal = String(cString: sqlite3_column_text(stmt, 1))
        let descVal = String(cString: sqlite3_column_text(stmt, 2))
        let dateVal = sqlite3_column_int64(stmt, 3)
        let statusVal = String(cString: sqlite3_column_text(stmt, 4))
        let uIdVal = String(cString: sqlite3_column_text(stmt, 5))
        let tlIdVal = String(cString: sqlite3_column_text(stmt, 6))
        let tlUserVal = String(cString: sqlite3_column_text(stmt, 7))
        let createdByVal = String(cString: sqlite3_column_text(stmt, 8))
        let createdDateVal = sqlite3_column_int64(stmt, 9)
        
        var completedByVal: String? = nil
        if sqlite3_column_type(stmt, 10) != SQLITE_NULL {
            completedByVal = String(cString: sqlite3_column_text(stmt, 10))
        }
        
        var completedDateVal: Int64? = nil
        if sqlite3_column_type(stmt, 11) != SQLITE_NULL {
            completedDateVal = sqlite3_column_int64(stmt, 11)
        }
        
        let lastModVal = sqlite3_column_int64(stmt, 12)
        let syncVal = String(cString: sqlite3_column_text(stmt, 13))
        
        return DailyTask(
            id: idVal,
            title: titleVal,
            description: descVal,
            date: dateVal,
            status: statusVal,
            userId: uIdVal,
            teamLeaderId: tlIdVal,
            teamLeaderUsername: tlUserVal,
            createdBy: createdByVal,
            createdDate: createdDateVal,
            completedBy: completedByVal,
            completedDate: completedDateVal,
            lastModifiedDate: lastModVal,
            syncStatus: syncVal
        )
    }

    // MARK: - Joint Appraisals CRUD
    public func insertJointAppraisal(_ app: JointFieldTripAppraisal) {
        let sql = """
            INSERT OR REPLACE INTO joint_appraisals (id, representativeIdsString, representativeNamesString, performanceRating, totalFieldCalls, pharmaciesAudited, managerialFieldNotes, createdBy, createdDate, teamLeaderId)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
        """
        var stmt: OpaquePointer?
        if sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK {
            if app.id == 0 {
                sqlite3_bind_null(stmt, 1)
            } else {
                sqlite3_bind_int(stmt, 1, Int32(app.id))
            }
            sqlite3_bind_text(stmt, 2, (app.representativeIdsString as NSString).utf8String, -1, nil)
            sqlite3_bind_text(stmt, 3, (app.representativeNamesString as NSString).utf8String, -1, nil)
            sqlite3_bind_double(stmt, 4, Double(app.performanceRating))
            sqlite3_bind_int(stmt, 5, Int32(app.totalFieldCalls))
            sqlite3_bind_int(stmt, 6, Int32(app.pharmaciesAudited))
            sqlite3_bind_text(stmt, 7, (app.managerialFieldNotes as NSString).utf8String, -1, nil)
            sqlite3_bind_text(stmt, 8, (app.createdBy as NSString).utf8String, -1, nil)
            sqlite3_bind_int64(stmt, 9, app.createdDate)
            sqlite3_bind_text(stmt, 10, (app.teamLeaderId as NSString).utf8String, -1, nil)
            sqlite3_step(stmt)
        }
        sqlite3_finalize(stmt)
    }

    public func getJointAppraisals(teamLeaderId: String) -> [JointFieldTripAppraisal] {
        let sql = "SELECT * FROM joint_appraisals WHERE teamLeaderId = ? ORDER BY createdDate DESC;"
        var stmt: OpaquePointer?
        var result = [JointFieldTripAppraisal]()
        if sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK {
            sqlite3_bind_text(stmt, 1, (teamLeaderId as NSString).utf8String, -1, nil)
            while sqlite3_step(stmt) == SQLITE_ROW {
                result.append(parseJointAppraisal(stmt!))
            }
        }
        sqlite3_finalize(stmt)
        return result
    }

    public func getAllJointAppraisals() -> [JointFieldTripAppraisal] {
        let sql = "SELECT * FROM joint_appraisals ORDER BY createdDate DESC;"
        var stmt: OpaquePointer?
        var result = [JointFieldTripAppraisal]()
        if sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK {
            while sqlite3_step(stmt) == SQLITE_ROW {
                result.append(parseJointAppraisal(stmt!))
            }
        }
        sqlite3_finalize(stmt)
        return result
    }

    private func parseJointAppraisal(_ stmt: OpaquePointer) -> JointFieldTripAppraisal {
        return JointFieldTripAppraisal(
            id: Int(sqlite3_column_int(stmt, 0)),
            representativeIdsString: String(cString: sqlite3_column_text(stmt, 1)),
            representativeNamesString: String(cString: sqlite3_column_text(stmt, 2)),
            performanceRating: Float(sqlite3_column_double(stmt, 3)),
            totalFieldCalls: Int(sqlite3_column_int(stmt, 4)),
            pharmaciesAudited: Int(sqlite3_column_int(stmt, 5)),
            managerialFieldNotes: String(cString: sqlite3_column_text(stmt, 6)),
            createdBy: String(cString: sqlite3_column_text(stmt, 7)),
            createdDate: sqlite3_column_int64(stmt, 8),
            teamLeaderId: String(cString: sqlite3_column_text(stmt, 9))
        )
    }
}
