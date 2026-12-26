#include "my_application.h"

#include <flutter_linux/flutter_linux.h>
#ifdef GDK_WINDOWING_WAYLAND
#include <gdk/gdkwayland.h>
#endif

#include <cstring>
#include <string>
#include <vector>

#include "flutter/generated_plugin_registrant.h"
#include "linux_tray.h"

struct _MyApplication {
  GtkApplication parent_instance;
  char** dart_entrypoint_arguments;
  GtkWindow* window;
  FlMethodChannel* window_channel;
  // the tray (lib/platform/desktop_integration.dart), made at the window's
  // first updateTray; null without a session bus
  LinuxTray* tray;
  // the close button hides the window while a tray is there
  gboolean close_to_tray;
  // Quit of the tray: the close goes through as the close button's would
  gboolean quitting;
  // the last notification, replaced by the next one
  guint32 notification_id;
  // the call of the file dialog that is open (pickFile, pickFolder), answered
  // when it closes; null: none open
  FlMethodCall* pick_call;
  GtkFileChooserNative* pick_dialog;
};

G_DEFINE_TYPE(MyApplication, my_application, GTK_TYPE_APPLICATION)

namespace {

// A text of the window's: its words and a profile's name, never long.
constexpr size_t kMaxText = 1024;

// A path the window gives a dialog to open at.
constexpr size_t kMaxPath = 4096;

// A link of the command line, forwarded to the window (lib/platform/links.dart
// checks it again): at most 64 KiB.
constexpr size_t kMaxLink = 64 * 1024;

// A file dialog's extensions: a few, of letters and digits.
constexpr size_t kMaxExtensions = 32;
constexpr size_t kMaxExtension = 16;

// |key| of the map |args| as a string; false where the map has no such string.
bool map_string(FlValue* args, const char* key, std::string* out) {
  FlValue* value = fl_value_lookup_string(args, key);
  if (value == nullptr || fl_value_get_type(value) != FL_VALUE_TYPE_STRING) {
    return false;
  }
  const gchar* text = fl_value_get_string(value);
  if (strlen(text) > kMaxText) return false;
  *out = text;
  return true;
}

bool map_bool(FlValue* args, const char* key, bool* out) {
  FlValue* value = fl_value_lookup_string(args, key);
  if (value == nullptr || fl_value_get_type(value) != FL_VALUE_TYPE_BOOL) {
    return false;
  }
  *out = fl_value_get_bool(value);
  return true;
}

bool is_map(FlValue* args) {
  return args != nullptr && fl_value_get_type(args) == FL_VALUE_TYPE_MAP;
}

// The profiles of the tray's menu; the menu's ids are 32 bits wide.
bool map_profiles(FlValue* map,
                  const char* key,
                  std::vector<TrayProfile>* out) {
  constexpr size_t kMaxProfiles = 64;
  FlValue* list = fl_value_lookup_string(map, key);
  if (list == nullptr || fl_value_get_type(list) != FL_VALUE_TYPE_LIST ||
      fl_value_get_length(list) > kMaxProfiles) {
    return false;
  }
  for (size_t i = 0; i < fl_value_get_length(list); i++) {
    FlValue* item = fl_value_get_list_value(list, i);
    if (!is_map(item)) return false;
    FlValue* id = fl_value_lookup_string(item, "id");
    TrayProfile profile;
    if (id == nullptr || fl_value_get_type(id) != FL_VALUE_TYPE_INT ||
        fl_value_get_int(id) <= 0 || fl_value_get_int(id) > 1000000000 ||
        !map_string(item, "name", &profile.name) ||
        !map_bool(item, "checked", &profile.checked)) {
      return false;
    }
    profile.id = static_cast<gint32>(fl_value_get_int(id));
    out->push_back(profile);
  }
  return true;
}

// |key| of the map |args| as a list of extensions: each of 1 to kMaxExtension
// ASCII letters and digits, at most kMaxExtensions of them.
bool map_extensions(FlValue* args,
                    const char* key,
                    std::vector<std::string>* out) {
  FlValue* list = fl_value_lookup_string(args, key);
  if (list == nullptr || fl_value_get_type(list) != FL_VALUE_TYPE_LIST ||
      fl_value_get_length(list) > kMaxExtensions) {
    return false;
  }
  for (size_t i = 0; i < fl_value_get_length(list); ++i) {
    FlValue* item = fl_value_get_list_value(list, i);
    if (fl_value_get_type(item) != FL_VALUE_TYPE_STRING) return false;
    const std::string extension = fl_value_get_string(item);
    if (extension.empty() || extension.size() > kMaxExtension) return false;
    for (const char c : extension) {
      if (!g_ascii_isalnum(c)) return false;
    }
    out->push_back(extension);
  }
  return true;
}

// The link among |args| (the command line without the program): the first
// argument that is not an option and has a scheme; null where none, or where
// it is longer than kMaxLink or not UTF-8.
const gchar* link_argument(gchar** args) {
  for (gchar** arg = args; arg != nullptr && *arg != nullptr; ++arg) {
    if ((*arg)[0] == '-' || strchr(*arg, ':') == nullptr) continue;
    const size_t length = strnlen(*arg, kMaxLink + 1);
    if (length == 0 || length > kMaxLink) return nullptr;
    if (!g_utf8_validate(*arg, static_cast<gssize>(length), nullptr)) {
      return nullptr;
    }
    return *arg;
  }
  return nullptr;
}

}  // namespace

