import AppKit

// focus <Application Name>: focus the app without touching other windows.
let arguments = CommandLine.arguments
guard arguments.count >= 2 else { exit(1) }
let target = arguments[1]
let dryRun = arguments.contains("--dry-run")
let bundleID = arguments.count >= 4 && arguments[2] == "--bundle-id" ? arguments[3] : nil

func isTarget(_ app: NSRunningApplication) -> Bool {
  if let bundleID { return app.bundleIdentifier == bundleID }
  return app.localizedName?.localizedCaseInsensitiveCompare(target) == .orderedSame
}

func findTarget() -> NSRunningApplication? {
  NSWorkspace.shared.runningApplications.first { !$0.isTerminated && isTarget($0) }
}

func activate(_ app: NSRunningApplication) {
  app.unhide()
  if let url = app.bundleURL {
    let config = NSWorkspace.OpenConfiguration()
    config.activates = true
    NSWorkspace.shared.openApplication(at: url, configuration: config, completionHandler: nil)
  } else {
    _ = app.activate(options: [.activateAllWindows])
  }
}

func waitActive(_ app: NSRunningApplication, timeout: TimeInterval) {
  let deadline = Date().addingTimeInterval(timeout)
  while !app.isActive && Date() < deadline {
    RunLoop.main.run(until: Date().addingTimeInterval(0.02))
  }
}

func applicationURL() -> URL? {
  if let bundleID { return NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) }
  let home = FileManager.default.homeDirectoryForCurrentUser.path
  let candidates = ["/Applications/\(target).app", "/System/Applications/\(target).app", "\(home)/Applications/\(target).app"]
  return candidates.map({ URL(fileURLWithPath: $0) }).first(where: { FileManager.default.fileExists(atPath: $0.path) })
}

var app = findTarget()
if dryRun {
  if let app { print(app.localizedName ?? target) }
  if let bundleID, let url = applicationURL(), Bundle(url: url)?.bundleIdentifier == bundleID { print(url.path) }
  exit(0)
}

if app == nil {
  if let url = applicationURL() {
    NSWorkspace.shared.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration(), completionHandler: nil)
    // The launch only dispatches while the run loop is pumped, so spin it
    // until the app exists and has finished launching.
    let deadline = Date().addingTimeInterval(5)
    while Date() < deadline {
      RunLoop.main.run(until: Date().addingTimeInterval(0.1))
      if let match = findTarget(), match.isFinishedLaunching {
        app = match
        break
      }
    }
  }
}

guard let app else { exit(0) }
activate(app)
// The open only dispatches while the run loop is pumped, so spin it until
// the target owns the menu bar (or the timeout hits) before exiting.
waitActive(app, timeout: 0.5)
