//
//  ContentView.swift
//  Bubbl App
//
//  Created by Richard Omoyele on 24/11/2025.
//

import SwiftUI
import Combine
import Bubbl
import CoreLocation
import UserNotifications
import MapKit

// ─────────────────────────────────────────────────────────────
// MARK:  Helper – shows Bubbl auth callbacks in UI & log
// ─────────────────────────────────────────────────────────────
@MainActor
final class AuthWatcher: ObservableObject, BubblPluginDelegate {
    static let shared = AuthWatcher()
    
    @Published var message = "⌛ Waiting for auth…"
    
    func bubblPlugin(_ plugin: BubblPlugin,
                     didAuthenticate deviceID: String,
                     bubblID: String)
    {
        message = "✅ Auth OK • deviceID: \(deviceID)"
        Logger.shared.log(message)
    }
    
    func bubblPlugin(_ plugin: BubblPlugin,
                     didFailWith error: Error)
    {
        message = "❌ Auth failed – \(error.localizedDescription)"
        Logger.shared.breadcrumb(message)
    }
}

// ─────────────────────────────────────────────────────────────
// MARK:  MAIN VIEW
// ─────────────────────────────────────────────────────────────
struct ContentView: View {
    private let userSpan = MKCoordinateSpan(
        latitudeDelta: 0.01,
        longitudeDelta: 0.01
    )
    
    
    // ── SDK live state
    @State private var locStatus  = BubblPlugin.shared.locationAuthorizationStatus
    @State private var pushStatus = BubblPlugin.shared.pushAuthorizationStatus
    
    // ── Map overlays
    @StateObject private var model      = OverlayModel()
    @StateObject private var locWatcher = LocationWatcher()
    @State private  var region          = ContentView.initialRegion()
    @State private  var followUser      = true
    @State private var isProgrammaticRegionChange = false
    
    
    // ── Notifications
    @ObservedObject private var notif = NotificationManager.shared
    @State private var cancellables   = Set<AnyCancellable>()   // Combine bag
    @State private var showingNotificationModal = false
    
    // ── Misc.
    @EnvironmentObject private var auth: AuthWatcher
    @EnvironmentObject private var config: BubblConfig
    @State private var logsExist      = FileManager.default.fileExists(
        atPath: Logger.shared.logFileURL.path
    )
    
    // ── Segments
    @State private var segmentFeedback = ""
    @State private var showSegmentFeedback = false
    @State private var customSegmentInput = ""
    
    @State private var previousStatus: CLAuthorizationStatus?
    
    // -- Privacy Text
    @State private var configStatus = ""
    @State private var privacyText = ""
    
    @State private var showingConfigModal = false
    @State public var showRestartAlert = false
    
    
    // -- API KEY
    @State private var apiKey: String = ""
    
    
    
