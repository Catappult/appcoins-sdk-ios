//
//  ActiveWalletBody.swift
//
//
//  Created by Tiago Teodoro on 30/11/2026.
//

import Foundation

// The wallet sent to the web checkout, in the same shape the checkout sends in setActiveWallet.
internal struct ActiveWalletBody: Encodable {
    internal let type: String
    internal let wallet: WalletValue

    internal enum WalletValue: Encodable {
        case user(address: String, authToken: String, refreshToken: String)
        case guest(guestUID: String)

        private enum UserKeys: String, CodingKey { case address, authToken, refreshToken }
        private enum GuestKeys: String, CodingKey { case guestUID }

        internal func encode(to encoder: Encoder) throws {
            switch self {
            case .user(let address, let authToken, let refreshToken):
                var container = encoder.container(keyedBy: UserKeys.self)
                try container.encode(address, forKey: .address)
                try container.encode(authToken, forKey: .authToken)
                try container.encode(refreshToken, forKey: .refreshToken)
            case .guest(let guestUID):
                var container = encoder.container(keyedBy: GuestKeys.self)
                try container.encode(guestUID, forKey: .guestUID)
            }
        }
    }

    internal init?(wallet: Wallet) {
        if let user = wallet as? UserWallet {
            self.type = "USER_WALLET"
            self.wallet = .user(address: user.address, authToken: user.authToken, refreshToken: user.refreshToken)
        } else if let guest = wallet as? GuestWallet {
            self.type = "GUEST_WALLET"
            self.wallet = .guest(guestUID: guest.guestUID)
        } else {
            return nil
        }
    }
}
