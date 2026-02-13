//
//  NotificationModalView.swift
//  BubblInternal
//

import SwiftUI
import AVKit
import WebKit
import Bubbl


struct NotificationModalView: View {

    let details: BubblNotificationDetails

    @Environment(\.dismiss) private var dismiss
    @State private var player: AVPlayer?

    var body: some View {
        // Check if this is a survey notification
        if let questions = details.questions, !questions.isEmpty {
            SurveyView(questions: questions,
                      notificationId: details.notifID,
                      locationId: details.locationID)
        } else {
            regularNotificationView
        }
    }

    // MARK: - Regular Notification View

    private var regularNotificationView: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    Text(details.headline)
                        .font(.title2)
                        .multilineTextAlignment(.leading)

                    Text(details.body)
                        .multilineTextAlignment(.leading)

                    if let type = details.mediaType?.lowercased(),
                       let urlStr = details.mediaURL,
                       let url = URL(string: urlStr) {
                        switch type {
                        case "image":
                            AsyncImage(url: url) { $0.image?.resizable() }
                                .scaledToFit()
                                .frame(maxHeight: 240)
                                .onAppear { logMediaViewed() }
                        case "video":
                            if isYouTubeURL(urlStr) {
                                // Use WKWebView for YouTube videos
                                YouTubeWebView(url: url)
                                    .frame(height: 240)
                                    .onAppear { logMediaViewed() }
                            } else {
                                // Use AVPlayer for direct video URLs
                                VideoPlayer(player: AVPlayer(url: url))
                                    .frame(height: 240)
                                    .onAppear { logMediaViewed() }
                            }
                        case "audio":
                            AudioPlayerBar(url: url)
                                .onAppear { logMediaViewed() }
                        default: EmptyView()
                        }
                    }

                    if let lbl = details.ctaLabel,
                       let link = details.ctaURL,
                       let url  = URL(string: link) {
                        Button(lbl) {
                            UIApplication.shared.open(url)
                            logCTA()
                        }
                        .buttonStyle(.borderedProminent)
                    }
                }
                .padding()
            }
            .navigationTitle("Notification")
            .toolbar { ToolbarItem(placement: .cancellationAction) {
                Button("Close") { dismiss() }
            }}
        }.onDisappear {
            player?.pause();
            player = nil
            
            // Removed dismissed activity tracking as requested
        }
        .onAppear {
            // No tracking needed - notificationDelivered is already tracked when notification is received
        }
    }

    // MARK: analytics
    private func logMediaViewed() {
        NotificationManager.shared.trackMediaView(
            notificationID: details.notifID,
            locationID: details.locationID
        )
    }

    private func logCTA() {
        NotificationManager.shared.trackCTAEngagement(
            notificationID: details.notifID,
            locationID: details.locationID
        )
    }
    
    // MARK: helpers
    private func isYouTubeURL(_ urlString: String) -> Bool {
        return urlString.contains("youtube.com/embed") ||
               urlString.contains("youtu.be") ||
               urlString.contains("youtube.com/watch")
    }
}

// very small audio scrubber
private struct AudioPlayerBar: View {
    let url: URL
    @State private var player: AVPlayer?
    @State private var playing = false
    var body: some View {
        HStack {
            Button(playing ? "Pause" : "Play") {
                if playing { player?.pause() } else { player?.play() }
                playing.toggle()
            }
        }.onAppear { player = AVPlayer(url: url) }
         .onDisappear { player?.pause(); player = nil }
    }
}
//V1
//struct NotificationModalView: View {
//
//    let details: BubblNotificationDetails
//
//    @Environment(\.dismiss) private var dismiss
//    @State private var player: AVPlayer?
//
//    var body: some View {
//        NavigationStack {
//            ScrollView {
//                VStack(spacing: 16) {
//                    Text(details.headline)
//                        .font(.title2)
//                        .multilineTextAlignment(.leading)
//
//                    Text(details.body)
//                        .multilineTextAlignment(.leading)
//
//                    if let type = details.mediaType?.lowercased(),
//                       let urlStr = details.mediaURL,
//                       let url = URL(string: urlStr) {
//                        switch type {
//                        case "image":
//                            AsyncImage(url: url) { $0.image?.resizable() }
//                                .scaledToFit()
//                                .frame(maxHeight: 240)
//                                .onAppear { logMediaViewed() }
//                        case "video":
//                            if isYouTubeURL(urlStr) {
//                                // Use WKWebView for YouTube videos
//                                YouTubeWebView(url: url)
//                                    .frame(height: 240)
//                                    .onAppear { logMediaViewed() }
//                            } else {
//                                // Use AVPlayer for direct video URLs
//                                VideoPlayer(player: AVPlayer(url: url))
//                                    .frame(height: 240)
//                                    .onAppear { logMediaViewed() }
//                            }
//                        case "audio":
//                            AudioPlayerBar(url: url)
//                                .onAppear { logMediaViewed() }
//                        default: EmptyView()
//                        }
//                    }
//
//                    if let lbl = details.ctaLabel,
//                       let link = details.ctaURL,
//                       let url  = URL(string: link) {
//                        Button(lbl) {
//                            UIApplication.shared.open(url)
//                            logCTA()
//                        }
//                        .buttonStyle(.borderedProminent)
//                    }
//                }
//                .padding()
//            }
//            .navigationTitle("Notification")
//            .toolbar { ToolbarItem(placement: .cancellationAction) {
//                Button("Close") { dismiss() }
//            }}
//        }.onDisappear {
//            player?.pause();
//            player = nil
//            
//            // Removed dismissed activity tracking as requested
//        }
//        .onAppear {
//            // No tracking needed - notificationDelivered is already tracked when notification is received
//        }
//    }
//
//    // MARK: analytics
//    private func logMediaViewed() {
//        NotificationManager.shared.trackMediaView(
//            notificationID: details.notifID,
//            locationID: details.locationID
//        )
//    }
//
//    private func logCTA() {
//        NotificationManager.shared.trackCTAEngagement(
//            notificationID: details.notifID,
//            locationID: details.locationID
//        )
//    }
//    
//    // MARK: helpers
//    private func isYouTubeURL(_ urlString: String) -> Bool {
//        return urlString.contains("youtube.com/embed") ||
//               urlString.contains("youtu.be") ||
//               urlString.contains("youtube.com/watch")
//    }
//}
//
//// very small audio scrubber
//private struct AudioPlayerBar: View {
//    let url: URL
//    @State private var player: AVPlayer?
//    @State private var playing = false
//    var body: some View {
//        HStack {
//            Button(playing ? "Pause" : "Play") {
//                if playing { player?.pause() } else { player?.play() }
//                playing.toggle()
//            }
//        }.onAppear { player = AVPlayer(url: url) }
//         .onDisappear { player?.pause(); player = nil }
//    }
//}