    // ─────────────────────────────────────────────────────────
    var body: some View {
        
        NavigationStack {
            ScrollView{
                VStack(alignment: .leading, spacing: 8) {
                    Text("API Key").font(.headline)
                    Text(config.apiKey)
                        .font(.body.monospaced())
                        .padding(8)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color(UIColor.systemGray6))
                        .cornerRadius(6)
                        .contextMenu {
                            Button("Copy") {
                                UIPasteboard.general.string = config.apiKey
                                
                            }
                        }                }
                
                VStack(spacing: 24) {
                    // ── MAP ────────────────────────────────────────
                    MapView(region: $region, overlays: model.overlays)
                        .frame(height: 250)
                        .cornerRadius(12)
                        .onChange(of: region) { _ in
                            if !isProgrammaticRegionChange {
                                followUser = false
                            }
                        }
                    
                    if !followUser {
                        Button {
                            if let c = locWatcher.latest { region.center = c }
                            followUser = true
                        } label: { Label("Follow", systemImage: "location.fill") }
                    }
                    
                    Divider()
                    
                    Button("Refetch Geofence") {
                        Logger.shared.breadcrumb("🔄 Manual refetch triggered")
                        BubblPlugin.shared.refetchGeofence()
                    }
                    .buttonStyle(.borderedProminent)
                    Divider()
                    
                    // ── PERMISSION STATUS ──────────────────────────
                    VStack(alignment: .leading, spacing: 8) {
                        Label(
                            "Location: \(locStatus.pretty)",
                            systemImage: "location"
                        )
                        Label("Push: \(pushStatus.pretty)",    systemImage: "bell")
                    }
                    .font(.headline)
                    Divider()
                    
                    // ── SEGMENTS ───────────────────────────────────
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Test Segments")
                            .font(.headline)
                        
                        if showSegmentFeedback {
                            Text(segmentFeedback)
                                .font(.caption)
                                .padding(8)
                                .background(segmentFeedback.contains("✅") ? Color.green.opacity(0.2) : Color.red.opacity(0.2))
                                .cornerRadius(6)
                        }
                        
                        LazyVGrid(columns: [
                            GridItem(.adaptive(minimum: 130), spacing: 8)
                        ], spacing: 8)  {
                            
                            Button(action: { updateSegments(["vip", "early_access"]) }) {
                                Label("VIP + Early Access", systemImage: "star")
                            }
                            .buttonStyle(.bordered)
                            
                            Button(action: { updateSegments(["beta", "power_user", "supporter"]) }) {
                                Label("Power User (Multi)", systemImage: "bolt.fill")
                            }
                            .buttonStyle(.bordered)
                            
                            Button(action: { updateSegments(["premium", "subscribed"]) }) {
                                Label("Premium Sub", systemImage: "star.fill")
                            }
                            .buttonStyle(.bordered)
                            
                            Button(action: { updateSegments(["trial", "30day"]) }) {
                                Label("Trial (30 days)", systemImage: "calendar")
                            }
                            .buttonStyle(.bordered)
                            
                            Button(action: { updateSegments(["free_user"]) }) {
                                Label("Free User", systemImage: "person")
                            }
                            .buttonStyle(.bordered)
                            
                            
                            Button(action: { updateSegments(["inactive"]) }) {
                                Label("Inactive", systemImage: "pause.fill")
                            }
                            .buttonStyle(.bordered)
                            
                            //                            Button(action: { updateSegments([]) }) {
                            //                                Label("Clear All Segments", systemImage: "xmark.circle")
                            //                            }
                            //                            .buttonStyle(.bordered)
                            //                            .foregroundColor(.orange)
                        }
                        
                        Divider()
                        
                        // ── CUSTOM SEGMENTS ────────────────────────
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Custom Segments")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                            
                            Text("Enter segments separated by commas (e.g. segment1, segment2, segment3)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .padding(.bottom, 4)
                            
                            HStack(spacing: 8) {
                                TextField("e.g. beta, tester, vip", text: $customSegmentInput)
                                    .textFieldStyle(.roundedBorder)
                                    .autocorrectionDisabled()
                                
                                Button(action: { submitCustomSegments() }) {
                                    Label("Update", systemImage: "paperplane.fill")
                                }
                                .buttonStyle(.borderedProminent)
                                .disabled(customSegmentInput.trimmingCharacters(in: .whitespaces).isEmpty)
                            }
                        }
                    }
                    Divider()
                    Text("Permissions and Utils").font(.headline)
                    HStack {
                        
                        Button("Ask Location") {
                            BubblPlugin.shared.requestLocationWhenInUse()
                        }
                        Button("Ask Push")     {
                            BubblPlugin.shared.requestPushPermission()
                        }
                    }
                    .buttonStyle(.bordered)
                    
                    // Test notification button
                    Button("Test Notification") {
                        NotificationManager.shared.sendTestNotification()
                    }
                    .buttonStyle(.borderedProminent)
                    
                    // Clear cooldowns button
                    Button("Clear Cooldowns") {
                        ForegroundGeofenceMonitor.shared.clearCooldown()
                        BackgroundRegionMonitor.shared.clearCooldown()
                    }
                    .buttonStyle(.bordered)
                    
                    // Test CTA engagement button
                    Button("Test CTA Engagement") {
                        NotificationManager.shared
                            .trackCTAEngagement(
                                notificationID: 999,
                                locationID: 888
                            )
                    }
                    .buttonStyle(.bordered)
                    
                    Divider()
                    
                    // ── AUTH TEXT ──────────────────────────────────
                    Text(auth.message)
                        .font(.footnote)
                        .multilineTextAlignment(.center)
                    
                    Divider()
                    //                    VStack(alignment: .leading, spacing: 8) {
                    Text("Privacy Text").font(.headline)
                    
                    //                        Button("Refetch Geofence") {
                    //                            Logger.shared.breadcrumb("🔄 Manual refetch triggered")
                    //                            BubblPlugin.shared.refetchGeofence()
                    //                        }
                    //                        .buttonStyle(.borderedProminent)
                    
                    HStack(spacing: 8) {
                        Button("Get Privacy Text") {
                            
                            privacyText = BubblPlugin.shared.getPrivacyText()
                            configStatus = privacyText.isEmpty ? "⚠️ No privacy text" : "✅ Loaded"
                            Logger.shared.breadcrumb("📄 Privacy text: \(privacyText)")
                        }
                        .buttonStyle(.bordered)
                        
                        Button("Refresh Privacy Text") {
                            configStatus = "⏳ Refreshing..."
                            BubblPlugin.shared.refreshPrivacyText { result in
                                switch result {
                                case .success(let text):
                                    privacyText = text
                                    configStatus = "✅ Refreshed"
                                    Logger.shared.breadcrumb("📄 Privacy text refreshed: \(text)")
                                case .failure(let error):
                                    configStatus = "❌ Failed"
                                    Logger.shared.error("❌ Refresh failed: \(error)")
                                }
                            }
                        }
                        .buttonStyle(.bordered)
                    }
                    
                    if !privacyText.isEmpty {
                        Text(privacyText)
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .padding(8)
                            .background(Color.gray.opacity(0.1))
                            .cornerRadius(4)
                    }
                    
                    if !configStatus.isEmpty {
                        Text(configStatus)
                            .font(.caption)
                            .foregroundColor(configStatus.contains("✅") ? .green : configStatus.contains("❌") ? .red : .orange)
                    }
                    //                    }
                    Divider()
                    // ── LOG FILE DL / CLEAR ───────────────────────
                    if logsExist {
                        ShareLink(item: Logger.shared.logFileURL,
                                  preview: .init("Bubbl log")) {
                            Label("Download log", systemImage: "arrow.down.doc")
                        }
                        Button("Clear logs", role: .destructive) {
                            Logger.shared.clear()
                            logsExist = false
                        }
                    } else {
                        Text("No log file yet").foregroundColor(.secondary)
                    }
                    
                }.frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
                    .navigationTitle("Bubbl CLIENT V\(Bundle.main.appVersionBuild)")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .navigationBarTrailing) {
                            Button {
                                showingConfigModal = true
                            } label: {
                                Image(systemName: "gearshape")
                            }
                            .accessibilityLabel("Change Bubbl config")
                        }
                    }
            }
            .onTapGesture {
                hideKeyboard()
            }
        }
        
        // ── LIVE PUBLISHERS ───────────────────────────────────
        .onReceive(BubblPlugin.locationAuthorizationPublisher) {
            locStatus  = $0
        }
        .onReceive(BubblPlugin.pushAuthorizationPublisher)     {
            pushStatus = $0
        }
        .onReceive(locWatcher.$status) { new in
            defer { previousStatus = new }
            
            let wasBlocked = (previousStatus == .notDetermined || previousStatus == .denied || previousStatus == nil)
            let isAuthorized = (new == .authorizedWhenInUse || new == .authorizedAlways)
            
            if wasBlocked && isAuthorized {
                BubblPlugin.shared.refetchGeofence()
                Logger.shared.breadcrumb("📍 Refetched geofences (authorization just granted)")
            }
        }
        .onReceive(locWatcher.$status) { status in
            if status == .authorizedWhenInUse || status == .authorizedAlways {
                if let c = locWatcher.latest {
                    isProgrammaticRegionChange = true
                    withAnimation {
                        region = MKCoordinateRegion(center: c, span: userSpan)
                    }
                    DispatchQueue.main.async { isProgrammaticRegionChange = false }
                } else {
                    locWatcher.requestOneShot()
                }
                followUser = true
            }
        }
        // While following, keep recentering on each new fix
        .onReceive(locWatcher.$latest.compactMap { $0 }) { c in
            guard followUser else { return }
            isProgrammaticRegionChange = true
            withAnimation { region.center = c }  // preserve current zoom
            DispatchQueue.main.async { isProgrammaticRegionChange = false }
        }
        
        // log whenever NotificationManager publishes a new detail
        .onReceive(notif.$latest.compactMap { $0 }) { details in
            Logger.shared.breadcrumb("📢 notif published: \(details.headline)")
            Logger.shared
                .breadcrumb(
                    "📢 notif details - notifID: \(details.notifID), locationID: \(details.locationID)"
                )
            Logger.shared
                .breadcrumb(
                    "📢 notif media - type: \(details.mediaType ?? "nil"), url: \(details.mediaURL ?? "nil")"
                )
            Logger.shared.breadcrumb("📢 Modal should show now")
        }
        
        .onChange(of: Logger.shared.logFileURL) { _ in
            logsExist = FileManager.default
                .fileExists(atPath: Logger.shared.logFileURL.path)
        }
        
        // ── VIEW APPEARED ─────────────────────────────────────
        .onAppear {
            Logger.shared.breadcrumb("👋 ContentView.onAppear")
            
            if !config.hasValidConfig {
                showingConfigModal = true
            }
        }
        .sheet(item: $notif.latest) { details in
            NotificationModalView(details: details)
        }
        .sheet(isPresented: $showingConfigModal) {
            BubblConfigModalView()
                .environmentObject(config)
        }
    }
    
    // helper for initial map region
    private static func initialRegion() -> MKCoordinateRegion {
        let coord = CLLocationManager().location?.coordinate ?? .init(latitude: 51.5,
                                                                      longitude: -0.12)
        return MKCoordinateRegion(center: coord,
                                  span: .init(latitudeDelta: 0.05,
                                              longitudeDelta: 0.05))
    }
    
    // helper to dismiss keyboard
    private func hideKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
    
    // helper to update segments and show feedback
    private func updateSegments(_ segments: [String]) {
        let segmentsText = segments.isEmpty ? "none" : segments.joined(separator: ", ")
        Logger.shared.breadcrumb("🏷️ Updating segments: \(segmentsText)")
        
        BubblPlugin.shared.updateSegments(segmentations: segments) { result in
            DispatchQueue.main.async {
                switch result {
                case .success:
                    segmentFeedback = "✅ Segments updated: \(segmentsText)"
                    Logger.shared.log(segmentFeedback)
                case .failure(let error):
                    segmentFeedback = "❌ Failed: \(error.localizedDescription)"
                    Logger.shared.error(segmentFeedback)
                }
                showSegmentFeedback = true
                
                // Auto-dismiss feedback after 3 seconds
                DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
                    showSegmentFeedback = false
                }
            }
        }
    }
    
    // helper to parse and submit custom segments
    private func submitCustomSegments() {
        // Split by comma and trim whitespace
        let segments = customSegmentInput
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        
        guard !segments.isEmpty else {
            segmentFeedback = "⚠️ Please enter at least one segment"
            showSegmentFeedback = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                showSegmentFeedback = false
            }
            return
        }
        
        // Call the main update function
        updateSegments(segments)
        
        // Clear input field
        customSegmentInput = ""
    }
}

