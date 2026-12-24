#include "linux_tray.h"

#include <unistd.h>

#include <utility>

namespace {

constexpr char kItemPath[] = "/StatusNotifierItem";
constexpr char kMenuPath[] = "/MenuBar";
constexpr char kItemInterface[] = "org.kde.StatusNotifierItem";
constexpr char kMenuInterface[] = "com.canonical.dbusmenu";
constexpr char kWatcherName[] = "org.kde.StatusNotifierWatcher";
constexpr char kWatcherPath[] = "/StatusNotifierWatcher";

// The menu's items, from the top.
constexpr gint32 kRoot = 0;
constexpr gint32 kHeader = 1;
constexpr gint32 kMode = 2;
constexpr gint32 kSeparator1 = 3;
constexpr gint32 kToggle = 4;
constexpr gint32 kShow = 5;
constexpr gint32 kSeparator2 = 6;
constexpr gint32 kQuit = 7;
constexpr gint32 kProfiles = 8;
constexpr gint32 kItems[] = {kHeader,   kMode, kSeparator1, kToggle,
                             kProfiles, kShow, kSeparator2, kQuit};
// A profile's item is its id over this: a click that comes after the menu
// changed is still of the profile that was pressed.
constexpr gint32 kFirstProfile = 1000;

// A label's underscore marks the letter after it as a key, unless doubled.
std::string escape_label(const std::string& text) {
  std::string out;
  for (char c : text) {
    out += c;
    if (c == '_') out += c;
  }
  return out;
}

const gchar kItemXml[] = R"xml(
<node>
  <interface name='org.kde.StatusNotifierItem'>
    <property name='Category' type='s' access='read'/>
    <property name='Id' type='s' access='read'/>
    <property name='Title' type='s' access='read'/>
    <property name='Status' type='s' access='read'/>
    <property name='WindowId' type='u' access='read'/>
    <property name='IconName' type='s' access='read'/>
    <property name='OverlayIconName' type='s' access='read'/>
    <property name='AttentionIconName' type='s' access='read'/>
    <property name='ToolTip' type='(sa(iiay)ss)' access='read'/>
    <property name='ItemIsMenu' type='b' access='read'/>
    <property name='Menu' type='o' access='read'/>
    <method name='ContextMenu'>
      <arg name='x' type='i' direction='in'/>
      <arg name='y' type='i' direction='in'/>
    </method>
    <method name='Activate'>
      <arg name='x' type='i' direction='in'/>
      <arg name='y' type='i' direction='in'/>
    </method>
    <method name='SecondaryActivate'>
      <arg name='x' type='i' direction='in'/>
      <arg name='y' type='i' direction='in'/>
    </method>
    <method name='Scroll'>
      <arg name='delta' type='i' direction='in'/>
      <arg name='orientation' type='s' direction='in'/>
    </method>
    <signal name='NewTitle'/>
    <signal name='NewIcon'/>
    <signal name='NewToolTip'/>
    <signal name='NewStatus'>
      <arg name='status' type='s'/>
    </signal>
  </interface>
</node>
)xml";

