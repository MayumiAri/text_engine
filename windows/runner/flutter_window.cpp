#include "flutter_window.h"

#include <optional>

#include "flutter/generated_plugin_registrant.h"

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
  // FLUTTER_DISABLE_WM_GETOBJECT: 必须在 SetChildContent (内部会触发 SetFocus) 之前拦截渲染子窗口 WM_GETOBJECT，避免首次焦点触发 AccessibilityBridge。
  HWND view_hwnd = flutter_controller_->view()->GetNativeWindow();
  if (view_hwnd != nullptr) {
    WNDPROC orig_proc = reinterpret_cast<WNDPROC>(::SetWindowLongPtrW(
        view_hwnd, GWLP_WNDPROC,
        reinterpret_cast<LONG_PTR>(FlutterViewNoA11yWndProc)));
    if (orig_proc != nullptr) {
      ::SetPropW(view_hwnd, L"FlutterNoA11yOrigWndProc",
                 reinterpret_cast<HANDLE>(orig_proc));
      flutter_view_hwnd_ = view_hwnd;
    }
  }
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
  if (flutter_view_hwnd_ != nullptr && ::IsWindow(flutter_view_hwnd_)) {
    auto orig_proc = reinterpret_cast<WNDPROC>(
        ::RemovePropW(flutter_view_hwnd_, L"FlutterNoA11yOrigWndProc"));
    if (orig_proc != nullptr) {
      ::SetWindowLongPtrW(flutter_view_hwnd_, GWLP_WNDPROC,
                          reinterpret_cast<LONG_PTR>(orig_proc));
    }
    flutter_view_hwnd_ = nullptr;
  }
  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  if (message == WM_GETOBJECT) {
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

LRESULT CALLBACK FlutterWindow::FlutterViewNoA11yWndProc(
    HWND hwnd, UINT message, WPARAM wparam, LPARAM lparam) noexcept {
  if (message == WM_GETOBJECT) {
    return 0;
  }
  auto orig_proc = reinterpret_cast<WNDPROC>(
      ::GetPropW(hwnd, L"FlutterNoA11yOrigWndProc"));
  if (orig_proc != nullptr) {
    return ::CallWindowProcW(orig_proc, hwnd, message, wparam, lparam);
  }
  return ::DefWindowProcW(hwnd, message, wparam, lparam);
}
