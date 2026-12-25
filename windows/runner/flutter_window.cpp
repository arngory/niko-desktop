#include "flutter_window.h"

#include <flutter/standard_method_codec.h>
#include <shellapi.h>
#include <shlobj.h>
#include <shobjidl.h>
#include <wrl/client.h>

#include <optional>
#include <string>
#include <utility>
#include <variant>

#include "resource.h"
#include "utils.h"

#include "flutter/generated_plugin_registrant.h"

namespace {

// Minimum client area in logical pixels (matches the B-Compact narrow layout).
constexpr int kMinClientWidth = 420;
constexpr int kMinClientHeight = 600;

constexpr UINT kTrayIconId = 1;
constexpr UINT kMenuToggle = 1;
constexpr UINT kMenuShow = 2;
constexpr UINT kMenuQuit = 3;
// the profiles of the menu, by their place
constexpr UINT kMenuFirstProfile = 100;
constexpr size_t kMaxProfiles = 64;

// A text of the window's: its words and a profile's name, never long.
constexpr size_t kMaxText = 1024;

// A path the window gives a dialog to open at.
constexpr size_t kMaxPath = 32768;

// A file dialog's extensions: a few, of letters and digits.
constexpr size_t kMaxExtensions = 32;
constexpr size_t kMaxExtension = 16;

// WM_COPYDATA of a second launch (main.cpp): a link of its command line, UTF-8,
// at most 64 KiB; lib/platform/links.dart checks it again.
constexpr ULONG_PTR kLinkCopyData = 0x4E494B4F;  // 'NIKO'
constexpr DWORD kMaxLink = 64 * 1024;

std::wstring Utf8ToWide(const std::string& utf8) {
  if (utf8.empty()) return std::wstring();
  const int length = ::MultiByteToWideChar(
      CP_UTF8, MB_ERR_INVALID_CHARS, utf8.data(), static_cast<int>(utf8.size()),
      nullptr, 0);
  if (length <= 0) return std::wstring();
  std::wstring wide(static_cast<size_t>(length), L'\0');
  ::MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, utf8.data(),
                        static_cast<int>(utf8.size()), wide.data(), length);
  return wide;
}

// |key| of |map| as a string; false where the map has no such string.
bool MapString(const flutter::EncodableMap& map,
               const char* key,
               std::wstring* out) {
  const auto it = map.find(flutter::EncodableValue(key));
  if (it == map.end()) return false;
  const auto* text = std::get_if<std::string>(&it->second);
  if (text == nullptr || text->size() > kMaxText) return false;
  *out = Utf8ToWide(*text);
  return true;
}

bool MapString(const flutter::EncodableMap& map,
               const char* key,
               std::string* out) {
  const auto it = map.find(flutter::EncodableValue(key));
  if (it == map.end()) return false;
  const auto* text = std::get_if<std::string>(&it->second);
  if (text == nullptr || text->size() > kMaxText) return false;
  *out = *text;
  return true;
}

// |key| of |map| as a string of at most |limit| bytes.
bool MapPath(const flutter::EncodableMap& map,
             const char* key,
             std::wstring* out) {
  const auto it = map.find(flutter::EncodableValue(key));
  if (it == map.end()) return false;
  const auto* text = std::get_if<std::string>(&it->second);
  if (text == nullptr || text->size() > kMaxPath) return false;
  *out = Utf8ToWide(*text);
  return true;
}

