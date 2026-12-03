import AppKit

// tab-hud: the tab app launch layer's key map, shown while tab is held.
// Karabiner sends {"command":"down"|"up"} for tab and {"command":"pick","key":"p"} for a layer key with
// send_user_command; `tab-hud preview` shows it for 3 seconds.

let layerRule = "Use tab held as an app launch layer"
let configPath = NSHomeDirectory() + "/.config/karabiner/karabiner.json"
let socketPath = "/Library/Application Support/org.pqrs/tmp/user/\(getuid())/user_command_receiver.sock"

let tileSize = CGSize(width: 84, height: 60)
let tileGap: CGFloat = 5
let tileRadius: CGFloat = 3.2
let tilePadding: CGFloat = 9
// Glass renders past its frame, so tiles flush with the panel edge get their outer corners clipped.
let panelMargin: CGFloat = 16
let showDelay: TimeInterval = 0.3
let pillHeight: CGFloat = 36
let pillPadding: CGFloat = 14
// The pill waits this long after a pick, so an app that opens quickly never flashes it.
let pillDelay: TimeInterval = 0.25
let launchTimeout: TimeInterval = 10
// Made once: monospacedSystemFont called on every draw eventually returns a font that crashes
// CoreText ("attempt to insert nil object") after about a thousand draws.
let keyFont = NSFont.monospacedSystemFont(ofSize: 10.5, weight: .regular)
let nameFont = NSFont.systemFont(ofSize: 14, weight: .semibold)
let pillFont = NSFont.systemFont(ofSize: 13, weight: .medium)
let rows: [(offset: CGFloat, keys: [String])] = [
  (0, ["y", "u", "i", "o", "p"]),
  (22, ["h", "j", "k", "l", ";"]),
  (66, ["n", "m", ",", ".", "/"]),
]
let keyCodes = ["comma": ",", "period": ".", "slash": "/", "semicolon": ";"]

final class Bindings {
  private(set) var apps: [String: String] = [:]
  private var loadedAt: Date?

  func reloadIfChanged() {
    let modified = (try? FileManager.default.attributesOfItem(atPath: configPath))?[.modificationDate] as? Date
    guard modified != loadedAt else { return }
    loadedAt = modified
    apps = Self.parse()
  }

  private static func parse() -> [String: String] {
    guard let data = FileManager.default.contents(atPath: configPath),
          let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
          let profiles = root["profiles"] as? [[String: Any]],
          let profile = profiles.first(where: { $0["selected"] as? Bool == true }) ?? profiles.first,
          let rules = (profile["complex_modifications"] as? [String: Any])?["rules"] as? [[String: Any]],
          let rule = rules.first(where: { $0["description"] as? String == layerRule }),
          let manipulators = rule["manipulators"] as? [[String: Any]]
    else { return [:] }

    let pattern = try! NSRegularExpression(pattern: #"focus-solo\s+(?:'([^']+)'|"([^"]+)"|(\S+))"#)
    var apps: [String: String] = [:]
    for manipulator in manipulators {
      guard let code = (manipulator["from"] as? [String: Any])?["key_code"] as? String,
            let command = (manipulator["to"] as? [[String: Any]])?.lazy.compactMap({ $0["shell_command"] as? String }).first,
            let match = pattern.firstMatch(in: command, range: NSRange(command.startIndex..., in: command))
      else { continue }
      let name = (1...3).compactMap { Range(match.range(at: $0), in: command).map { String(command[$0]) } }.first
      apps[keyCodes[code] ?? code] = name
    }
    return apps
  }
}

final class FlippedView: NSView {
  override var isFlipped: Bool { true }
}

final class TileView: NSView {
  let key: String
  var app: String?
  var isRunning = false
  var isCurrent = false
  var isLoading = false {
    didSet {
      guard isLoading != oldValue else { return }
      isLoading ? spinner.startAnimation(nil) : spinner.stopAnimation(nil)
    }
  }
  private let spinner = NSProgressIndicator()
  private let flash = CALayer()

