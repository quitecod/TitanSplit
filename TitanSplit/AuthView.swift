import SwiftUI

struct AuthView: View {
    @Environment(WorkoutStore.self) private var store

    @State private var isSignUpMode = true
    @State private var fullName = ""
    @State private var email = ""
    @State private var password = ""
    @State private var ageText = ""
    @State private var bodyWeightText = ""
    @State private var heightCmText = ""
    @State private var experienceLevel: ExperienceLevel = .intermediate

    @State private var isLoading = false
    @State private var errorMessage: String?

    var body: some View {
        ScrollView {
            VStack(spacing: 22) {
                // Brand Header
                VStack(spacing: 10) {
                    Image(systemName: "flame.fill")
                        .font(.system(size: 46))
                        .foregroundStyle(.white)
                        .frame(width: 82, height: 82)
                        .background(
                            LinearGradient(
                                colors: [.orange, .red],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            in: RoundedRectangle(cornerRadius: 22, style: .continuous)
                        )
                        .shadow(color: .orange.opacity(0.35), radius: 14, y: 6)

                    Text("TitanSplit")
                        .font(.largeTitle.bold())

                    Text(
                        isSignUpMode
                            ? "Create your account to sync splits, PRs & history across devices."
                            : "Sign in with your Gmail to restore your workouts on this phone."
                    )
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 12)
                }
                .padding(.top, 24)

                // Sign Up / Sign In Segmented Switch
                Picker("Auth Mode", selection: $isSignUpMode) {
                    Text("Create Account").tag(true)
                    Text("Sign In").tag(false)
                }
                .pickerStyle(.segmented)

                // Google (Gmail) OAuth Button
                #if os(iOS)
                Button {
                    Task { await handleGoogleSignIn() }
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "g.circle.fill")
                            .font(.title3)
                        Text("Continue with Google (Gmail)")
                            .font(.subheadline.bold())
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(.background, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(Color.secondary.opacity(0.28), lineWidth: 1.2)
                    )
                }
                .buttonStyle(.plain)
                .disabled(isLoading)
                #endif

                HStack(spacing: 10) {
                    Rectangle().fill(Color.secondary.opacity(0.2)).frame(height: 1)
                    Text("or use Gmail & password")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Rectangle().fill(Color.secondary.opacity(0.2)).frame(height: 1)
                }

                // Form Fields
                VStack(spacing: 12) {
                    if isSignUpMode {
                        inputField(icon: "person.fill", placeholder: "Full Name", text: $fullName)
                    }

                    inputField(icon: "envelope.fill", placeholder: "Gmail Address (e.g. you@gmail.com)", text: $email, isEmail: true)

                    HStack(spacing: 10) {
                        Image(systemName: "lock.fill")
                            .foregroundStyle(.secondary)
                            .frame(width: 20)
                        SecureField("Password (min 6 chars)", text: $password)
                            .textFieldStyle(.plain)
                    }
                    .padding(14)
                    .background(Color.secondary.opacity(0.09), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                    if isSignUpMode {
                        // Optional Fresh-Install Fitness Profile Inputs
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Quick Profile (Optional)")
                                .font(.caption.bold())
                                .foregroundStyle(.secondary)
                                .padding(.top, 4)

                            HStack(spacing: 10) {
                                compactNumberField(placeholder: "Age", text: $ageText)
                                compactNumberField(placeholder: "Weight (kg)", text: $bodyWeightText, decimal: true)
                                compactNumberField(placeholder: "Height (cm)", text: $heightCmText, decimal: true)
                            }

                            Picker("Experience", selection: $experienceLevel) {
                                ForEach(ExperienceLevel.allCases) { level in
                                    Text(level.title).tag(level)
                                }
                            }
                            .pickerStyle(.segmented)
                        }
                    }
                }

                if let errorMessage {
                    Text(errorMessage)
                        .font(.caption)
                        .foregroundStyle(.red)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                // Primary Submit Button
                Button {
                    Task { await handleEmailAuth() }
                } label: {
                    HStack {
                        if isLoading {
                            ProgressView()
                                .tint(.white)
                        }
                        Text(isSignUpMode ? "Create Account & Continue" : "Sign In & Restore Data")
                            .font(.headline)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 15)
                    .background(Color.orange, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .foregroundStyle(.white)
                }
                .buttonStyle(.plain)
                .disabled(isLoading)

                // Sync Mode Badge
                HStack(spacing: 6) {
                    Image(systemName: CloudConfig.isConfigured ? "icloud.fill" : "internaldrive.fill")
                        .font(.caption2)
                    Text(
                        CloudConfig.isConfigured
                            ? "Cloud Database Sync Enabled"
                            : "Local Account Vault Mode (add Supabase keys in CloudConfig.swift for cross-phone sync)"
                    )
                    .font(.caption2)
                }
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

                // Guest Option
                Button("Continue Offline Without Account") {
                    store.continueAsGuest()
                }
                .font(.caption.bold())
                .foregroundStyle(.secondary)
                .padding(.bottom, 24)
            }
            .padding(.horizontal, 20)
        }
    }

    private func inputField(icon: String, placeholder: String, text: Binding<String>, isEmail: Bool = false) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .foregroundStyle(.secondary)
                .frame(width: 20)
            TextField(placeholder, text: text)
                .textFieldStyle(.plain)
                #if os(iOS)
                .textInputAutocapitalization(isEmail ? .never : .words)
                .keyboardType(isEmail ? .emailAddress : .default)
                .autocorrectionDisabled(isEmail)
                #endif
        }
        .padding(14)
        .background(Color.secondary.opacity(0.09), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private func compactNumberField(placeholder: String, text: Binding<String>, decimal: Bool = false) -> some View {
        TextField(placeholder, text: text)
            .textFieldStyle(.plain)
            .multilineTextAlignment(.center)
            .padding(.vertical, 10)
            .padding(.horizontal, 8)
            .background(Color.secondary.opacity(0.09), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            #if os(iOS)
            .keyboardType(decimal ? .decimalPad : .numberPad)
            #endif
    }

    private func handleEmailAuth() async {
        errorMessage = nil
        isLoading = true
        defer { isLoading = false }

        do {
            if isSignUpMode {
                try await store.signUp(
                    email: email,
                    password: password,
                    fullName: fullName,
                    age: Int(ageText.trimmingCharacters(in: .whitespaces)),
                    bodyWeight: Double(bodyWeightText.trimmingCharacters(in: .whitespaces)),
                    heightCm: Double(heightCmText.trimmingCharacters(in: .whitespaces)),
                    experienceLevel: experienceLevel
                )
            } else {
                try await store.signIn(email: email, password: password)
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    #if os(iOS)
    private func handleGoogleSignIn() async {
        errorMessage = nil
        isLoading = true
        defer { isLoading = false }

        do {
            try await store.signInWithGoogle()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    #endif
}