// |key| of |map| as a list of extensions: each of 1 to kMaxExtension ASCII
// letters and digits, at most kMaxExtensions of them.
bool MapExtensions(const flutter::EncodableMap& map,
                   const char* key,
                   std::vector<std::wstring>* out) {
  const auto it = map.find(flutter::EncodableValue(key));
  if (it == map.end()) return false;
  const auto* list = std::get_if<flutter::EncodableList>(&it->second);
  if (list == nullptr || list->size() > kMaxExtensions) return false;
  for (const auto& item : *list) {
    const auto* extension = std::get_if<std::string>(&item);
    if (extension == nullptr || extension->empty() ||
        extension->size() > kMaxExtension) {
      return false;
    }
    for (const char c : *extension) {
      const bool alnum = (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') ||
                         (c >= '0' && c <= '9');
      if (!alnum) return false;
    }
    out->push_back(Utf8ToWide(*extension));
  }
  return true;
}

bool MapBool(const flutter::EncodableMap& map, const char* key, bool* out) {
  const auto it = map.find(flutter::EncodableValue(key));
  if (it == map.end()) return false;
  const auto* value = std::get_if<bool>(&it->second);
  if (value == nullptr) return false;
  *out = *value;
  return true;
}

bool MapInt(const flutter::EncodableMap& map, const char* key, int64_t* out) {
  const auto it = map.find(flutter::EncodableValue(key));
  if (it == map.end()) return false;
  // the codec sends a small number as 32 bits
  if (const auto* narrow = std::get_if<int32_t>(&it->second)) {
    *out = *narrow;
    return true;
  }
  const auto* value = std::get_if<int64_t>(&it->second);
  if (value == nullptr) return false;
  *out = *value;
  return true;
}

// A menu's ampersand marks the letter after it as a key, unless doubled.
std::wstring EscapeMenu(const std::wstring& text) {
  std::wstring out;
  for (const wchar_t c : text) {
    out += c;
    if (c == L'&') out += c;
  }
  return out;
}

NOTIFYICONDATAW TrayData(HWND hwnd) {
  NOTIFYICONDATAW data = {};
  data.cbSize = sizeof(data);
  data.hWnd = hwnd;
  data.uID = kTrayIconId;
  return data;
}

}  // namespace

FlutterWindow::FlutterWindow(const flutter::DartProject& project)
    : project_(project) {}

FlutterWindow::~FlutterWindow() {}

