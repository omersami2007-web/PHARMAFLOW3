import SwiftUI

public struct LoginView: View {
    @StateObject private var viewModel = LoginViewModel()
    public let onLoginSuccess: () -> Void
    
    @State private var companyCode = ""
    @State private var isPasswordVisible = false
    @State private var rememberDevice = false
    
    @Environment(\.colorScheme) var colorScheme
    
    public init(onLoginSuccess: @escaping () -> Void) {
        self.onLoginSuccess = onLoginSuccess
    }
    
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
    
    public var body: some View {
        ZStack {
            // Background
            (isDark ? Color.pharmaBackgroundDark : Color.pharmaBackground)
                .ignoresSafeArea()
            
            // Atmospheric Background Glow
            GeometryReader { geo in
                ZStack {
                    Circle()
                        .fill(isDark ? Color.pharmaSecondary.opacity(0.1) : Color.pharmaSecondaryContainer.opacity(0.4))
                        .frame(width: 300, height: 300)
                        .blur(radius: 80)
                        .position(x: 50, y: 50)
                    
                    Circle()
                        .fill(isDark ? Color.pharmaPrimary.opacity(0.05) : Color.pharmaPrimaryContainer.opacity(0.2))
                        .frame(width: 240, height: 240)
                        .blur(radius: 70)
                        .position(x: geo.size.width - 50, y: geo.size.height - 50)
                }
            }
            .ignoresSafeArea()
            
            ScrollView {
                VStack(spacing: 24) {
                    Spacer()
                        .frame(height: 32)
                    
                    // Brand Header
                    VStack(spacing: 12) {
                        Image(systemName: "cross.case.fill")
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(width: 48, height: 48)
                            .foregroundColor(.pharmaPrimary)
                        
                        Text("PharmaFlow Enterprise")
                            .font(.system(size: 24, weight: .bold))
                            .foregroundColor(.pharmaPrimary)
                        
                        Text("Clinical Supply Chain Management System")
                            .font(.system(size: 14))
                            .foregroundColor(textMutedColor)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 16)
                    }
                    
                    // Login Card (glass-panel)
                    VStack(alignment: .leading, spacing: 20) {
                        // Company Code (Optional)
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text("COMPANY CODE")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(textMutedColor)
                                Spacer()
                                Text("Optional")
                                    .font(.system(size: 11, weight: .regular))
                                    .foregroundColor(textMutedColor.opacity(0.6))
                            }
                            
                            HStack {
                                Image(systemName: "building.2.fill")
                                    .foregroundColor(textMutedColor)
                                    .padding(.leading, 12)
                                
                                TextField("e.g. PH-012", text: $companyCode)
                                    .font(.system(size: 14))
                                    .foregroundColor(textColor)
                                    .padding(.vertical, 12)
                                    .padding(.trailing, 12)
                                    .autocapitalization(.allCharacters)
                                    .disableAutocorrection(true)
                            }
                            .frame(height: 52)
                            .background(cardBg)
                            .cornerRadius(8)
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(cardBorderColor, lineWidth: 1)
                            )
                        }
                        
                        // Email / Username
                        VStack(alignment: .leading, spacing: 6) {
                            Text("EMAIL OR USERNAME")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(textMutedColor)
                            
                            HStack {
                                Image(systemName: "person.fill")
                                    .foregroundColor(textMutedColor)
                                    .padding(.leading, 12)
                                
                                TextField("name@pharmaflow.com", text: $viewModel.email)
                                    .font(.system(size: 14))
                                    .foregroundColor(textColor)
                                    .padding(.vertical, 12)
                                    .padding(.trailing, 12)
                                    .autocapitalization(.none)
                                    .disableAutocorrection(true)
                            }
                            .frame(height: 52)
                            .background(cardBg)
                            .cornerRadius(8)
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(cardBorderColor, lineWidth: 1)
                            )
                        }
                        