  init(key: String, frame: CGRect) {
    self.key = key
    super.init(frame: frame)
    wantsLayer = true
    layer?.cornerRadius = tileRadius
    layer?.masksToBounds = true

    flash.frame = bounds
    flash.opacity = 0
    layer?.addSublayer(flash)

    spinner.style = .spinning
    spinner.controlSize = .mini
    spinner.isDisplayedWhenStopped = false
    spinner.sizeToFit()
    spinner.setFrameOrigin(CGPoint(x: bounds.maxX - 8 - spinner.frame.width, y: 7))
    addSubview(spinner)
  }
  required init?(coder: NSCoder) { fatalError() }

  override var isFlipped: Bool { true }
  override func viewDidChangeEffectiveAppearance() { needsDisplay = true }

  func press() {
    effectiveAppearance.performAsCurrentDrawingAppearance {
      flash.backgroundColor = NSColor.labelColor.withAlphaComponent(0.16).cgColor
    }
    let fade = CABasicAnimation(keyPath: "opacity")
    fade.fromValue = 1
    fade.toValue = 0
    fade.duration = 0.18
    fade.timingFunction = CAMediaTimingFunction(name: .easeOut)
    flash.add(fade, forKey: "press")
  }

  // Names wider than the tile drop leading words first, so "Notion Calendar" reads "Calendar".
  private func fitted(_ name: String, _ attributes: [NSAttributedString.Key: Any], width: CGFloat) -> String {
    var words = name.split(separator: " ")
    while words.count > 1, (words.joined(separator: " ") as NSString).size(withAttributes: attributes).width > width {
      words.removeFirst()
    }
    return words.joined(separator: " ")
  }

  override func draw(_ dirtyRect: NSRect) {
    if isCurrent {
      NSColor.labelColor.withAlphaComponent(0.07).setFill()
      bounds.fill()
    }

    (key as NSString).draw(at: CGPoint(x: tilePadding, y: 7), withAttributes: [
      .font: keyFont, .foregroundColor: app == nil ? NSColor.quaternaryLabelColor : NSColor.secondaryLabelColor,
    ])
    guard let app else { return }

    let paragraph = NSMutableParagraphStyle()
    paragraph.lineBreakMode = .byTruncatingTail
    let attributes: [NSAttributedString.Key: Any] = [
      .font: nameFont, .kern: -0.35, .paragraphStyle: paragraph,
      .foregroundColor: isRunning ? NSColor.labelColor : NSColor.tertiaryLabelColor,
    ]
    let width = bounds.width - tilePadding * 2
    let height = ceil(nameFont.ascender - nameFont.descender)
    (fitted(app, attributes, width: width) as NSString).draw(
      in: CGRect(x: tilePadding, y: bounds.maxY - tilePadding - height, width: width, height: height),
      withAttributes: attributes)

    if isCurrent {
      NSColor.labelColor.setFill()
      NSBezierPath(roundedRect: CGRect(x: tilePadding, y: bounds.maxY - 8, width: width, height: 3),
                   xRadius: 1.5, yRadius: 1.5).fill()
    }
  }
}

final class KeyMap {
  let view: NSGlassEffectContainerView
  private(set) var tiles: [TileView] = []

  init() {
    let width = rows.map { $0.offset + tileSize.width * 5 + tileGap * 4 }.max()! + panelMargin * 2
    let height = tileSize.height * CGFloat(rows.count) + tileGap * CGFloat(rows.count - 1) + panelMargin * 2
    view = NSGlassEffectContainerView(frame: CGRect(x: 0, y: 0, width: width, height: height))
    view.spacing = 0
    let content = FlippedView(frame: view.bounds)
    view.contentView = content

    for (row, line) in rows.enumerated() {
      for (column, key) in line.keys.enumerated() {
        let origin = CGPoint(x: panelMargin + line.offset + CGFloat(column) * (tileSize.width + tileGap),
                             y: panelMargin + CGFloat(row) * (tileSize.height + tileGap))
        let glass = NSGlassEffectView(frame: CGRect(origin: origin, size: tileSize))
        glass.cornerRadius = tileRadius
        let tile = TileView(key: key, frame: glass.bounds)
        glass.contentView = tile
        content.addSubview(glass)
        tiles.append(tile)
      }
    }
  }

  func tile(for key: String) -> TileView? {
    tiles.first { $0.key == key }
  }

