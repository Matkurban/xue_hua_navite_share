package com.kurban.xue_hua_navite_share

import android.app.Activity
import android.content.Context
import android.content.Intent
import com.kurban.xue_hua_navite_share.handler.CapabilitiesHandler
import com.kurban.xue_hua_navite_share.handler.ClipboardShareHandler
import com.kurban.xue_hua_navite_share.handler.DirectIntentShareHandler
import com.kurban.xue_hua_navite_share.handler.SystemSheetShareHandler
import com.kurban.xue_hua_navite_share.model.SharePayload
import com.kurban.xue_hua_navite_share.model.ShareResultPayload
import com.kurban.xue_hua_navite_share.util.ShareTempFileStore
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result
import io.flutter.plugin.common.PluginRegistry

/**
 * Android entrypoint for `xue_hua_navite_share`.
 *
 * Delegates platform channel operations to single-responsibility handlers and manages
 * Flutter engine / Activity lifecycle safely.
 */
class XueHuaNaviteSharePlugin :
    FlutterPlugin,
    MethodCallHandler,
    ActivityAware,
    PluginRegistry.ActivityResultListener {

    private var channel: MethodChannel? = null
    private var applicationContext: Context? = null
    private var activity: Activity? = null
    private var activityBinding: ActivityPluginBinding? = null

    private val capabilitiesHandler = CapabilitiesHandler()
    private val clipboardShareHandler = ClipboardShareHandler()
    private val directIntentShareHandler = DirectIntentShareHandler()
    private val systemSheetShareHandler = SystemSheetShareHandler()

    override fun onAttachedToEngine(flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
        applicationContext = flutterPluginBinding.applicationContext
        val methodChannel = MethodChannel(flutterPluginBinding.binaryMessenger, CHANNEL_NAME)
        methodChannel.setMethodCallHandler(this)
        channel = methodChannel
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        systemSheetShareHandler.dispose()
        channel?.setMethodCallHandler(null)
        channel = null
        applicationContext = null
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activity = binding.activity
        activityBinding = binding
        binding.addActivityResultListener(this)
    }

    override fun onDetachedFromActivityForConfigChanges() {
        activityBinding?.removeActivityResultListener(this)
        activityBinding = null
        activity = null
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        activity = binding.activity
        activityBinding = binding
        binding.addActivityResultListener(this)
    }

    override fun onDetachedFromActivity() {
        activityBinding?.removeActivityResultListener(this)
        activityBinding = null
        activity = null
    }

    override fun onMethodCall(call: MethodCall, result: Result) {
        when (call.method) {
            "share" -> handleShare(call, result)
            "canShare" -> handleCanShare(call, result)
            "getCapabilities" -> capabilitiesHandler.handle(result)
            "cleanupTempFiles" -> handleCleanupTempFiles(result)
            else -> result.notImplemented()
        }
    }

    private fun handleCanShare(call: MethodCall, result: Result) {
        val args = call.arguments as? Map<*, *>
        if (args == null) {
            result.success(false)
            return
        }
        val items = args["items"] as? List<*>
        result.success(!items.isNullOrEmpty())
    }

    private fun handleCleanupTempFiles(result: Result) {
        val ctx = applicationContext ?: activity
        if (ctx == null) {
            result.success(0)
            return
        }
        result.success(ShareTempFileStore.cleanup(ctx))
    }

    private fun handleShare(call: MethodCall, result: Result) {
        val args = call.arguments as? Map<*, *>
        if (args == null) {
            result.success(ShareResultPayload.error("Share arguments cannot be null."))
            return
        }

        val appCtx = applicationContext ?: activity?.applicationContext
        val launchCtx = activity ?: appCtx
        if (appCtx == null || launchCtx == null) {
            result.success(ShareResultPayload.unavailable("Android context is not attached."))
            return
        }

        val payload = SharePayload.fromArguments(appCtx, args)
        when (payload.targetService) {
            "systemClipboard" -> clipboardShareHandler.handle(
                context = appCtx,
                payload = payload,
                result = result,
                isFallback = false
            )

            "mail" -> directIntentShareHandler.handleMail(
                context = launchCtx,
                payload = payload,
                result = result
            )

            "messages" -> directIntentShareHandler.handleMessages(
                context = launchCtx,
                payload = payload,
                result = result
            )

            "fileExplorer" -> directIntentShareHandler.handleFileExplorer(
                context = launchCtx,
                payload = payload,
                result = result
            )

            else -> systemSheetShareHandler.handle(
                applicationContext = appCtx,
                activity = activity,
                payload = payload,
                result = result
            )
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        return systemSheetShareHandler.onActivityResult(requestCode, resultCode)
    }

    companion object {
        private const val CHANNEL_NAME = "xue_hua_navite_share"
    }
}
