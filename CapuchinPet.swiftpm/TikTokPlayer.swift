import SwiftUI
import WebKit

/// Streams the video with TikTok's official embed player (needs internet).
/// The player page is opened directly, with a small script that listens to it.
struct TikTokPlayer: UIViewRepresentable {
    static let videoID = "7720348376998350111"
    /// Called with nil when the video finishes, or with the reason it failed.
    var onEnded: (String?) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(onEnded: onEnded) }

    private static let script = """
    (() => {
      const report = text => window.webkit.messageHandlers.pet.postMessage(text);
      const send = type => window.postMessage({type: type, "x-tiktok-player": true}, '*');
      let started = false, ready = false;
      window.addEventListener('message', e => {
        const m = e.data;
        if (!m || !m["x-tiktok-player"]) return;
        if (m.type === 'onPlayerReady') { ready = true; send('unMute'); send('play'); }
        if (m.type === 'onStateChange' && m.value === 1) started = true;
        if (m.type === 'onStateChange' && m.value === 0) report('ended');
        if (m.type === 'onPlayerError' && m.value && m.value.errorCode !== 3002)
          report('TikTok error ' + m.value.errorCode + ' ' + m.value.errorType);
      });
      setTimeout(() => {
        const v = document.querySelector('video');
        if (started || (v && v.currentTime > 0)) return;
        report('Video never started (player ' + (ready ? 'ready' : 'not ready') + ')');
      }, 45000);
      // Backup in case the player sends no messages.
      document.addEventListener('ended', () => report('ended'), true);
    })();
    """

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.userContentController.add(context.coordinator, name: "pet")
        config.userContentController.addUserScript(
            WKUserScript(source: Self.script, injectionTime: .atDocumentStart, forMainFrameOnly: true))

        let web = WKWebView(frame: .zero, configuration: config)
        web.isOpaque = false
        web.backgroundColor = .black
        web.navigationDelegate = context.coordinator

        let address = "https://www.tiktok.com/player/v1/\(Self.videoID)?autoplay=1&rel=0&loop=0&progress_bar=0"
        web.load(URLRequest(url: URL(string: address)!))
        return web
    }

    func updateUIView(_ web: WKWebView, context: Context) {}

    static func dismantleUIView(_ web: WKWebView, coordinator: Coordinator) {
        web.navigationDelegate = nil
        web.configuration.userContentController.removeScriptMessageHandler(forName: "pet")
        web.loadHTMLString("", baseURL: nil)
    }

    final class Coordinator: NSObject, WKScriptMessageHandler, WKNavigationDelegate {
        let onEnded: (String?) -> Void
        init(onEnded: @escaping (String?) -> Void) { self.onEnded = onEnded }

        func userContentController(_ c: WKUserContentController, didReceive message: WKScriptMessage) {
            let text = message.body as? String ?? "Unknown error"
            onEnded(text == "ended" ? nil : text)
        }

        func webView(_ w: WKWebView, didFailProvisionalNavigation n: WKNavigation!, withError error: Error) {
            onEnded(error.localizedDescription)
        }

        func webView(_ w: WKWebView, decidePolicyFor response: WKNavigationResponse,
                     decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void) {
            if response.isForMainFrame,
               let http = response.response as? HTTPURLResponse, http.statusCode >= 400 {
                onEnded("TikTok page error \(http.statusCode)")
            }
            decisionHandler(.allow)
        }
    }
}
