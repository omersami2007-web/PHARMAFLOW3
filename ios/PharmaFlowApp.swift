import SwiftUI

@main
struct PharmaFlowApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate
    @StateObject private var repository = PharmaRepository.shared
    
    var body: some Scene {
        WindowGroup {
            ZStack {
                if repository.currentUser != nil {
                    TabbedMainView()
                } else {
                    LoginView(onLoginSuccess: {
                        // Action on login success
                    })
                }
            }
            .accentColor(.pharmaPrimaryContainer) // Globals tint
            .preferredColorScheme(.dark)
        }
    }
}

// MARK: - Tabbed Main View layout
struct TabbedMainView: View {
    var body: some View {
        TabView {
            DashboardView()
                .tabItem {
                    Label("Dashboard", systemImage: "square.grid.2x2.fill")
                }
            
            DoctorListView()
                .tabItem {
                    Label("Doctors", systemImage: "person.2.fill")
                }
            
            FeedbackListView()
                .tabItem {
                    Label("Feedback", systemImage: "message.and.waveform.fill")
                }
            
            ReminderListView()
                .tabItem {
                    Label("Reminders", systemImage: "clock.fill")
                }
                
            SmartAlertListView()
                .tabItem {
                    Label("Alerts", systemImage: "bell.fill")
                }
        }
    }
}
