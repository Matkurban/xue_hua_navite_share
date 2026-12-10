#ifndef FLUTTER_PLUGIN_XUE_HUA_NAVITE_SHARE_EXPLORER_SHARE_HANDLER_H_
#define FLUTTER_PLUGIN_XUE_HUA_NAVITE_SHARE_EXPLORER_SHARE_HANDLER_H_

#include <string>
#include <vector>

namespace xue_hua_navite_share {

/// Reveals and selects one or more local files in Windows Explorer, grouped by parent directory.
class ExplorerShareHandler {
 public:
  static bool RevealFiles(const std::vector<std::wstring>& files);
};

}  // namespace xue_hua_navite_share

#endif  // FLUTTER_PLUGIN_XUE_HUA_NAVITE_SHARE_EXPLORER_SHARE_HANDLER_H_
