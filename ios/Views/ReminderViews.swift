import SwiftUI

public struct ReminderListView: View {
    @StateObject private var viewModel = DashboardViewModel()
    
    @Environment(\.colorScheme) var colorScheme
    private var isDark: Bool { colorScheme == .dark }
    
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
                
                VStack(spacing: 16) {
                    if viewModel.reminders.isEmpty {
                        VStack(spacing: 12) {
                            Image(systemName: "calendar.badge.exclamationmark")
                                .font(.system(size: 48))
                                .foregroundColor(textMutedColor.opacity(0.6))
                            Text("No Pending Reminders")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(textColor)
                            Text("Your scheduled follow-ups are empty.")
                                .font(.system(size: 12))
                                .foregroundColor(textMutedColor)
                        }
                        .frame(maxHeight: .infinity)
                    } else {
                        List {
                            ForEach(viewModel.reminders) { rem in
                                VStack(alignment: .leading, spacing: 8) {
                                    HStack {
                                        Text(rem.title)
                                            .font(.system(size: 15, weight: .bold))
                                            .foregroundColor(textColor)
                                        Spacer()
                                        
                                        Text(rem.status)
                                            .font(.system(size: 10, weight: .bold))
                                            .foregroundColor(rem.status == "Overdue" ? .red : .orange)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(rem.status == "Overdue" ? Color.red.opacity(0.15) : Color.orange.opacity(0.15))
                                            .cornerRadius(6)
                                    }
                                    
                                    Text(rem.description)
                                        .font(.system(size: 13))
                                        .foregroundColor(textColor.opacity(0.8))
                                    
                                    Divider().background(cardBorderColor.opacity(0.6))
                                    
                                    HStack {
                                        Text("Due: \(formatDate(rem.dueDate))")
                                            .font(.system(size: 11, weight: .bold))
                                            .foregroundColor(.pharmaSecondary)
                                        Spacer()
                                        Text("Doctor: \(rem.doctorName)")
                                            .font(.system(size: 11))
                                            .foregroundColor(textMutedColor)
                                    }
                                }
                                .padding()
                                .background(cardBg)
                                .cornerRadius(12)
                                .overlay(RoundedRectangle(cornerRadius: 12).stroke(cardBorderColor, lineWidth: 1))
                                .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                                .listRowBackground(Color.clear)
                                .listRowSeparator(.hidden)
                            }
                        }
                        .listStyle(PlainListStyle())
                    }
                }
            }
            .navigationTitle("Follow-up Scheduler")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
    
    private func formatDate(_ timestamp: Int64) -> String {
        let date = Date(timeIntervalSince1970: TimeInterval(timestamp / 1000))
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm"
        return formatter.string(from: date)
    }
}
