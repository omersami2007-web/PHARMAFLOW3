import SwiftUI

public struct FeedbackListView: View {
    @StateObject private var viewModel = DashboardViewModel()
    @State private var showingAddFeedback = false
    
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
                    if viewModel.feedbacks.isEmpty {
                        VStack(spacing: 12) {
                            Image(systemName: "message.badge.filled.half.key")
                                .font(.system(size: 48))
                                .foregroundColor(textMutedColor.opacity(0.6))
                            Text("No Feedback Logs")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(textColor)
                            Text("Log clinical feedback from interactions.")
                                .font(.system(size: 12))
                                .foregroundColor(textMutedColor)
                        }
                        .frame(maxHeight: .infinity)
                    } else {
                        List {
                            ForEach(viewModel.feedbacks) { fb in
                                VStack(alignment: .leading, spacing: 8) {
                                    HStack {
                                        Text("Interaction: #\(fb.id)")
                                            .font(.system(size: 13, weight: .bold))
                                            .foregroundColor(textColor)
                                        Spacer()
                                        
                                        // Star Rating
                                        HStack(spacing: 2) {
                                            ForEach(1...5, id: \.self) { star in
                                                Image(systemName: "star.fill")
                                                    .font(.system(size: 11))
                                                    .foregroundColor(star <= fb.rating ? .orange : Color.gray.opacity(0.3))
                                            }
                                        }
                                    }
                                    
                                    Text(fb.comments)
                                        .font(.system(size: 13))
                                        .foregroundColor(textColor.opacity(0.9))
                                        .italic()
                                        .padding(.vertical, 2)
                                    
                                    Divider().background(cardBorderColor.opacity(0.6))
                                    
                                    HStack {
                                        Text("Prescriptions: \(fb.prescriptionQty)")
                                            .font(.system(size: 11, weight: .bold))
                                            .foregroundColor(.pharmaSecondary)
                                        Spacer()
                                        Text("Logged by: \(fb.teamLeaderUsername)")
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
            .navigationTitle("Clinical Feedbacks")
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarItems(
                trailing: Button(action: { showingAddFeedback = true }) {
                    Image(systemName: "square.and.pencil")
                        .foregroundColor(.pharmaPrimary)
                        .font(.system(size: 18))
                }
            )
            .sheet(isPresented: $showingAddFeedback) {
                AddFeedbackView()
            }
        }
    }
}

// MARK: - Add Feedback Form
struct AddFeedbackView: View {
    @Environment(\.presentationMode) var presentationMode
    @StateObject private var viewModel = DashboardViewModel()
    
    @State private var selectedDoctorId = 0
    @State private var selectedProductId = 0
    @State private var rating = 3
    @State private var comments = ""
    @State private var prescriptionQty = "0"
    @State private var supportActivity = "None"
    
    @State private var errorText: String? = nil
    
    @Environment(\.colorScheme) var colorScheme
    private var isDark: Bool { colorScheme == .dark }
    
    var body: some View {
        NavigationView {
            ZStack {
                (isDark ? Color.pharmaBackgroundDark : Color.pharmaBackground)
                    .ignoresSafeArea()
                
                Form {
                    Section(header: Text("TARGET ELEMENTS").font(.system(size: 11, weight: .bold))) {
                        Picker("Select Doctor", selection: $selectedDoctorId) {
                            Text("Tap to Select").tag(0)
                            ForEach(viewModel.doctors) { doc in
                                Text(doc.name).tag(doc.id)
                            }
                        }
                        
                        Picker("Select Product", selection: $selectedProductId) {
                            Text("Tap to Select").tag(0)
                            ForEach(viewModel.products) { prod in
                                Text(prod.name).tag(prod.id)
                            }
                        }
                    }
                    
                    Section(header: Text("ASSESSMENT").font(.system(size: 11, weight: .bold))) {
                        Picker("Rating Stars", selection: $rating) {
                            ForEach(1...5, id: \.self) { num in
                                Text("\(num) Stars").tag(num)
                            }
                        }
                        TextField("Prescription Quantity", text: $prescriptionQty)
                            .keyboardType(.numberPad)
                        TextField("Comments / Feedback Notes", text: $comments)
                    }
                    
                    if let err = errorText {
                        Section {
                            Text(err)
                                .foregroundColor(.pharmaError)
                                .font(.system(size: 13, weight: .semibold))
                        }
                    }
                    
                    Section {
                        Button(action: saveFeedback) {
                            Text("Log Feedback Entry")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 48)
                                .background(Color.pharmaPrimary)
                                .cornerRadius(8)
                        }
                        .listRowInsets(EdgeInsets())
                    }
                }
                .scrollContentBackground(.hidden)
            }
            .navigationTitle("Log Feedback")
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarItems(
                leading: Button("Cancel") { presentationMode.wrappedValue.dismiss() }
                    .foregroundColor(.pharmaPrimary)
            )
        }
    }
    
    private func saveFeedback() {
        guard selectedDoctorId != 0, selectedProductId != 0, !comments.isEmpty else {
            errorText = "Please select a doctor, product, and add comments."
            return
        }
        
        guard let currentUser = PharmaRepository.shared.currentUser else { return }
        
        let newId = Int(Date().timeIntervalSince1970)
        let feedback = Feedback(
            id: newId,
            doctorId: selectedDoctorId,
            productId: selectedProductId,
            rating: rating,
            comments: comments,
            prescriptionQty: Int(prescriptionQty) ?? 0,
            supportActivity: supportActivity,
            voiceNotes: "",
            quickNotes: "",
            status: "LOGGED",
            userId: currentUser.uid,
            teamLeaderId: currentUser.teamLeaderId,
            teamLeaderUsername: currentUser.teamLeaderUsername,
            createdBy: currentUser.email,
            createdDate: Int64(Date().timeIntervalSince1970 * 1000),
            lastModifiedDate: Int64(Date().timeIntervalSince1970 * 1000),
            syncStatus: "SYNCED"
        )
        
        // Save to Local SQLite Cache
        LocalDatabase.shared.insertFeedback(feedback)
        
        presentationMode.wrappedValue.dismiss()
    }
}