  func refresh(apps: [String: String], loading: String?) {
    let frontmost = NSWorkspace.shared.frontmostApplication?.localizedName?.lowercased()
    for tile in tiles {
      tile.app = apps[tile.key]
      tile.isRunning = tile.app.map(isRunning) ?? false
      tile.isCurrent = tile.app != nil && tile.app?.lowercased() == frontmost
      tile.isLoading = tile.key == loading
      tile.needsDisplay = true
    }
  }
}

func processes(_ name: String) -> [NSRunningApplication] {
  NSWorkspace.shared.runningApplications.filter {
    !$0.isTerminated && $0.localizedName?.caseInsensitiveCompare(name) == .orderedSame
  }
}

func isRunning(_ name: String) -> Bool {
  !processes(name).isEmpty
}

// Mail and the like keep running with every window closed, so "open" means a window is on screen.
func hasWindow(_ name: String) -> Bool {
  let pids = Set(processes(name).map(\.processIdentifier))
  guard !pids.isEmpty,
        let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]]
  else { return false }
  return windows.contains {
    ($0[kCGWindowLayer as String] as? Int) == 0 && ($0[kCGWindowOwnerPID as String] as? pid_t).map(pids.contains) == true
  }
}

final class HUDPanel: NSPanel {
  override var canBecomeKey: Bool { false }
  override var canBecomeMain: Bool { false }

  init(content: NSView) {
    super.init(contentRect: content.frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
    contentView = content
    level = .popUpMenu
    collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
    ignoresMouseEvents = true
    isOpaque = false
    backgroundColor = .clear
    hasShadow = false
    hidesOnDeactivate = false
    animationBehavior = .none
  }

  func present(size: CGSize) {
    let screen = NSScreen.main ?? NSScreen.screens[0]
    setFrame(CGRect(x: round(screen.frame.midX - size.width / 2), y: round(screen.frame.midY - size.height / 2),
                    width: size.width, height: size.height), display: true)
    alphaValue = 0
    orderFrontRegardless()
    NSAnimationContext.runAnimationGroup { context in
      context.duration = 0.09
      context.timingFunction = CAMediaTimingFunction(name: .easeOut)
      animator().alphaValue = 1
    }
  }
}

final class Pill {
  let panel: HUDPanel
  private let glass = NSGlassEffectView()
  private let spinner = NSProgressIndicator()
  private let label = NSTextField(labelWithString: "")

  init() {
    spinner.style = .spinning
    spinner.controlSize = .small
    spinner.sizeToFit()
    label.font = pillFont
    label.textColor = .labelColor
    let content = NSView()
    content.addSubview(spinner)
    content.addSubview(label)
    glass.contentView = content
    glass.cornerRadius = pillHeight / 2
    let container = NSView(frame: .zero)
    container.addSubview(glass)
    panel = HUDPanel(content: container)
  }

  func show(opening app: String) {
    label.stringValue = "Opening \(app)"
    label.sizeToFit()
    let width = ceil(pillPadding * 2 + spinner.frame.width + 8 + label.frame.width)
    glass.frame = CGRect(x: panelMargin, y: panelMargin, width: width, height: pillHeight)
    spinner.setFrameOrigin(CGPoint(x: pillPadding, y: round((pillHeight - spinner.frame.height) / 2)))
    label.setFrameOrigin(CGPoint(x: pillPadding + spinner.frame.width + 8, y: round((pillHeight - label.frame.height) / 2)))
    spinner.startAnimation(nil)
    panel.present(size: CGSize(width: width + panelMargin * 2, height: pillHeight + panelMargin * 2))
  }

  func hide() {
    spinner.stopAnimation(nil)
    panel.orderOut(nil)
  }
}

final class HUD {
  let bindings = Bindings()
  let keyMap = KeyMap()
  let panel: HUDPanel
  let pill = Pill()
  private var launching: (key: String, app: String, at: Date)?
  private var launchPoll: Timer?
  private var pendingPill: DispatchWorkItem?
  private var pendingShow: DispatchWorkItem?

  init() {
    panel = HUDPanel(content: keyMap.view)

    let workspace = NSWorkspace.shared.notificationCenter
    for name in [NSWorkspace.didActivateApplicationNotification, NSWorkspace.didLaunchApplicationNotification,
                 NSWorkspace.didTerminateApplicationNotification] {
      workspace.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in self?.redraw() }
    }
  }

