package com.kurban.xue_hua_navite_share.provider

import java.io.File
import java.util.UUID
import java.util.concurrent.ConcurrentHashMap

/**
 * Thread-safe token registry mapping opaque random UUID tokens to authorized canonical [File]s.
 *
 * Prevents arbitrary path traversal attacks against `XueHuaShareFileProvider` by ensuring only
 * files explicitly registered by the plugin can be queried or opened.
 */
object SharedFileRegistry {
    private val entries = ConcurrentHashMap<String, SharedFileEntry>()

    fun register(
        file: File,
        displayName: String? = null,
        mimeType: String? = null
    ): Pair<String, SharedFileEntry> {
        val canonical = file.canonicalFile
        val resolvedDisplayName = if (!displayName.isNullOrBlank()) {
            displayName
        } else {
            canonical.name
        }
        val entry = SharedFileEntry(
            file = canonical,
            displayName = resolvedDisplayName,
            mimeType = mimeType
        )
        val token = UUID.randomUUID().toString()
        entries[token] = entry
        return token to entry
    }

    fun resolve(token: String): SharedFileEntry? {
        if (token.isBlank()) {
            return null
        }
        return entries[token]
    }

    fun pruneMissing() {
        val iterator = entries.entries.iterator()
        while (iterator.hasNext()) {
            val next = iterator.next()
            if (!next.value.file.exists()) {
                iterator.remove()
            }
        }
    }
}