const gchar kMenuXml[] = R"xml(
<node>
  <interface name='com.canonical.dbusmenu'>
    <property name='Version' type='u' access='read'/>
    <property name='TextDirection' type='s' access='read'/>
    <property name='Status' type='s' access='read'/>
    <property name='IconThemePath' type='as' access='read'/>
    <method name='GetLayout'>
      <arg name='parentId' type='i' direction='in'/>
      <arg name='recursionDepth' type='i' direction='in'/>
      <arg name='propertyNames' type='as' direction='in'/>
      <arg name='revision' type='u' direction='out'/>
      <arg name='layout' type='(ia{sv}av)' direction='out'/>
    </method>
    <method name='GetGroupProperties'>
      <arg name='ids' type='ai' direction='in'/>
      <arg name='propertyNames' type='as' direction='in'/>
      <arg name='properties' type='a(ia{sv})' direction='out'/>
    </method>
    <method name='GetProperty'>
      <arg name='id' type='i' direction='in'/>
      <arg name='name' type='s' direction='in'/>
      <arg name='value' type='v' direction='out'/>
    </method>
    <method name='Event'>
      <arg name='id' type='i' direction='in'/>
      <arg name='eventId' type='s' direction='in'/>
      <arg name='data' type='v' direction='in'/>
      <arg name='timestamp' type='u' direction='in'/>
    </method>
    <method name='EventGroup'>
      <arg name='events' type='a(isvu)' direction='in'/>
      <arg name='idErrors' type='ai' direction='out'/>
    </method>
    <method name='AboutToShow'>
      <arg name='id' type='i' direction='in'/>
      <arg name='needUpdate' type='b' direction='out'/>
    </method>
    <method name='AboutToShowGroup'>
      <arg name='ids' type='ai' direction='in'/>
      <arg name='updatesNeeded' type='ai' direction='out'/>
      <arg name='idErrors' type='ai' direction='out'/>
    </method>
    <signal name='ItemsPropertiesUpdated'>
      <arg name='updatedProps' type='a(ia{sv})'/>
      <arg name='removedProps' type='a(ias)'/>
    </signal>
    <signal name='LayoutUpdated'>
      <arg name='revision' type='u'/>
      <arg name='parent' type='i'/>
    </signal>
  </interface>
</node>
)xml";

// The icon by the state: names of the freedesktop icon naming specification,
// which every icon theme has.
const char* IconName(const std::string& state) {
  if (state == "on") return "network-transmit-receive";
  if (state == "connecting") return "network-idle";
  if (state == "error") return "network-error";
  return "network-offline";
}

}  // namespace

LinuxTray::LinuxTray(GDBusConnection* bus,
                     ActionCallback on_action,
                     ProfileCallback on_profile,
                     AvailableCallback on_available)
    : bus_(G_DBUS_CONNECTION(g_object_ref(bus))),
      cancellable_(g_cancellable_new()),
      bus_name_("org.kde.StatusNotifierItem-" + std::to_string(getpid()) +
                "-1"),
      on_action_(std::move(on_action)),
      on_profile_(std::move(on_profile)),
      on_available_(std::move(on_available)) {
  g_autoptr(GError) error = nullptr;
  item_info_ = g_dbus_node_info_new_for_xml(kItemXml, &error);
  if (item_info_ == nullptr) {
    g_warning("niko tray: %s", error->message);
    return;
  }
  menu_info_ = g_dbus_node_info_new_for_xml(kMenuXml, &error);
  if (menu_info_ == nullptr) {
    g_warning("niko tray: %s", error->message);
    return;
  }
  static const GDBusInterfaceVTable item_vtable = {ItemCall, ItemProperty,
                                                   nullptr, {nullptr}};
  static const GDBusInterfaceVTable menu_vtable = {MenuCall, MenuProperty,
                                                   nullptr, {nullptr}};
  item_id_ = g_dbus_connection_register_object(
      bus_, kItemPath, item_info_->interfaces[0], &item_vtable, this, nullptr,
      &error);
  if (item_id_ == 0) {
    g_warning("niko tray: %s", error->message);
    return;
  }
  menu_id_ = g_dbus_connection_register_object(
      bus_, kMenuPath, menu_info_->interfaces[0], &menu_vtable, this, nullptr,
      &error);
  if (menu_id_ == 0) {
    g_warning("niko tray: %s", error->message);
    return;
  }
  name_id_ = g_bus_own_name_on_connection(
      bus_, bus_name_.c_str(), G_BUS_NAME_OWNER_FLAGS_DO_NOT_QUEUE,
      OnNameAcquired, OnNameLost, this, nullptr);
  watch_id_ = g_bus_watch_name_on_connection(
      bus_, kWatcherName, G_BUS_NAME_WATCHER_FLAGS_NONE, OnWatcherAppeared,
      OnWatcherVanished, this, nullptr);
}

