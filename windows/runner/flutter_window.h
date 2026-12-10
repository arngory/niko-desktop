#ifndef RUNNER_FLUTTER_WINDOW_H_
#define RUNNER_FLUTTER_WINDOW_H_

#include <flutter/dart_project.h>
#include <flutter/encodable_value.h>
#include <flutter/flutter_view_controller.h>
#include <flutter/method_channel.h>

#include <memory>
#include <string>

#include "win32_window.h"

// A window that does nothing but host a Flutter view.
class FlutterWindow : public Win32Window {
 public:
  // Creates a new FlutterWindow hosting a Flutter view running |project|.
  explicit FlutterWindow(const flutter::DartProject& project);
  virtual ~FlutterWindow();

 protected:
  // Win32Window:
  bool OnCreate() override;
  void OnDestroy() override;
  LRESULT MessageHandler(HWND window, UINT const message, WPARAM const wparam,
                         LPARAM const lparam) noexcept override;

 private:
  // The project to run.
  flutter::DartProject project_;

  // The Flutter instance hosted by this window.
  std::unique_ptr<flutter::FlutterViewController> flutter_controller_;

  // Channel for window-level requests from Dart (such as dark titlebar mode,
  // the tray, notifications).
  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>>
      window_channel_;

  // The tray icon (Shell_NotifyIconW) and its menu, as the window last said
  // (lib/platform/desktop_integration.dart, TrayView).
  struct TrayContent {
    std::wstring tooltip;
    std::wstring header;
    std::wstring mode;
    std::wstring toggle;
    bool toggle_enabled = false;
    std::wstring show;
    std::wstring quit;
  };
  TrayContent tray_;
  // the window asked for the icon: put back when the taskbar comes again
  bool tray_wanted_ = false;
  // the icon is in the notification area
  bool tray_added_ = false;
  UINT tray_message_ = 0;
  UINT taskbar_created_message_ = 0;
  // the close button hides the window while the icon is there
  bool close_to_tray_ = false;
  // Quit of the tray: the close goes through as the close button's would
  bool quitting_ = false;

  void ShowTray();
  void RemoveTray();
  void SetTrayAdded(bool added);
  void ShowTrayMenu(HWND hwnd);
  void ShowFromTray(HWND hwnd);
};

#endif  // RUNNER_FLUTTER_WINDOW_H_
