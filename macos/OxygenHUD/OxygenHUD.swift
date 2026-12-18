import Cocoa
import Carbon
import UserNotifications

// MARK: - Hotkey Configuration

struct HotkeyConfig: Codable {
    var modifiers: [String]
    var key: String

    static let defaultConfig = HotkeyConfig(modifiers: ["control", "option"], key: "d")

    var carbonModifiers: UInt32 {
        var mask: UInt32 = 0
        for raw in modifiers {
            switch raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
            case "command", "cmd", "meta", "super":
                mask |= UInt32(cmdKey)
            case "option", "opt", "alt":
                mask |= UInt32(optionKey)
            case "control", "ctrl":
                mask |= UInt32(controlKey)
            case "shift":
                mask |= UInt32(shiftKey)
            default:
                break
            }
        }
        return mask
    }

    var carbonKeyCode: UInt32? {
        let map: [String: Int] = [
            "a": kVK_ANSI_A, "b": kVK_ANSI_B, "c": kVK_ANSI_C, "d": kVK_ANSI_D,
            "e": kVK_ANSI_E, "f": kVK_ANSI_F, "g": kVK_ANSI_G, "h": kVK_ANSI_H,
            "i": kVK_ANSI_I, "j": kVK_ANSI_J, "k": kVK_ANSI_K, "l": kVK_ANSI_L,
            "m": kVK_ANSI_M, "n": kVK_ANSI_N, "o": kVK_ANSI_O, "p": kVK_ANSI_P,
            "q": kVK_ANSI_Q, "r": kVK_ANSI_R, "s": kVK_ANSI_S, "t": kVK_ANSI_T,
            "u": kVK_ANSI_U, "v": kVK_ANSI_V, "w": kVK_ANSI_W, "x": kVK_ANSI_X,
            "y": kVK_ANSI_Y, "z": kVK_ANSI_Z,
            "0": kVK_ANSI_0, "1": kVK_ANSI_1, "2": kVK_ANSI_2, "3": kVK_ANSI_3,
            "4": kVK_ANSI_4, "5": kVK_ANSI_5, "6": kVK_ANSI_6, "7": kVK_ANSI_7,
            "8": kVK_ANSI_8, "9": kVK_ANSI_9,
            "-": kVK_ANSI_Minus, "=": kVK_ANSI_Equal, "[": kVK_ANSI_LeftBracket,
            "]": kVK_ANSI_RightBracket, "\\": kVK_ANSI_Backslash, ";": kVK_ANSI_Semicolon,
            "'": kVK_ANSI_Quote, ",": kVK_ANSI_Comma, ".": kVK_ANSI_Period,
            "/": kVK_ANSI_Slash, "`": kVK_ANSI_Grave,
            "space": kVK_Space, "tab": kVK_Tab, "escape": kVK_Escape, "esc": kVK_Escape,
            "return": kVK_Return, "enter": kVK_Return,
            "f1": kVK_F1, "f2": kVK_F2, "f3": kVK_F3, "f4": kVK_F4,
            "f5": kVK_F5, "f6": kVK_F6, "f7": kVK_F7, "f8": kVK_F8,
            "f9": kVK_F9, "f10": kVK_F10, "f11": kVK_F11, "f12": kVK_F12,
            "f13": kVK_F13, "f14": kVK_F14, "f15": kVK_F15, "f16": kVK_F16,
            "f17": kVK_F17, "f18": kVK_F18, "f19": kVK_F19, "f20": kVK_F20,
        ]
        guard let code = map[key.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()] else {
            return nil
        }
        return UInt32(code)
    }

    var displayString: String {
        let lowerMods = Set(modifiers.map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() })
        var out = ""
        if lowerMods.contains("control") || lowerMods.contains("ctrl") { out += "⌃" }
        if lowerMods.contains("option") || lowerMods.contains("opt") || lowerMods.contains("alt") { out += "⌥" }
        if lowerMods.contains("shift") { out += "⇧" }
        if lowerMods.contains("command") || lowerMods.contains("cmd") || lowerMods.contains("meta") { out += "⌘" }
        out += key.uppercased()
        return out
    }
}

struct HUDPosition: Codable {
    var x: Double
    var y: Double
}

struct HUDPrefs: Codable {
    var visible: Bool
}

struct ToggleResult: Decodable {
    let state: String
    let stopped: Int?
}

// MARK: - Non-activating Draggable HUD Components

final class FloatingHUDPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

final class DraggableEffectView: NSVisualEffectView {
    var contextMenuProvider: (() -> NSMenu)?

    override var mouseDownCanMoveWindow: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func hitTest(_ point: NSPoint) -> NSView? {
        guard let hit = super.hitTest(point) else { return nil }
        if hit is NSButton {
            return hit
        }
        return self
    }