LinuxTray::~LinuxTray() {
  // no callback of ours runs after this: the calls on their way are cancelled
  // (their callbacks see the cancellation before they look at |this|), the
  // watch and the name are dropped, the objects unregistered
  g_cancellable_cancel(cancellable_);
  if (watch_id_ != 0) g_bus_unwatch_name(watch_id_);
  if (name_id_ != 0) g_bus_unown_name(name_id_);
  if (item_id_ != 0) g_dbus_connection_unregister_object(bus_, item_id_);
  if (menu_id_ != 0) g_dbus_connection_unregister_object(bus_, menu_id_);
  g_clear_pointer(&item_info_, g_dbus_node_info_unref);
  g_clear_pointer(&menu_info_, g_dbus_node_info_unref);
  g_clear_object(&cancellable_);
  g_clear_object(&bus_);
}

void LinuxTray::Update(const TrayContent& content) {
  const bool icon_changed = content.state != content_.state;
  const bool tip_changed = content.tooltip != content_.tooltip;
  const bool menu_changed =
      content.header != content_.header || content.mode != content_.mode ||
      content.toggle != content_.toggle ||
      content.toggle_enabled != content_.toggle_enabled ||
      content.show != content_.show || content.quit != content_.quit ||
      content.profiles != content_.profiles || content.items != content_.items;
  content_ = content;
  if (item_id_ == 0 || menu_id_ == 0) return;
  if (icon_changed) {
    g_dbus_connection_emit_signal(bus_, nullptr, kItemPath, kItemInterface,
                                  "NewIcon", nullptr, nullptr);
  }
  if (tip_changed) {
    g_dbus_connection_emit_signal(bus_, nullptr, kItemPath, kItemInterface,
                                  "NewToolTip", nullptr, nullptr);
  }
  if (menu_changed) {
    ++revision_;
    g_dbus_connection_emit_signal(bus_, nullptr, kMenuPath, kMenuInterface,
                                  "LayoutUpdated",
                                  g_variant_new("(ui)", revision_, kRoot),
                                  nullptr);
  }
}

void LinuxTray::MaybeRegister() {
  if (!name_owned_ || !watcher_present_) return;
  g_dbus_connection_call(
      bus_, kWatcherName, kWatcherPath, kWatcherName,
      "RegisterStatusNotifierItem", g_variant_new("(s)", bus_name_.c_str()),
      nullptr, G_DBUS_CALL_FLAGS_NONE, -1, cancellable_, OnRegistered, this);
}

void LinuxTray::SetAvailable(bool available) {
  if (available_ == available) return;
  available_ = available;
  if (on_available_) on_available_(available);
}

void LinuxTray::OnNameAcquired(GDBusConnection* /*bus*/,
                               const gchar* /*name*/,
                               gpointer user_data) {
  auto* self = static_cast<LinuxTray*>(user_data);
  self->name_owned_ = true;
  self->MaybeRegister();
}

void LinuxTray::OnNameLost(GDBusConnection* /*bus*/,
                           const gchar* /*name*/,
                           gpointer user_data) {
  auto* self = static_cast<LinuxTray*>(user_data);
  self->name_owned_ = false;
  self->SetAvailable(false);
}

void LinuxTray::OnWatcherAppeared(GDBusConnection* /*bus*/,
                                  const gchar* /*name*/,
                                  const gchar* /*owner*/,
                                  gpointer user_data) {
  auto* self = static_cast<LinuxTray*>(user_data);
  self->watcher_present_ = true;
  self->MaybeRegister();
}

void LinuxTray::OnWatcherVanished(GDBusConnection* /*bus*/,
                                  const gchar* /*name*/,
                                  gpointer user_data) {
  auto* self = static_cast<LinuxTray*>(user_data);
  self->watcher_present_ = false;
  self->SetAvailable(false);
}