bool FlutterWindow::OnCreate() {
  if (!Win32Window::OnCreate()) {
    return false;
  }

  RECT frame = GetClientArea();

  // The size here must match the window dimensions to avoid unnecessary surface
  // creation / destruction in the startup path.
  flutter_controller_ = std::make_unique<flutter::FlutterViewController>(
      frame.right - frame.left, frame.bottom - frame.top, project_);
  // Ensure that basic setup of the controller was successful.
  if (!flutter_controller_->engine() || !flutter_controller_->view()) {
    return false;
  }
  RegisterPlugins(flutter_controller_->engine());
  tray_message_ = ::RegisterWindowMessageW(L"io.niko.desktop.tray");
  taskbar_created_message_ = ::RegisterWindowMessageW(L"TaskbarCreated");
  window_channel_ =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          flutter_controller_->engine()->messenger(), "niko/window",
          &flutter::StandardMethodCodec::GetInstance());
  window_channel_->SetMethodCallHandler(
      [this](const flutter::MethodCall<flutter::EncodableValue>& call,
             std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>>
                 result) {
        if (call.method_name() == "setDark") {
          const auto* dark = std::get_if<bool>(call.arguments());
          if (dark == nullptr) {
            result->Error("invalid_args", "expected bool");
            return;
          }
          SetDarkTheme(*dark);
          result->Success();
          return;
        }
        // every argument is checked for its type before it is used
        if (call.method_name() == "updateTray") {
          const auto* map = std::get_if<flutter::EncodableMap>(call.arguments());
          std::string state;
          TrayContent content;
          if (map == nullptr || !MapString(*map, "state", &state) ||
              (state != "off" && state != "connecting" && state != "on" &&
               state != "error") ||
              !MapString(*map, "tooltip", &content.tooltip) ||
              !MapString(*map, "header", &content.header) ||
              !MapString(*map, "mode", &content.mode) ||
              !MapString(*map, "toggle", &content.toggle) ||
              !MapBool(*map, "toggleEnabled", &content.toggle_enabled) ||
              !MapString(*map, "show", &content.show) ||
              !MapString(*map, "quit", &content.quit) ||
              !MapString(*map, "profiles", &content.profiles)) {
            result->Error("invalid_args", "expected the tray's view");
            return;
          }
          const auto items = map->find(flutter::EncodableValue("items"));
          const auto* list =
              items == map->end()
                  ? nullptr
                  : std::get_if<flutter::EncodableList>(&items->second);
          bool listed = list != nullptr && list->size() <= kMaxProfiles;
          for (size_t i = 0; listed && i < list->size(); i++) {
            const auto* item = std::get_if<flutter::EncodableMap>(&(*list)[i]);
            TrayProfile profile;
            listed = item != nullptr && MapInt(*item, "id", &profile.id) &&
                     MapString(*item, "name", &profile.name) &&
                     MapBool(*item, "checked", &profile.checked);
            if (listed) content.items.push_back(std::move(profile));
          }
          if (!listed) {
            result->Error("invalid_args", "expected the tray's profiles");
            return;
          }
          tray_ = std::move(content);
          tray_wanted_ = true;
          ShowTray();
          result->Success(flutter::EncodableValue(tray_added_));
          return;
        }
        if (call.method_name() == "setCloseToTray") {
          const auto* enabled = std::get_if<bool>(call.arguments());
          if (enabled == nullptr) {
            result->Error("invalid_args", "expected bool");
            return;
          }
          close_to_tray_ = *enabled;
          result->Success();
          return;
        }
        if (call.method_name() == "notify") {
          const auto* map = std::get_if<flutter::EncodableMap>(call.arguments());
          std::wstring title;
          std::wstring body;
          if (map == nullptr || !MapString(*map, "title", &title) ||
              !MapString(*map, "body", &body)) {
            result->Error("invalid_args", "expected title and body");
            return;
          }
          // a balloon of the tray's icon, a toast on Windows 10 and 11: none
          // without the icon
          if (tray_added_) {
            NOTIFYICONDATAW data = TrayData(GetHandle());
            data.uFlags = NIF_INFO;
            data.dwInfoFlags = NIIF_INFO;
            wcsncpy_s(data.szInfoTitle, title.c_str(), _TRUNCATE);
            wcsncpy_s(data.szInfo, body.c_str(), _TRUNCATE);
            ::Shell_NotifyIconW(NIM_MODIFY, &data);
          }
          result->Success();
          return;
        }
        if (call.method_name() == "showWindow") {
          ShowFromTray(GetHandle());
          result->Success();
          return;
        }
        if (call.method_name() == "pickFile" ||
            call.method_name() == "pickFolder") {
          const bool folder = call.method_name() == "pickFolder";
          const auto* map = std::get_if<flutter::EncodableMap>(call.arguments());
          std::wstring title;
          std::wstring filter;
          std::wstring all;
          std::wstring initial;
          std::vector<std::wstring> extensions;
          const bool valid =
              map != nullptr && MapString(*map, "title", &title) &&
              (folder ? MapPath(*map, "initial", &initial)
                      : MapString(*map, "filter", &filter) &&
                            MapString(*map, "all", &all) &&
                            MapExtensions(*map, "extensions", &extensions));
          if (!valid) {
            result->Error("invalid_args", "expected the dialog's words");
            return;
          }
          // the dialog's own loop runs the window's messages, this channel's
          // included: one dialog at a time
          if (picking_) {
            result->Error("busy", "a file dialog is open");
            return;
          }
          picking_ = true;
          const std::optional<std::string> path =
              PickPath(folder, title, filter, all, extensions, initial);
          picking_ = false;
          if (path.has_value()) {
            result->Success(flutter::EncodableValue(*path));
          } else {
            result->Success();
          }
          return;
        }
        result->NotImplemented();
      });
  SetChildContent(flutter_controller_->view()->GetNativeWindow());

  flutter_controller_->engine()->SetNextFrameCallback([&]() {
    this->Show();
  });

  // Flutter can complete the first frame before the "show window" callback is
  // registered. The following call ensures a frame is pending to ensure the
  // window is shown. It is a no-op if the first frame hasn't completed yet.
  flutter_controller_->ForceRedraw();

  return true;
}