static void show_window(MyApplication* self) {
  if (self->window == nullptr) return;
  gtk_widget_show(GTK_WIDGET(self->window));
  gtk_window_present(self->window);
}

static void tray_action(MyApplication* self, const char* action) {
  if (g_strcmp0(action, "show") == 0) {
    show_window(self);
  } else if (g_strcmp0(action, "quit") == 0) {
    // the window only: nikod is a service of the system's and stays
    if (self->window == nullptr) return;
    self->quitting = TRUE;
    gtk_window_close(self->window);
  } else if (g_strcmp0(action, "toggle") == 0 &&
             self->window_channel != nullptr) {
    g_autoptr(FlValue) arg = fl_value_new_string("toggle");
    fl_method_channel_invoke_method(self->window_channel, "trayAction", arg,
                                    nullptr, nullptr, nullptr);
  }
}

static void tray_profile(MyApplication* self, gint32 id) {
  if (self->window_channel == nullptr) return;
  g_autoptr(FlValue) arg = fl_value_new_int(id);
  fl_method_channel_invoke_method(self->window_channel, "trayProfile", arg,
                                  nullptr, nullptr, nullptr);
}

static void tray_available(MyApplication* self, bool available) {
  // no tray to come back from: a hidden window is shown
  if (!available && self->window != nullptr &&
      !gtk_widget_get_visible(GTK_WIDGET(self->window))) {
    show_window(self);
  }
  if (self->window_channel != nullptr) {
    g_autoptr(FlValue) arg = fl_value_new_bool(available);
    fl_method_channel_invoke_method(self->window_channel, "trayAvailable", arg,
                                    nullptr, nullptr, nullptr);
  }
}

static gboolean window_delete_event_cb(GtkWidget* widget,
                                       GdkEvent* /*event*/,
                                       MyApplication* self) {
  if (self->close_to_tray && !self->quitting && self->tray != nullptr &&
      self->tray->available()) {
    gtk_widget_hide(widget);
    return TRUE;
  }
  // Flutter's own handler: the window's exit request, then the end
  return FALSE;
}

static void notify_done_cb(GObject* source,
                           GAsyncResult* result,
                           gpointer user_data) {
  MyApplication* self = MY_APPLICATION(user_data);
  g_autoptr(GError) error = nullptr;
  g_autoptr(GVariant) reply = g_dbus_connection_call_finish(
      G_DBUS_CONNECTION(source), result, &error);
  if (reply != nullptr) {
    g_variant_get(reply, "(u)", &self->notification_id);
  } else {
    g_debug("niko: no notification: %s", error->message);
  }
  g_object_unref(self);
}