void LinuxTray::OnRegistered(GObject* source,
                             GAsyncResult* result,
                             gpointer user_data) {
  g_autoptr(GError) error = nullptr;
  g_autoptr(GVariant) reply = g_dbus_connection_call_finish(
      G_DBUS_CONNECTION(source), result, &error);
  if (g_error_matches(error, G_IO_ERROR, G_IO_ERROR_CANCELLED)) {
    return;  // the tray is gone: |user_data| with it
  }
  auto* self = static_cast<LinuxTray*>(user_data);
  if (reply == nullptr) {
    g_warning("niko tray: the watcher refused the item: %s", error->message);
    self->SetAvailable(false);
    return;
  }
  self->SetAvailable(self->watcher_present_ && self->name_owned_);
}

GVariant* LinuxTray::ItemProperties(gint32 id) const {
  GVariantBuilder props;
  g_variant_builder_init(&props, G_VARIANT_TYPE("a{sv}"));
  auto label = [&props](const std::string& text) {
    g_variant_builder_add(&props, "{sv}", "label",
                          g_variant_new_string(escape_label(text).c_str()));
  };
  auto enabled = [&props](bool on) {
    g_variant_builder_add(&props, "{sv}", "enabled",
                          g_variant_new_boolean(on ? TRUE : FALSE));
  };
  switch (id) {
    case kRoot:
      g_variant_builder_add(&props, "{sv}", "children-display",
                            g_variant_new_string("submenu"));
      break;
    case kHeader:
      label(content_.header);
      enabled(false);
      break;
    case kMode:
      label(content_.mode);
      enabled(false);
      g_variant_builder_add(
          &props, "{sv}", "visible",
          g_variant_new_boolean(content_.mode.empty() ? FALSE : TRUE));
      break;
    case kSeparator1:
    case kSeparator2:
      g_variant_builder_add(&props, "{sv}", "type",
                            g_variant_new_string("separator"));
      break;
    case kToggle:
      label(content_.toggle);
      enabled(content_.toggle_enabled);
      break;
    case kProfiles:
      label(content_.profiles);
      g_variant_builder_add(&props, "{sv}", "children-display",
                            g_variant_new_string("submenu"));
      g_variant_builder_add(
          &props, "{sv}", "visible",
          g_variant_new_boolean(content_.items.empty() ? FALSE : TRUE));
      break;
    case kShow:
      label(content_.show);
      break;
    case kQuit:
      label(content_.quit);
      break;
    default:
      if (const TrayProfile* profile = Profile(id)) {
        label(profile->name);
        g_variant_builder_add(&props, "{sv}", "toggle-type",
                              g_variant_new_string("radio"));
        g_variant_builder_add(&props, "{sv}", "toggle-state",
                              g_variant_new_int32(profile->checked ? 1 : 0));
      }
      break;
  }
  return g_variant_builder_end(&props);
}

GVariant* LinuxTray::LayoutNode(gint32 id, gint32 depth) const {
  GVariantBuilder children;
  g_variant_builder_init(&children, G_VARIANT_TYPE("av"));
  if (id == kRoot && depth != 0) {
    for (gint32 child : kItems) {
      g_variant_builder_add(&children, "v", LayoutNode(child, depth - 1));
    }
  }
  if (id == kProfiles && depth != 0) {
    for (const TrayProfile& profile : content_.items) {
      g_variant_builder_add(
          &children, "v", LayoutNode(kFirstProfile + profile.id, depth - 1));
    }
  }
  return g_variant_new("(i@a{sv}@av)", id, ItemProperties(id),
                       g_variant_builder_end(&children));
}

void LinuxTray::Click(gint32 id) {
  if (!on_action_) return;
  if (id == kToggle && content_.toggle_enabled) {
    on_action_("toggle");
  } else if (id == kShow) {
    on_action_("show");
  } else if (id == kQuit) {
    on_action_("quit");
  } else if (const TrayProfile* profile = Profile(id)) {
    if (on_profile_) on_profile_(profile->id);
  }
}

const TrayProfile* LinuxTray::Profile(gint32 menu_id) const {
  for (const TrayProfile& profile : content_.items) {
    if (kFirstProfile + profile.id == menu_id) return &profile;
  }
  return nullptr;
}