void FlutterWindow::OnDestroy() {
  RemoveTray();
  window_channel_ = nullptr;
  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  if (taskbar_created_message_ != 0 && message == taskbar_created_message_) {
    // Explorer started again: the icon it had is gone, and is put back; one
    // that cannot be is said gone (a hidden window shown)
    const bool had = tray_added_;
    tray_added_ = false;
    if (tray_wanted_) ShowTray();
    if (had && !tray_added_) {
      tray_added_ = true;
      SetTrayAdded(false);
    }
    return 0;
  }
  if (tray_message_ != 0 && message == tray_message_) {
    switch (LOWORD(lparam)) {
      case WM_LBUTTONUP:
        ShowFromTray(hwnd);
        break;
      case WM_RBUTTONUP:
      case WM_CONTEXTMENU:
        ShowTrayMenu(hwnd);
        break;
    }
    return 0;
  }
  // a link a second launch was given (main.cpp): to the window, which shows it
  // in Добавление. Any program of the user's can send it, as it can start the
  // window with an argument: checked here for its size and UTF-8, and by the
  // window for its scheme; never logged.
  if (message == WM_COPYDATA && lparam != 0) {
    const auto* data = reinterpret_cast<const COPYDATASTRUCT*>(lparam);
    if (data->dwData != kLinkCopyData) {
      return FALSE;
    }
    if (data->lpData == nullptr || data->cbData == 0 ||
        data->cbData > kMaxLink) {
      return FALSE;
    }
    const char* bytes = static_cast<const char*>(data->lpData);
    if (::MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, bytes,
                              static_cast<int>(data->cbData), nullptr,
                              0) <= 0) {
      return FALSE;
    }
    ShowFromTray(hwnd);
    if (window_channel_) {
      window_channel_->InvokeMethod(
          "openLink", std::make_unique<flutter::EncodableValue>(
                          std::string(bytes, data->cbData)));
    }
    return TRUE;
  }
  // the close button hides the window only while the icon is there to bring
  // it back
  if (message == WM_CLOSE && close_to_tray_ && !quitting_ && tray_added_) {
    ::ShowWindow(hwnd, SW_HIDE);
    return 0;
  }
  if (message == WM_GETMINMAXINFO && lparam != 0) {
    auto* info = reinterpret_cast<MINMAXINFO*>(lparam);
    UINT dpi = ::GetDpiForWindow(hwnd);
    if (dpi == 0) {
      dpi = 96;
    }
    const double scale = dpi / 96.0;
    RECT rect = {0, 0, static_cast<LONG>(kMinClientWidth * scale + 0.5),
                 static_cast<LONG>(kMinClientHeight * scale + 0.5)};
    const DWORD style =
        static_cast<DWORD>(::GetWindowLongPtr(hwnd, GWL_STYLE));
    const DWORD ex_style =
        static_cast<DWORD>(::GetWindowLongPtr(hwnd, GWL_EXSTYLE));
    ::AdjustWindowRectExForDpi(&rect, style, FALSE, ex_style, dpi);
    info->ptMinTrackSize.x = rect.right - rect.left;
    info->ptMinTrackSize.y = rect.bottom - rect.top;
    return 0;
  }

  // Give Flutter, including plugins, an opportunity to handle window messages.
  if (flutter_controller_) {
    std::optional<LRESULT> result =
        flutter_controller_->HandleTopLevelWindowProc(hwnd, message, wparam,
                                                      lparam);
    if (result) {
      return *result;
    }
  }

  switch (message) {
    case WM_FONTCHANGE:
      flutter_controller_->engine()->ReloadSystemFonts();
      break;
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}

