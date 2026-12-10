#include "handlers/explorer_share_handler.h"

#include <windows.h>
#include <shlobj.h>

#include <filesystem>
#include <map>

namespace xue_hua_navite_share {

bool ExplorerShareHandler::RevealFiles(const std::vector<std::wstring>& files) {
  if (files.empty()) {
    return false;
  }

  std::map<std::wstring, std::vector<std::wstring>> grouped;
  for (const auto& raw_path : files) {
    if (raw_path.empty()) {
      continue;
    }
    std::filesystem::path normalized(raw_path);
    normalized.make_preferred();
    std::wstring parent_dir = normalized.parent_path().wstring();
    if (parent_dir.empty()) {
      continue;
    }
    grouped[parent_dir].push_back(normalized.wstring());
  }

  bool any_succeeded = false;
  for (const auto& [parent_dir, group_files] : grouped) {
    PIDLIST_ABSOLUTE folder_pidl = ILCreateFromPathW(parent_dir.c_str());
    if (!folder_pidl) {
      continue;
    }

    std::vector<PIDLIST_ABSOLUTE> owned_item_pidls;
    std::vector<PCUITEMID_CHILD> child_pidls;
    owned_item_pidls.reserve(group_files.size());
    child_pidls.reserve(group_files.size());

    for (const auto& file_path : group_files) {
      PIDLIST_ABSOLUTE item_pidl = ILCreateFromPathW(file_path.c_str());
      if (item_pidl) {
        owned_item_pidls.push_back(item_pidl);
        child_pidls.push_back(ILFindLastID(item_pidl));
      }
    }

    HRESULT hr = E_FAIL;
    if (!child_pidls.empty()) {
      hr = SHOpenFolderAndSelectItems(
          folder_pidl, static_cast<UINT>(child_pidls.size()),
          child_pidls.data(), 0);
    }

    for (PIDLIST_ABSOLUTE item_pidl : owned_item_pidls) {
      ILFree(item_pidl);
    }
    ILFree(folder_pidl);

    if (SUCCEEDED(hr)) {
      any_succeeded = true;
    }
  }

  return any_succeeded;
}

}  // namespace xue_hua_navite_share
