#ifndef FLUTTER_PLUGIN_XUE_HUA_NAVITE_SHARE_ENCODING_UTILS_H_
#define FLUTTER_PLUGIN_XUE_HUA_NAVITE_SHARE_ENCODING_UTILS_H_

#include <string>

namespace xue_hua_navite_share {

/// String encoding and URI-escaping utilities for Windows share handlers.
class EncodingUtils {
 public:
  static std::wstring Utf8ToWide(const std::string& utf8);
  static std::string WideToUtf8(const std::wstring& wide);
  static std::string UriEncode(const std::string& value);
};

}  // namespace xue_hua_navite_share

#endif  // FLUTTER_PLUGIN_XUE_HUA_NAVITE_SHARE_ENCODING_UTILS_H_
