//
//  HandleAuthenticationRedirect.swift
//
//
//  Created by aptoide on 07/04/2025.
//

import SwiftUI
@_implementationOnly import AuthenticationServices

internal class HandleAuthenticationRedirect: NSObject {

    internal static let shared = HandleAuthenticationRedirect()

    /// Host apps whose Apple login must use native Sign in with Apple. Webservices exchanges Apple
    /// codes for these domains as native app codes, so a code from the web flow is rejected.
    private static let nativeAppleSignInBundleIDs: Set<String> = ["com.aptoide.ios.store"]

    /// Path of the Apple login started by the payment page.
    private static let appleLoginPath = "/auth/user/login/social/apple"

    /// Keeps the native Apple request alive until it finishes.
    private var appleAuthorizationController: ASAuthorizationController?

    private override init() {}

    internal func handle(body: HandleAuthenticationRedirectBody) {
        guard let authenticationURL = URL(string: body.URL) else {
            Utils.log("Invalid URL at HandleAuthenticationRedirect.swift:handle")
            return
        }

        if shouldUseNativeAppleSignIn(for: authenticationURL) {
            startNativeAppleSignIn()
            return
        }

        // Initialize ASWebAuthenticationSession
        var authSession = ASWebAuthenticationSession(url: authenticationURL, callbackURLScheme: "\(Bundle.main.bundleIdentifier).iap") { callbackURL, error in

            if let error = error {
                Utils.log("Error on handleAuthenticationRedirect: \(error.localizedDescription)", level: .error)
                return
            }
            guard let callbackURL = callbackURL else {
                Utils.log("Invalid callback URL at HandleAuthenticationRedirect.swift:handle")
                return
            }

            PurchaseViewModel.shared.handleWebViewDeeplink(deeplink: callbackURL.absoluteString)
            return
        }

        // Start the session
        authSession.presentationContextProvider = self
        authSession.start()
    }

    private func shouldUseNativeAppleSignIn(for url: URL) -> Bool {
        guard let bundleID = Bundle.main.bundleIdentifier,
              HandleAuthenticationRedirect.nativeAppleSignInBundleIDs.contains(bundleID) else { return false }
        return url.path.hasSuffix(HandleAuthenticationRedirect.appleLoginPath)
    }

    private func startNativeAppleSignIn() {
        Utils.log("Starting native Sign in with Apple at HandleAuthenticationRedirect.swift:startNativeAppleSignIn")

        let request = ASAuthorizationAppleIDProvider().createRequest()
        request.requestedScopes = [.fullName, .email]

        let controller = ASAuthorizationController(authorizationRequests: [request])
        controller.delegate = self
        controller.presentationContextProvider = self
        appleAuthorizationController = controller
        controller.performRequests()
    }

    /// Builds the same deeplink the web flow ends with, so the payment page handles both alike.
    private func appleLoginDeeplink(code: String, credential: ASAuthorizationAppleIDCredential) -> String {
        var deeplink = "\(Bundle.main.bundleIdentifier ?? "").iap://wallet.appcoins.io/auth/apple?code=\(percentEncoded(code))"

        // Apple only shares the name and email on the first sign-in, in the same shape the web flow uses.
        var user: [String: Any] = [:]
        if let email = credential.email { user["email"] = email }
        var name: [String: String] = [:]
        if let firstName = credential.fullName?.givenName { name["firstName"] = firstName }
        if let lastName = credential.fullName?.familyName { name["lastName"] = lastName }
        if !name.isEmpty { user["name"] = name }

        if !user.isEmpty,
           let userData = try? JSONSerialization.data(withJSONObject: user, options: [.sortedKeys]),
           let userJSON = String(data: userData, encoding: .utf8) {
            deeplink += "&user=\(percentEncoded(userJSON))"
        }
        return deeplink
    }

    /// Encodes everything but unreserved characters, so the value is also safe inside the JavaScript string.
    private func percentEncoded(_ value: String) -> String {
        var allowed = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789")
        allowed.insert(charactersIn: "-._~")
        return value.addingPercentEncoding(withAllowedCharacters: allowed) ?? value
    }
}

// Native Sign in with Apple result
extension HandleAuthenticationRedirect: ASAuthorizationControllerDelegate {
    internal func authorizationController(controller: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization) {
        appleAuthorizationController = nil

        guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential,
              let codeData = credential.authorizationCode,
              let code = String(data: codeData, encoding: .utf8) else {
            Utils.log("Native Sign in with Apple returned no authorization code at HandleAuthenticationRedirect.swift", level: .error)
            return
        }

        Utils.log("Native Sign in with Apple succeeded at HandleAuthenticationRedirect.swift")
        PurchaseViewModel.shared.handleWebViewDeeplink(deeplink: appleLoginDeeplink(code: code, credential: credential))
    }

    internal func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: Error) {
        appleAuthorizationController = nil
        Utils.log("Error on native Sign in with Apple: \(error.localizedDescription)", level: .error)
    }
}

// Conform to ASWebAuthenticationPresentationContextProviding
extension HandleAuthenticationRedirect: ASWebAuthenticationPresentationContextProviding {
    internal func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        return UIApplication.shared.windows.first(where: { $0.isKeyWindow }) ?? ASPresentationAnchor()
    }
}

// Conform to ASAuthorizationControllerPresentationContextProviding
extension HandleAuthenticationRedirect: ASAuthorizationControllerPresentationContextProviding {
    internal func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
        return UIApplication.shared.windows.first(where: { $0.isKeyWindow }) ?? ASPresentationAnchor()
    }
}
