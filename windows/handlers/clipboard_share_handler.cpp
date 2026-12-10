#include "handlers/clipboard_share_handler.h"

#include <windows.h>
#include <shlobj.h>

#include "utils/encoding_utils.h"

namespace xue_hua_navite_share {

bool ClipboardShareHandler::Copy(const std::string& text,
                                 const std::vector<std::wstring>& files) {
  if (!OpenClipboard(nullptr)) {
    return false;
  }
  EmptyClipboard();
  bool copied = false;

  if (!files.empty()) {
    size_t total_chars = 1;
    for (const auto& f : files) {
      total_chars += f.size() + 1;
    }
    size_t bytes_needed = sizeof(DROPFILES) + total_chars * sizeof(wchar_t);
    HGLOBAL hGlobal = GlobalAlloc(GHND | GMEM_SHARE, bytes_needed);
    if (hGlobal) {
      auto* drop_files = static_cast<DROPFILES*>(GlobalLock(hGlobal));
      if (drop_files) {
        drop_files->pFiles = sizeof(DROPFILES);
        drop_files->fWide = TRUE;
        wchar_t* buffer = reinterpret_cast<wchar_t*>(
            reinterpret_cast<BYTE*>(drop_files) + sizeof(DROPFILES));
        for (const auto& f : files) {
          wcscpy_s(buffer, f.size() + 1, f.c_str());
          buffer += f.size() + 1;
        }
        *buffer = L'\0';
        GlobalUnlock(hGlobal);
        if (SetClipboardData(CF_HDROP, hGlobal)) {
          copied = true;
        } else {
          GlobalFree(hGlobal);
        }
      } else {
        GlobalFree(hGlobal);
      }
    }
  }

  if (!text.empty()) {
    std::wstring wide_text = EncodingUtils::Utf8ToWide(text);
    size_t bytes_needed = (wide_text.size() + 1) * sizeof(wchar_t);
    HGLOBAL hGlobal = GlobalAlloc(GHND | GMEM_SHARE, bytes_needed);
    if (hGlobal) {
      wchar_t* buffer = static_cast<wchar_t*>(GlobalLock(hGlobal));
      if (buffer) {
        wcscpy_s(buffer, wide_text.size() + 1, wide_text.c_str());
        GlobalUnlock(hGlobal);
        if (SetClipboardData(CF_UNICODETEXT, hGlobal)) {
          copied = true;
        } else {
          GlobalFree(hGlobal);
        }
      } else {
        GlobalFree(hGlobal);
      }
    }
  }

  CloseClipboard();
  return copied;
}

}  // namespace xue_hua_navite_share
