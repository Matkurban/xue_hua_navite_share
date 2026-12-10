#include "handlers/app_chooser_handler.h"

#include <gio/gio.h>
#include <gtk/gtk.h>

#include <string>
#include <vector>

namespace xue_hua_navite_share {

namespace {

constexpr char kMethodCallDataKey[] = "xue_hua_share_method_call";
constexpr char kFilePathsDataKey[] = "xue_hua_share_file_paths";

FlMethodResponse* MakeResponse(const char* status,
                               const char* selected_activity,
                               const char* message) {
  g_autoptr(FlValue) map = fl_value_new_map();
  fl_value_set_string_take(map, "status", fl_value_new_string(status));
  if (selected_activity != nullptr) {
    fl_value_set_string_take(map, "selectedActivityType",
                             fl_value_new_string(selected_activity));
  }
  if (message != nullptr) {
    fl_value_set_string_take(map, "message", fl_value_new_string(message));
  }
  return FL_METHOD_RESPONSE(fl_method_success_response_new(map));
}

void DeleteFilePaths(gpointer data) {
  delete static_cast<std::vector<std::string>*>(data);
}

void OnDialogResponse(GtkDialog* dialog,
                      gint response_id,
                      gpointer /*user_data*/) {
  auto* method_call = static_cast<FlMethodCall*>(
      g_object_steal_data(G_OBJECT(dialog), kMethodCallDataKey));
  if (method_call == nullptr) {
    gtk_widget_destroy(GTK_WIDGET(dialog));
    return;
  }

  auto* file_paths = static_cast<std::vector<std::string>*>(
      g_object_get_data(G_OBJECT(dialog), kFilePathsDataKey));

  g_autoptr(FlMethodResponse) response = nullptr;
  if (response_id == GTK_RESPONSE_OK && file_paths != nullptr) {
    g_autoptr(GAppInfo) app_info =
        gtk_app_chooser_get_app_info(GTK_APP_CHOOSER(dialog));
    if (app_info != nullptr) {
      GList* file_list = nullptr;
      for (const auto& p : *file_paths) {
        file_list = g_list_append(file_list, g_file_new_for_path(p.c_str()));
      }
      g_autoptr(GError) launch_err = nullptr;
      bool launched =
          g_app_info_launch(app_info, file_list, nullptr, &launch_err);
      g_list_free_full(file_list, g_object_unref);
      const char* app_id = g_app_info_get_id(app_info);
      response = MakeResponse(
          launched ? "success" : "error",
          app_id ? app_id : "gtk.appChooser",
          launched ? "Shared file(s) with selected Linux application."
                   : (launch_err ? launch_err->message
                                 : "Failed to launch selected application."));
    } else {
      response = MakeResponse(
          "dismissed", "gtk.appChooser",
          "No Linux application was selected in the chooser dialog.");
    }
  } else {
    response = MakeResponse(
        "dismissed", "gtk.appChooser",
        "User dismissed the Linux GTK application chooser dialog.");
  }

  fl_method_call_respond(method_call, response, nullptr);
  g_object_unref(method_call);
  gtk_widget_destroy(GTK_WIDGET(dialog));
}

void OnDialogDestroy(GtkWidget* dialog, gpointer /*user_data*/) {
  auto* method_call = static_cast<FlMethodCall*>(
      g_object_steal_data(G_OBJECT(dialog), kMethodCallDataKey));
  if (method_call == nullptr) {
    return;
  }
  g_autoptr(FlMethodResponse) response = MakeResponse(
      "dismissed", "gtk.appChooser",
      "Linux GTK application chooser dialog was destroyed before completion.");
  fl_method_call_respond(method_call, response, nullptr);
  g_object_unref(method_call);
}

}  // namespace

void AppChooserHandler::PresentAsync(FlPluginRegistrar* registrar,
                                     FlMethodCall* method_call,
                                     const SharePayload& payload) {
  GtkWindow* parent_window = nullptr;
  if (registrar != nullptr) {
    FlView* view = fl_plugin_registrar_get_view(registrar);
    if (view != nullptr) {
      GtkWidget* toplevel = gtk_widget_get_toplevel(GTK_WIDGET(view));
      if (toplevel != nullptr && GTK_IS_WINDOW(toplevel)) {
        parent_window = GTK_WINDOW(toplevel);
      }
    }
  }

  g_autoptr(GFile) gfile =
      g_file_new_for_path(payload.file_paths.front().c_str());
  GtkWidget* dialog = gtk_app_chooser_dialog_new(
      parent_window,
      static_cast<GtkDialogFlags>(GTK_DIALOG_MODAL |
                                  GTK_DIALOG_DESTROY_WITH_PARENT),
      gfile);
  if (!payload.subject.empty()) {
    gtk_app_chooser_dialog_set_heading(GTK_APP_CHOOSER_DIALOG(dialog),
                                       payload.subject.c_str());
  }

  g_object_set_data_full(G_OBJECT(dialog), kMethodCallDataKey,
                         g_object_ref(method_call), g_object_unref);
  g_object_set_data_full(G_OBJECT(dialog), kFilePathsDataKey,
                         new std::vector<std::string>(payload.file_paths),
                         DeleteFilePaths);

  g_signal_connect(dialog, "response", G_CALLBACK(OnDialogResponse), nullptr);
  g_signal_connect(dialog, "destroy", G_CALLBACK(OnDialogDestroy), nullptr);
  gtk_widget_show(dialog);
}

}  // namespace xue_hua_navite_share
