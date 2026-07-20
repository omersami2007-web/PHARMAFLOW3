import SwiftUI

public struct SmartAlertListView: View {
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
                    if viewModel.alerts.isEmpty {
                        VStack(spacing: 12) {
                            Image(systemName: "bell.badge.slash")
                                .font(.system(size: 48))
                                .foregroundColor(textMutedColor.opacity(0.6))
                            Text("No System Alerts")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(textColor)
                            Text("Alert logs are empty.")
                                .font(.system(size: 12))
                                .foregroundColor(textMutedColor)
                        }
                        .frame(maxHeight: .infinity)
                    } else {
                        List {
                            ForEach(viewModel.alerts) { alert in
                                VStack(alignment: .leading, spacing: 8) {
                                    HStack {
                                        Text(alert.title)
                                            .font(.system(size: 15, weight: .bold))
                                            .foregroundColor(textColor)
                                        Spacer()
                                        
                                        if !alert.isRead {
                                            Text("New")
                                                .font(.system(size: 9, weight: .bold))
                                                .foregroundColor(.white)
                                                .padding(.horizontal, 6)
                                                .padding(.vertical, 2)
                                                .background(Color.pharmaError)
                                                .cornerRadius(4)
                                        }
                                    }
                                    
                                    Text(alert.description)
                                        .font(.system(size: 13))
                                        .foregroundColor(textColor.opacity(0.8))
                                    
                                    Divider().background(cardBorderColor.opacity(0.6))
                                    
                                    HStack {
                                        Text("Type: \(alert.type)")
                                            .font(.system(size: 11, weight: .bold))
                                            .foregroundColor(.pharmaSecondary)
                                        Spacer()
                                        Text("Doctor: \(alert.doctorName)")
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
            .navigationTitle("System Notifications")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
