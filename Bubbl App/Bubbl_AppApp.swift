//
//  Bubbl_AppApp.swift
//  Bubbl App
//
//  Created by Richard Omoyele on 24/11/2025.
//

import SwiftUI
import Bubbl
import FirebaseCore
import FirebaseMessaging
import UserNotifications

@main
struct Bubbl_AppApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate
    
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(AuthWatcher.shared)
                .environmentObject(BubblConfig.shared)
                .task {}
        }
    }
}

final class AppDelegate: NSObject, UIApplicationDelegate, MessagingDelegate, BubblPluginDelegate {
    
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        
        UNUserNotificationCenter.current().delegate = NotificationManager.shared
        
        // 1️⃣  Configure Firebase FIRST (required for push notifications)
        FirebaseApp.configure()
        Logger.shared.breadcrumb("🔥 Firebase configured")
        
        // 2️⃣  Set up Firebase Messaging delegate
        Messaging.messaging().delegate = self
        Logger.shared.breadcrumb("🔥 FCM delegate set")
        
        // Give StartGate a BubblPluginDelegate to use later
        //            StartGate.shared.configure(delegate: self)
        StartGate.shared.configure(delegate: AuthWatcher.shared)
        
        // Request push notification permission
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            if granted {
                Logger.shared.breadcrumb("🟡 UNUserNotificationCenter: Push notifications permission granted")
                DispatchQueue.main.async { application.registerForRemoteNotifications() }
            }
        }
        
        forceFCMTokenFetch()
        return true
    }
    
    // BubblPluginDelegate
    func bubblPlugin(_ plugin: BubblPlugin, didAuthenticate deviceID: String, bubblID: String) {
        Logger.shared.breadcrumb("✅ Bubbl auth ok • deviceID=\(deviceID) • bubblID=\(bubblID)")
    }
    func bubblPlugin(_ plugin: BubblPlugin, didFailWith error: Error) {
        Logger.shared.breadcrumb("❌ Bubbl auth failed • \(error.localizedDescription)")
    }
    
    // APNs → Firebase
    func application(_ application: UIApplication,
                     didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        BubblPlugin.updateAPNsToken(deviceToken)
        Messaging.messaging().apnsToken = deviceToken
    }
    
    // FCM delegate
    func messaging(_ messaging: Messaging, didReceiveRegistrationToken fcmToken: String?) {
        if let t = fcmToken { StartGate.shared.setFCMToken(t) }
    }
    
    private func forceFCMTokenFetch() {
        Logger.shared.breadcrumb("ℹ️ Forcing FCM token fetch")
        Messaging.messaging().token { token, _ in
            if let t = token { StartGate.shared.setFCMToken(t) }
        }
    }
}


final class StartGate {
    static let shared = StartGate()
    private var started = false
    private var fcm: String?
    private weak var delegate: BubblPluginDelegate?
    
    func configure(delegate: BubblPluginDelegate) {
        self.delegate = delegate
    }
    
    func setFCMToken(_ token: String) {
        fcm = token
        tryStartIfReady()   // initial start when config already exists
    }

    //whenever the user saves / updates the Bubbl config.
    func configDidChange() {
        let cfg = BubblConfig.shared
        guard let token = fcm,
              cfg.hasValidConfig
        else {
            return
        }

        Logger.shared.breadcrumb("♻️ Bubbl config changed – (re)starting SDK with env=\(cfg.env.rawValue)")

        startSDK(with: cfg, fcmToken: token)
    }
    
    private func tryStartIfReady() {
        let cfg = BubblConfig.shared
        Logger.shared.breadcrumb("🍄 tryStartIfReady: apiKey=\(cfg.apiKey)")

        guard !started,
              let token = fcm,
              cfg.hasValidConfig
        else { return }

        startSDK(with: cfg, fcmToken: token)
    }

    private func startSDK(with cfg: BubblConfig, fcmToken token: String) {
        BubblPlugin.updateFCMToken(token)
        started = true
        
        Logger.shared.breadcrumb("🔛 Starting Bubbl SDK (apiKey=\(cfg.apiKey), env=\(cfg.env.rawValue))")
        
        NotificationManager.shared.setAsNotificationDelegate()
        
        BubblPlugin.shared.start(
            apiKey: cfg.apiKey,
            env: cfg.env,
            segmentations: [],
            delegate: delegate
        )
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
            if UNUserNotificationCenter.current().delegate !== NotificationManager.shared {
                Logger.shared.breadcrumb("❌ Delegate was overridden after SDK start - current: \(String(describing: UNUserNotificationCenter.current().delegate))")
                NotificationManager.shared.setAsNotificationDelegate()
            }
        }
    }
}

//final class StartGate {
//    static let shared = StartGate()
//    private var started = false
//    private var fcm: String?
//    private weak var delegate: BubblPluginDelegate?
//    
//    func configure(delegate: BubblPluginDelegate) {
//        self.delegate = delegate
//    }
//    
//    func setFCMToken(_ token: String) {
//        fcm = token
//        tryStart()
//    }
//    
//    private func tryStart() {
//        guard !started, let token = fcm else { return }
//        
//        BubblPlugin.updateFCMToken(token)
//        started = true
//        let cfg = BubblConfig.shared
//
//        
//        Logger.shared.breadcrumb("🔛 Initializing Bubbl SDK Mother Function Called")
//        
//        //         Set NotificationManager as delegate for notification handling
//        NotificationManager.shared.setAsNotificationDelegate()
//        Logger.shared.breadcrumb("👀 Bubbl SDK Initialization commenced")
//        
//        BubblPlugin.shared.start(
//            apiKey: cfg.apiKey,
//            env: cfg.env,
//            segmentations: [],
//            delegate: delegate //
//        )
//        
//        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
//            if UNUserNotificationCenter.current().delegate !== NotificationManager.shared {
//                Logger.shared.breadcrumb("❌ Delegate was overridden after SDK start - current: \(String(describing: UNUserNotificationCenter.current().delegate))")
//                NotificationManager.shared.setAsNotificationDelegate()
//            }
//        }
//    }
//}