                        // Password
                        VStack(alignment: .leading, spacing: 6) {
                            Text("PASSWORD")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(textMutedColor)
                            
                            HStack {
                                Image(systemName: "lock.fill")
                                    .foregroundColor(textMutedColor)
                                    .padding(.leading, 12)
                                
                                if isPasswordVisible {
                                    TextField("••••••••", text: $viewModel.password)
                                        .font(.system(size: 14))
                                        .foregroundColor(textColor)
                                        .padding(.vertical, 12)
                                } else {
                                    SecureField("••••••••", text: $viewModel.password)
                                        .font(.system(size: 14))
                                        .foregroundColor(textColor)
                                        .padding(.vertical, 12)
                                }
                                
                                Button(action: { isPasswordVisible.toggle() }) {
                                    Image(systemName: isPasswordVisible ? "eye.slash.fill" : "eye.fill")
                                        .foregroundColor(textMutedColor)
                                        .padding(.trailing, 12)
                                }
                            }
                            .frame(height: 52)
                            .background(cardBg)
                            .cornerRadius(8)
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(cardBorderColor, lineWidth: 1)
                            )
                        }
                        
                        // Remember Me & Offline auth Indicator
                        HStack {
                            Button(action: { rememberDevice.toggle() }) {
                                HStack(spacing: 8) {
                                    Image(systemName: rememberDevice ? "checkmark.square.fill" : "square")
                                        .foregroundColor(rememberDevice ? .pharmaPrimary : textMutedColor)
                                        .font(.system(size: 18))
                                    Text("Remember me")
                                        .font(.system(size: 14))
                                        .foregroundColor(textColor)
                                }
                            }
                            
                            Spacer()
                            
                            // Offline pill
                            HStack(spacing: 6) {
                                Circle()
                                    .fill(Color.pharmaSecondary)
                                    .frame(width: 6, height: 6)
                                Text("OFFLINE AUTH READY")
                                    .font(.system(size: 8, weight: .bold))
                                    .foregroundColor(.pharmaSecondary)
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(isDark ? Color.pharmaSecondary.opacity(0.2) : Color.pharmaSecondaryContainer.opacity(0.3))
                            .cornerRadius(100)
                        }
                        
                        // Error message
                        if let err = viewModel.errorMessage {
                            HStack(spacing: 8) {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .foregroundColor(.pharmaError)
                                Text(err)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundColor(.pharmaError)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .padding(12)
                            .background(Color.pharmaError.opacity(0.1))
                            .cornerRadius(8)
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(Color.pharmaError, lineWidth: 1)
                            )
                        }
                        
                        // Action Button
                        Button(action: {
                            viewModel.performLogin(onSuccess: onLoginSuccess)
                        }) {
                            HStack(spacing: 8) {
                                if viewModel.isLoading {
                                    ProgressView()
                                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                } else {
                                    Text("Login")
                                        .font(.system(size: 16, weight: .bold))
                                    Image(systemName: "arrow.right.circle.fill")
                                        .font(.system(size: 16))
                                }
                            }
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(Color.pharmaPrimary)
                            .cornerRadius(8)
                        }
                        .disabled(viewModel.isLoading)
                    }
                    .padding(24)
                    .background(cardBg)
                    .cornerRadius(12)
                    .shadow(color: Color.black.opacity(isDark ? 0 : 0.04), radius: 8, x: 0, y: 4)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(cardBorderColor, lineWidth: 1)
                    )
                    .padding(.horizontal, 16)
                    
                    // Forgot Credentials button
                    Button(action: { /* Forgot credentials action */ }) {
                        Text("Forgot password or company code?")
                            .font(.system(size: 14, weight: .regular))
                            .foregroundColor(.pharmaPrimary)
                    }
                    .padding(.vertical, 8)
                    
                    Spacer()
                    
                    // Footer Meta
                    HStack {
                        HStack(spacing: 6) {
                            Image(systemName: "checkmark.shield.fill")
                                .foregroundColor(textMutedColor.opacity(0.6))
                                .font(.system(size: 12))
                            Text("Secure Enterprise Gateway")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(textMutedColor.opacity(0.6))
                        }
                        Spacer()
                        Text("VERSION 4.2.0-STABLE")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(textMutedColor.opacity(0.6))
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 16)
                }
            }
        }
    }
}