// GDBus checks every call's arguments against the introspection data above
// before it gets here: the types in g_variant_get are the ones it let through.
void LinuxTray::ItemCall(GDBusConnection* /*bus*/,
                         const gchar* /*sender*/,
                         const gchar* /*path*/,
                         const gchar* /*interface*/,
                         const gchar* method,
                         GVariant* /*parameters*/,
                         GDBusMethodInvocation* invocation,
                         gpointer user_data) {
  auto* self = static_cast<LinuxTray*>(user_data);
  // a left click shows the window; the menu is the host's (Menu below)
  if (g_strcmp0(method, "Activate") == 0 && self->on_action_) {
    self->on_action_("show");
  }
  g_dbus_method_invocation_return_value(invocation, nullptr);
}

GVariant* LinuxTray::ItemProperty(GDBusConnection* /*bus*/,
                                  const gchar* /*sender*/,
                                  const gchar* /*path*/,
                                  const gchar* /*interface*/,
                                  const gchar* property,
                                  GError** error,
                                  gpointer user_data) {
  auto* self = static_cast<LinuxTray*>(user_data);
  const char* icon = IconName(self->content_.state);
  if (g_strcmp0(property, "Category") == 0) {
    return g_variant_new_string("ApplicationStatus");
  }
  if (g_strcmp0(property, "Id") == 0) return g_variant_new_string("niko");
  if (g_strcmp0(property, "Title") == 0) return g_variant_new_string("Niko");
  if (g_strcmp0(property, "Status") == 0) {
    return g_variant_new_string("Active");
  }
  if (g_strcmp0(property, "WindowId") == 0) return g_variant_new_uint32(0);
  if (g_strcmp0(property, "IconName") == 0) return g_variant_new_string(icon);
  if (g_strcmp0(property, "OverlayIconName") == 0 ||
      g_strcmp0(property, "AttentionIconName") == 0) {
    return g_variant_new_string("");
  }
  if (g_strcmp0(property, "ToolTip") == 0) {
    GVariantBuilder pixmaps;
    g_variant_builder_init(&pixmaps, G_VARIANT_TYPE("a(iiay)"));
    return g_variant_new("(s@a(iiay)ss)", icon,
                         g_variant_builder_end(&pixmaps), "Niko",
                         self->content_.tooltip.c_str());
  }
  if (g_strcmp0(property, "ItemIsMenu") == 0) {
    return g_variant_new_boolean(FALSE);
  }
  if (g_strcmp0(property, "Menu") == 0) {
    return g_variant_new_object_path(kMenuPath);
  }
  g_set_error(error, G_DBUS_ERROR, G_DBUS_ERROR_UNKNOWN_PROPERTY,
              "no property %s", property);
  return nullptr;
}