  func show() {
    bindings.reloadIfChanged()
    keyMap.refresh(apps: bindings.apps, loading: launching?.key)
    pendingPill?.cancel()
    pill.hide()
    guard !panel.isVisible else { return }
    panel.present(size: keyMap.view.frame.size)
  }

  func hide() {
    panel.orderOut(nil)
  }

  // Timed here rather than with Karabiner's to_if_held_down, which a layer key cancels,
  // so tab-j then a longer hold still shows the map.
  func tabDown() {
    guard pendingShow == nil, !panel.isVisible else { return }
    let show = DispatchWorkItem { [weak self] in self?.show() }
    pendingShow = show
    DispatchQueue.main.asyncAfter(deadline: .now() + showDelay, execute: show)
  }

  func tabUp() {
    pendingShow?.cancel()
    pendingShow = nil
    hide()
    guard let launching else { return }
    let show = DispatchWorkItem { [weak self] in self?.pill.show(opening: launching.app) }
    pendingPill = show
    DispatchQueue.main.asyncAfter(deadline: .now() + max(0, pillDelay + launching.at.timeIntervalSinceNow), execute: show)
  }

  func pick(_ key: String) {
    bindings.reloadIfChanged()
    guard let app = bindings.apps[key] else { return }
    if panel.isVisible { keyMap.tile(for: key)?.press() }
    guard !hasWindow(app) else { return }

    endLaunch()
    let at = Date()
    launching = (key, app, at)
    // No notification fires when a window appears, so poll for it.
    launchPoll = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
      if hasWindow(app) || -at.timeIntervalSinceNow > launchTimeout { self?.endLaunch() }
    }
    redraw()
  }

  private func endLaunch() {
    guard launching != nil else { return }
    launching = nil
    launchPoll?.invalidate()
    launchPoll = nil
    pendingPill?.cancel()
    pill.hide()
    redraw()
  }

  private func redraw() {
    if panel.isVisible { keyMap.refresh(apps: bindings.apps, loading: launching?.key) }
  }
}

func message(from data: Data) -> (command: String, key: String?)? {
  if let object = try? JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed]) {
    if let dictionary = object as? [String: Any], let command = dictionary["command"] as? String {
      return (command, dictionary["key"] as? String)
    }
    if let string = object as? String { return (string, nil) }
  }
  return String(data: data, encoding: .utf8).map { ($0.trimmingCharacters(in: .whitespacesAndNewlines), nil) }
}

func listen(_ handle: @escaping (String, String?) -> Void) -> DispatchSourceRead {
  let fd = socket(AF_UNIX, SOCK_DGRAM, 0)
  guard fd >= 0 else { fatalError("tab-hud: socket failed: \(String(cString: strerror(errno)))") }
  unlink(socketPath)

  var address = sockaddr_un()
  address.sun_family = sa_family_t(AF_UNIX)
  let pathBytes = Array(socketPath.utf8CString)
  guard pathBytes.count <= MemoryLayout.size(ofValue: address.sun_path) else { fatalError("tab-hud: socket path too long") }
  withUnsafeMutableBytes(of: &address.sun_path) { $0.copyBytes(from: pathBytes.map { UInt8(bitPattern: $0) }) }
  let bound = withUnsafePointer(to: &address) {
    $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { bind(fd, $0, socklen_t(MemoryLayout<sockaddr_un>.size)) }
  }
  guard bound == 0 else { fatalError("tab-hud: bind \(socketPath) failed: \(String(cString: strerror(errno)))") }

  let source = DispatchSource.makeReadSource(fileDescriptor: fd, queue: .main)
  source.setEventHandler {
    var buffer = [UInt8](repeating: 0, count: 65536)
    let count = recv(fd, &buffer, buffer.count, 0)
    if count > 0, let parsed = message(from: Data(buffer[0..<count])) { handle(parsed.command, parsed.key) }
  }
  source.resume()
  return source
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let hud = HUD()

if CommandLine.arguments.dropFirst().first == "preview" {
  hud.show()
  DispatchQueue.main.asyncAfter(deadline: .now() + 3) { exit(0) }
  app.run()
}

let receiver = listen { command, key in
  switch (command, key) {
  case ("down", _): hud.tabDown()
  case ("up", _): hud.tabUp()
  case ("pick", let key?): hud.pick(key)
  default: break
  }
}
app.run()