void FlutterWindow::ShowTray() {
  NOTIFYICONDATAW data = TrayData(GetHandle());
  data.uFlags = NIF_MESSAGE | NIF_ICON | NIF_TIP;
  data.uCallbackMessage = tray_message_;
  data.hIcon = ::LoadIconW(::GetModuleHandleW(nullptr),
                           MAKEINTRESOURCEW(IDI_APP_ICON));
  if (data.hIcon == nullptr) data.hIcon = ::LoadIconW(nullptr, IDI_APPLICATION);
  wcsncpy_s(data.szTip, tray_.tooltip.c_str(), _TRUNCATE);
  if (tray_added_) {
    ::Shell_NotifyIconW(NIM_MODIFY, &data);
    return;
  }
  SetTrayAdded(::Shell_NotifyIconW(NIM_ADD, &data) != FALSE);
}

void FlutterWindow::RemoveTray() {
  tray_wanted_ = false;
  if (!tray_added_) return;
  NOTIFYICONDATAW data = TrayData(GetHandle());
  ::Shell_NotifyIconW(NIM_DELETE, &data);
  tray_added_ = false;
}

void FlutterWindow::SetTrayAdded(bool added) {
  if (tray_added_ == added) return;
  tray_added_ = added;
  // no icon to come back from: a hidden window is shown
  if (!added && !::IsWindowVisible(GetHandle())) ShowFromTray(GetHandle());
  if (window_channel_) {
    window_channel_->InvokeMethod(
        "trayAvailable", std::make_unique<flutter::EncodableValue>(added));
  }
}

void FlutterWindow::ShowFromTray(HWND hwnd) {
  ::ShowWindow(hwnd, ::IsIconic(hwnd) ? SW_RESTORE : SW_SHOW);
  ::SetForegroundWindow(hwnd);
}

void FlutterWindow::ShowTrayMenu(HWND hwnd) {
  HMENU menu = ::CreatePopupMenu();
  if (menu == nullptr) return;
  ::AppendMenuW(menu, MF_STRING | MF_GRAYED, 0, EscapeMenu(tray_.header).c_str());
  if (!tray_.mode.empty()) {
    ::AppendMenuW(menu, MF_STRING | MF_GRAYED, 0, tray_.mode.c_str());
  }
  ::AppendMenuW(menu, MF_SEPARATOR, 0, nullptr);
  UINT toggle_flags = MF_STRING;
  if (!tray_.toggle_enabled) toggle_flags |= MF_GRAYED;
  ::AppendMenuW(menu, toggle_flags, kMenuToggle, tray_.toggle.c_str());
  // the menu's own copy: the window may say another view while it is open
  const std::vector<TrayProfile> profiles = tray_.items;
  if (!profiles.empty()) {
    HMENU submenu = ::CreatePopupMenu();
    if (submenu != nullptr) {
      UINT place = kMenuFirstProfile;
      for (const TrayProfile& profile : profiles) {
        ::AppendMenuW(submenu,
                      MF_STRING | (profile.checked ? MF_CHECKED : MF_UNCHECKED),
                      place, EscapeMenu(profile.name).c_str());
        if (profile.checked) {
          ::CheckMenuRadioItem(submenu, place, place, place, MF_BYCOMMAND);
        }
        place++;
      }
      // destroyed with the menu once it is in it
      if (!::AppendMenuW(menu, MF_POPUP, reinterpret_cast<UINT_PTR>(submenu),
                         EscapeMenu(tray_.profiles).c_str())) {
        ::DestroyMenu(submenu);
      }
    }
  }
  ::AppendMenuW(menu, MF_STRING, kMenuShow, tray_.show.c_str());
  ::AppendMenuW(menu, MF_SEPARATOR, 0, nullptr);
  ::AppendMenuW(menu, MF_STRING, kMenuQuit, tray_.quit.c_str());

  POINT point;
  ::GetCursorPos(&point);
  // the menu closes when the user clicks elsewhere only if the window is the
  // foreground one (Shell_NotifyIcon's documentation)
  ::SetForegroundWindow(hwnd);
  const UINT command = static_cast<UINT>(
      ::TrackPopupMenu(menu, TPM_RETURNCMD | TPM_NONOTIFY | TPM_RIGHTBUTTON,
                       point.x, point.y, 0, hwnd, nullptr));
  ::PostMessageW(hwnd, WM_NULL, 0, 0);
  ::DestroyMenu(menu);

  if (command == kMenuToggle && tray_.toggle_enabled && window_channel_) {
    window_channel_->InvokeMethod(
        "trayAction", std::make_unique<flutter::EncodableValue>("toggle"));
  } else if (command == kMenuShow) {
    ShowFromTray(hwnd);
  } else if (command == kMenuQuit) {
    // the window only: nikod is a service of the system's and stays
    quitting_ = true;
    ::PostMessageW(hwnd, WM_CLOSE, 0, 0);
  } else if (command >= kMenuFirstProfile &&
             command - kMenuFirstProfile < profiles.size() && window_channel_) {
    window_channel_->InvokeMethod(
        "trayProfile", std::make_unique<flutter::EncodableValue>(
                           profiles[command - kMenuFirstProfile].id));
  }
}

