package com.kurban.xue_hua_navite_share.provider

import java.io.File

/**
 * Immutable metadata entry for a file authorized to be served by [com.kurban.xue_hua_navite_share.XueHuaShareFileProvider].
 */
data class SharedFileEntry(
    val file: File,
    val displayName: String,
    val mimeType: String?
)