    override func menu(for event: NSEvent) -> NSMenu? {
        return contextMenuProvider?()
    }
}

final class HUDPillButton: NSButton {
    private var trackingAreaRef: NSTrackingArea?
    private var isHovered = false
    private var activeFill: NSColor?
    private var activeTextColor: NSColor = .white
    private var idleTextColor: NSColor = .labelColor

    override var mouseDownCanMoveWindow: Bool { false }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    init(title: String, target: AnyObject?, action: Selector) {
        super.init(frame: .zero)
        self.title = title
        self.target = target
        self.action = action
        self.isBordered = false
        self.bezelStyle = .regularSquare
        self.setButtonType(.momentaryChange)
        self.wantsLayer = true
        self.layer?.cornerRadius = 11
        self.layer?.masksToBounds = true
        self.font = NSFont.systemFont(ofSize: 11, weight: .semibold)
        self.refusesFirstResponder = true
        updateAppearance()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) not supported")
    }

    func setVisualState(activeFill: NSColor?, activeTextColor: NSColor = .white) {
        self.activeFill = activeFill
        self.activeTextColor = activeTextColor
        updateAppearance()
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let existing = trackingAreaRef {
            removeTrackingArea(existing)
        }
        let area = NSTrackingArea(
            rect: bounds,
            options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(area)
        trackingAreaRef = area
    }

    override func mouseEntered(with event: NSEvent) {
        isHovered = true
        updateAppearance()
    }

    override func mouseExited(with event: NSEvent) {
        isHovered = false
        updateAppearance()
    }

    private func updateAppearance() {
        let fg: NSColor
        if let fill = activeFill {
            layer?.backgroundColor = (isHovered ? fill.blended(withFraction: 0.15, of: .white) ?? fill : fill).cgColor
            fg = activeTextColor
        } else {
            let hoverBg = NSColor.labelColor.withAlphaComponent(isHovered ? 0.14 : 0.05)
            layer?.backgroundColor = hoverBg.cgColor
            fg = idleTextColor.withAlphaComponent(isHovered ? 0.95 : 0.72)
        }

        let para = NSMutableParagraphStyle()
        para.alignment = .center
        attributedTitle = NSAttributedString(
            string: title,
            attributes: [
                .font: NSFont.systemFont(ofSize: 11, weight: .semibold),
                .foregroundColor: fg,
                .paragraphStyle: para,
            ]
        )
    }
}

final class DragGripView: NSView {
    override var mouseDownCanMoveWindow: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        NSColor.secondaryLabelColor.withAlphaComponent(0.55).setFill()
        let cols: [CGFloat] = [3, 8]
        let rows: [CGFloat] = [5, 10, 15]
        for x in cols {
            for y in rows {
                NSBezierPath(ovalIn: NSRect(x: x, y: y, width: 2.3, height: 2.3)).fill()
            }
        }
    }
}

// MARK: - Moveable Floating HUD Controller

final class FloatingHUDController: NSObject, NSWindowDelegate {
    private let positionFile: URL
    private let panel: FloatingHUDPanel
    private let effectView: DraggableEffectView
    private let dotView: NSView
    private let titleLabel: NSTextField
    private let onButton: HUDPillButton
    private let startButton: HUDPillButton
    private let offButton: HUDPillButton

    var onSelectOn: (() -> Void)?
    var onSelectStart: (() -> Void)?
    var onSelectOff: (() -> Void)?
    var contextMenuProvider: (() -> NSMenu)? {
        didSet { effectView.contextMenuProvider = contextMenuProvider }
    }

    var isVisible: Bool { panel.isVisible }

