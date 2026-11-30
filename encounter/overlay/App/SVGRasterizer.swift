#if !os(tvOS)
import Foundation
import WebKit

/// Rasterizes an SVG badge through WebKit's canvas, so the pack's CSS classes, gradients, clip paths and
/// embedded images render exactly as Safari draws them — something ImageIO cannot do. The SVG is loaded as
/// an image (not a document), so any script inside it never executes. Results are cached by URL, so a badge
/// rasterizes once and scrolling never repeats the work.
@MainActor
final class SVGRasterizer {
    static let shared = SVGRasterizer()

    private let webView: WKWebView
    // WKWebView holds its delegate / script handler weakly, so keep them alive here.
    private let receiver = Receiver()
    private let navigation = Navigator()
    private var pending: [String: CheckedContinuation<CGImage?, Never>] = [:]
    private var readyWaiters: [CheckedContinuation<Void, Never>] = []
    private var ready = false
    private let cache = NSCache<NSString, CGImage>()

    private init() {
        let controller = WKUserContentController()
        controller.add(receiver, name: "svgRaster")
        let config = WKWebViewConfiguration()
        config.userContentController = controller
        webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = navigation
        receiver.owner = self
        navigation.owner = self
        webView.loadHTMLString("<html><body></body></html>", baseURL: nil)
    }

    /// Converts `svg` into a CGImage no larger than `maxPixels` on its long side. `url` is the cache key
    /// (the badge's image address), so repeated matches of the same rule reuse the decoded image.
    func rasterize(_ svg: Data, url: String, maxPixels: Int = 320) async -> CGImage? {
        let key = url as NSString
        if let hit = cache.object(forKey: key) { return hit }
        if !ready {
            await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                readyWaiters.append(continuation)
            }
        }

        let id = UUID().uuidString
        let script = """
        (function () {
          var id = "\(id)", b64 = "\(svg.base64EncodedString())", size = \(maxPixels);
          function fail() { window.webkit.messageHandlers.svgRaster.postMessage({ id: id, png: null }); }
          try {
            var bin = atob(b64), bytes = new Uint8Array(bin.length);
            for (var i = 0; i < bin.length; i++) { bytes[i] = bin.charCodeAt(i); }
            var blobUrl = URL.createObjectURL(new Blob([bytes], { type: "image/svg+xml" }));
            var img = new Image();
            img.onload = function () {
              try {
                var w = img.naturalWidth || size, h = img.naturalHeight || size;
                var s = Math.min(1, size / Math.max(w, h));
                var canvas = document.createElement("canvas");
                canvas.width = Math.max(1, Math.round(w * s));
                canvas.height = Math.max(1, Math.round(h * s));
                canvas.getContext("2d").drawImage(img, 0, 0, canvas.width, canvas.height);
                window.webkit.messageHandlers.svgRaster.postMessage({
                  id: id, png: canvas.toDataURL("image/png").split(",")[1]
                });
              } catch (e) { fail(); }
            };
            img.onerror = fail;
            img.src = blobUrl;
          } catch (e) { fail(); }
        })();
        """
        let image = await withCheckedContinuation { (continuation: CheckedContinuation<CGImage?, Never>) in
            pending[id] = continuation
            webView.evaluateJavaScript(script, completionHandler: nil)
        }
        if let image { cache.setObject(image, forKey: key) }
        return image
    }

    fileprivate func markReady() {
        ready = true
        let waiters = readyWaiters
        readyWaiters.removeAll()
        for waiter in waiters { waiter.resume() }
    }

    fileprivate func finish(id: String, png: String?) {
        guard let continuation = pending.removeValue(forKey: id) else { return }
        guard let png,
              let data = Data(base64Encoded: png),
              let source = CGImageSourceCreateWithData(data as CFData, nil),
              let cg = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
            continuation.resume(returning: nil)
            return
        }
        continuation.resume(returning: cg)
    }
}

/// WebKit invokes its delegates on the main thread. `assumeIsolated` keeps the @MainActor calls below valid
/// whether or not this SDK annotates the delegate requirements as @MainActor, without capturing non-Sendable self
/// in a @Sendable Task closure.
private final class Receiver: NSObject, WKScriptMessageHandler {
    weak var owner: SVGRasterizer?
    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let body = message.body as? [String: Any], let id = body["id"] as? String else { return }
        let png = body["png"] as? String
        MainActor.assumeIsolated { owner?.finish(id: id, png: png) }
    }
}

private final class Navigator: NSObject, WKNavigationDelegate {
    weak var owner: SVGRasterizer?
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        MainActor.assumeIsolated { owner?.markReady() }
    }
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        MainActor.assumeIsolated { owner?.markReady() }
    }
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        MainActor.assumeIsolated { owner?.markReady() }
    }
}
#endif
