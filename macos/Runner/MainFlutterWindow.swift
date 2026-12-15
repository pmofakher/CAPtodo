import Cocoa
import FlutterMacOS
import UserNotifications

class MainFlutterWindow: NSWindow {
  private var reminderHost: MacReminderHost?
  func requestAppExit() -> Bool {
    return reminderHost?.requestExit() ?? false
  }

  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    RegisterGeneratedPlugins(registry: flutterViewController)

    super.awakeFromNib()
    minSize = NSSize(width: 720, height: 540)
    reminderHost = MacReminderHost(window: self, messenger: flutterViewController.engine.binaryMessenger)
  }
}


private final class MacReminderHost: NSObject, NSWindowDelegate, UNUserNotificationCenterDelegate {
  private weak var window: NSWindow?
  private let channel: FlutterMethodChannel
  private var statusItem: NSStatusItem?
  private var keepRunning = false
  private var exitAuthorized = false
  private var bridgeReady = false

  init(window: NSWindow, messenger: FlutterBinaryMessenger) {
    self.window = window
    channel = FlutterMethodChannel(name: "captodo/desktop", binaryMessenger: messenger)
    super.init()
    window.delegate = self
    UNUserNotificationCenter.current().delegate = self
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else { result(false); return }
      switch call.method {
      case "initialize":
        self.bridgeReady = true
        self.keepRunning = self.installStatusItem()
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { granted, _ in
          DispatchQueue.main.async { result(granted && self.keepRunning) }
        }
      case "notify":
        guard let args = call.arguments as? [String: String], self.keepRunning else { result(false); return }
        let content = UNMutableNotificationContent()
        content.title = args["title"] ?? "CAP ToDo"
        content.body = args["body"] ?? ""
        content.sound = .default
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request) { error in
          DispatchQueue.main.async { result(error == nil) }
        }
      case "show":
        self.showWindow()
        result(nil)
      case "exit":
        self.exitAuthorized = true
        self.keepRunning = false
        if let item = self.statusItem { NSStatusBar.system.removeStatusItem(item) }
        self.statusItem = nil
        result(nil)
        NSApp.terminate(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private func installStatusItem() -> Bool {
    if statusItem != nil { return true }
    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    guard let button = item.button else { NSStatusBar.system.removeStatusItem(item); return false }
    let image = (NSImage(named: NSImage.applicationIconName)?.copy() as? NSImage)
    image?.size = NSSize(width: 20, height: 20)
    button.image = image
    button.toolTip = "CAP ToDo"
    let menu = NSMenu()
    let open = NSMenuItem(title: "Open CAP ToDo", action: #selector(openApp), keyEquivalent: "")
    open.target = self
    menu.addItem(open)
    menu.addItem(.separator())
    let exit = NSMenuItem(title: "Exit completely", action: #selector(exitApp), keyEquivalent: "")
    exit.target = self
    menu.addItem(exit)
    item.menu = menu
    statusItem = item
    return true
  }

  private func showWindow() {
    window?.makeKeyAndOrderFront(nil)
    NSApp.activate(ignoringOtherApps: true)
  }
  @objc private func openApp() { showWindow() }
  func requestExit() -> Bool {
    if exitAuthorized || !bridgeReady { return false }
    channel.invokeMethod("exitRequested", arguments: nil)
    return true
  }
  @objc private func exitApp() { _ = requestExit() }
  func windowShouldClose(_ sender: NSWindow) -> Bool {
    if keepRunning { sender.orderOut(nil); return false }
    return true
  }
  func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification, withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
    if #available(macOS 11.0, *) { completionHandler([.banner, .sound, .list]) }
    else { completionHandler([.alert, .sound]) }
  }
}