// A notification by org.freedesktop.Notifications, which GNOME, KDE and the
// others serve; the body is escaped, as servers read markup in it.
static void send_notification(MyApplication* self,
                              const std::string& title,
                              const std::string& body) {
  GDBusConnection* bus =
      g_application_get_dbus_connection(G_APPLICATION(self));
  if (bus == nullptr) return;
  g_autofree gchar* escaped = g_markup_escape_text(body.c_str(), -1);
  GVariantBuilder actions;
  g_variant_builder_init(&actions, G_VARIANT_TYPE("as"));
  GVariantBuilder hints;
  g_variant_builder_init(&hints, G_VARIANT_TYPE("a{sv}"));
  g_dbus_connection_call(
      bus, "org.freedesktop.Notifications", "/org/freedesktop/Notifications",
      "org.freedesktop.Notifications", "Notify",
      g_variant_new("(susss@as@a{sv}i)", "Niko", self->notification_id, "",
                    title.c_str(), escaped, g_variant_builder_end(&actions),
                    g_variant_builder_end(&hints), -1),
      G_VARIANT_TYPE("(u)"), G_DBUS_CALL_FLAGS_NONE, -1, nullptr,
      notify_done_cb, g_object_ref(self));
}

static void pick_response_cb(GtkNativeDialog* dialog,
                             gint response,
                             gpointer user_data) {
  MyApplication* self = MY_APPLICATION(user_data);
  g_autoptr(FlValue) path = nullptr;
  if (response == GTK_RESPONSE_ACCEPT) {
    g_autofree gchar* chosen =
        gtk_file_chooser_get_filename(GTK_FILE_CHOOSER(dialog));
    if (chosen != nullptr) path = fl_value_new_string(chosen);
  }
  // the dialog and the call are this callback's to let go
  g_autoptr(FlMethodCall) call = self->pick_call;
  g_autoptr(GtkFileChooserNative) native = self->pick_dialog;
  self->pick_call = nullptr;
  self->pick_dialog = nullptr;
  if (call != nullptr) {
    g_autoptr(FlMethodResponse) answer =
        FL_METHOD_RESPONSE(fl_method_success_response_new(path));
    g_autoptr(GError) error = nullptr;
    if (!fl_method_call_respond(call, answer, &error)) {
      g_warning("Failed to answer the file dialog: %s", error->message);
    }
  }
  gtk_native_dialog_destroy(dialog);
  g_object_unref(self);
}