    init(positionFile: URL) {
        self.positionFile = positionFile

        let width: CGFloat = 290
        let height: CGFloat = 42

        panel = FloatingHUDPanel(
            contentRect: NSRect(x: 0, y: 0, width: width, height: height),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.isFloatingPanel = true
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        panel.isMovableByWindowBackground = true
        panel.hidesOnDeactivate = false

        effectView = DraggableEffectView(frame: NSRect(x: 0, y: 0, width: width, height: height))
        effectView.material = .hudWindow
        effectView.blendingMode = .behindWindow
        effectView.state = .active
        effectView.wantsLayer = true
        effectView.layer?.cornerRadius = height / 2.0
        effectView.layer?.masksToBounds = true
        effectView.layer?.borderWidth = 0.75
        effectView.layer?.borderColor = NSColor.labelColor.withAlphaComponent(0.16).cgColor

        let grip = DragGripView(frame: NSRect(x: 10, y: 10, width: 13, height: 22))
        effectView.addSubview(grip)

        dotView = NSView(frame: NSRect(x: 27, y: 16, width: 10, height: 10))
        dotView.wantsLayer = true
        dotView.layer?.cornerRadius = 5
        effectView.addSubview(dotView)

        titleLabel = NSTextField(labelWithString: "Oxygen")
        titleLabel.font = NSFont.systemFont(ofSize: 12.5, weight: .semibold)
        titleLabel.textColor = .labelColor
        titleLabel.frame = NSRect(x: 43, y: 12.5, width: 60, height: 17)
        effectView.addSubview(titleLabel)

        let divider = NSView(frame: NSRect(x: 107, y: 11, width: 1, height: 20))
        divider.wantsLayer = true
        divider.layer?.backgroundColor = NSColor.separatorColor.withAlphaComponent(0.55).cgColor
        effectView.addSubview(divider)

        onButton = HUDPillButton(title: "ON", target: nil, action: #selector(handleOnClick))
        startButton = HUDPillButton(title: "START", target: nil, action: #selector(handleStartClick))
        offButton = HUDPillButton(title: "OFF", target: nil, action: #selector(handleOffClick))

        onButton.frame = NSRect(x: 116, y: 9, width: 46, height: 24)
        startButton.frame = NSRect(x: 167, y: 9, width: 62, height: 24)
        offButton.frame = NSRect(x: 234, y: 9, width: 46, height: 24)

        onButton.toolTip = "Enable Oxygen MCP access"
        startButton.toolTip = "Turn ON & launch interactive Oxygen session"
        offButton.toolTip = "Disable Oxygen MCP access & stop active Oxygen processes"

        effectView.addSubview(onButton)
        effectView.addSubview(startButton)
        effectView.addSubview(offButton)

        panel.contentView = effectView

        super.init()

        onButton.target = self
        startButton.target = self
        offButton.target = self
        panel.delegate = self

        restoreOrDefaultPosition()
    }

    @objc private func handleOnClick() { onSelectOn?() }
    @objc private func handleStartClick() { onSelectStart?() }
    @objc private func handleOffClick() { onSelectOff?() }

    func show() {
        ensureOnScreen()
        panel.orderFrontRegardless()
    }

    func hide() {
        panel.orderOut(nil)
    }

    func update(isOn: Bool, sessionRunning: Bool, hotkeyText: String) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }

            if !isOn {
                self.dotView.layer?.backgroundColor = NSColor.systemRed.cgColor
                self.onButton.setVisualState(activeFill: nil)
                self.startButton.title = "START"
                self.startButton.setVisualState(activeFill: nil)
                self.offButton.setVisualState(activeFill: NSColor.systemRed.withAlphaComponent(0.88))
            } else if sessionRunning {
                self.dotView.layer?.backgroundColor = NSColor.systemBlue.cgColor
                self.onButton.setVisualState(activeFill: NSColor.systemGreen.withAlphaComponent(0.28), activeTextColor: .systemGreen)
                self.startButton.title = "LIVE"
                self.startButton.setVisualState(activeFill: NSColor.systemBlue.withAlphaComponent(0.9))
                self.offButton.setVisualState(activeFill: nil)
            } else {
                self.dotView.layer?.backgroundColor = NSColor.systemGreen.cgColor
                self.onButton.setVisualState(activeFill: NSColor.systemGreen.withAlphaComponent(0.88))
                self.startButton.title = "START"
                self.startButton.setVisualState(activeFill: nil)
                self.offButton.setVisualState(activeFill: nil)
            }

            self.titleLabel.toolTip = "Drag anywhere on pill to move • Hotkey: \(hotkeyText)"
        }
    }

    func pulseBorder(isOn: Bool) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            let accent = isOn ? NSColor.systemGreen : NSColor.systemRed
            self.effectView.layer?.borderWidth = 1.4
            self.effectView.layer?.borderColor = accent.withAlphaComponent(0.75).cgColor
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { [weak self] in
                self?.effectView.layer?.borderWidth = 0.75
                self?.effectView.layer?.borderColor = NSColor.labelColor.withAlphaComponent(0.16).cgColor
            }
        }
    }

    func resetPosition() {
        let origin = defaultOrigin()
        panel.setFrameOrigin(origin)
        savePosition(origin)
    }

    private func defaultOrigin() -> NSPoint {
        let screen = NSScreen.main ?? NSScreen.screens.first
        guard let visible = screen?.visibleFrame else {
            return NSPoint(x: 100, y: 100)
        }
        let size = panel.frame.size
        let x = visible.midX - size.width / 2.0
        let y = visible.maxY - size.height - 24.0
        return NSPoint(x: round(x), y: round(y))
    }

    private func restoreOrDefaultPosition() {
        if let data = try? Data(contentsOf: positionFile),
           let saved = try? JSONDecoder().decode(HUDPosition.self, from: data) {
            panel.setFrameOrigin(NSPoint(x: saved.x, y: saved.y))
            ensureOnScreen()
        } else {
            panel.setFrameOrigin(defaultOrigin())
        }
    }

    private func ensureOnScreen() {
        let frame = panel.frame
        let intersectsAny = NSScreen.screens.contains { screen in
            screen.visibleFrame.intersects(frame.insetBy(dx: 16, dy: 10))
        }
        if !intersectsAny {
            panel.setFrameOrigin(defaultOrigin())
        }
    }

    private func savePosition(_ origin: NSPoint) {
        let pos = HUDPosition(x: Double(origin.x), y: Double(origin.y))
        if let data = try? JSONEncoder().encode(pos) {
            try? data.write(to: positionFile, options: .atomic)
        }
    }

    func windowDidMove(_ notification: Notification) {
        savePosition(panel.frame.origin)
    }
}

