import SwiftUI
import AuthenticationServices
import CryptoKit
import UIKit

struct ContentView: View {
    @Environment(AuthManager.self) private var auth

    @State private var phone = "+48"
    @State private var otpCode = ""

    @State private var errorMessage: String?
    @State private var infoMessage: String?
    @State private var isSubmitting = false
    @State private var didSendPhoneCode = false

    @State private var currentNonce: String?

    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.96, green: 0.96, blue: 0.96)
                    .ignoresSafeArea()

                VStack(spacing: 0) {
                    Spacer(minLength: 90)

                    titleSection
                        .padding(.bottom, 28)

                    phoneSection

                    if didSendPhoneCode {
                        otpSection
                            .padding(.top, 14)
                    }

                    continueButton
                        .padding(.top, 24)

                    messageSection
                        .padding(.top, 14)
                        .padding(.horizontal, 28)

                    Spacer()

                    socialSection

                    legalSection
                        .padding(.top, 18)

                    Spacer(minLength: 36)
                }
                .padding(.horizontal, 32)
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private var titleSection: some View {
        VStack(spacing: 14) {
            Text("Zaloguj się do\nswojego profilu")
                .font(.custom("Unbounded", size: 24))
                .fontWeight(.bold)
                .multilineTextAlignment(.center)
                .foregroundStyle(.black)

            Text(didSendPhoneCode ? "Wpisz kod z SMS" : "Wpisz numer telefonu")
                .font(.custom("Unbounded", size: didSendPhoneCode ? 13 : 16))
                .fontWeight(.medium)
                .foregroundStyle(.black)
                .multilineTextAlignment(.center)
        }
    }

    private var phoneSection: some View {
        VStack(spacing: 12) {
            TextField("", text: $phone)
                .font(.custom("Unbounded", size: 14))
                .foregroundStyle(.black)
                .keyboardType(.phonePad)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .padding(.horizontal, 18)
                .frame(height: 48)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color(red: 0.93, green: 0.93, blue: 0.93))
                )
        }
    }

    private var otpSection: some View {
        VStack(spacing: 12) {
            TextField("", text: $otpCode, prompt: Text("Kod SMS").foregroundColor(.gray))
                .font(.custom("Unbounded", size: 14))
                .foregroundStyle(.black)
                .keyboardType(.numberPad)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .padding(.horizontal, 18)
                .frame(height: 48)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color(red: 0.93, green: 0.93, blue: 0.93))
                )
        }
    }

    private var continueButton: some View {
        Button {
            Task {
                if didSendPhoneCode {
                    await verifyPhoneCode()
                } else {
                    await sendPhoneCode()
                }
            }
        } label: {
            ZStack {
                Capsule()
                    .fill(Color(red: 1.0, green: 0.23, blue: 0.29))
                    .frame(height: 46)

                if isSubmitting {
                    ProgressView()
                        .tint(.white)
                } else {
                    Text(didSendPhoneCode ? "Potwierdź" : "Kontynuować")
                        .font(.custom("Unbounded", size: 13))
                        .fontWeight(.medium)
                        .foregroundStyle(.white)
                }
            }
        }
        .buttonStyle(.plain)
        .frame(maxWidth: 210)
        .disabled(isSubmitting || isPrimaryButtonDisabled)
        .opacity(isSubmitting || isPrimaryButtonDisabled ? 0.55 : 1)
    }

    private var socialSection: some View {
        VStack(spacing: 22) {
            HStack(spacing: 10) {
                Rectangle()
                    .fill(Color.gray.opacity(0.55))
                    .frame(height: 0.7)

                Text("Lub")
                    .font(.custom("Unbounded", size: 10))
                    .foregroundStyle(.gray)

                Rectangle()
                    .fill(Color.gray.opacity(0.55))
                    .frame(height: 0.7)
            }

            Button {
                startSignInWithAppleFlow()
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "applelogo")
                        .font(.system(size: 18, weight: .medium))

                    Text("Kontynuuj z Apple")
                        .font(.custom("Unbounded", size: 13))
                        .fontWeight(.medium)
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 48)
                .background(Color.black)
                .clipShape(Capsule())
            }
            .buttonStyle(.plain)
            .disabled(isSubmitting)
        }
    }

    private var legalSection: some View {
        Text(termsText)
            .font(.custom("Unbounded", size: 9))
            .foregroundStyle(.black.opacity(0.5))
            .multilineTextAlignment(.center)
            .lineSpacing(1)
            .tint(.black)
            .padding(.horizontal, 26)
    }

    private var termsText: AttributedString {
        var text = AttributedString("Kontynuując, automatycznie akceptujesz następujące dokumenty: Regulamin i Polityka prywatności")

        if let regulaminRange = text.range(of: "Regulamin") {
            text[regulaminRange].link = URL(string: "https://senpaysushi.pl/Terms")
            text[regulaminRange].underlineStyle = .single
            text[regulaminRange].foregroundColor = .black
        }

        if let privacyRange = text.range(of: "Polityka prywatności") {
            text[privacyRange].link = URL(string: "https://senpaysushi.pl/PrivacyPolicy")
            text[privacyRange].underlineStyle = .single
            text[privacyRange].foregroundColor = .black
        }

        return text
    }

    @ViewBuilder
    private var messageSection: some View {
        VStack(spacing: 8) {
            if let errorMessage {
                Text(errorMessage)
                    .font(.custom("Unbounded", size: 10))
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
            }

            if let infoMessage {
                Text(infoMessage)
                    .font(.custom("Unbounded", size: 10))
                    .foregroundStyle(.green)
                    .multilineTextAlignment(.center)
            }
        }
    }

    private var cleanedPhone: String {
        phone
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: " ", with: "")
    }

    private var isPrimaryButtonDisabled: Bool {
        if didSendPhoneCode {
            return cleanedPhone.isEmpty || otpCode.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        } else {
            return cleanedPhone.isEmpty || cleanedPhone == "+48"
        }
    }

    private func sendPhoneCode() async {
        errorMessage = nil
        infoMessage = nil
        isSubmitting = true
        defer { isSubmitting = false }

        do {
            try await auth.sendPhoneCode(phone: cleanedPhone)
            didSendPhoneCode = true
            infoMessage = "Wysłaliśmy kod SMS"
        } catch {
            errorMessage = "Nie udało się wysłać kodu SMS"
            print("Send SMS code error:", error)
        }
    }

    private func verifyPhoneCode() async {
        errorMessage = nil
        infoMessage = nil
        isSubmitting = true
        defer { isSubmitting = false }

        do {
            try await auth.verifyPhoneCode(
                phone: cleanedPhone,
                code: otpCode.trimmingCharacters(in: .whitespacesAndNewlines)
            )
            infoMessage = "Numer został potwierdzony"
        } catch {
            errorMessage = "Nie udało się potwierdzić kodu"
            print("Verify SMS code error:", error)
        }
    }

    private func startSignInWithAppleFlow() {
        let nonce = randomNonceString()
        currentNonce = nonce

        let request = ASAuthorizationAppleIDProvider().createRequest()
        request.requestedScopes = [.fullName, .email]
        request.nonce = sha256(nonce)

        let controller = ASAuthorizationController(authorizationRequests: [request])
        let coordinator = AppleSignInCoordinator { result in
            handleAppleCompletion(result)
        }

        controller.delegate = coordinator
        controller.presentationContextProvider = coordinator
        coordinator.performRequests(controller: controller)

        AppleSignInCoordinator.shared = coordinator
    }

    private func handleAppleCompletion(_ result: Result<ASAuthorization, Error>) {
        errorMessage = nil
        infoMessage = nil

        switch result {
        case .success(let authorization):
            guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential else {
                errorMessage = "Nie udało się odczytać danych logowania Apple"
                return
            }

            guard let nonce = currentNonce else {
                errorMessage = "Brak nonce dla logowania Apple"
                return
            }

            guard
                let tokenData = credential.identityToken,
                let idToken = String(data: tokenData, encoding: .utf8)
            else {
                errorMessage = "Nie udało się pobrać tokenu Apple"
                return
            }

            Task {
                await signInWithApple(idToken: idToken, nonce: nonce)
            }

        case .failure(let error):
            if let authError = error as? ASAuthorizationError, authError.code == .canceled {
                return
            }

            errorMessage = "Nie udało się zalogować przez Apple"
            print("Apple sign in error:", error.localizedDescription)
        }
    }

    private func signInWithApple(idToken: String, nonce: String) async {
        errorMessage = nil
        infoMessage = nil
        isSubmitting = true
        defer { isSubmitting = false }

        do {
            try await auth.signInWithApple(idToken: idToken, nonce: nonce)
        } catch {
            errorMessage = "Nie udało się zalogować przez Apple"
            print("Apple auth with Supabase error:", error)
        }
    }

    private func sha256(_ input: String) -> String {
        let inputData = Data(input.utf8)
        let hashedData = SHA256.hash(data: inputData)
        return hashedData.map { String(format: "%02x", $0) }.joined()
    }

    private func randomNonceString(length: Int = 32) -> String {
        precondition(length > 0)

        let charset: [Character] = Array("0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._")
        var result = ""
        var remainingLength = length

        while remainingLength > 0 {
            let randoms: [UInt8] = (0..<16).map { _ in
                UInt8.random(in: 0...255)
            }

            randoms.forEach { random in
                if remainingLength == 0 { return }

                if random < charset.count {
                    result.append(charset[Int(random)])
                    remainingLength -= 1
                }
            }
        }

        return result
    }
}

final class AppleSignInCoordinator: NSObject, ASAuthorizationControllerDelegate, ASAuthorizationControllerPresentationContextProviding {
    static var shared: AppleSignInCoordinator?

    private let completion: (Result<ASAuthorization, Error>) -> Void
    private var controller: ASAuthorizationController?

    init(completion: @escaping (Result<ASAuthorization, Error>) -> Void) {
        self.completion = completion
    }

    func performRequests(controller: ASAuthorizationController) {
        self.controller = controller
        controller.performRequests()
    }

    func authorizationController(controller: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization) {
        completion(.success(authorization))
        AppleSignInCoordinator.shared = nil
    }

    func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: Error) {
        completion(.failure(error))
        AppleSignInCoordinator.shared = nil
    }

    func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow } ?? UIWindow()
    }
}
