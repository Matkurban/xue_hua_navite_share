package com.kurban.xue_hua_navite_share.util

import android.content.Context
import com.kurban.xue_hua_navite_share.provider.SharedFileRegistry
import java.io.File
import java.io.FileOutputStream
import java.util.UUID

/**
 * Manages temporary materialized files for in-memory binary share items on Android.
 */
object ShareTempFileStore {
    private const val TEMP_DIR_NAME = "xue_hua_share_temp"

    fun writeTempFile(context: Context, bytes: ByteArray, fileName: String): File {
        val tempDir = File(context.cacheDir, TEMP_DIR_NAME)
        if (!tempDir.exists()) {
            tempDir.mkdirs()
        }
        val sanitizedName = fileName.replace(Regex("[^a-zA-Z0-9._-]"), "_")
        val uniquePrefix = "${System.currentTimeMillis()}_${UUID.randomUUID().toString().take(8)}"
        val outFile = File(tempDir, "${uniquePrefix}_$sanitizedName")
        FileOutputStream(outFile).use { fos ->
            fos.write(bytes)
            fos.flush()
        }
        return outFile
    }

    fun cleanup(context: Context): Int {
        val tempDir = File(context.cacheDir, TEMP_DIR_NAME)
        if (!tempDir.exists()) {
            SharedFileRegistry.pruneMissing()
            return 0
        }
        var deletedCount = 0
        tempDir.listFiles()?.forEach { file ->
            if (file.delete()) {
                deletedCount++
            }
        }
        SharedFileRegistry.pruneMissing()
        return deletedCount
    }
}