// MARK: - Brief Toast (used when persistent HUD is hidden)

final class HUDToastController {
    private var panel: NSPanel?
    private var dismissWorkItem: DispatchWorkItem?
    private var dotView: NSView?
    private var titleLabel: NSTextField?
    private var subtitleLabel: NSTextField?

    func show(isOn: Bool, subtitle: String) {
        DispatchQueue.main.async { [weak self] in
            self?.presentOnMain(isOn: isOn, subtitle: subtitle)
        }
    }

    private func presentOnMain(isOn: Bool, subtitle: String) {
        dismissWorkItem?.cancel()

        let panel = ensurePanel()
        titleLabel?.stringValue = isOn ? "Oxygen ON" : "Oxygen OFF"
        subtitleLabel?.stringValue = subtitle
        dotView?.layer?.backgroundColor = (isOn ? NSColor.systemGreen : NSColor.systemRed).cgColor

        let screen = screenWithMouse() ?? NSScreen.main ?? NSScreen.screens.first
        if let screen = screen {
            let visible = screen.visibleFrame
            let size = panel.frame.size
            let x = visible.midX - size.width / 2.0
            let y = visible.maxY - size.height - 28.0
            panel.setFrameOrigin(NSPoint(x: round(x), y: round(y)))
        }

        panel.alphaValue = 0.0
        panel.orderFrontRegardless()

        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.14
            panel.animator().alphaValue = 1.0
        }

        let work = DispatchWorkItem { [weak self, weak panel] in
            guard let panel = panel else { return }
            NSAnimationContext.runAnimationGroup({ ctx in
                ctx.duration = 0.28
                panel.animator().alphaValue = 0.0
            }, completionHandler: {
                if self?.dismissWorkItem?.isCancelled == false {
                    panel.orderOut(nil)
                }
            })
        }
        dismissWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.45, execute: work)
    }

    private func screenWithMouse() -> NSScreen? {
        let mouse = NSEvent.mouseLocation
        return NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) }
    }

    private func ensurePanel() -> NSPanel {
        if let existing = panel {
            return existing
        }

        let width: CGFloat = 264
        let height: CGFloat = 62
        let p = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: width, height: height),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        p.isOpaque = false
        p.backgroundColor = .clear
        p.hasShadow = true
        p.ignoresMouseEvents = true
        p.level = .statusBar
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        p.isMovable = false

        let effect = NSVisualEffectView(frame: NSRect(x: 0, y: 0, width: width, height: height))
        effect.material = .hudWindow
        effect.blendingMode = .behindWindow
        effect.state = .active
        effect.wantsLayer = true
        effect.layer?.cornerRadius = 16
        effect.layer?.masksToBounds = true
        effect.layer?.borderWidth = 0.5
        effect.layer?.borderColor = NSColor.white.withAlphaComponent(0.18).cgColor

        let dot = NSView(frame: NSRect(x: 18, y: 24, width: 14, height: 14))
        dot.wantsLayer = true
        dot.layer?.cornerRadius = 7
        effect.addSubview(dot)

        let title = NSTextField(labelWithString: "Oxygen ON")
        title.font = NSFont.systemFont(ofSize: 15, weight: .semibold)
        title.textColor = .labelColor
        title.frame = NSRect(x: 42, y: 31, width: width - 56, height: 20)
        effect.addSubview(title)

        let sub = NSTextField(labelWithString: "MCP enabled")
        sub.font = NSFont.systemFont(ofSize: 11.5, weight: .regular)
        sub.textColor = .secondaryLabelColor
        sub.lineBreakMode = .byTruncatingTail
        sub.frame = NSRect(x: 42, y: 12, width: width - 56, height: 16)
        effect.addSubview(sub)

        p.contentView = effect

        self.panel = p
        self.dotView = dot
        self.titleLabel = title
        self.subtitleLabel = sub
        return p
    }
}

