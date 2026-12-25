#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>

#include <algorithm>
#include <string>

#include "flutter_window.h"
#include "utils.h"

namespace {

#ifdef _DEBUG
constexpr const wchar_t kSingleInstanceMutex[] = L"Local\\io.niko.desktop-debug";
#else
constexpr const wchar_t kSingleInstanceMutex[] = L"Local\\io.niko.desktop";
#endif

// WM_COPYDATA of a link to the window that runs (flutter_window.cpp): its
// mark, and the most it carries.
constexpr ULONG_PTR kLinkCopyData = 0x4E494B4F;  // 'NIKO'
constexpr size_t kMaxLink = 64 * 1024;

// The link of the command line, as the system starts the window where it
// handles Niko's links (`"<exe>" "%1"`): the first argument that is not an
// option and has a scheme; empty where none or longer than kMaxLink. The
// window checks its scheme (lib/platform/links.dart).
std::string LinkArgument(const std::vector<std::string>& arguments) {
  for (const std::string& argument : arguments) {
    if (argument.empty() || argument[0] == '-' ||
        argument.find(':') == std::string::npos) {
      continue;
    }
    return argument.size() <= kMaxLink ? argument : std::string();
  }
  return std::string();
}

}  // namespace

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
  // Attach to console when present (e.g., 'flutter run') or create a
  // new console when running with a debugger.
  if (!::AttachConsole(ATTACH_PARENT_PROCESS) && ::IsDebuggerPresent()) {
    CreateAndAttachConsole();
  }

  std::vector<std::string> command_line_arguments =
      GetCommandLineArguments();

  // Keep a single window per user session; a second launch raises the first.
  // `--check-daemon` shows no window and must answer itself: it runs beside a
  // window that is open, never handing off to it (lib/daemon/release.dart).
  // So does `--install-update <file>`.
  const auto asked = [&command_line_arguments](const char* flag) {
    return std::find(command_line_arguments.begin(),
                     command_line_arguments.end(),
                     flag) != command_line_arguments.end();
  };
  const bool answers_itself =
      asked("--check-daemon") || asked("--install-update");
  HANDLE instance_mutex =
      answers_itself ? nullptr
                     : ::CreateMutexW(nullptr, FALSE, kSingleInstanceMutex);
  if (instance_mutex != nullptr && ::GetLastError() == ERROR_ALREADY_EXISTS) {
    HWND existing = ::FindWindowW(Win32Window::kWindowClassName, nullptr);
    if (existing != nullptr) {
      // a link: to the window that runs, which shows it in Добавление
      const std::string link = LinkArgument(command_line_arguments);
      if (!link.empty()) {
        COPYDATASTRUCT data = {};
        data.dwData = kLinkCopyData;
        data.cbData = static_cast<DWORD>(link.size());
        data.lpData = const_cast<char*>(link.data());
        DWORD_PTR answer = 0;
        ::SendMessageTimeoutW(existing, WM_COPYDATA, 0,
                              reinterpret_cast<LPARAM>(&data),
                              SMTO_ABORTIFHUNG, 5000, &answer);
      }
      // hidden to the tray: shown again
      if (!::IsWindowVisible(existing)) {
        ::ShowWindow(existing, SW_SHOW);
      }
      if (::IsIconic(existing)) {
        ::ShowWindow(existing, SW_RESTORE);
      }
      ::SetForegroundWindow(existing);
    }
    ::CloseHandle(instance_mutex);
    return EXIT_SUCCESS;
  }

  // the menu's shortcut starts the window in the installation's folder, and what the window starts (a browser with the
  // update's page) would stand there too: Windows renames no folder a program stands in, and the installer that came
  // to update Niko found its files "in use"
  wchar_t system_directory[MAX_PATH];
  const UINT system_length =
      answers_itself ? 0 : ::GetSystemDirectoryW(system_directory, MAX_PATH);
  if (system_length > 0 && system_length < MAX_PATH) {
    ::SetCurrentDirectoryW(system_directory);
  }

  // Initialize COM, so that it is available for use in the library and/or
  // plugins.
  ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);

  flutter::DartProject project(L"data");

  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  FlutterWindow window(project);
  Win32Window::Point origin(10, 10);
  Win32Window::Size size(1280, 720);
  if (!window.Create(L"Niko", origin, size)) {
    ::CoUninitialize();
    if (instance_mutex != nullptr) {
      ::CloseHandle(instance_mutex);
    }
    return EXIT_FAILURE;
  }
  window.SetQuitOnClose(true);

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  ::CoUninitialize();
  if (instance_mutex != nullptr) {
    ::CloseHandle(instance_mutex);
  }
  return EXIT_SUCCESS;
}
