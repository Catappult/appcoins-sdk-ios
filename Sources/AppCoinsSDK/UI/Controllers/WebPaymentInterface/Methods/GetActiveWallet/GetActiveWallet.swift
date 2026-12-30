//
//  GetActiveWallet.swift
//
//
//  Created by Tiago Teodoro on 30/11/2026.
//

import Foundation
@_implementationOnly import WebKit

// Hands the web checkout the wallet stored on this device, so a user who is already logged in
// (in the checkout before, or in the Aptoide store, which writes the same keychain entries)
// opens the checkout logged in.
//
// The checkout asks with postMessage({ method: "getActiveWallet", params: {} }) and gets the
// answer in window.onIOSActiveWallet(wallet), where wallet has the same shape the checkout sends
// in setActiveWallet, or null when there is none.
internal class GetActiveWallet {

    internal static let shared = GetActiveWallet()

    /// Hosts the checkout URL was redirected to when it loaded (wallet.dev.appcoins.io redirects
    /// to wallet.dev.aptoide.com), so the page the checkout lands on also gets the wallet.
    private var redirectedCheckoutHosts: Set<String> = []

    private init() {}

    /// Called when the SDK starts loading the checkout, before any redirect.
    internal func checkoutWillLoad() {
        redirectedCheckoutHosts = []
    }

    /// Called when the server redirects the SDK's own checkout load, with the URL it was sent to.
    internal func checkoutDidRedirect(to url: URL?) {
        guard url?.scheme?.lowercased() == "https", let host = url?.host?.lowercased() else { return }
        if redirectedCheckoutHosts.insert(host).inserted {
            Utils.log("Checkout redirected to \(host) at GetActiveWallet.swift:checkoutDidRedirect")
        }
    }

    internal func handle(frame: WKFrameInfo, webView: WKWebView?) {
        // Only the checkout itself gets the wallet, never a payment page or an embedded frame.
        guard let webView = webView, frame.isMainFrame,
              GetActiveWallet.isCheckoutOrigin(scheme: frame.securityOrigin.protocol, host: frame.securityOrigin.host,
                                                redirectedHosts: redirectedCheckoutHosts) else {
            Utils.log("Refused getActiveWallet from \(frame.securityOrigin.host)", level: .error)
            return
        }

        WalletUseCases.shared.getWallet { result in
            var body: ActiveWalletBody? = nil
            if case .success(let wallet) = result {
                body = ActiveWalletBody(wallet: wallet)
            }
            DispatchQueue.main.async { self.reply(body, to: webView) }
        }
    }

    /// The checkout's own host, or a host its load was redirected to, over the checkout's scheme.
    internal static func isCheckoutOrigin(scheme: String?, host: String?, redirectedHosts: Set<String> = []) -> Bool {
        guard let checkout = URL(string: BuildConfiguration.webCheckoutURL),
              let checkoutHost = checkout.host?.lowercased(), let host = host?.lowercased(),
              scheme?.lowercased() == checkout.scheme?.lowercased() else { return false }
        return host == checkoutHost || redirectedHosts.contains(host)
    }

    internal static func javaScript(for body: ActiveWalletBody?) -> String? {
        guard let body = body else { return "window.onIOSActiveWallet(null)" }
        guard let data = try? JSONEncoder().encode(body), let json = String(data: data, encoding: .utf8) else { return nil }
        return "window.onIOSActiveWallet(\(json))"
    }

    private func reply(_ body: ActiveWalletBody?, to webView: WKWebView) {
        // The page may have navigated away while the wallet was loading.
        guard GetActiveWallet.isCheckoutOrigin(scheme: webView.url?.scheme, host: webView.url?.host,
                                               redirectedHosts: redirectedCheckoutHosts),
              let script = GetActiveWallet.javaScript(for: body) else { return }

        // The checkout's callback is async and returns a Promise, which WebKit can't hand back, so
        // the script ends with undefined to avoid a false "unsupported type" error.
        webView.evaluateJavaScript("\(script); undefined") { _, error in
            if let error = error {
                Utils.log("Error sending active wallet to WebView: \(error.localizedDescription)", level: .error)
            } else {
                Utils.log("Sent active wallet to WebView (Type: \(body?.type ?? "none"))")
            }
        }
    }
}
