package com.kurban.xue_hua_navite_share.util

/**
 * Resolves a common MIME type across one or more shared files on Android.
 */
object ShareMimeResolver {
    fun resolveCommonMimeType(mimeTypes: Set<String>): String {
        if (mimeTypes.isEmpty()) {
            return "*/*"
        }
        if (mimeTypes.size == 1) {
            return mimeTypes.first()
        }
        val prefixes = mimeTypes.map { it.substringBefore("/") }.toSet()
        return if (prefixes.size == 1) "${prefixes.first()}/*" else "*/*"
    }
}