std::optional<std::string> FlutterWindow::PickPath(
    bool folder,
    const std::wstring& title,
    const std::wstring& filter,
    const std::wstring& all,
    const std::vector<std::wstring>& extensions,
    const std::wstring& initial) {
  Microsoft::WRL::ComPtr<IFileOpenDialog> dialog;
  if (FAILED(::CoCreateInstance(CLSID_FileOpenDialog, nullptr,
                                CLSCTX_INPROC_SERVER,
                                IID_PPV_ARGS(dialog.GetAddressOf())))) {
    return std::nullopt;
  }
  FILEOPENDIALOGOPTIONS options = 0;
  if (FAILED(dialog->GetOptions(&options))) return std::nullopt;
  options |= FOS_FORCEFILESYSTEM | FOS_PATHMUSTEXIST | FOS_NOCHANGEDIR;
  options |= folder ? FOS_PICKFOLDERS : FOS_FILEMUSTEXIST;
  if (FAILED(dialog->SetOptions(options))) return std::nullopt;
  if (!title.empty()) dialog->SetTitle(title.c_str());
  if (folder && !initial.empty()) {
    Microsoft::WRL::ComPtr<IShellItem> start;
    if (SUCCEEDED(::SHCreateItemFromParsingName(
            initial.c_str(), nullptr, IID_PPV_ARGS(start.GetAddressOf())))) {
      dialog->SetFolder(start.Get());
    }
  }
  // where a browser puts a file; after the first time the dialog opens where it was left
  if (!folder) {
    Microsoft::WRL::ComPtr<IShellItem> downloads;
    if (SUCCEEDED(::SHGetKnownFolderItem(FOLDERID_Downloads, KF_FLAG_DEFAULT,
                                         nullptr,
                                         IID_PPV_ARGS(downloads.GetAddressOf())))) {
      dialog->SetDefaultFolder(downloads.Get());
    }
  }
  // the filter's strings and specs stay alive while the dialog is shown
  std::wstring patterns;
  std::vector<COMDLG_FILTERSPEC> specs;
  if (!folder && !extensions.empty()) {
    for (const std::wstring& extension : extensions) {
      if (!patterns.empty()) patterns += L";";
      patterns += L"*." + extension;
    }
    specs.push_back({filter.c_str(), patterns.c_str()});
    specs.push_back({all.c_str(), L"*.*"});
    dialog->SetFileTypes(static_cast<UINT>(specs.size()), specs.data());
  }
  // HRESULT_FROM_WIN32(ERROR_CANCELLED) for a cancel: nothing chosen
  if (FAILED(dialog->Show(GetHandle()))) return std::nullopt;
  Microsoft::WRL::ComPtr<IShellItem> item;
  if (FAILED(dialog->GetResult(item.GetAddressOf()))) return std::nullopt;
  PWSTR path = nullptr;
  if (FAILED(item->GetDisplayName(SIGDN_FILESYSPATH, &path)) ||
      path == nullptr) {
    return std::nullopt;
  }
  std::string chosen = Utf8FromUtf16(path);
  ::CoTaskMemFree(path);
  if (chosen.empty()) return std::nullopt;
  return chosen;
}
