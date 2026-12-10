#ifndef FLUTTER_PLUGIN_XUE_HUA_NAVITE_SHARE_LINUX_APP_CHOOSER_HANDLER_H_
#define FLUTTER_PLUGIN_XUE_HUA_NAVITE_SHARE_LINUX_APP_CHOOSER_HANDLER_H_

#include <flutter_linux/flutter_linux.h>

#include "models/share_payload.h"

namespace xue_hua_navite_share {

/// Presents `GtkAppChooserDialog` asynchronously without blocking the GTK main loop.
class AppChooserHandler {
 public:
  static void PresentAsync(FlPluginRegistrar* registrar,
                           FlMethodCall* method_call,
                           const SharePayload& payload);
};

}  // namespace xue_hua_navite_share

#endif  // FLUTTER_PLUGIN_XUE_HUA_NAVITE_SHARE_LINUX_APP_CHOOSER_HANDLER_H_
