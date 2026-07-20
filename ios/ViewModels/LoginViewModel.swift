import Foundation
import Combine

public class LoginViewModel: ObservableObject {
    @Published public var email = ""
    @Published public var password = ""
    @Published public var errorMessage: String? = nil
    @Published public var isLoading = false
    
    // Brute force protection attributes
    private var loginAttempts = 0
    private var lockoutTime: Date? = nil
    
    public init() {}
    
    public func performLogin(onSuccess: @escaping () -> Void) {
        let cleanEmail = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !cleanEmail.isEmpty && !password.isEmpty else {
            errorMessage = "Please enter both email and password."
            return
        }
        
        // Check Lockout
        if let lockout = lockoutTime, Date() < lockout {
            let remaining = Int(lockout.timeIntervalSince(Date()))
            errorMessage = "Too many attempts. Locked out. Please try again in \(remaining) seconds."
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        PharmaRepository.shared.login(email: cleanEmail, passwordPlain: password) { result in
            DispatchQueue.main.async {
                self.isLoading = false
                switch result {
                case .success:
                    self.loginAttempts = 0
                    self.errorMessage = nil
                    onSuccess()
                case .failure(let error):
                    self.loginAttempts += 1
                    if self.loginAttempts >= 3 {
                        let delay = self.loginAttempts * 5 // Exponential delay: 15s, 20s, etc.
                        self.lockoutTime = Date().addingTimeInterval(TimeInterval(delay))
                        self.errorMessage = "Too many attempts. Lockout triggered for \(delay) seconds."
                    } else {
                        self.errorMessage = error.localizedDescription
                    }
                }
            }
        }
    }
}
