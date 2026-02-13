import SwiftUI
import WebKit


import SwiftUI
import WebKit

struct YouTubeWebView: UIViewRepresentable {
    let url: URL

    func makeUIView(context: Context) -> WKWebView {
        // Lightweight configuration - matching Android approach
        let configuration = WKWebViewConfiguration()
        configuration.allowsInlineMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.scrollView.isScrollEnabled = false
        webView.scrollView.bounces = false
        webView.backgroundColor = .black
        webView.isOpaque = false
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        let urlString = url.absoluteString
        let videoId = extractYouTubeVideoId(from: urlString)

        guard let id = videoId else {
            return
        }

        // Minimal HTML - exactly like Android's approach
        let embedHtml = """
        <!DOCTYPE html>
        <html style="height:100%;margin:0;padding:0;">
        <head>
            <meta name="viewport" content="width=device-width,initial-scale=1.0">
            <style>
                *{margin:0;padding:0;box-sizing:border-box;}
                html,body{width:100%;height:100%;overflow:hidden;background:#000;}
                iframe{position:absolute;top:0;left:0;width:100%;height:100%;border:none;}
            </style>
        </head>
        <body>
            <iframe src="https://www.youtube-nocookie.com/embed/\(id)"
                    frameborder="0"
                    allow="accelerometer;autoplay;clipboard-write;encrypted-media;gyroscope;picture-in-picture"
                    allowfullscreen>
            </iframe>
        </body>
        </html>
        """

        // Load with baseURL - exactly like Android does
        webView.loadHTMLString(embedHtml, baseURL: URL(string: "https://www.youtube-nocookie.com"))
    }

    // MARK: - Helper Functions

    /// Extracts YouTube video ID from various URL formats
    /// - Parameter urlString: YouTube URL (watch, embed, or shortened)
    /// - Returns: Video ID if found, nil otherwise
    private func extractYouTubeVideoId(from urlString: String) -> String? {
        if urlString.contains("youtube.com/watch?v=") {
            // Format: https://www.youtube.com/watch?v=VIDEO_ID
            return urlString.components(separatedBy: "v=").last?.components(separatedBy: "&").first
        } else if urlString.contains("youtube.com/embed/") {
            // Format: https://www.youtube.com/embed/VIDEO_ID
            return urlString.components(separatedBy: "embed/").last?.components(separatedBy: "?").first
        } else if urlString.contains("youtu.be/") {
            // Format: https://youtu.be/VIDEO_ID
            return urlString.components(separatedBy: "youtu.be/").last?.components(separatedBy: "?").first
        }
        return nil
    }
}

//V1
//struct YouTubeWebView: UIViewRepresentable {
//    let url: URL
//    
//    func makeUIView(context: Context) -> WKWebView {
//        let webView = WKWebView()
//        webView.scrollView.isScrollEnabled = false
//        webView.scrollView.bounces = false
//        webView.backgroundColor = .black
//        return webView
//    }
//    
//    func updateUIView(_ webView: WKWebView, context: Context) {
//        let urlString = url.absoluteString
//        
//        // Check if it's a YouTube URL and convert to embed format if needed
//        let embedURL: String
//        if urlString.contains("youtube.com/embed") {
//            embedURL = urlString
//        } else if urlString.contains("youtu.be/") {
//            let videoId = urlString.components(separatedBy: "youtu.be/").last ?? ""
//            embedURL = "https://www.youtube.com/embed/\(videoId)"
//        } else if urlString.contains("youtube.com/watch") {
//            let components = URLComponents(url: url, resolvingAgainstBaseURL: false)
//            let videoId = components?.queryItems?.first(where: { $0.name == "v" })?.value ?? ""
//            embedURL = "https://www.youtube.com/embed/\(videoId)"
//        } else {
//            embedURL = urlString
//        }
//        
//        // Create responsive HTML for YouTube embed
//        let htmlString = """
//        <!DOCTYPE html>
//        <html>
//        <head>
//            <meta name="viewport" content="width=device-width, initial-scale=1.0">
//            <style>
//                body { margin: 0; padding: 0; background: black; }
//                .video-container {
//                    position: relative;
//                    width: 100%;
//                    height: 100vh;
//                    overflow: hidden;
//                }
//                iframe {
//                    position: absolute;
//                    top: 0;
//                    left: 0;
//                    width: 100%;
//                    height: 100%;
//                    border: none;
//                }
//            </style>
//        </head>
//        <body>
//            <div class="video-container">
//                <iframe src="\(embedURL)?autoplay=1&rel=0&modestbranding=1" 
//                        allowfullscreen 
//                        allow="autoplay; encrypted-media">
//                </iframe>
//            </div>
//        </body>
//        </html>
//        """
//        
//        webView.loadHTMLString(htmlString, baseURL: nil)
//    }
//}
