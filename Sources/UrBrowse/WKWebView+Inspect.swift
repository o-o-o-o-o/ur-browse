import AppKit
import WebKit

extension WKWebView {
    /// Expose this web view in Safari → Develop → [machine] → ur-Browse.
    func enableInspection() {
        if #available(macOS 13.3, *) {
            isInspectable = true
        }
    }
}

/// WKWebView subclass with a custom right-click menu.
/// `willOpenMenu` is NOT called by WebKit on macOS — it uses an internal subview as the
/// `forView:` argument to `NSMenu.popUpContextMenu`, so overriding it on WKWebView has no
/// effect. Overriding `rightMouseDown` is the reliable alternative.
class BrowseWebView: WKWebView {
    var onCopyURL:        (() -> Void)?
    var onOpenExternally: (() -> Void)?
    var swipe: SwipeRecognizer?

    override func touchesBegan(with event: NSEvent)     { super.touchesBegan(with: event);     track(event) }
    override func touchesMoved(with event: NSEvent)     { super.touchesMoved(with: event);     track(event) }
    override func touchesEnded(with event: NSEvent)     { super.touchesEnded(with: event);     track(event) }
    override func touchesCancelled(with event: NSEvent) { super.touchesCancelled(with: event); track(event) }

    /// Sends `ur-swipe` to the page; a slip decides what a direction does.
    private func track(_ event: NSEvent) {
        // y is scaled to trackpad widths, else a wide trackpad turns a sideways swipe into up or down.
        let touches = event.touches(matching: .touching, in: nil).map { touch in
            let p = touch.normalizedPosition, size = touch.deviceSize
            return (AnyHashable(touch.identity as! NSObject), CGPoint(x: p.x, y: p.y * size.height / size.width))
        }
        guard let direction = swipe?.update(Dictionary(uniqueKeysWithValues: touches)) else { return }
        evaluateJavaScript("dispatchEvent(new CustomEvent('ur-swipe',{detail:{direction:'\(direction.rawValue)'}}))")
    }

    override func rightMouseDown(with event: NSEvent) {
        let menu = NSMenu()

        if canGoBack    { menu.add("Back",    #selector(goBackAction),    target: self) }
        if canGoForward { menu.add("Forward", #selector(goForwardAction), target: self) }
        menu.add("Reload",   #selector(reloadAction), target: self)

        menu.addItem(.separator())
        menu.add("Copy URL", #selector(doCopyURL), target: self)

        let ext = NSMenuItem(title: "Open Externally", action: #selector(doOpenExternally), keyEquivalent: "O")
        ext.keyEquivalentModifierMask = [.command, .shift]
        ext.target = self
        menu.addItem(ext)

        NSMenu.popUpContextMenu(menu, with: event, for: self)
    }

    @objc private func goBackAction()     { _ = goBack() }
    @objc private func goForwardAction()  { _ = goForward() }
    @objc private func reloadAction()     { _ = reload() }
    @objc private func doCopyURL()        { onCopyURL?() }
    @objc private func doOpenExternally() { onOpenExternally?() }
}

private extension NSMenu {
    func add(_ title: String, _ sel: Selector, target: AnyObject? = nil) {
        let item = NSMenuItem(title: title, action: sel, keyEquivalent: "")
        item.target = target
        addItem(item)
    }
}