// ─────────────────────────────────────────────────────────────
// MARK: Pretty helpers
// ─────────────────────────────────────────────────────────────
private extension CLAuthorizationStatus {
    var pretty: String {
        switch self {
        case .notDetermined:      "Not asked"
        case .restricted:         "Restricted"
        case .denied:             "Denied"
        case .authorizedWhenInUse:"When In Use"
        case .authorizedAlways:   "Always"
        @unknown default:         "Unknown"
        }
    }
}
private extension UNAuthorizationStatus {
    var pretty: String {
        switch self {
        case .notDetermined: "Not asked"
        case .denied:        "Denied"
        case .authorized:    "Granted"
        @unknown default:    "Unknown"
        }
    }
}

// enable Region equatable for .onChange
extension MKCoordinateRegion: Equatable {
    public static func == (lhs: MKCoordinateRegion, rhs: MKCoordinateRegion) -> Bool {
        lhs.center.latitude      == rhs.center.latitude &&
        lhs.center.longitude     == rhs.center.longitude &&
        lhs.span.latitudeDelta   == rhs.span.latitudeDelta &&
        lhs.span.longitudeDelta  == rhs.span.longitudeDelta
    }
}

private extension Bundle {
    var appVersion: String {
        infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"
    }
    var appBuild: String {
        infoDictionary?["CFBundleVersion"] as? String ?? "?"
    }
    var appVersionBuild: String {
        appVersion == appBuild ? appVersion : "\(appVersion) (\(appBuild))"
    }
}



