#ifndef RUNNER_REMINDER_HOST_H_
#define RUNNER_REMINDER_HOST_H_

#include <flutter/binary_messenger.h>
#include <flutter/encodable_value.h>
#include <flutter/method_channel.h>
#include <windows.h>
#include <shellapi.h>

#include <memory>
#include <optional>
#include <string>

class ReminderHost {
 public:
  ReminderHost(HWND window, flutter::BinaryMessenger* messenger);
  ~ReminderHost();
  std::optional<LRESULT> HandleMessage(UINT message, WPARAM wparam, LPARAM lparam);

 private:
  bool AddTray();
  void ShowWindow();
  void ShowMenu();
  bool Notify(const std::string& title, const std::string& body);

  HWND window_;
  bool tray_ready_ = false;
  bool keep_running_ = false;
  NOTIFYICONDATAW tray_{};
  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> channel_;
};

#endif
