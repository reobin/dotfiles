import AppKit

// tab-hud: the tab app launch layer's key map, shown while tab is held.
// Karabiner sends {"command":"down"|"up"} for tab with send_user_command; `tab-hud preview` shows it for 3 seconds.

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
// Made once: monospacedSystemFont called on every draw eventually returns a font that crashes
// CoreText ("attempt to insert nil object") after about a thousand draws.
let keyFont = NSFont.monospacedSystemFont(ofSize: 10.5, weight: .regular)
let nameFont = NSFont.systemFont(ofSize: 14, weight: .semibold)
let arrowFont = NSFont.systemFont(ofSize: 12, weight: .medium)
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
            let command = (manipulator["to"] as? [[String: Any]])?.first?["shell_command"] as? String,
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
  var isPicked = false

  init(key: String, frame: CGRect) {
    self.key = key
    super.init(frame: frame)
    wantsLayer = true
    layer?.cornerRadius = tileRadius
    layer?.masksToBounds = true
  }
  required init?(coder: NSCoder) { fatalError() }

  override var isFlipped: Bool { true }
  override func viewDidChangeEffectiveAppearance() { needsDisplay = true }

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
    if isPicked {
      let arrow = NSAttributedString(string: "↗", attributes: [
        .font: arrowFont, .foregroundColor: NSColor.labelColor,
      ])
      arrow.draw(at: CGPoint(x: bounds.maxX - 8 - arrow.size().width, y: 6))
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

  func refresh(apps: [String: String], picked: String?) {
    let running = Set(NSWorkspace.shared.runningApplications.compactMap { $0.localizedName?.lowercased() })
    let frontmost = NSWorkspace.shared.frontmostApplication?.localizedName?.lowercased()
    for tile in tiles {
      tile.app = apps[tile.key]
      tile.isRunning = tile.app.map { running.contains($0.lowercased()) } ?? false
      tile.isCurrent = tile.app != nil && tile.app?.lowercased() == frontmost
      tile.isPicked = tile.key == picked
      tile.needsDisplay = true
    }
  }
}

final class HUDPanel: NSPanel {
  override var canBecomeKey: Bool { false }
  override var canBecomeMain: Bool { false }
}

final class HUD {
  let bindings = Bindings()
  let keyMap = KeyMap()
  let panel: HUDPanel
  private var picked: String?
  private var pickClear: DispatchWorkItem?
  private var pendingShow: DispatchWorkItem?

  init() {
    panel = HUDPanel(contentRect: keyMap.view.frame, styleMask: [.borderless, .nonactivatingPanel],
                     backing: .buffered, defer: false)
    panel.contentView = keyMap.view
    panel.level = .popUpMenu
    panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
    panel.ignoresMouseEvents = true
    panel.isOpaque = false
    panel.backgroundColor = .clear
    panel.hasShadow = false
    panel.hidesOnDeactivate = false
    panel.animationBehavior = .none

    let workspace = NSWorkspace.shared.notificationCenter
    workspace.addObserver(forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { [weak self] note in
      let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
      self?.activated(app?.localizedName)
    }
    for name in [NSWorkspace.didLaunchApplicationNotification, NSWorkspace.didTerminateApplicationNotification] {
      workspace.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in self?.redraw() }
    }
  }

  func show() {
    bindings.reloadIfChanged()
    picked = nil
    keyMap.refresh(apps: bindings.apps, picked: nil)
    guard !panel.isVisible else { return }
    let screen = NSScreen.main ?? NSScreen.screens[0]
    let size = keyMap.view.frame.size
    panel.setFrameOrigin(CGPoint(x: round(screen.frame.midX - size.width / 2), y: round(screen.frame.midY - size.height / 2)))
    panel.alphaValue = 0
    panel.orderFrontRegardless()
    NSAnimationContext.runAnimationGroup { context in
      context.duration = 0.09
      context.timingFunction = CAMediaTimingFunction(name: .easeOut)
      panel.animator().alphaValue = 1
    }
  }

  func hide() {
    pickClear?.cancel()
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
  }

  private func redraw() {
    if panel.isVisible { keyMap.refresh(apps: bindings.apps, picked: picked) }
  }

  private func activated(_ name: String?) {
    guard panel.isVisible, let name else { return }
    picked = bindings.apps.first { $0.value.caseInsensitiveCompare(name) == .orderedSame }?.key
    redraw()
    pickClear?.cancel()
    let clear = DispatchWorkItem { [weak self] in
      self?.picked = nil
      self?.redraw()
    }
    pickClear = clear
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.26, execute: clear)
  }
}

func command(from data: Data) -> String? {
  if let object = try? JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed]) {
    if let dictionary = object as? [String: Any] { return dictionary["command"] as? String }
    if let string = object as? String { return string }
  }
  return String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines)
}

func listen(_ handle: @escaping (String) -> Void) -> DispatchSourceRead {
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
    if count > 0, let name = command(from: Data(buffer[0..<count])) { handle(name) }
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

let receiver = listen { name in
  switch name {
  case "down": hud.tabDown()
  case "up": hud.tabUp()
  default: break
  }
}
app.run()