struct BubblConfigModalView: View {
    @EnvironmentObject private var config: BubblConfig
    @Environment(\.dismiss) private var dismiss
    
    @State private var editedApiKey: String = ""
    @State private var editedEnv: Config.Environment = .staging
    
    @State private var showRestartAlert = false

    var body: some View {
        NavigationStack {
            Form {
                Section(header: Text("Bubbl SDK configuration")) {
                    TextField("API key", text: $editedApiKey)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .font(.system(.body, design: .monospaced))
                    
                    Picker("Environment", selection: $editedEnv) {
                        ForEach(Config.Environment.allCases, id: \.self) { env in
                            Text(env.rawValue.capitalized)
                                .tag(env)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                
                Section {
                    Button {
                        saveAndStart()
                    } label: {
                        Text("Save & start Bubbl")
                            .frame(maxWidth: .infinity, alignment: .center)
                    }
                    .disabled(editedApiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    
                    if config.hasValidConfig {
                        Button(role: .destructive) {
                            // Clear existing config – modal will now be non-dismissable
                            editedApiKey = ""
                            editedEnv    = .staging
                            config.clear()
                        } label: {
                            Text("Clear saved config")
                        }
                    }
                }
            }
            .navigationTitle("Bubbl config")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    // ❗ Only show Close if we ALREADY have a saved key
                    if config.hasValidConfig {
                        Button("Close") { dismiss() }
                    }
                }
            }
            .onAppear {
                // Pre-fill with current values
                editedApiKey = config.apiKey
                editedEnv    = config.env
            }
        }
        // ❗ Block dragging the sheet down when there is no valid config
        .interactiveDismissDisabled(!config.hasValidConfig)
        .alert("Restart required",
               isPresented: $showRestartAlert) {
            Button("OK", role: .cancel) {
                dismiss()
            }
        } message: {
            Text("API key or environment changed. Please close and reopen the app to load the new geofences.")
        }
    }
    
    private func saveAndStart() {
        let trimmedKey = editedApiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedKey.isEmpty else { return }
        
        let hadConfigBefore = config.hasValidConfig
        let oldKey = config.apiKey
        let oldEnv = config.env
        
        // Update stored config (persists to UserDefaults)
        config.apiKey = trimmedKey
        config.env    = editedEnv
        
        let changed = (oldKey != trimmedKey) || (oldEnv != editedEnv)
        
        // Tell StartGate that config changed – this will (re)start the SDK
        StartGate.shared.configDidChange()
        
        // You can keep or drop this alert depending on preference:
        if hadConfigBefore && changed {
            // Optional: just to inform internal testers that SDK was reconfigured
            showRestartAlert = false   // or true if you still want to force manual app restart
        }
        
        dismiss()
    }
}


#Preview {
    ContentView()
}

extension ContentView {
    // This helper documents every method in guides/ios-sdk/method-reference.md.
    // Keep this in sync with docs when adding/removing APIs.
    func methodReferenceExamplesForDocsOnly(
        apnsToken: Data = Data(),
        fcmToken: String = "demo-fcm-token"
    ) {
        BubblPlugin.updateAPNsToken(apnsToken)
        BubblPlugin.updateFCMToken(fcmToken)

        BubblPlugin.shared.fetchConfiguration(forceRefresh: true) { _ in }
        _ = BubblPlugin.shared.getCurrentConfiguration()
        _ = BubblPlugin.shared.getPrivacyText()
        BubblPlugin.shared.refreshPrivacyText { _ in }

        BubblPlugin.shared.requestLocationWhenInUse()
        BubblPlugin.shared.requestLocationAlways()
        BubblPlugin.shared.requestPushPermission()
        BubblPlugin.shared.refetchGeofence()

        _ = BubblPlugin.locationAuthorizationPublisher
        _ = BubblPlugin.pushAuthorizationPublisher
        _ = BubblPlugin.polygonsPublisher

        BubblPlugin.shared.updateSegments(segmentations: ["vip"]) { _ in }

        BubblPlugin.shared.setCorrelationId("demo-correlation-id")
        _ = BubblPlugin.shared.getCorrelationId()
        BubblPlugin.shared.clearCorrelationId()

        _ = NotificationManager.shared.publisher
        NotificationManager.shared.trackCTAEngagement(notificationID: 1, locationID: 1)
        NotificationManager.shared.trackMediaView(notificationID: 1, locationID: 1)

        BubblPlugin.shared.trackSurveyEvent(
            notificationId: "1",
            locationId: "demo-location-1",
            activity: "notification_opened"
        ) { _ in }

        let answers = [
            SurveyAnswer(questionId: 1, type: "RATING", value: "5"),
            SurveyAnswer(
                questionId: 2,
                type: "MULTIPLE_CHOICE",
                value: "YES",
                choice: [ChoiceSelection(choiceId: 10)]
            )
        ]
        BubblPlugin.shared.submitSurveyResponse(
            notificationId: "1",
            locationId: "demo-location-1",
            answers: answers
        ) { _ in }

        NotificationManager.shared.sendTestNotification()
        _ = BubblPlugin.shared.logFileURL
        BubblPlugin.shared.clearLogs()
        NotificationManager.shared.clearLatest()
    }
}
