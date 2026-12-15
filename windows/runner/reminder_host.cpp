#include "reminder_host.h"

#include <flutter/standard_method_codec.h>
#include <cstddef>
#include <cwchar>

#include "resource.h"

namespace {
constexpr UINT kTrayCallback = WM_APP + 42;
const UINT kTaskbarCreated = RegisterWindowMessageW(L"TaskbarCreated");

std::wstring Wide(const std::string& text) {
  const int length = MultiByteToWideChar(CP_UTF8, 0, text.data(),
                                        static_cast<int>(text.size()), nullptr, 0);
  std::wstring result(static_cast<std::size_t>(length), L'\0');
  MultiByteToWideChar(CP_UTF8, 0, text.data(), static_cast<int>(text.size()),
                      result.data(), length);
  return result;
}
}  // namespace

ReminderHost::ReminderHost(HWND window, flutter::BinaryMessenger* messenger)
    : window_(window) {
  channel_ = std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
      messenger, "captodo/desktop", &flutter::StandardMethodCodec::GetInstance());
  channel_->SetMethodCallHandler([this](const auto& call, auto result) {
    if (call.method_name() == "initialize") {
      tray_ready_ = AddTray();
      keep_running_ = tray_ready_;
      result->Success(flutter::EncodableValue(tray_ready_));
    } else if (call.method_name() == "show") {
      ShowWindow();
      result->Success();
    } else if (call.method_name() == "exit") {
      keep_running_ = false;
      result->Success();
      PostMessageW(window_, WM_CLOSE, 0, 0);
    } else if (call.method_name() == "notify") {
      const auto* args = call.arguments()
          ? std::get_if<flutter::EncodableMap>(call.arguments()) : nullptr;
      if (!args) { result->Error("arguments", "Expected notification text"); return; }
      const auto title = args->find(flutter::EncodableValue("title"));
      const auto body = args->find(flutter::EncodableValue("body"));
      if (title == args->end() || body == args->end() ||
          !std::holds_alternative<std::string>(title->second) ||
          !std::holds_alternative<std::string>(body->second)) {
        result->Error("arguments", "Expected title and body strings"); return;
      }
      result->Success(flutter::EncodableValue(Notify(
          std::get<std::string>(title->second), std::get<std::string>(body->second))));
    } else { result->NotImplemented(); }
  });
}

ReminderHost::~ReminderHost() {
  channel_->SetMethodCallHandler(nullptr);
  if (tray_ready_) Shell_NotifyIconW(NIM_DELETE, &tray_);
}

bool ReminderHost::AddTray() {
  if (tray_ready_) Shell_NotifyIconW(NIM_DELETE, &tray_);
  tray_ = {};
  tray_.cbSize = sizeof(tray_);
  tray_.hWnd = window_;
  tray_.uID = 1;
  tray_.uFlags = NIF_MESSAGE | NIF_ICON | NIF_TIP | NIF_SHOWTIP;
  tray_.uCallbackMessage = kTrayCallback;
  tray_.hIcon = LoadIconW(GetModuleHandle(nullptr), MAKEINTRESOURCEW(IDI_APP_ICON));
  wcscpy_s(tray_.szTip, L"CAP ToDo");
  if (!Shell_NotifyIconW(NIM_ADD, &tray_)) return false;
  tray_.uVersion = NOTIFYICON_VERSION_4;
  Shell_NotifyIconW(NIM_SETVERSION, &tray_);
  return true;
}

void ReminderHost::ShowWindow() {
  ::ShowWindow(window_, SW_RESTORE);
  SetForegroundWindow(window_);
}

bool ReminderHost::Notify(const std::string& title, const std::string& body) {
  if (!tray_ready_) return false;
  NOTIFYICONDATAW notification = tray_;
  notification.uFlags = NIF_INFO;
  // Use the system notification sound (do not set NIIF_NOSOUND).
  notification.dwInfoFlags = NIIF_INFO | NIIF_RESPECT_QUIET_TIME;
  wcsncpy_s(notification.szInfoTitle, Wide(title).c_str(), _TRUNCATE);
  wcsncpy_s(notification.szInfo, Wide(body).c_str(), _TRUNCATE);
  return Shell_NotifyIconW(NIM_MODIFY, &notification) != FALSE;
}

void ReminderHost::ShowMenu() {
  POINT point;
  GetCursorPos(&point);
  HMENU menu = CreatePopupMenu();
  AppendMenuW(menu, MF_STRING, 1, L"Open CAP ToDo");
  AppendMenuW(menu, MF_SEPARATOR, 0, nullptr);
  AppendMenuW(menu, MF_STRING, 2, L"Exit completely");
  SetForegroundWindow(window_);
  const int selected = TrackPopupMenu(menu, TPM_RETURNCMD | TPM_RIGHTBUTTON,
      point.x, point.y, 0, window_, nullptr);
  DestroyMenu(menu);
  PostMessageW(window_, WM_NULL, 0, 0);
  if (selected == 1) ShowWindow();
  if (selected == 2) channel_->InvokeMethod("exitRequested", nullptr);
  Shell_NotifyIconW(NIM_SETFOCUS, &tray_);
}

std::optional<LRESULT> ReminderHost::HandleMessage(UINT message, WPARAM,
                                                  LPARAM lparam) {
  if (message == WM_CLOSE && keep_running_) {
    ::ShowWindow(window_, SW_HIDE);
    return 0;
  }
  if (message == kTaskbarCreated && keep_running_) {
    tray_ready_ = AddTray();
    if (!tray_ready_) {
      keep_running_ = false;
      ShowWindow();
      channel_->InvokeMethod("trayUnavailable", nullptr);
    }
    return 0;
  }
  if (message == kTrayCallback) {
    const UINT event = LOWORD(lparam);
    if (event == NIN_SELECT || event == NIN_KEYSELECT || event == NIN_BALLOONUSERCLICK) {
      ShowWindow();
    } else if (event == WM_CONTEXTMENU) { ShowMenu(); }
    return 0;
  }
  return std::nullopt;
}