void LinuxTray::MenuCall(GDBusConnection* /*bus*/,
                         const gchar* /*sender*/,
                         const gchar* /*path*/,
                         const gchar* /*interface*/,
                         const gchar* method,
                         GVariant* parameters,
                         GDBusMethodInvocation* invocation,
                         gpointer user_data) {
  auto* self = static_cast<LinuxTray*>(user_data);
  if (g_strcmp0(method, "GetLayout") == 0) {
    gint32 parent = 0;
    gint32 depth = -1;
    g_variant_get(parameters, "(ii@as)", &parent, &depth, nullptr);
    g_dbus_method_invocation_return_value(
        invocation, g_variant_new("(u@(ia{sv}av))", self->revision_,
                                  self->LayoutNode(parent, depth)));
    return;
  }
  if (g_strcmp0(method, "GetGroupProperties") == 0) {
    g_autoptr(GVariantIter) ids = nullptr;
    g_variant_get(parameters, "(ai@as)", &ids, nullptr);
    GVariantBuilder out;
    g_variant_builder_init(&out, G_VARIANT_TYPE("a(ia{sv})"));
    gint32 id = 0;
    while (g_variant_iter_next(ids, "i", &id)) {
      g_variant_builder_add(&out, "(i@a{sv})", id, self->ItemProperties(id));
    }
    g_dbus_method_invocation_return_value(
        invocation, g_variant_new("(@a(ia{sv}))", g_variant_builder_end(&out)));
    return;
  }
  if (g_strcmp0(method, "GetProperty") == 0) {
    gint32 id = 0;
    const gchar* name = nullptr;
    g_variant_get(parameters, "(i&s)", &id, &name);
    g_autoptr(GVariant) props = g_variant_ref_sink(self->ItemProperties(id));
    GVariant* value = g_variant_lookup_value(props, name, nullptr);
    if (value == nullptr) {
      g_dbus_method_invocation_return_error(
          invocation, G_DBUS_ERROR, G_DBUS_ERROR_INVALID_ARGS,
          "no property %s", name);
      return;
    }
    g_dbus_method_invocation_return_value(invocation,
                                          g_variant_new("(v)", value));
    g_variant_unref(value);
    return;
  }
  if (g_strcmp0(method, "Event") == 0) {
    gint32 id = 0;
    const gchar* event = nullptr;
    g_variant_get(parameters, "(i&svu)", &id, &event, nullptr, nullptr);
    // answered before the action: Quit may end the process
    g_dbus_method_invocation_return_value(invocation, nullptr);
    if (g_strcmp0(event, "clicked") == 0) self->Click(id);
    return;
  }
  if (g_strcmp0(method, "EventGroup") == 0) {
    g_autoptr(GVariantIter) events = nullptr;
    g_variant_get(parameters, "(a(isvu))", &events);
    gint32 clicked = -1;
    gint32 id = 0;
    const gchar* event = nullptr;
    while (g_variant_iter_next(events, "(i&svu)", &id, &event, nullptr,
                               nullptr)) {
      if (g_strcmp0(event, "clicked") == 0) clicked = id;
    }
    GVariantBuilder errors;
    g_variant_builder_init(&errors, G_VARIANT_TYPE("ai"));
    g_dbus_method_invocation_return_value(
        invocation, g_variant_new("(@ai)", g_variant_builder_end(&errors)));
    if (clicked >= 0) self->Click(clicked);
    return;
  }
  if (g_strcmp0(method, "AboutToShow") == 0) {
    g_dbus_method_invocation_return_value(invocation,
                                          g_variant_new("(b)", FALSE));
    return;
  }
  if (g_strcmp0(method, "AboutToShowGroup") == 0) {
    GVariantBuilder updates;
    GVariantBuilder errors;
    g_variant_builder_init(&updates, G_VARIANT_TYPE("ai"));
    g_variant_builder_init(&errors, G_VARIANT_TYPE("ai"));
    g_dbus_method_invocation_return_value(
        invocation, g_variant_new("(@ai@ai)", g_variant_builder_end(&updates),
                                  g_variant_builder_end(&errors)));
    return;
  }
  g_dbus_method_invocation_return_error(invocation, G_DBUS_ERROR,
                                        G_DBUS_ERROR_UNKNOWN_METHOD,
                                        "no method %s", method);
}

GVariant* LinuxTray::MenuProperty(GDBusConnection* /*bus*/,
                                  const gchar* /*sender*/,
                                  const gchar* /*path*/,
                                  const gchar* /*interface*/,
                                  const gchar* property,
                                  GError** error,
                                  gpointer /*user_data*/) {
  if (g_strcmp0(property, "Version") == 0) return g_variant_new_uint32(3);
  if (g_strcmp0(property, "TextDirection") == 0) {
    return g_variant_new_string("ltr");
  }
  if (g_strcmp0(property, "Status") == 0) {
    return g_variant_new_string("normal");
  }
  if (g_strcmp0(property, "IconThemePath") == 0) {
    return g_variant_new_strv(nullptr, 0);
  }
  g_set_error(error, G_DBUS_ERROR, G_DBUS_ERROR_UNKNOWN_PROPERTY,
              "no property %s", property);
  return nullptr;
}
