package com.kurban.xue_hua_navite_share

import android.content.ContentProvider
import android.content.ContentValues
import android.content.Context
import android.database.Cursor
import android.database.MatrixCursor
import android.net.Uri
import android.os.ParcelFileDescriptor
import android.provider.OpenableColumns
import android.webkit.MimeTypeMap
import com.kurban.xue_hua_navite_share.provider.SharedFileEntry
import com.kurban.xue_hua_navite_share.provider.SharedFileRegistry
import java.io.File
import java.io.FileNotFoundException

/**
 * Self-contained [ContentProvider] that securely exposes explicitly registered local and cached
 * files as opaque token-based `content://` URIs with read permissions.
 */
class XueHuaShareFileProvider : ContentProvider() {

    override fun onCreate(): Boolean = true

    override fun query(
        uri: Uri,
        projection: Array<out String>?,
        selection: String?,
        selectionArgs: Array<out String>?,
        sortOrder: String?
    ): Cursor {
        val entry = resolveEntryForUri(uri)
        val columns = projection ?: arrayOf(OpenableColumns.DISPLAY_NAME, OpenableColumns.SIZE)
        val cols = ArrayList<String>(columns.size)
        val values = ArrayList<Any?>(columns.size)

        for (col in columns) {
            when (col) {
                OpenableColumns.DISPLAY_NAME -> {
                    cols.add(OpenableColumns.DISPLAY_NAME)
                    values.add(entry.displayName)
                }

                OpenableColumns.SIZE -> {
                    cols.add(OpenableColumns.SIZE)
                    values.add(entry.file.length())
                }
            }
        }

        val cursor = MatrixCursor(cols.toTypedArray(), 1)
        cursor.addRow(values.toArray())
        return cursor
    }

    override fun getType(uri: Uri): String {
        val entry = resolveEntryForUri(uri)
        if (!entry.mimeType.isNullOrBlank()) {
            return entry.mimeType
        }
        val extension = entry.file.extension.lowercase()
        if (extension.isNotEmpty()) {
            val mime = MimeTypeMap.getSingleton().getMimeTypeFromExtension(extension)
            if (!mime.isNullOrBlank()) {
                return mime
            }
        }
        return "application/octet-stream"
    }

    override fun openFile(uri: Uri, mode: String): ParcelFileDescriptor {
        val entry = resolveEntryForUri(uri)
        if (!entry.file.exists()) {
            throw FileNotFoundException("Shared file does not exist: ${entry.displayName}")
        }
        return ParcelFileDescriptor.open(entry.file, ParcelFileDescriptor.MODE_READ_ONLY)
    }

    override fun insert(uri: Uri, values: ContentValues?): Uri? {
        throw UnsupportedOperationException("XueHuaShareFileProvider is read-only.")
    }

    override fun delete(uri: Uri, selection: String?, selectionArgs: Array<out String>?): Int {
        throw UnsupportedOperationException("XueHuaShareFileProvider is read-only.")
    }

    override fun update(
        uri: Uri,
        values: ContentValues?,
        selection: String?,
        selectionArgs: Array<out String>?
    ): Int {
        throw UnsupportedOperationException("XueHuaShareFileProvider is read-only.")
    }

    private fun resolveEntryForUri(uri: Uri): SharedFileEntry {
        if (uri.getQueryParameter("path") != null) {
            throw SecurityException("Direct path query parameter is not permitted.")
        }
        val segments = uri.pathSegments
        if (segments == null || segments.size < 2 || segments[0] != SHARE_PATH_SEGMENT) {
            throw FileNotFoundException("Invalid share URI format: $uri")
        }
        val token = segments[1]
        return SharedFileRegistry.resolve(token)
            ?: throw FileNotFoundException("Unregistered or expired share token for URI: $uri")
    }

    companion object {
        private const val SHARE_PATH_SEGMENT = "share"

        /**
         * Registers [file] in [SharedFileRegistry] and builds a token-scoped `content://` [Uri].
         */
        fun getUriForFile(
            context: Context,
            file: File,
            displayName: String? = null,
            mimeType: String? = null
        ): Uri {
            val (token, entry) = SharedFileRegistry.register(
                file = file,
                displayName = displayName,
                mimeType = mimeType
            )
            val authority = "${context.packageName}.xue_hua_navite_share.fileprovider"
            return Uri.Builder()
                .scheme("content")
                .authority(authority)
                .appendPath(SHARE_PATH_SEGMENT)
                .appendPath(token)
                .appendPath(entry.displayName)
                .build()
        }
    }
}
