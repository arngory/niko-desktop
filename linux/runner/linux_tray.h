#ifndef RUNNER_LINUX_TRAY_H_
#define RUNNER_LINUX_TRAY_H_

#include <gio/gio.h>

#include <functional>
#include <string>
#include <utility>
#include <vector>

// A profile in the menu.
struct TrayProfile {
  gint32 id = 0;
  std::string name;
  bool checked = false;

  bool operator==(const TrayProfile& other) const {
    return id == other.id && name == other.name && checked == other.checked;
  }
};

// What the tray shows (lib/platform/desktop_integration.dart, TrayView).
struct TrayContent {
  std::string state;  // off, connecting, on, error
  std::string tooltip;
  std::string header;
  std::string mode;  // empty: no line
  std::string toggle;
  bool toggle_enabled = false;
  std::string show;
  std::string quit;
  std::string profiles;  // the submenu's title; empty: no submenu
  std::vector<TrayProfile> items;
};

// The tray icon on Linux: an org.kde.StatusNotifierItem with its menu as
// com.canonical.dbusmenu, on the session bus GApplication already holds (GIO
// only, no libappindicator). It is there only while a StatusNotifierWatcher
// took it: |on_available| says when that changes, so the window behaves as
// without a tray when there is no host (the close button closes it).
class LinuxTray {
 public:
  // An action of the menu or of the icon: "show", "toggle" or "quit".
  using ActionCallback = std::function<void(const char* action)>;
  // A profile of the menu was chosen: its id.
  using ProfileCallback = std::function<void(gint32 id)>;
  using AvailableCallback = std::function<void(bool available)>;

  LinuxTray(GDBusConnection* bus,
            ActionCallback on_action,
            ProfileCallback on_profile,
            AvailableCallback on_available);
  ~LinuxTray();

  LinuxTray(const LinuxTray&) = delete;
  LinuxTray& operator=(const LinuxTray&) = delete;

  void Update(const TrayContent& content);

  // A StatusNotifierWatcher took the item.
  bool available() const { return available_; }

 private:
  void MaybeRegister();
  void SetAvailable(bool available);
  GVariant* ItemProperties(gint32 id) const;
  GVariant* LayoutNode(gint32 id, gint32 depth) const;
  void Click(gint32 id);
  const TrayProfile* Profile(gint32 menu_id) const;

  static void OnNameAcquired(GDBusConnection* bus,
                             const gchar* name,
                             gpointer user_data);
  static void OnNameLost(GDBusConnection* bus,
                         const gchar* name,
                         gpointer user_data);
  static void OnWatcherAppeared(GDBusConnection* bus,
                                const gchar* name,
                                const gchar* owner,
                                gpointer user_data);
  static void OnWatcherVanished(GDBusConnection* bus,
                                const gchar* name,
                                gpointer user_data);
  static void OnRegistered(GObject* source,
                           GAsyncResult* result,
                           gpointer user_data);
  static void ItemCall(GDBusConnection* bus,
                       const gchar* sender,
                       const gchar* path,
                       const gchar* interface,
                       const gchar* method,
                       GVariant* parameters,
                       GDBusMethodInvocation* invocation,
                       gpointer user_data);
  static GVariant* ItemProperty(GDBusConnection* bus,
                                const gchar* sender,
                                const gchar* path,
                                const gchar* interface,
                                const gchar* property,
                                GError** error,
                                gpointer user_data);
  static void MenuCall(GDBusConnection* bus,
                       const gchar* sender,
                       const gchar* path,
                       const gchar* interface,
                       const gchar* method,
                       GVariant* parameters,
                       GDBusMethodInvocation* invocation,
                       gpointer user_data);
  static GVariant* MenuProperty(GDBusConnection* bus,
                                const gchar* sender,
                                const gchar* path,
                                const gchar* interface,
                                const gchar* property,
                                GError** error,
                                gpointer user_data);

  GDBusConnection* bus_ = nullptr;
  GCancellable* cancellable_ = nullptr;
  GDBusNodeInfo* item_info_ = nullptr;
  GDBusNodeInfo* menu_info_ = nullptr;
  guint item_id_ = 0;
  guint menu_id_ = 0;
  guint name_id_ = 0;
  guint watch_id_ = 0;
  std::string bus_name_;
  bool name_owned_ = false;
  bool watcher_present_ = false;
  bool available_ = false;
  guint32 revision_ = 1;
  TrayContent content_;
  ActionCallback on_action_;
  ProfileCallback on_profile_;
  AvailableCallback on_available_;
};

#endif  // RUNNER_LINUX_TRAY_H_