// MARK: - C Callbacks

private func oxygenHotKeyHandler(
    _ nextHandler: EventHandlerCallRef?,
    _ event: EventRef?,
    _ userData: UnsafeMutableRawPointer?
) -> OSStatus {
    DispatchQueue.main.async {
        AppDelegate.shared?.handleHotKeyPressed()
    }
    return noErr
}

private func oxygenDarwinNotifyCallback(
    _ center: CFNotificationCenter?,
    _ observer: UnsafeMutableRawPointer?,
    _ name: CFNotificationName?,
    _ object: UnsafeRawPointer?,
    _ userInfo: CFDictionary?
) {
    DispatchQueue.main.async {
        AppDelegate.shared?.handleExternalStateChange()
    }
}

private func oxygenShowHUDNotifyCallback(
    _ center: CFNotificationCenter?,
    _ observer: UnsafeMutableRawPointer?,
    _ name: CFNotificationName?,
    _ object: UnsafeRawPointer?,
    _ userInfo: CFDictionary?
) {
    DispatchQueue.main.async {
        AppDelegate.shared?.showHUDFromExternal()
    }
}

// MARK: - AppDelegate

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    static weak var shared: AppDelegate?

    private let homeDir = FileManager.default.homeDirectoryForCurrentUser
    private var configDir: URL { homeDir.appendingPathComponent(".config/oxygen") }
    private var stateFile: URL { configDir.appendingPathComponent("mcp.state") }
    private var hotkeyFile: URL { configDir.appendingPathComponent("hotkey.json") }
    private var hudPositionFile: URL { configDir.appendingPathComponent("hud_position.json") }
    private var hudPrefsFile: URL { configDir.appendingPathComponent("hud_prefs.json") }
    private var startCommandFile: URL { configDir.appendingPathComponent("start-session.command") }
    private var toggleBin: URL { homeDir.appendingPathComponent(".local/bin/oxygen-toggle") }

    private var statusItem: NSStatusItem!
    private var statusMenuItem: NSMenuItem!
    private var toggleMenuItem: NSMenuItem!
    private var hudToggleMenuItem: NSMenuItem!
    private var hotkeyMenuItem: NSMenuItem!

    private var floatingHUD: FloatingHUDController!
    private var toast = HUDToastController()

    private var hotKeyRef: EventHotKeyRef?
    private var eventHandlerRef: EventHandlerRef?
    private var currentConfig: HotkeyConfig = .defaultConfig
    private var isOn: Bool = true
    private var sessionRunning: Bool = false
    private var hudVisible: Bool = true
    private var isBusy: Bool = false
    private var pollTimer: Timer?
    private let workQueue = DispatchQueue(label: "com.oxygen.hud.work", qos: .userInitiated)

    func applicationDidFinishLaunching(_ notification: Notification) {
        AppDelegate.shared = self

        if let bundleId = Bundle.main.bundleIdentifier {
            let others = NSRunningApplication.runningApplications(withBundleIdentifier: bundleId)
                .filter { $0.processIdentifier != ProcessInfo.processInfo.processIdentifier }
            if !others.isEmpty {
                CFNotificationCenterPostNotification(
                    CFNotificationCenterGetDarwinNotifyCenter(),
                    CFNotificationName("com.oxygen.hud.show" as CFString),
                    nil,
                    nil,
                    true
                )
                NSApp.terminate(nil)
                return
            }
        }

        ensureDefaultConfigFiles()
        isOn = readStateFromDisk()
        hudVisible = readHUDVisiblePref()

        setupFloatingHUD()
        setupMenuBar()
        installCarbonEventHandler()
        loadAndRegisterHotKey()
        registerDarwinNotifyObservers()
        requestNotificationAuthorization()

        if hudVisible {
            DispatchQueue.main.async { [weak self] in
                self?.floatingHUD.show()
            }
        }
        startSessionPollTimer()
    }

    func applicationWillTerminate(_ notification: Notification) {
        pollTimer?.invalidate()
        pollTimer = nil
        if let ref = hotKeyRef {
            UnregisterEventHotKey(ref)
            hotKeyRef = nil
        }
        let center = CFNotificationCenterGetDarwinNotifyCenter()
        let observer = Unmanaged.passUnretained(self).toOpaque()
        CFNotificationCenterRemoveObserver(
            center,
            observer,
            CFNotificationName("com.oxygen.hud.stateChanged" as CFString),
            nil
        )
        CFNotificationCenterRemoveObserver(
            center,
            observer,
            CFNotificationName("com.oxygen.hud.show" as CFString),
            nil
        )
    }

    // MARK: - Config & State

    private func ensureDefaultConfigFiles() {
        try? FileManager.default.createDirectory(at: configDir, withIntermediateDirectories: true)
        if !FileManager.default.fileExists(atPath: hotkeyFile.path) {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            if let data = try? encoder.encode(HotkeyConfig.defaultConfig) {
                try? data.write(to: hotkeyFile, options: .atomic)
            }
        }
        if !FileManager.default.fileExists(atPath: stateFile.path) {
            try? "on\n".write(to: stateFile, atomically: true, encoding: .utf8)
        }
    }

    private func readStateFromDisk() -> Bool {
        guard let raw = try? String(contentsOf: stateFile, encoding: .utf8) else {
            return true
        }
        let val = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return !["off", "0", "false", "disabled"].contains(val)
    }

    private func readHUDVisiblePref() -> Bool {
        guard let data = try? Data(contentsOf: hudPrefsFile),
              let prefs = try? JSONDecoder().decode(HUDPrefs.self, from: data) else {
            return true
        }
        return prefs.visible
    }

    private func saveHUDVisiblePref(_ visible: Bool) {
        if let data = try? JSONEncoder().encode(HUDPrefs(visible: visible)) {
            try? data.write(to: hudPrefsFile, options: .atomic)
        }
    }

    private func checkInteractiveSessionRunning() -> Bool {
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/usr/bin/pgrep")
        proc.arguments = ["-f", "/oxygen run"]
        proc.standardOutput = FileHandle.nullDevice
        proc.standardError = FileHandle.nullDevice
        do {
            try proc.run()
            proc.waitUntilExit()
            return proc.terminationStatus == 0
        } catch {
            return false
        }
    }

    private func startSessionPollTimer() {
        pollTimer = Timer.scheduledTimer(withTimeInterval: 2.5, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            self.workQueue.async {
                let running = self.checkInteractiveSessionRunning()
                DispatchQueue.main.async {
                    if running != self.sessionRunning {
                        self.sessionRunning = running
                        self.refreshUI()
                    }
                }
            }
        }
    }

    // MARK: - Floating HUD Setup

    private func setupFloatingHUD() {
        floatingHUD = FloatingHUDController(positionFile: hudPositionFile)
        floatingHUD.onSelectOn = { [weak self] in
            self?.performAction("on")
        }
        floatingHUD.onSelectStart = { [weak self] in
            self?.startInteractiveSession()
        }
        floatingHUD.onSelectOff = { [weak self] in
            self?.performAction("off")
        }
        floatingHUD.contextMenuProvider = { [weak self] in
            let menu = NSMenu()
            let resetItem = NSMenuItem(title: "Reset HUD Position", action: #selector(AppDelegate.resetHUDPosition), keyEquivalent: "")
            resetItem.target = self
            menu.addItem(resetItem)

            let hideItem = NSMenuItem(title: "Hide Floating HUD", action: #selector(AppDelegate.toggleHUDVisibility), keyEquivalent: "")
            hideItem.target = self
            menu.addItem(hideItem)

            menu.addItem(.separator())

            let editItem = NSMenuItem(title: "Edit Hotkey Config...", action: #selector(AppDelegate.openHotkeyConfig), keyEquivalent: "")
            editItem.target = self
            menu.addItem(editItem)

            let quitItem = NSMenuItem(title: "Quit Oxygen HUD", action: #selector(AppDelegate.quitApp), keyEquivalent: "")
            quitItem.target = self
            menu.addItem(quitItem)
            return menu
        }
    }

    // MARK: - Menu Bar

    private func setupMenuBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        let menu = NSMenu()
        menu.delegate = self

        statusMenuItem = NSMenuItem(title: "● Oxygen MCP: ON", action: nil, keyEquivalent: "")
        statusMenuItem.isEnabled = false
        menu.addItem(statusMenuItem)

        toggleMenuItem = NSMenuItem(title: "Turn Oxygen OFF", action: #selector(toggleFromMenu), keyEquivalent: "")
        toggleMenuItem.target = self
        menu.addItem(toggleMenuItem)

        let startMenuItem = NSMenuItem(title: "Start Oxygen Session (oxygen run)", action: #selector(startFromMenu), keyEquivalent: "")
        startMenuItem.target = self
        menu.addItem(startMenuItem)

        menu.addItem(.separator())

        hudToggleMenuItem = NSMenuItem(title: "Show Floating HUD", action: #selector(toggleHUDVisibility), keyEquivalent: "")
        hudToggleMenuItem.target = self
        menu.addItem(hudToggleMenuItem)

        let resetHUDItem = NSMenuItem(title: "Reset HUD Position", action: #selector(resetHUDPosition), keyEquivalent: "")
        resetHUDItem.target = self
        menu.addItem(resetHUDItem)

        menu.addItem(.separator())

        hotkeyMenuItem = NSMenuItem(title: "Global Hotkey: ⌃⌥D", action: nil, keyEquivalent: "")
        hotkeyMenuItem.isEnabled = false
        menu.addItem(hotkeyMenuItem)

        let editItem = NSMenuItem(title: "Edit Hotkey Config...", action: #selector(openHotkeyConfig), keyEquivalent: "")
        editItem.target = self
        menu.addItem(editItem)

        let reloadItem = NSMenuItem(title: "Reload Hotkey Config", action: #selector(reloadHotkeyConfig), keyEquivalent: "")
        reloadItem.target = self
        menu.addItem(reloadItem)

        menu.addItem(.separator())

        let quitItem = NSMenuItem(title: "Quit Oxygen HUD", action: #selector(quitApp), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        statusItem.menu = menu
        refreshUI()
    }

    func menuWillOpen(_ menu: NSMenu) {
        isOn = readStateFromDisk()
        refreshUI()
    }

    private func refreshUI() {
        let hotkeyText = currentConfig.displayString
        if let button = statusItem.button {
            let symbolName = isOn ? "power.circle.fill" : "power.circle"
            if let base = NSImage(systemSymbolName: symbolName, accessibilityDescription: "Oxygen HUD") {
                if isOn {
                    let color: NSColor = sessionRunning ? .systemBlue : .systemGreen
                    let cfg = NSImage.SymbolConfiguration(paletteColors: [color])
                    let img = base.withSymbolConfiguration(cfg) ?? base
                    img.isTemplate = false
                    button.image = img
                } else {
                    base.isTemplate = true
                    button.image = base
                }
            } else {
                button.title = isOn ? "O₂" : "O₂×"
            }
            button.toolTip = "Oxygen MCP: \(isOn ? "ON" : "OFF") (\(hotkeyText) to toggle)"
        }

        if !isOn {
            statusMenuItem.title = "○ Oxygen MCP: OFF"
        } else if sessionRunning {
            statusMenuItem.title = "● Oxygen: LIVE SESSION"
        } else {
            statusMenuItem.title = "● Oxygen MCP: ON"
        }

        toggleMenuItem.title = isOn ? "Turn Oxygen OFF (\(hotkeyText))" : "Turn Oxygen ON (\(hotkeyText))"
        hudToggleMenuItem.state = hudVisible ? .on : .off
        hotkeyMenuItem.title = "Global Hotkey: \(hotkeyText)"

        floatingHUD.update(isOn: isOn, sessionRunning: sessionRunning, hotkeyText: hotkeyText)
    }

    // MARK: - Carbon Global Hotkey

    private func installCarbonEventHandler() {
        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )
        InstallEventHandler(
            GetApplicationEventTarget(),
            oxygenHotKeyHandler,
            1,
            &eventType,
            nil,
            &eventHandlerRef
        )
    }

    private func loadAndRegisterHotKey() {
        if let ref = hotKeyRef {
            UnregisterEventHotKey(ref)
            hotKeyRef = nil
        }

        var loaded = HotkeyConfig.defaultConfig
        if let data = try? Data(contentsOf: hotkeyFile),
           let decoded = try? JSONDecoder().decode(HotkeyConfig.self, from: data),
           decoded.carbonKeyCode != nil,
           decoded.carbonModifiers != 0 {
            loaded = decoded
        }
        currentConfig = loaded

        guard let keyCode = loaded.carbonKeyCode else { return }
        let hotKeyID = EventHotKeyID(signature: OSType(0x4F585947), id: 1) // 'OXYG'
        let status = RegisterEventHotKey(
            keyCode,
            loaded.carbonModifiers,
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &hotKeyRef
        )
        if status != noErr {
            NSLog("OxygenHUD: RegisterEventHotKey failed with status %d", status)
        }
        refreshUI()
    }

    // MARK: - Darwin Notify Sync

    private func registerDarwinNotifyObservers() {
        let center = CFNotificationCenterGetDarwinNotifyCenter()
        let observer = Unmanaged.passUnretained(self).toOpaque()
        CFNotificationCenterAddObserver(
            center,
            observer,
            oxygenDarwinNotifyCallback,
            "com.oxygen.hud.stateChanged" as CFString,
            nil,
            .deliverImmediately
        )
        CFNotificationCenterAddObserver(
            center,
            observer,
            oxygenShowHUDNotifyCallback,
            "com.oxygen.hud.show" as CFString,
            nil,
            .deliverImmediately
        )
    }

    func handleExternalStateChange() {
        let diskState = readStateFromDisk()
        if diskState != isOn {
            isOn = diskState
            if !diskState {
                sessionRunning = false
            }
            refreshUI()
        }
    }

    func showHUDFromExternal() {
        hudVisible = true
        saveHUDVisiblePref(true)
        floatingHUD.show()
        refreshUI()
    }

    // MARK: - Notifications

    private func requestNotificationAuthorization() {
        guard Bundle.main.bundleIdentifier != nil else { return }
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert]) { _, _ in }
    }

    private func postSystemNotification(title: String, subtitle: String) {
        guard Bundle.main.bundleIdentifier != nil else { return }
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = subtitle
        let req = UNNotificationRequest(
            identifier: "com.oxygen.hud.status",
            content: content,
            trigger: nil
        )
        UNUserNotificationCenter.current().add(req, withCompletionHandler: nil)
    }

    // MARK: - Actions

    func handleHotKeyPressed() {
        performAction("toggle")
    }

    @objc private func toggleFromMenu() {
        performAction("toggle")
    }

    @objc private func startFromMenu() {
        startInteractiveSession()
    }

    @objc func toggleHUDVisibility() {
        hudVisible.toggle()
        saveHUDVisiblePref(hudVisible)
        if hudVisible {
            floatingHUD.show()
        } else {
            floatingHUD.hide()
        }
        refreshUI()
    }

    @objc func resetHUDPosition() {
        floatingHUD.resetPosition()
        if !hudVisible {
            hudVisible = true
            saveHUDVisiblePref(true)
            floatingHUD.show()
        }
        refreshUI()
    }

    @objc func openHotkeyConfig() {
        ensureDefaultConfigFiles()
        NSWorkspace.shared.open(hotkeyFile)
    }

    @objc private func reloadHotkeyConfig() {
        loadAndRegisterHotKey()
        if hudVisible {
            floatingHUD.pulseBorder(isOn: isOn)
        } else {
            toast.show(isOn: isOn, subtitle: "Hotkey set to \(currentConfig.displayString)")
        }
    }

    @objc func quitApp() {
        NSApp.terminate(nil)
    }

    private func startInteractiveSession() {
        guard !isBusy else { return }
        isBusy = true

        workQueue.async { [weak self] in
            guard let self = self else { return }
            if !self.isOn {
                _ = self.runToggleCLI("on")
            }
            let alreadyRunning = self.checkInteractiveSessionRunning()

            DispatchQueue.main.async {
                self.isOn = true
                self.isBusy = false
                if !alreadyRunning {
                    NSWorkspace.shared.open(self.startCommandFile)
                } else {
                    if let term = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.Terminal").first {
                        term.activate(options: [])
                    }
                }
                self.sessionRunning = true
                self.refreshUI()
                if self.hudVisible {
                    self.floatingHUD.pulseBorder(isOn: true)
                }
                self.postSystemNotification(
                    title: "Oxygen Started",
                    subtitle: alreadyRunning ? "Interactive session already running" : "Launched oxygen run in Terminal"
                )
            }
        }
    }

    private func runToggleCLI(_ action: String) -> (Bool, Int) {
        let proc = Process()
        proc.executableURL = toggleBin
        proc.arguments = [action, "--json"]
        let pipe = Pipe()
        proc.standardOutput = pipe
        proc.standardError = FileHandle.nullDevice

        do {
            try proc.run()
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            proc.waitUntilExit()
            if let parsed = try? JSONDecoder().decode(ToggleResult.self, from: data) {
                return (parsed.state == "on", parsed.stopped ?? 0)
            }
        } catch {
            NSLog("OxygenHUD: failed running oxygen-toggle %@: %@", action, error.localizedDescription)
        }
        return (readStateFromDisk(), 0)
    }

    private func performAction(_ action: String) {
        guard !isBusy else { return }
        isBusy = true

        workQueue.async { [weak self] in
            guard let self = self else { return }
            let (newOn, stoppedCount) = self.runToggleCLI(action)
            let running = newOn ? self.checkInteractiveSessionRunning() : false

            let subtitle: String
            if newOn {
                subtitle = "MCP access enabled"
            } else if stoppedCount > 0 {
                let noun = stoppedCount == 1 ? "process" : "processes"
                subtitle = "MCP disabled • \(stoppedCount) \(noun) stopped"
            } else {
                subtitle = "MCP access disabled"
            }

            DispatchQueue.main.async {
                self.isOn = newOn
                self.sessionRunning = running
                self.isBusy = false
                self.refreshUI()
                if self.hudVisible {
                    self.floatingHUD.pulseBorder(isOn: newOn)
                } else {
                    self.toast.show(isOn: newOn, subtitle: subtitle)
                }
                self.postSystemNotification(
                    title: newOn ? "Oxygen ON" : "Oxygen OFF",
                    subtitle: subtitle
                )
            }
        }
    }
}

// MARK: - Entry Point

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = AppDelegate()
app.delegate = delegate
app.run()