// The system's file dialog: GtkFileChooserNative, the portal's where GTK uses
// it (a sandbox, GTK_USE_PORTAL=1), else GTK's own. Shown without waiting; the
// call is answered with the path, or null, when it closes. One at a time.
static FlMethodResponse* open_file_dialog(MyApplication* self,
                                          FlMethodCall* method_call,
                                          bool folder,
                                          FlValue* args) {
  std::string title;
  std::string filter;
  std::string all;
  std::string initial;
  std::vector<std::string> extensions;
  if (!is_map(args) || !map_string(args, "title", &title)) {
    return FL_METHOD_RESPONSE(fl_method_error_response_new(
        "invalid_args", "expected the dialog's title", nullptr));
  }
  if (folder) {
    FlValue* value = fl_value_lookup_string(args, "initial");
    if (value == nullptr || fl_value_get_type(value) != FL_VALUE_TYPE_STRING ||
        strlen(fl_value_get_string(value)) > kMaxPath) {
      return FL_METHOD_RESPONSE(fl_method_error_response_new(
          "invalid_args", "expected the folder to open at", nullptr));
    }
    initial = fl_value_get_string(value);
  } else if (!map_string(args, "filter", &filter) ||
             !map_string(args, "all", &all) ||
             !map_extensions(args, "extensions", &extensions)) {
    return FL_METHOD_RESPONSE(fl_method_error_response_new(
        "invalid_args", "expected the dialog's filter", nullptr));
  }
  if (self->pick_call != nullptr) {
    return FL_METHOD_RESPONSE(fl_method_error_response_new(
        "busy", "a file dialog is open", nullptr));
  }
  GtkFileChooserNative* dialog = gtk_file_chooser_native_new(
      title.c_str(), self->window,
      folder ? GTK_FILE_CHOOSER_ACTION_SELECT_FOLDER
             : GTK_FILE_CHOOSER_ACTION_OPEN,
      nullptr, nullptr);
  gtk_native_dialog_set_modal(GTK_NATIVE_DIALOG(dialog), TRUE);
  GtkFileChooser* chooser = GTK_FILE_CHOOSER(dialog);
  gtk_file_chooser_set_local_only(chooser, TRUE);
  if (folder) {
    if (!initial.empty() && g_path_is_absolute(initial.c_str())) {
      gtk_file_chooser_set_current_folder(chooser, initial.c_str());
    }
  } else if (!extensions.empty()) {
    GtkFileFilter* files = gtk_file_filter_new();
    gtk_file_filter_set_name(files, filter.c_str());
    for (const std::string& extension : extensions) {
      // both cases: *.txt and *.TXT
      std::string pattern = "*.";
      for (const char c : extension) {
        if (g_ascii_isalpha(c)) {
          pattern += '[';
          pattern += g_ascii_tolower(c);
          pattern += g_ascii_toupper(c);
          pattern += ']';
        } else {
          pattern += c;
        }
      }
      gtk_file_filter_add_pattern(files, pattern.c_str());
    }
    gtk_file_chooser_add_filter(chooser, files);
    GtkFileFilter* every = gtk_file_filter_new();
    gtk_file_filter_set_name(every, all.c_str());
    gtk_file_filter_add_pattern(every, "*");
    gtk_file_chooser_add_filter(chooser, every);
  }
  self->pick_call = FL_METHOD_CALL(g_object_ref(method_call));
  self->pick_dialog = dialog;
  g_signal_connect(dialog, "response", G_CALLBACK(pick_response_cb),
                   g_object_ref(self));
  gtk_native_dialog_show(GTK_NATIVE_DIALOG(dialog));
  // answered by pick_response_cb
  return nullptr;
}

