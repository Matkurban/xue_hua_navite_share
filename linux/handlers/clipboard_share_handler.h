#ifndef FLUTTER_PLUGIN_XUE_HUA_NAVITE_SHARE_LINUX_CLIPBOARD_SHARE_HANDLER_H_
#define FLUTTER_PLUGIN_XUE_HUA_NAVITE_SHARE_LINUX_CLIPBOARD_SHARE_HANDLER_H_

#include <string>

namespace xue_hua_navite_share {

/// Copies UTF-8 text to the GTK default clipboard on Linux.
class ClipboardShareHandler {
 public:
  static bool CopyText(const std::string& text);
};

}  // namespace xue_hua_navite_share

#endif  // FLUTTER_PLUGIN_XUE_HUA_NAVITE_SHARE_LINUX_CLIPBOARD_SHARE_HANDLER_H_
