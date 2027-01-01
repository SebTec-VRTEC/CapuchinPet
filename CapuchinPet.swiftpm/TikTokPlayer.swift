import SwiftUI
import WebKit

/// Streams the video with TikTok's official embed player (needs internet).
struct TikTokPlayer: UIViewRepresentable {
    static let videoID = "7720348376998350111"
    var onEnded: () -> Void

    func makeCoordinator() -> Coordinator { Coordinator(onEnded: onEnded) }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.userContentController.add(context.coordinator, name: "pet")

        let web = WKWebView(frame: .zero, configuration: config)
        web.isOpaque = false
        web.backgroundColor = .black
        web.scrollView.isScrollEnabled = false

        let html = """
        <!DOCTYPE html>
        <meta name="viewport" content="width=device-width,initial-scale=1">
        <style>html,body{margin:0;height:100%;background:#000}iframe{border:0;width:100%;height:100%}</style>
        <iframe id="p" allow="autoplay; fullscreen"
          src="https://www.tiktok.com/player/v1/\(Self.videoID)?autoplay=1&rel=0&loop=0&progress_bar=0"></iframe>
        <script>
        const frame = document.getElementById('p');
        const send = type => frame.contentWindow.postMessage({type: type, "x-tiktok-player": true}, '*');
        const done = () => window.webkit.messageHandlers.pet.postMessage('done');
        // If it never starts (no internet, video gone), turn him back.
        const giveUp = setTimeout(done, 30000);
        window.addEventListener('message', e => {
          const m = e.data;
          if (e.source !== frame.contentWindow || !m || !m["x-tiktok-player"]) return;
          if (m.type === 'onPlayerReady') { send('unMute'); send('play'); }
          if (m.type === 'onStateChange' && m.value === 1) clearTimeout(giveUp);
          if (m.type === 'onStateChange' && m.value === 0) done();
          // 3002 only means autoplay was blocked: a tap on the video starts it.
          if (m.type === 'onPlayerError' && m.value && m.value.errorCode !== 3002) done();
        });
        </script>
        """
        web.loadHTMLString(html, baseURL: URL(string: "https://localhost"))
        return web
    }

    func updateUIView(_ web: WKWebView, context: Context) {}

    static func dismantleUIView(_ web: WKWebView, coordinator: Coordinator) {
        web.configuration.userContentController.removeScriptMessageHandler(forName: "pet")
        web.loadHTMLString("", baseURL: nil)
    }

    final class Coordinator: NSObject, WKScriptMessageHandler {
        let onEnded: () -> Void
        init(onEnded: @escaping () -> Void) { self.onEnded = onEnded }

        func userContentController(_ c: WKUserContentController, didReceive message: WKScriptMessage) {
            onEnded()
        }
    }
}
