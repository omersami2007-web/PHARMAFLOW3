import SwiftUI

public struct DoctorListView: View {
    @StateObject private var viewModel = DashboardViewModel()
    @State private var showingAddDoctor = false
    @State private var searchQuery = ""
    @State private var selectedSpecialty = "All"
    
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
                    // Search & Specialty Filters Container
                    VStack(spacing: 10) {
                        // Search Input
                        HStack {
                            Image(systemName: "magnifyingglass")
                                .foregroundColor(textMutedColor)
                            TextField("Search HCP name, area, specialty...", text: $searchQuery)
                                .font(.system(size: 14))
                                .foregroundColor(textColor)
                        }
                        .padding(12)
                        .background(cardBg)
                        .cornerRadius(8)
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(cardBorderColor, lineWidth: 1))
                        
                        // Specialty quick filter picker
                        HStack {
                            Text("Specialty Filter:")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(textMutedColor)
                            
                            Spacer()
                            
                            Picker("Specialty", selection: $selectedSpecialty) {
                                Text("All").tag("All")
                                Text("Cardiology").tag("Cardiology")
                                Text("Oncology").tag("Oncology")
                                Text("Neurology").tag("Neurology")
                            }
                            .pickerStyle(MenuPickerStyle())
                            .font(.system(size: 12))
                        }
                        .padding(.horizontal, 4)
                    }
                    .padding(.horizontal)
                    .padding(.top, 12)
                    
                    // Directory List
                    if filteredDoctors.isEmpty {
                        VStack(spacing: 12) {
                            Image(systemName: "person.crop.circle.badge.exclamationmark")
                                .font(.system(size: 48))
                                .foregroundColor(textMutedColor.opacity(0.6))
                            Text("No HCP Profiles Found")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(textColor)
                            Text("No profiles match your filters or hierarchy bounds.")
                                .font(.system(size: 12))
                                .foregroundColor(textMutedColor)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 32)
                        }
                        .frame(maxHeight: .infinity)
                    } else {
                        List {
                            ForEach(filteredDoctors) { doc in
                                VStack(alignment: .leading, spacing: 8) {
                                    HStack {
                                        Text(doc.name)
                                            .font(.system(size: 16, weight: .bold))
                                            .foregroundColor(textColor)
                                        Spacer()
                                        Text(doc.specialty)
                                            .font(.system(size: 11, weight: .bold))
                                            .foregroundColor(.white)
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 3)
                                            .background(Color.pharmaSecondary)
                                            .cornerRadius(6)
                                    }
                                    
                                    VStack(alignment: .leading, spacing: 4) {
                                        HStack(spacing: 6) {
                                            Image(systemName: "envelope.fill")
                                                .foregroundColor(textMutedColor.opacity(0.8))
                                                .font(.system(size: 11))
                                            Text(doc.email)
                                                .font(.system(size: 12))
                                                .foregroundColor(textColor.opacity(0.8))
                                        }
                                        HStack(spacing: 6) {
                                            Image(systemName: "phone.fill")
                                                .foregroundColor(textMutedColor.opacity(0.8))
                                                .font(.system(size: 11))
                                            Text(doc.phone)
                                                .font(.system(size: 12))
                                                .foregroundColor(textColor.opacity(0.8))
                                        }
                                    }
                                    
                                    Divider().background(cardBorderColor.opacity(0.6))
                                    
                                    HStack {
                                        Text("Rep: \(doc.representative)")
                                            .font(.system(size: 11, weight: .medium))
                                            .foregroundColor(textMutedColor)
                                        Spacer()
                                        Text("Area: \(doc.area)")
                                            .font(.system(size: 11, weight: .medium))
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
            .navigationTitle("Doctors Directory")
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarItems(
                trailing: Button(action: { showingAddDoctor = true }) {
                    Image(systemName: "plus.circle.fill")
                        .foregroundColor(.pharmaPrimary)
                        .font(.system(size: 20))
                }
            )
            .sheet(isPresented: $showingAddDoctor) {
                AddDoctorView()
            }
        }
    }
    
    private var filteredDoctors: [Doctor] {
        var docs = viewModel.doctors
        
        if selectedSpecialty != "All" {
            docs = docs.filter { $0.specialty == selectedSpecialty }
        }
        
        if !searchQuery.isEmpty {
            docs = docs.filter {
                $0.name.localizedCaseInsensitiveContains(searchQuery) ||
                $0.area.localizedCaseInsensitiveContains(searchQuery) ||
                $0.specialty.localizedCaseInsensitiveContains(searchQuery)
            }
        }
        
        return docs
    }
}

// MARK: - Add Doctor Form
struct AddDoctorView: View {
    @Environment(\.presentationMode) var presentationMode
    @State private var name = ""
    @State private var specialty = ""
    @State private var email = ""
    @State private var phone = ""
    @State private var representative = ""
    @State private var area = ""
    @State private var classification = "Class A"
    @State private var priority = "Medium"
    @State private var tags = ""
    
    @State private var errorText: String? = nil
    
    @Environment(\.colorScheme) var colorScheme
    private var isDark: Bool { colorScheme == .dark }
    
    private var inputBg: Color {
        isDark ? Color.pharmaSurfaceContainerDark : Color.white
    }
    
    private var borderCol: Color {
        isDark ? Color.white.opacity(0.1) : Color.pharmaOutlineVariant.opacity(0.3)
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                (isDark ? Color.pharmaBackgroundDark : Color.pharmaBackground)
                    .ignoresSafeArea()
                
                Form {
                    Section(header: Text("HCP IDENTIFICATION").font(.system(size: 11, weight: .bold))) {
                        TextField("Full Name", text: $name)
                        TextField("Specialty (e.g. Cardiology)", text: $specialty)
                    }
                    
                    Section(header: Text("CONTACT CREDENTIALS").font(.system(size: 11, weight: .bold))) {
                        TextField("Email Address", text: $email)
                            .keyboardType(.emailAddress)
                        TextField("Phone Number", text: $phone)
                            .keyboardType(.phonePad)
                    }
                    
                    Section(header: Text("TERRITORY DETAILS").font(.system(size: 11, weight: .bold))) {
                        TextField("Representative (Leave empty for default)", text: $representative)
                        TextField("Operational Area", text: $area)
                    }
                    
                    if let err = errorText {
                        Section {
                            Text(err)
                                .foregroundColor(.pharmaError)
                                .font(.system(size: 13, weight: .semibold))
                        }
                    }
                    
                    Section {
                        Button(action: saveDoctor) {
                            Text("Register HCP Profile")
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
            .navigationTitle("Register HCP")
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarItems(
                leading: Button("Cancel") { presentationMode.wrappedValue.dismiss() }
                    .foregroundColor(.pharmaPrimary)
            )
        }
    }
    
    private func saveDoctor() {
        guard !name.isEmpty, !specialty.isEmpty, !email.isEmpty else {
            errorText = "Please fill in Name, Specialty and Email."
            return
        }
        
        guard let currentUser = PharmaRepository.shared.currentUser else { return }
        
        let newId = Int(Date().timeIntervalSince1970)
        let doctor = Doctor(
            id: newId,
            name: name,
            specialty: specialty,
            email: email,
            phone: phone,
            representative: representative.isEmpty ? currentUser.teamLeaderUsername : representative,
            area: area,
            classification: classification,
            priority: priority,
            tags: tags,
            productsListString: "",
            userId: currentUser.uid,
            teamLeaderId: currentUser.teamLeaderId,
            teamLeaderUsername: currentUser.teamLeaderUsername,
            createdBy: currentUser.email,
            createdDate: Int64(Date().timeIntervalSince1970 * 1000),
            lastModifiedDate: Int64(Date().timeIntervalSince1970 * 1000),
            syncStatus: "SYNCED"
        )
        
        // Save to SQLite
        LocalDatabase.shared.insertDoctor(doctor)
        
        presentationMode.wrappedValue.dismiss()
    }
}
