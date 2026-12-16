import AppKit

// MARK: - Start

if CommandLine.arguments.contains("--selftest") { exit(runSelfTest()) }
if let preview = CommandLine.arguments.first(where: { $0.hasPrefix("--render-ui=") }) {
    _ = NSApplication.shared
    MainActor.assumeIsolated { NarratorApp().writePreviews(to: String(preview.dropFirst("--render-ui=".count))) }
    exit(0)
}
// Lists the named controls of the front window and the menu bar, names and kinds only, to check Accessibility.
if let path = CommandLine.arguments.first(where: { $0.hasPrefix("--test-controls=") }) {
    let front = NSWorkspace.shared.frontmostApplication?.processIdentifier
    let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
    let window = windows.lazy.filter { ($0[kCGWindowLayer as String] as? Int) == 0 }.compactMap(watchedWindow(from:)).first { $0.pid == front }
    let began = Date()
    let found = window.map { screenControls(pid: $0.pid, in: $0.bounds, menuBarOf: front) } ?? []
    let report = ["trusted \(AXIsProcessTrusted()), window \(window?.owner ?? "none") \(window?.bounds ?? .zero), \(found.count) controls in \(Int(Date().timeIntervalSince(began) * 1000)) ms"]
        + found.map { "\($0.kind): \($0.name) \($0.frame)" }
    try? report.joined(separator: "\n").write(toFile: String(path.dropFirst("--test-controls=".count)), atomically: true, encoding: .utf8)
    exit(0)
}
signal(SIGPIPE, SIG_IGN)
if let path = CommandLine.arguments.first(where: { $0.hasPrefix("--log-file=") }) { logFile = URL(fileURLWithPath: String(path.dropFirst("--log-file=".count))) }

let application = NSApplication.shared
let narrator = MainActor.assumeIsolated { NarratorApp() }
application.delegate = narrator
// An eval has no windows, no menu bar icon and no Dock icon.
application.setActivationPolicy(CommandLine.arguments.contains { $0.hasPrefix("--simulate-screen=") } ? .prohibited : .accessory)
application.run()
