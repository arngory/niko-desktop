#include "my_application.h"

#include <flutter_linux/flutter_linux.h>
#ifdef GDK_WINDOWING_WAYLAND
#include <gdk/gdkwayland.h>
#endif

#include <cstring>
#include <string>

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
};

G_DEFINE_TYPE(MyApplication, my_application, GTK_TYPE_APPLICATION)

namespace {

// A text of the window's: its words and a profile's name, never long.
constexpr size_t kMaxText = 1024;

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
        !map_string(args, "quit", &content.quit)) {
      response = invalid("expected the tray's view");
    } else {
      GDBusConnection* bus =
          g_application_get_dbus_connection(G_APPLICATION(self));
      if (self->tray == nullptr && bus != nullptr) {
        self->tray = new LinuxTray(
            bus, [self](const char* action) { tray_action(self, action); },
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

static void window_destroy_cb(GtkWidget* widget, MyApplication* self) {
  if (self->window == GTK_WINDOW(widget)) {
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

  g_application_activate(application);
  *exit_status = 0;

  return TRUE;
}

// Implements GApplication::startup.
static void my_application_startup(GApplication* application) {
  // MyApplication* self = MY_APPLICATION(object);

  // Perform any actions required at application startup.

  G_APPLICATION_CLASS(my_application_parent_class)->startup(application);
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
