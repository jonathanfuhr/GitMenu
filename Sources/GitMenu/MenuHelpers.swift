import AppKit

/// Menüeintrag, der beim Klick eine Closure ausführt.
@MainActor
final class ClosureMenuItem: NSMenuItem {
    private let handler: @MainActor () -> Void

    init(_ title: String, symbol: String? = nil, key: String = "", handler: @escaping @MainActor () -> Void) {
        self.handler = handler
        super.init(title: title, action: #selector(fire), keyEquivalent: key)
        target = self
        if let symbol { image = .symbol(symbol) }
    }

    @available(*, unavailable)
    required init(coder: NSCoder) {
        fatalError("init(coder:) wird nicht unterstützt")
    }

    @objc private func fire() {
        handler()
    }
}

extension NSMenu {
    /// Menü, dessen Einträge wir selbst aktivieren und deaktivieren.
    static func plain() -> NSMenu {
        let menu = NSMenu()
        menu.autoenablesItems = false
        return menu
    }

    func addSeparatorIfNeeded() {
        if let last = items.last, !last.isSeparatorItem { addItem(.separator()) }
    }
}

extension NSMenuItem {
    /// Ausgegrauter Hinweis ohne Aktion.
    static func info(_ title: String, symbol: String? = nil) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        item.isEnabled = false
        if let symbol { item.image = .symbol(symbol) }
        return item
    }
}

extension NSImage {
    static func symbol(_ name: String) -> NSImage? {
        NSImage(systemSymbolName: name, accessibilityDescription: nil)
    }
}
