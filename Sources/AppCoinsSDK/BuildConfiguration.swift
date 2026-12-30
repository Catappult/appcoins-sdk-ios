//
//  BuildConfiguration.swift
//
//
//  Created by aptoide on 02/03/2023.
//

import Foundation
import SwiftUI

internal class BuildConfiguration {
    static internal let shared = BuildConfiguration()
    
    /// Apps allowed to force the dev environment from their Info.plist.
    private static let devOverrideBundleIDs: Set<String> = ["com.aptoide.ios.store"]

    /// Info.plist key that forces the dev environment when set to "dev".
    private static let environmentInfoKey = "AppCoinsSDKEnvironment"

    /// Resolved once per launch so the environment can't change mid-session.
    static internal let isDev: Bool = {
        let bundleID = Bundle.main.bundleIdentifier ?? ""
        if bundleID == "com.appcoins.trivialdrivesample.test" { return true }

        guard devOverrideBundleIDs.contains(bundleID),
              let value = Bundle.main.object(forInfoDictionaryKey: environmentInfoKey) as? String
        else { return false }
        return value.trimmingCharacters(in: .whitespaces).lowercased() == "dev"
    }()
    
    static internal var environment: SDKEnvironment {
        if BuildConfiguration.isDev { return .releaseSDKDev }
        else { return .releaseSDKProd }
    }
    
    static internal var packageName : String {
        return Bundle.main.bundleIdentifier ?? ""
    }
    
    static internal var appName: String {
        return Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String ?? ""
    }
    
    static internal var productServiceURL: String {
        switch environment {
        case .debugSDKDev, .releaseSDKDev:
            return "https://api.dev.catappult.io/productv2/8.20240812"
        case .debugSDKProd, .releaseSDKProd:
            return "https://api.catappult.io/productv2/8.20240812"
        }
    }
    
    static internal var APPCServiceURL: String {
        switch environment {
        case .debugSDKDev, .releaseSDKDev:
            return "https://apichain.dev.catappult.io/appc"
        case .debugSDKProd, .releaseSDKProd:
            return "https://apichain.catappult.io/appc"
        }
    }
    
    static internal var mmpServiceBaseURL: String {
        switch environment {
        case .debugSDKDev, .releaseSDKDev:
            return "https://aptoide-mmp.dev.aptoide.com"
        case .debugSDKProd, .releaseSDKProd:
            return "https://aptoide-mmp.aptoide.com"
        }
    }
    
    static internal var transactionServiceURL: String {
        switch environment {
        case .debugSDKDev, .releaseSDKDev:
            return "https://apichain.dev.catappult.io/transaction"
        case .debugSDKProd, .releaseSDKProd:
            return "https://apichain.catappult.io/transaction"
        }
    }
    
    static internal var webCheckoutURL: String {
        switch environment {
        case .debugSDKDev, .releaseSDKDev:
            return "https://wallet.dev.appcoins.io/iap/sdk"
        case .debugSDKProd, .releaseSDKProd:
            return "https://developers.catappult.io/iap/sdk"
        }
    }
    
    static internal var brokerServiceURL: String {
        switch environment {
        case .debugSDKDev, .releaseSDKDev:
            return "https://api.dev.catappult.io/broker/8.20240812"
        case .debugSDKProd, .releaseSDKProd:
            return "https://api.catappult.io/broker/8.20240812"
        }
    }
    
    static internal var iOSSDKServiceURL: String {
        switch environment {
        case .debugSDKDev, .releaseSDKDev:
            return "https://ios-sdk.dev.aptoide.com/sdk-ios/8.20251222"
        case .debugSDKProd, .releaseSDKProd:
            return "https://ios-sdk.aptoide.com/sdk-ios/8.20251222"
        }
    }
    
    static internal var googleAnalyticsMeasurementServiceURL: String = "https://www.google-analytics.com"
    
    static internal var aptoideOEMID = "a37f1d7a4599d0ba60f23f9ff7b9ce95"
    static internal var appArenaOEMID = "25110d106a9197a817a94e11f86cd4a6"
    
    static internal var userUID =  UIDevice.current.identifierForVendor!.uuidString
    
    // WARNING: Changing this variable definition might break CI/CD
    static internal var sdkShortVersion: String = "5.0.1"

    // WARNING: Changing this variable definition might break CI/CD
    static internal var sdkBuildNumber: Int = 68
}

internal enum SDKEnvironment: String {
    case debugSDKDev = "Debug AppCoins SDK Dev"
    case releaseSDKDev = "Release AppCoins SDK Dev"
    
    case debugSDKProd = "Debug AppCoins SDK Prod"
    case releaseSDKProd = "Release AppCoins SDK Prod"
}
