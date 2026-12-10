#ifndef FLUTTER_PLUGIN_XUE_HUA_NAVITE_SHARE_CLIPBOARD_SHARE_HANDLER_H_
#define FLUTTER_PLUGIN_XUE_HUA_NAVITE_SHARE_CLIPBOARD_SHARE_HANDLER_H_

#include <string>
#include <vector>

namespace xue_hua_navite_share {

/// Copies UTF-8 text (`CF_UNICODETEXT`) and file drop lists (`CF_HDROP`) to the Windows clipboard.
class ClipboardShareHandler {
 public:
  static bool Copy(const std::string& text,
                   const std::vector<std::wstring>& files);
};

}  // namespace xue_hua_navite_share

#endif  // FLUTTER_PLUGIN_XUE_HUA_NAVITE_SHARE_CLIPBOARD_SHARE_HANDLER_H_
