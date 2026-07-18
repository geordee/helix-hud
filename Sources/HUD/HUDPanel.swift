import AppKit

/// Borderless, non-activating translucent panel pinned to the bottom-center
/// of the screen. It never takes focus, so the frontmost app keeps receiving
/// keystrokes while the HUD is visible.
final class HUDPanel: NSPanel {
    private var autoHideTimer: Timer?
    private var clickMonitor: Any?
    private var escapeKey: EscapeHotKey?

    init() {
        super.init(
            contentRect: .zero,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        level = .statusBar
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        hidesOnDeactivate = false
        isMovableByWindowBackground = true
        animationBehavior = .utilityWindow
    }

    override var canBecomeKey: Bool { false }

    func toggle() {
        if isVisible { hide() } else { show() }
    }

    func show() {
        let settings = Settings.load()
        contentView = HUDPanel.buildContent(settings: settings)

        guard let screen = NSScreen.main else { return }
        let maxWidth = screen.visibleFrame.width * settings.maxWidthFraction
        var size = contentView!.fittingSize
        size.width = min(size.width, maxWidth)
        let margin: CGFloat = 48
        let origin = NSPoint(
            x: screen.visibleFrame.midX - size.width / 2,
            y: screen.visibleFrame.minY + margin
        )
        setFrame(NSRect(origin: origin, size: size), display: true)
        orderFrontRegardless()

        autoHideTimer?.invalidate()
        if settings.autoHideSeconds > 0 {
            autoHideTimer = Timer.scheduledTimer(
                withTimeInterval: settings.autoHideSeconds, repeats: false
            ) { [weak self] _ in self?.hide() }
        }
        if escapeKey == nil {
            escapeKey = EscapeHotKey { [weak self] in self?.hide() }
        }
        if clickMonitor == nil {
            clickMonitor = NSEvent.addGlobalMonitorForEvents(
                matching: [.leftMouseDown, .rightMouseDown]
            ) { [weak self] _ in self?.hide() }
        }
    }

    func hide() {
        autoHideTimer?.invalidate()
        autoHideTimer = nil
        escapeKey = nil
        if let clickMonitor {
            NSEvent.removeMonitor(clickMonitor)
            self.clickMonitor = nil
        }
        orderOut(nil)
    }

    // MARK: - Content

    private static func buildContent(settings: Settings) -> NSView {
        let container = NSVisualEffectView()
        container.material = .hudWindow
        container.blendingMode = .behindWindow
        container.state = .active
        container.wantsLayer = true
        container.layer?.cornerRadius = 14
        container.layer?.masksToBounds = true
        container.layer?.borderWidth = 1
        container.layer?.borderColor = NSColor.separatorColor.withAlphaComponent(0.4).cgColor

        let columnsStack = NSStackView()
        columnsStack.orientation = .horizontal
        columnsStack.alignment = .top
        columnsStack.spacing = 36
        columnsStack.translatesAutoresizingMaskIntoConstraints = false

        let keyFont = NSFont.monospacedSystemFont(ofSize: settings.fontSize, weight: .semibold)
        let descFont = NSFont.monospacedSystemFont(ofSize: settings.fontSize, weight: .regular)

        // Fill column-major: read down each column, like a printed cheat sheet.
        let shortcuts = settings.shortcuts
        let columnCount = max(1, min(settings.columns, max(shortcuts.count, 1)))
        let rows = Int((Double(shortcuts.count) / Double(columnCount)).rounded(.up))

        for column in 0..<columnCount {
            let grid = NSGridView()
            grid.columnSpacing = 14
            grid.rowSpacing = 5
            let start = column * rows
            let end = min(start + rows, shortcuts.count)
            guard start < end else { break }
            for shortcut in shortcuts[start..<end] {
                let keyLabel = NSTextField(labelWithString: shortcut.key)
                keyLabel.font = keyFont
                keyLabel.textColor = .systemOrange
                let descLabel = NSTextField(labelWithString: shortcut.description)
                descLabel.font = descFont
                descLabel.textColor = .labelColor
                descLabel.lineBreakMode = .byTruncatingTail
                grid.addRow(with: [keyLabel, descLabel])
            }
            grid.column(at: 0).xPlacement = .trailing
            columnsStack.addArrangedSubview(grid)
        }

        if shortcuts.isEmpty {
            let empty = NSTextField(labelWithString:
                "No shortcuts configured — edit \(Settings.configFile.path)")
            empty.font = descFont
            empty.textColor = .secondaryLabelColor
            columnsStack.addArrangedSubview(empty)
        }

        let titleLabel = NSTextField(labelWithString: settings.title)
        titleLabel.font = NSFont.monospacedSystemFont(
            ofSize: settings.fontSize - 2, weight: .bold)
        titleLabel.textColor = .secondaryLabelColor

        let outerStack = NSStackView(views: [titleLabel, columnsStack])
        outerStack.orientation = .vertical
        outerStack.alignment = .leading
        outerStack.spacing = 10
        outerStack.translatesAutoresizingMaskIntoConstraints = false

        container.addSubview(outerStack)
        let padding: CGFloat = 22
        NSLayoutConstraint.activate([
            outerStack.topAnchor.constraint(equalTo: container.topAnchor, constant: padding - 4),
            outerStack.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -padding),
            outerStack.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: padding),
            outerStack.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -padding),
        ])
        return container
    }
}