// Handles window-level method calls from Dart on the niko/window channel:
// every argument is checked for its type before it is used.
static void window_method_call_cb(FlMethodChannel* /*channel*/,
                                  FlMethodCall* method_call,
                                  gpointer user_data) {
  MyApplication* self = MY_APPLICATION(user_data);
  g_autoptr(FlMethodResponse) response = nullptr;
  const gchar* method = fl_method_call_get_name(method_call);
  FlValue* args = fl_method_call_get_args(method_call);
  auto invalid = [](const char* what) {
    return FL_METHOD_RESPONSE(
        fl_method_error_response_new("invalid_args", what, nullptr));
  };
  if (g_strcmp0(method, "setDark") == 0) {
    if (args == nullptr || fl_value_get_type(args) != FL_VALUE_TYPE_BOOL) {
      response = FL_METHOD_RESPONSE(fl_method_error_response_new(
          "invalid_args", "expected bool", nullptr));
    } else {
      GtkSettings* settings = gtk_settings_get_default();
      if (settings != nullptr) {
        g_object_set(settings, "gtk-application-prefer-dark-theme",
                     fl_value_get_bool(args) ? TRUE : FALSE, nullptr);
      }
      response = FL_METHOD_RESPONSE(fl_method_success_response_new(nullptr));
    }
  } else if (g_strcmp0(method, "updateTray") == 0) {
    TrayContent content;
    if (!is_map(args) || !map_string(args, "state", &content.state) ||
        (content.state != "off" && content.state != "connecting" &&
         content.state != "on" && content.state != "error") ||
        !map_string(args, "tooltip", &content.tooltip) ||
        !map_string(args, "header", &content.header) ||
        !map_string(args, "mode", &content.mode) ||
        !map_string(args, "toggle", &content.toggle) ||
        !map_bool(args, "toggleEnabled", &content.toggle_enabled) ||
        !map_string(args, "show", &content.show) ||
        !map_string(args, "quit", &content.quit) ||
        !map_string(args, "profiles", &content.profiles) ||
        !map_profiles(args, "items", &content.items)) {
      response = invalid("expected the tray's view");
    } else {
      GDBusConnection* bus =
          g_application_get_dbus_connection(G_APPLICATION(self));
      if (self->tray == nullptr && bus != nullptr) {
        self->tray = new LinuxTray(
            bus, [self](const char* action) { tray_action(self, action); },
            [self](gint32 id) { tray_profile(self, id); },
            [self](bool available) { tray_available(self, available); });
      }
      if (self->tray != nullptr) self->tray->Update(content);
      g_autoptr(FlValue) available = fl_value_new_bool(
          self->tray != nullptr && self->tray->available());
      response =
          FL_METHOD_RESPONSE(fl_method_success_response_new(available));
    }
  } else if (g_strcmp0(method, "setCloseToTray") == 0) {
    if (args == nullptr || fl_value_get_type(args) != FL_VALUE_TYPE_BOOL) {
      response = invalid("expected bool");
    } else {
      self->close_to_tray = fl_value_get_bool(args) ? TRUE : FALSE;
      response = FL_METHOD_RESPONSE(fl_method_success_response_new(nullptr));
    }
  } else if (g_strcmp0(method, "notify") == 0) {
    std::string title;
    std::string body;
    if (!is_map(args) || !map_string(args, "title", &title) ||
        !map_string(args, "body", &body)) {
      response = invalid("expected title and body");
    } else {
      send_notification(self, title, body);
      response = FL_METHOD_RESPONSE(fl_method_success_response_new(nullptr));
    }
  } else if (g_strcmp0(method, "showWindow") == 0) {
    show_window(self);
    response = FL_METHOD_RESPONSE(fl_method_success_response_new(nullptr));
  } else if (g_strcmp0(method, "pickFile") == 0 ||
             g_strcmp0(method, "pickFolder") == 0) {
    response = open_file_dialog(self, method_call,
                                g_strcmp0(method, "pickFolder") == 0, args);
    // the dialog is open: its call is answered when it closes
    if (response == nullptr) return;
  } else {
    response = FL_METHOD_RESPONSE(fl_method_not_implemented_response_new());
  }
  g_autoptr(GError) error = nullptr;
  if (!fl_method_call_respond(method_call, response, &error)) {
    g_warning("Failed to respond to %s: %s", method, error->message);
  }
}

// Called when first Flutter frame received.
static void first_frame_cb(MyApplication* self, FlView* view) {
  gtk_widget_show(gtk_widget_get_toplevel(GTK_WIDGET(view)));
}

// The file dialog of a window that goes: closed with no answer (the engine
// goes with the window).
static void close_file_dialog(MyApplication* self) {
  if (self->pick_dialog == nullptr) return;
  GtkFileChooserNative* dialog = self->pick_dialog;
  self->pick_dialog = nullptr;
  g_clear_object(&self->pick_call);
  if (g_signal_handlers_disconnect_by_func(
          dialog, reinterpret_cast<gpointer>(pick_response_cb), self) > 0) {
    // the handler's reference
    g_object_unref(self);
  }
  gtk_native_dialog_destroy(GTK_NATIVE_DIALOG(dialog));
  g_object_unref(dialog);
}

static void window_destroy_cb(GtkWidget* widget, MyApplication* self) {
  if (self->window == GTK_WINDOW(widget)) {
    close_file_dialog(self);
    delete self->tray;
    self->tray = nullptr;
    g_clear_object(&self->window_channel);
    self->window = nullptr;
  }
}

