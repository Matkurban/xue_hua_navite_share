#include "utils/encoding_utils.h"

#include <windows.h>

#include <cctype>
#include <iomanip>
#include <sstream>

namespace xue_hua_navite_share {

std::wstring EncodingUtils::Utf8ToWide(const std::string& utf8) {
  if (utf8.empty()) {
    return std::wstring();
  }
  int target_length = MultiByteToWideChar(
      CP_UTF8, 0, utf8.data(), static_cast<int>(utf8.size()), nullptr, 0);
  if (target_length <= 0) {
    return std::wstring();
  }
  std::wstring wide(target_length, L'\0');
  MultiByteToWideChar(CP_UTF8, 0, utf8.data(), static_cast<int>(utf8.size()),
                      wide.data(), target_length);
  return wide;
}

std::string EncodingUtils::WideToUtf8(const std::wstring& wide) {
  if (wide.empty()) {
    return std::string();
  }
  int target_length = WideCharToMultiByte(
      CP_UTF8, 0, wide.data(), static_cast<int>(wide.size()), nullptr, 0,
      nullptr, nullptr);
  if (target_length <= 0) {
    return std::string();
  }
  std::string utf8(target_length, '\0');
  WideCharToMultiByte(CP_UTF8, 0, wide.data(), static_cast<int>(wide.size()),
                      utf8.data(), target_length, nullptr, nullptr);
  return utf8;
}

std::string EncodingUtils::UriEncode(const std::string& value) {
  std::ostringstream escaped;
  escaped.fill('0');
  escaped << std::hex << std::uppercase;
  for (unsigned char c : value) {
    if (std::isalnum(c) || c == '-' || c == '_' || c == '.' || c == '~') {
      escaped << c;
    } else {
      escaped << '%' << std::setw(2) << static_cast<int>(c);
    }
  }
  return escaped.str();
}

}  // namespace xue_hua_navite_share
