import SwiftUI

public struct DashboardView: View {
    @StateObject private var viewModel = DashboardViewModel()
    @State private var showingAddDoctor = false
    @State private var showingAddFeedback = false
    @State private var showingAdminPanel = false
    @State private var selectedPeriod = "Last 7 Days"
    
    @Environment(\.colorScheme) var colorScheme
    
    private var isDark: Bool {
        colorScheme == .dark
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
    
    public init() {}
    
    public var body: some View {
        NavigationView {
            ZStack {
                (isDark ? Color.pharmaBackgroundDark : Color.pharmaBackground)
                    .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // TopAppBar
                    HStack {
                        HStack(spacing: 10) {
                            Image(systemName: "person.crop.circle.fill")
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .frame(width: 32, height: 32)
                                .foregroundColor(textMutedColor)
                                .clipShape(Circle())
                                .overlay(Circle().stroke(cardBorderColor, lineWidth: 1))
                            
                            VStack(alignment: .leading, spacing: 2) {
                                Text(viewModel.currentUser?.teamLeaderUsername ?? "Marcus Chen")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(textColor)
                                Text(viewModel.currentUser?.role ?? "Regional Manager")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundColor(textMutedColor)
                            }
                        }
                        
                        Spacer()
                        
                        Text("PharmaFlow")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.pharmaPrimary)
                        
                        Spacer()
                        
                        HStack(spacing: 8) {
                            Button(action: { /* Notifications */ }) {
                                Image(systemName: "bell")
                                    .foregroundColor(textMutedColor)
                                    .font(.system(size: 16))
                                    .padding(8)
                                    .background(cardBg)
                                    .clipShape(Circle())
                                    .overlay(Circle().stroke(cardBorderColor, lineWidth: 1))
                            }
                            
                            Button(action: { /* Settings */ }) {
                                Image(systemName: "gearshape")
                                    .foregroundColor(textMutedColor)
                                    .font(.system(size: 16))
                                    .padding(8)
                                    .background(cardBg)
                                    .clipShape(Circle())
                                    .overlay(Circle().stroke(cardBorderColor, lineWidth: 1))
                            }
                        }
                    }
                    .padding(.horizontal)
                    .padding(.vertical, 8)
                    .background(isDark ? Color.pharmaBackgroundDark : Color.white)
                    .overlay(
                        VStack {
                            Spacer()
                            Divider().background(cardBorderColor)
                        }
                    )
                    
                    ScrollView {
                        VStack(alignment: .leading, spacing: 24) {
                            
                            // Welcome Header
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Executive Dashboard")
                                    .font(.system(size: 24, weight: .bold))
                                    .foregroundColor(.pharmaPrimary)
                                Text("Real-time performance analytics for regional operations.")
                                    .font(.system(size: 14))
                                    .foregroundColor(textMutedColor)
                            }
                            .padding(.horizontal)
                            .padding(.top, 16)
                            
                            // Statistics Grid
                            VStack(spacing: 12) {
                                HStack(spacing: 12) {
                                    // Today's Visits
                                    VStack(alignment: .leading, spacing: 12) {
                                        HStack {
                                            Image(systemName: "calendar")
                                                .foregroundColor(.pharmaPrimary)
                                                .padding(6)
                                                .background(Color.pharmaPrimary.opacity(0.1))
                                                .cornerRadius(6)
                                            Spacer()
                                            Text("+8.2%")
                                                .font(.system(size: 10, weight: .bold))
                                                .foregroundColor(.green)
                                                .padding(.horizontal, 6)
                                                .padding(.vertical, 2)
                                                .background(Color.green.opacity(0.1))
                                                .cornerRadius(4)
                                        }
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text("TODAY'S VISITS")
                                                .font(.system(size: 10, weight: .bold))
                                                .foregroundColor(textMutedColor)
                                            Text("\(viewModel.feedbacks.count * 3 + 12)")
                                                .font(.system(size: 28, weight: .bold))
                                                .foregroundColor(.pharmaPrimary)
                                        }
                                    }
                                    .padding()
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(cardBg)
                                    .cornerRadius(12)
                                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(cardBorderColor, lineWidth: 1))
                                    
                                    // Active Doctors
                                    VStack(alignment: .leading, spacing: 12) {
                                        HStack {
                                            Image(systemName: "cross.case")
                                                .foregroundColor(.pharmaSecondary)
                                                .padding(6)
                                                .background(Color.pharmaSecondary.opacity(0.1))
                                                .cornerRadius(6)
                                            Spacer()
                                            Text("Target: 900")
                                                .font(.system(size: 10, weight: .bold))
                                                .foregroundColor(textMutedColor)
                                                .padding(.horizontal, 6)
                                                .padding(.vertical, 2)
                                                .background(cardBorderColor.opacity(0.2))
                                                .cornerRadius(4)
                                        }
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text("ACTIVE DOCTORS")
                                                .font(.system(size: 10, weight: .bold))
                                                .foregroundColor(textMutedColor)
                                            Text("\(viewModel.doctors.count)")
                                                .font(.system(size: 28, weight: .bold))
                                                .foregroundColor(.pharmaPrimary)
                                        }
                                    }
                                    .padding()
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(cardBg)
                                    .cornerRadius(12)
                                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(cardBorderColor, lineWidth: 1))
                                }
                                
                                // Pending Tasks
                                VStack(alignment: .leading, spacing: 12) {
                                    HStack {
                                        Image(systemName: "exclamationmark.triangle")
                                            .foregroundColor(.pharmaError)
                                            .padding(6)
                                            .background(Color.pharmaError.opacity(0.1))
                                            .cornerRadius(6)
                                        Spacer()
                                        Text("Urgent")
                                            .font(.system(size: 10, weight: .bold))
                                            .foregroundColor(.white)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(Color.pharmaError)
                                            .cornerRadius(4)
                                    }
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("PENDING TASKS")
                                            .font(.system(size: 10, weight: .bold))
                                            .foregroundColor(textMutedColor)
                                        Text("\(viewModel.reminders.count)")
                                            .font(.system(size: 28, weight: .bold))
                                            .foregroundColor(.pharmaPrimary)
                                    }
                                }
                                .padding()
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(cardBg)
                                .cornerRadius(12)
                                .overlay(RoundedRectangle(cornerRadius: 12).stroke(cardBorderColor, lineWidth: 1))
                            }
                            .padding(.horizontal)
                            
                            // Bento Layout: Performance Overview Chart
                            VStack(alignment: .leading, spacing: 0) {
                                HStack {
                                    Text("Performance Overview")
                                        .font(.system(size: 16, weight: .bold))
                                        .foregroundColor(.pharmaPrimary)
                                    Spacer()
                                    Picker("Period", selection: $selectedPeriod) {
                                        Text("Last 7 Days").tag("Last 7 Days")
                                        Text("Last 30 Days").tag("Last 30 Days")
                                    }
                                    .pickerStyle(MenuPickerStyle())
                                    .font(.system(size: 12))
                                }
                                .padding()
                                .background(cardBg)
                                
                                Divider().background(cardBorderColor)
                                
                                // Minimal Bar chart for density feeling
                                HStack(alignment: .bottom, spacing: 12) {
                                    BarView(heightFraction: 0.4, label: "Mon", isToday: false)
                                    BarView(heightFraction: 0.6, label: "Tue", isToday: false)
                                    BarView(heightFraction: 0.55, label: "Wed", isToday: false)
                                    BarView(heightFraction: 0.85, label: "Thu", isToday: false)
                                    BarView(heightFraction: 0.7, label: "Fri", isToday: false)
                                    BarView(heightFraction: 0.95, label: "Sat", isToday: true)
                                    BarView(heightFraction: 0.45, label: "Sun", isToday: false)
                                }
                                .frame(height: 140)
                                .padding()
                                .background(cardBg)
                            }
                            .cornerRadius(12)
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(cardBorderColor, lineWidth: 1))
                            .padding(.horizontal)
                            
                            // Recent Activity
                            VStack(alignment: .leading, spacing: 12) {
                                HStack {
                                    Text("Recent Activity")
                                        .font(.system(size: 16, weight: .bold))
                                        .foregroundColor(textColor)
                                    Spacer()
                                    Button(action: { /* View all */ }) {
                                        Text("View All")
                                            .font(.system(size: 12, weight: .bold))
                                            .foregroundColor(.pharmaPrimary)
                                    }
                                }
                                .padding(.horizontal)
                                
                                VStack(spacing: 10) {
                                    if viewModel.feedbacks.isEmpty {
                                        ActivityRow(title: "Regional Manager approved the Q3 supply chain forecast.", time: "2 hours ago", icon: "checkmark.seal.fill", iconColor: .pharmaSecondary, iconBg: Color.pharmaSecondary.opacity(0.15))
                                        ActivityRow(title: "Inventory Alert: Stock levels for Insulin-GL below 15% threshold.", time: "4 hours ago", icon: "exclamationmark.triangle.fill", iconColor: .pharmaError, iconBg: Color.pharmaError.opacity(0.15))
                                    } else {
                                        ForEach(viewModel.feedbacks.prefix(3), id: \.id) { feed in
                                            ActivityRow(title: "Feedback logged for Dr. \(feed.doctorId): \(feed.comments)", time: "Recently", icon: "message.fill", iconColor: .pharmaPrimary, iconBg: Color.pharmaPrimary.opacity(0.15))
                                        }
                                    }
                                }
                                .padding(.horizontal)
                            }
                            
                            Spacer()
                                .frame(height: 20)
                        }
                    }
                }
            }
            .navigationBarHidden(true)
            .sheet(isPresented: $showingAddDoctor) {
                AddDoctorView()
            }
            .sheet(isPresented: $showingAdminPanel) {
                AdminPanelView()
            }
        }
    }
}