// Implements GApplication::activate.
static void my_application_activate(GApplication* application) {
  MyApplication* self = MY_APPLICATION(application);

  if (self->window != nullptr) {
    gtk_window_present(self->window);
    return;
  }

  GtkWindow* window =
      GTK_WINDOW(gtk_application_window_new(GTK_APPLICATION(application)));
  self->window = window;
  g_signal_connect(window, "destroy", G_CALLBACK(window_destroy_cb), self);
  // before Flutter's own (connected when the view is realized): the close
  // button hides to the tray where it should
  g_signal_connect(window, "delete-event", G_CALLBACK(window_delete_event_cb),
                   self);
  gtk_window_set_default_size(window, 1280, 720);

  GdkGeometry geometry = {};
  geometry.min_width = 420;
  geometry.min_height = 600;
  gtk_window_set_geometry_hints(window, nullptr, &geometry, GDK_HINT_MIN_SIZE);

  // If you want to use a header bar, uncomment the following lines.
  // Header bars are commonly used in GNOME based desktop environments and
  // allow additional widgets to be added to the title bar.
  // See https://docs.gtk.org/gtk3/class.HeaderBar.html
  // GtkHeaderBar* header_bar = GTK_HEADER_BAR(gtk_header_bar_new());
  // gtk_widget_show(GTK_WIDGET(header_bar));
  // gtk_header_bar_set_show_close_button(header_bar, TRUE);
  // gtk_window_set_titlebar(window, GTK_WIDGET(header_bar));

  gtk_window_set_title(window, "Niko");

  g_autoptr(FlDartProject) project = fl_dart_project_new();
  fl_dart_project_set_dart_entrypoint_arguments(
      project, self->dart_entrypoint_arguments);
  // Impeller on Linux (OpenGLESSDF) can render only a quarter of the window on
  // Wayland; off by default unless NIKO_IMPELLER=1 is set.
  const gboolean impeller = g_strcmp0(g_getenv("NIKO_IMPELLER"), "1") == 0;
  fl_dart_project_set_enable_impeller(project, impeller);

  FlView* view = fl_view_new(project);
  GdkRGBA background_color;
  // Background defaults to black, override it here if necessary, e.g. #00000000
  // for transparent.
  gdk_rgba_parse(&background_color, "#000000");
  fl_view_set_background_color(view, &background_color);
  gtk_widget_show(GTK_WIDGET(view));
  gtk_container_add(GTK_CONTAINER(window), GTK_WIDGET(view));

  // Show the window when Flutter renders.
  // Requires the view to be realized so we can start rendering.
  g_signal_connect_swapped(view, "first-frame", G_CALLBACK(first_frame_cb),
                           self);
  gtk_widget_realize(GTK_WIDGET(view));

  gboolean wayland = FALSE;
#ifdef GDK_WINDOWING_WAYLAND
  GdkDisplay* display = gtk_widget_get_display(GTK_WIDGET(window));
  wayland = display != nullptr && GDK_IS_WAYLAND_DISPLAY(display);
#endif
  g_debug("niko: display=%s scale=%d impeller=%d",
          wayland ? "wayland" : "x11-or-other",
          gtk_widget_get_scale_factor(GTK_WIDGET(window)), impeller ? 1 : 0);

  fl_register_plugins(FL_PLUGIN_REGISTRY(view));

  g_autoptr(FlStandardMethodCodec) codec = fl_standard_method_codec_new();
  g_clear_object(&self->window_channel);
  self->window_channel = fl_method_channel_new(
      fl_engine_get_binary_messenger(fl_view_get_engine(view)), "niko/window",
      FL_METHOD_CODEC(codec));
  fl_method_channel_set_method_call_handler(
      self->window_channel, window_method_call_cb, self, nullptr);

  gtk_widget_grab_focus(GTK_WIDGET(view));
}

// Implements GApplication::local_command_line.
static gboolean my_application_local_command_line(GApplication* application,
                                                  gchar*** arguments,
                                                  int* exit_status) {
  MyApplication* self = MY_APPLICATION(application);
  // Strip out the first argument as it is the binary name.
  g_clear_pointer(&self->dart_entrypoint_arguments, g_strfreev);
  self->dart_entrypoint_arguments = g_strdupv(*arguments + 1);

  // `--check-daemon` shows no window and must answer itself: not unique, so a
  // window that is open does not take its activation and leave it to exit 0
  // without asking the daemon (lib/daemon/release.dart).
  if (g_strv_contains(*arguments + 1, "--check-daemon")) {
    g_application_set_flags(application,
                            static_cast<GApplicationFlags>(
                                g_application_get_flags(application) |
                                G_APPLICATION_NON_UNIQUE));
  }

  g_autoptr(GError) error = nullptr;
  if (!g_application_register(application, nullptr, &error)) {
    g_warning("Failed to register: %s", error->message);
    *exit_status = 1;
    return TRUE;
  }

  // a second launch with a link (the system's, where the window handles Niko's
  // links): the link to the window that runs, by its action open-link over the
  // session bus, then its activation; a first launch has it in the arguments
  if (g_application_get_is_remote(application)) {
    const gchar* link = link_argument(*arguments + 1);
    if (link != nullptr) {
      g_action_group_activate_action(G_ACTION_GROUP(application), "open-link",
                                     g_variant_new_string(link));
    }
  }

  g_application_activate(application);
  *exit_status = 0;

  return TRUE;
}

