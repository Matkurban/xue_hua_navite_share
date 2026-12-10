#include "utils/temp_file_store.h"

#include <atomic>
#include <cctype>
#include <chrono>
#include <fstream>

namespace xue_hua_navite_share {

namespace {
constexpr wchar_t kTempDirName[] = L"xue_hua_share_temp";
std::atomic<uint64_t> g_temp_file_counter{0};
}  // namespace

std::filesystem::path TempFileStore::GetTempDir() {
  return std::filesystem::temp_directory_path() / kTempDirName;
}

std::wstring TempFileStore::WriteMemoryTempFile(
    const std::vector<uint8_t>& bytes,
    const std::string& file_name) {
  try {
    auto temp_dir = GetTempDir();
    std::filesystem::create_directories(temp_dir);
    auto now_ms = std::chrono::duration_cast<std::chrono::milliseconds>(
                      std::chrono::system_clock::now().time_since_epoch())
                      .count();
    uint64_t seq = g_temp_file_counter.fetch_add(1, std::memory_order_relaxed);
    std::string safe_name = file_name.empty() ? "shared_file.bin" : file_name;
    for (char& c : safe_name) {
      if (!(std::isalnum(static_cast<unsigned char>(c)) || c == '.' ||
            c == '_' || c == '-')) {
        c = '_';
      }
    }
    auto full_path = temp_dir / (std::to_string(now_ms) + "_" +
                                 std::to_string(seq) + "_" + safe_name);
    std::ofstream ofs(full_path, std::ios::binary | std::ios::trunc);
    if (!ofs.is_open()) {
      return L"";
    }
    ofs.write(reinterpret_cast<const char*>(bytes.data()),
              static_cast<std::streamsize>(bytes.size()));
    ofs.close();
    return full_path.wstring();
  } catch (...) {
    return L"";
  }
}

int TempFileStore::Cleanup() {
  int deleted_count = 0;
  try {
    auto temp_dir = GetTempDir();
    if (std::filesystem::exists(temp_dir)) {
      for (const auto& entry :
           std::filesystem::directory_iterator(temp_dir)) {
        if (std::filesystem::remove(entry.path())) {
          deleted_count++;
        }
      }
    }
  } catch (...) {
  }
  return deleted_count;
}

}  // namespace xue_hua_navite_share
