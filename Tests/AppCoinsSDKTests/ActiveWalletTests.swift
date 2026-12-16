//
//  ActiveWalletTests.swift
//
//
//  Created by Tiago Teodoro on 30/11/2026.
//

import XCTest
@testable import AppCoinsSDK

final class ActiveWalletTests: XCTestCase {

    // MARK: - Keychain format shared with the Aptoide store

    // As the Aptoide store writes it (AppCoinsStorageWalletRaw in the store app)
    private let storeWrittenUser = #"{"type":"USER_WALLET","wallet":{"added":786000000.5,"address":"0xabc","refreshToken":"rt-1"}}"#

    func testDecodesTheUserWalletTheStoreWrites() throws {
        let raw = try JSONDecoder().decode(StorageWalletRaw.self, from: Data(storeWrittenUser.utf8))
        XCTAssertEqual(raw.type, .user)
        guard case .user(let user) = raw.wallet else { return XCTFail("not a user wallet") }
        XCTAssertEqual(user.address, "0xabc")
        XCTAssertEqual(user.refreshToken, "rt-1")
        XCTAssertEqual(user.added, Date(timeIntervalSinceReferenceDate: 786_000_000.5))
    }

    func testEncodesUserWalletsAsTheStoreReadsThem() throws {
        let raw = StorageWalletRaw.fromUser(address: "0xabc", refreshToken: "rt-1", added: Date(timeIntervalSinceReferenceDate: 786_000_000.5))
        let encoded = try JSONSerialization.jsonObject(with: JSONEncoder().encode(raw)) as? NSDictionary
        let expected = try JSONSerialization.jsonObject(with: Data(storeWrittenUser.utf8)) as? NSDictionary
        XCTAssertEqual(encoded, expected)
    }

    func testDecodesAWalletListWithGuestsAndUsers() throws {
        let list = #"[{"type":"GUEST_WALLET","wallet":{"guestUID":"g-1"}},"# + storeWrittenUser + "]"
        let raws = try JSONDecoder().decode([StorageWalletRaw].self, from: Data(list.utf8))
        XCTAssertEqual(raws.map(\.type), [.guest, .user])
    }

    // MARK: - getActiveWallet reply

    func testUserReplyHasTheShapeTheCheckoutSendsInSetActiveWallet() throws {
        let wallet = UserWallet(address: "0xabc", authToken: "at-1", refreshToken: "rt-1")
        let body = try XCTUnwrap(ActiveWalletBody(wallet: wallet))
        let decoded = try JSONDecoder().decode(SetActiveWalletBody.self, from: JSONEncoder().encode(body))
        guard case .user(let user) = decoded.wallet else { return XCTFail("not a user wallet") }
        XCTAssertEqual(decoded.type, "USER_WALLET")
        XCTAssertEqual(user.address, "0xabc")
        XCTAssertEqual(user.authToken, "at-1")
        XCTAssertEqual(user.refreshToken, "rt-1")
    }

    func testGuestReplyHasTheShapeTheCheckoutSendsInSetActiveWallet() throws {
        let wallet = GuestWallet(guestUID: "g-1", address: "0xdef", ewt: "ewt", signature: "sig")
        let body = try XCTUnwrap(ActiveWalletBody(wallet: wallet))
        let decoded = try JSONDecoder().decode(SetActiveWalletBody.self, from: JSONEncoder().encode(body))
        guard case .guest(let guest) = decoded.wallet else { return XCTFail("not a guest wallet") }
        XCTAssertEqual(decoded.type, "GUEST_WALLET")
        XCTAssertEqual(guest.guestUID, "g-1")
    }

    func testRepliesNullWithoutAWallet() {
        XCTAssertEqual(GetActiveWallet.javaScript(for: nil), "window.onIOSActiveWallet(null)")
    }

    func testReplyCallsTheCheckoutWithTheWalletJSON() throws {
        let body = ActiveWalletBody(wallet: UserWallet(address: "0xabc", authToken: "at-1", refreshToken: "rt-1"))
        let script = try XCTUnwrap(GetActiveWallet.javaScript(for: body))
        XCTAssertTrue(script.hasPrefix("window.onIOSActiveWallet({"))
        XCTAssertTrue(script.hasSuffix("})"))
        let json = String(script.dropFirst("window.onIOSActiveWallet(".count).dropLast())
        XCTAssertNoThrow(try JSONDecoder().decode(SetActiveWalletBody.self, from: Data(json.utf8)))
    }

    // MARK: - Who gets the wallet

    func testOnlyTheCheckoutOriginGetsTheWallet() throws {
        let checkout = try XCTUnwrap(URL(string: BuildConfiguration.webCheckoutURL))
        XCTAssertTrue(GetActiveWallet.isCheckoutOrigin(scheme: checkout.scheme, host: checkout.host))
        XCTAssertTrue(GetActiveWallet.isCheckoutOrigin(scheme: "HTTPS", host: checkout.host?.uppercased()))
        XCTAssertFalse(GetActiveWallet.isCheckoutOrigin(scheme: "http", host: checkout.host))
        XCTAssertFalse(GetActiveWallet.isCheckoutOrigin(scheme: checkout.scheme, host: "www.paypal.com"))
        XCTAssertFalse(GetActiveWallet.isCheckoutOrigin(scheme: checkout.scheme, host: "evil-\(checkout.host ?? "")"))
        XCTAssertFalse(GetActiveWallet.isCheckoutOrigin(scheme: checkout.scheme, host: nil))
        XCTAssertFalse(GetActiveWallet.isCheckoutOrigin(scheme: nil, host: checkout.host))
    }

    func testTheHostTheCheckoutRedirectedToGetsTheWallet() throws {
        let checkout = try XCTUnwrap(URL(string: BuildConfiguration.webCheckoutURL))
        let redirected: Set<String> = ["wallet.dev.aptoide.com"]
        XCTAssertTrue(GetActiveWallet.isCheckoutOrigin(scheme: checkout.scheme, host: "wallet.dev.aptoide.com", redirectedHosts: redirected))
        XCTAssertTrue(GetActiveWallet.isCheckoutOrigin(scheme: checkout.scheme, host: "WALLET.DEV.APTOIDE.COM", redirectedHosts: redirected))
        XCTAssertTrue(GetActiveWallet.isCheckoutOrigin(scheme: checkout.scheme, host: checkout.host, redirectedHosts: redirected))
        XCTAssertFalse(GetActiveWallet.isCheckoutOrigin(scheme: "http", host: "wallet.dev.aptoide.com", redirectedHosts: redirected))
        XCTAssertFalse(GetActiveWallet.isCheckoutOrigin(scheme: checkout.scheme, host: "wallet.dev.aptoide.com"))
        XCTAssertFalse(GetActiveWallet.isCheckoutOrigin(scheme: checkout.scheme, host: "www.paypal.com", redirectedHosts: redirected))
    }
}
