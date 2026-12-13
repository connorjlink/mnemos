//
//  LoginSheet.swift
//  mnemos
//
//  Created by Connor Link on 12/13/26.
//

import SwiftUI

struct LoginSheet: View {

    @Environment(\.dismiss) private var dismiss

    let onSuccess: (String, String) -> Void
    let onFailure: (String) -> Void

    @State private var email = ""
    @State private var password = ""
    
    @State private var isSubmitting = false
    @State private var errorMessage: String?

    private var canSubmit: Bool {
        !email.trimmingCharacters(in: .whitespaces).isEmpty &&
        !password.isEmpty &&
        !isSubmitting
    }

    var body: some View {
        VStack(spacing: 20) {
            VStack(spacing: 10) {

                Image(systemName: "person.crop.circle.fill")
                    .font(.system(size: 46))
                    .foregroundStyle(.secondary)
                Text("Sign In")
                    .font(.title2)
                    .fontWeight(.semibold)
                Text("Log in with your AnkiWeb account to continue.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .padding(.top, 12)

            VStack(alignment: .leading, spacing: 12) {

                VStack(alignment: .leading, spacing: 6) {
                    Text("Email")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    TextField("name@example.com", text: $email)
                        .textFieldStyle(.roundedBorder)
                        .autocorrectionDisabled()
                        .onSubmit(submit)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Password")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    SecureField("Password", text: $password)
                        .textFieldStyle(.roundedBorder)
                        .onSubmit(submit)
                }
            }

            if let errorMessage {
                HStack(alignment: .top, spacing: 8) {

                    Image(systemName: "exclamationmark.circle.fill")
                        .foregroundStyle(.red)

                    Text(errorMessage)
                        .foregroundStyle(.red)
                        .fixedSize(horizontal: false, vertical: true)

                    Spacer(minLength: 0)
                }
                .font(.caption)
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.red.opacity(0.08))
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .transition(.opacity.combined(with: .move(edge: .top)))
            }

            Button(action: submit) {

                HStack(spacing: 8) {

                    if isSubmitting {
                        ProgressView()
                            .controlSize(.small)
                    }

                    Text(isSubmitting ? "Signing In..." : "Sign In")
                        .fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity)
                .contentShape(Rectangle())
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(!canSubmit)
            .keyboardShortcut(.defaultAction)

            Spacer(minLength: 0)
        }
        .padding(28)
        .frame(width: 420, height: 390)
        .background(.background)
        .animation(.easeInOut(duration: 0.2), value: errorMessage)
        .interactiveDismissDisabled(isSubmitting)
    }

    private func submit() {

        guard canSubmit else { return }

        errorMessage = nil
        isSubmitting = true

        // TODO: replace this with AnkiWeb authentication API

        Task { @MainActor in

            // TODO: do not add fake delay with real authentication
            try? await Task.sleep(for: .seconds(1.2))
            
            let succeeded = Bool.random()

            isSubmitting = false

            if succeeded {
                onSuccess(email, password)
                dismiss()
                
            } else {
                let message = "Invalid email or password. Please try again."
                errorMessage = message
                onFailure(message)
            }
        }
    }
}