// The action open-link: a link a second launch was given, to the window. Any
// program of the user's can send it, as it can start the window with an
// argument: the window takes it only as lib/platform/links.dart says, and only
// shows it. Never logged.
static void open_link_cb(GSimpleAction* /*action*/,
                         GVariant* parameter,
                         gpointer user_data) {
  MyApplication* self = MY_APPLICATION(user_data);
  gsize length = 0;
  const gchar* link = g_variant_get_string(parameter, &length);
  if (length == 0 || length > kMaxLink) return;
  show_window(self);
  if (self->window_channel != nullptr) {
    g_autoptr(FlValue) arg = fl_value_new_string(link);
    fl_method_channel_invoke_method(self->window_channel, "openLink", arg,
                                    nullptr, nullptr, nullptr);
  }
}

// Implements GApplication::startup.
static void my_application_startup(GApplication* application) {
  G_APPLICATION_CLASS(my_application_parent_class)->startup(application);

  g_autoptr(GSimpleAction) open_link =
      g_simple_action_new("open-link", G_VARIANT_TYPE_STRING);
  g_signal_connect(open_link, "activate", G_CALLBACK(open_link_cb),
                   application);
  g_action_map_add_action(G_ACTION_MAP(application), G_ACTION(open_link));
}

// Implements GApplication::shutdown.
static void my_application_shutdown(GApplication* application) {
  // MyApplication* self = MY_APPLICATION(object);

  // Perform any actions required at application shutdown.

  G_APPLICATION_CLASS(my_application_parent_class)->shutdown(application);
}

// Implements GObject::dispose.
static void my_application_dispose(GObject* object) {
  MyApplication* self = MY_APPLICATION(object);
  delete self->tray;
  self->tray = nullptr;
  g_clear_object(&self->window_channel);
  g_clear_pointer(&self->dart_entrypoint_arguments, g_strfreev);
  G_OBJECT_CLASS(my_application_parent_class)->dispose(object);
}

static void my_application_class_init(MyApplicationClass* klass) {
  G_APPLICATION_CLASS(klass)->activate = my_application_activate;
  G_APPLICATION_CLASS(klass)->local_command_line =
      my_application_local_command_line;
  G_APPLICATION_CLASS(klass)->startup = my_application_startup;
  G_APPLICATION_CLASS(klass)->shutdown = my_application_shutdown;
  G_OBJECT_CLASS(klass)->dispose = my_application_dispose;
}

static void my_application_init(MyApplication* self) {
  self->tray = nullptr;
  self->close_to_tray = FALSE;
  self->quitting = FALSE;
  self->notification_id = 0;
  self->pick_call = nullptr;
  self->pick_dialog = nullptr;
}

#ifndef NDEBUG
#define NIKO_APPLICATION_ID APPLICATION_ID ".debug"
#else
#define NIKO_APPLICATION_ID APPLICATION_ID
#endif

MyApplication* my_application_new() {
  // Set the program name to the application ID, which helps various systems
  // like GTK and desktop environments map this running application to its
  // corresponding .desktop file. This ensures better integration by allowing
  // the application to be recognized beyond its binary name.
  g_set_prgname(NIKO_APPLICATION_ID);

  return MY_APPLICATION(g_object_new(my_application_get_type(),
                                     "application-id", NIKO_APPLICATION_ID,
                                     "flags", G_APPLICATION_DEFAULT_FLAGS,
                                     nullptr));
}
