//
//  SDKViewController.swift
//  
//
//  Created by aptoide on 07/03/2023.
//

import Foundation
import SwiftUI
@_implementationOnly import SafariServices

internal struct SDKViewController {
    
    internal static var shared: SDKViewController = SDKViewController()
    
    internal var background: UIView?

    /// The purchase sheet currently on screen, wherever it was presented from.
    internal weak var purchaseViewController: PurchaseViewController?

    private init() {}

    internal func presentPurchase() {
        // Present on the screen the user is looking at. The root view controller fails when the
        // app already shows something full screen over it (e.g. a game), and the sheet never appears.
        guard let presenter = UIApplication.shared.topMostViewController()
                ?? UIApplication.shared.windows.first?.rootViewController else {
            return
        }

        let opaqueView = UIView(frame: presenter.view.bounds)
        opaqueView.autoresizingMask = [.flexibleWidth, .flexibleHeight]

        if #available(iOS 14.0, *) {
            opaqueView.backgroundColor = UIColor(ColorsUi.APC_Black.opacity(0.3))
        }

        presenter.view.addSubview(opaqueView)
        SDKViewController.shared.background = opaqueView

        let purchaseViewController = PurchaseViewController()
        purchaseViewController.modalPresentationStyle = .overFullScreen
        SDKViewController.shared.purchaseViewController = purchaseViewController
        presenter.present(purchaseViewController, animated: true, completion: nil)
    }
    
    internal func presentSafariSheet(url: URL) {
        guard let topViewController = UIApplication.shared.topMostViewController() else {
            return
        }
        let safariVC = SFSafariViewController(url: url)
        safariVC.modalPresentationStyle = .pageSheet
        topViewController.present(safariVC, animated: true)
    }
    
    internal func dismissBackground() {
        SDKViewController.shared.background?.removeFromSuperview()
    }
}