// MARK: - Bar View for Chart
struct BarView: View {
    let heightFraction: Double
    let label: String
    let isToday: Bool
    
    @Environment(\.colorScheme) var colorScheme
    private var isDark: Bool { colorScheme == .dark }
    
    var body: some View {
        VStack(spacing: 8) {
            ZStack(alignment: .bottom) {
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color.pharmaPrimary.opacity(0.15))
                    .frame(maxWidth: .infinity)
                
                RoundedRectangle(cornerRadius: 4)
                    .fill(isToday ? Color.pharmaPrimary : Color.pharmaPrimary.opacity(0.6))
                    .frame(height: 120 * heightFraction)
            }
            
            Text(label)
                .font(.system(size: 10, weight: isToday ? .bold : .regular))
                .foregroundColor(isToday ? .pharmaPrimary : (isDark ? Color.pharmaOnSurfaceVariantDark : Color.pharmaOnSurfaceVariant))
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Quick Action Button
struct QuickActionButton: View {
    let title: String
    let icon: String
    let color: Color
    let action: () -> Void
    
    @Environment(\.colorScheme) var colorScheme
    private var isDark: Bool { colorScheme == .dark }
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(isDark ? Color.white.opacity(0.05) : Color.pharmaBackground)
                        .frame(width: 56, height: 56)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(isDark ? Color.white.opacity(0.1) : Color.pharmaOutlineVariant.opacity(0.3), lineWidth: 1)
                        )
                    
                    Image(systemName: icon)
                        .foregroundColor(color)
                        .font(.system(size: 20))
                }
                
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(isDark ? .white : .pharmaOnSurface)
            }
            .frame(maxWidth: .infinity)
        }
    }
}

// MARK: - Activity Row
struct ActivityRow: View {
    let title: String
    let time: String
    let icon: String
    let iconColor: Color
    let iconBg: Color
    
    @Environment(\.colorScheme) var colorScheme
    private var isDark: Bool { colorScheme == .dark }
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack {
                Circle()
                    .fill(iconBg)
                    .frame(width: 40, height: 40)
                Image(systemName: icon)
                    .foregroundColor(iconColor)
                    .font(.system(size: 16))
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 14))
                    .foregroundColor(isDark ? .white : .pharmaOnSurface)
                    .lineLimit(2)
                Text(time)
                    .font(.system(size: 12))
                    .foregroundColor(isDark ? Color.pharmaOnSurfaceVariantDark : Color.pharmaOnSurfaceVariant)
            }
            Spacer()
        }
        .padding()
        .background(isDark ? Color.pharmaSurfaceContainerDark : Color.white)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(isDark ? Color.white.opacity(0.1) : Color.pharmaOutlineVariant.opacity(0.3), lineWidth: 1)
        )
    }
}

