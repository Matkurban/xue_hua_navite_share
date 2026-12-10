package com.kurban.xue_hua_navite_share.receiver

import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import java.util.concurrent.atomic.AtomicReference

/**
 * Explicit [BroadcastReceiver] declared in `AndroidManifest.xml` (`android:exported="false"`)
 * to receive `Intent.EXTRA_CHOSEN_COMPONENT` callbacks from `Intent.createChooser` safely on
 * Android 14+ (API 34+) without leaking dynamic receivers.
 */
class ChooserTargetReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context?, intent: Intent?) {
        if (intent == null) {
            return
        }
        val component: ComponentName? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            intent.getParcelableExtra(Intent.EXTRA_CHOSEN_COMPONENT, ComponentName::class.java)
        } else {
            @Suppress("DEPRECATION")
            intent.getParcelableExtra(Intent.EXTRA_CHOSEN_COMPONENT)
        }
        if (component != null) {
            onComponentChosen.get()?.invoke(component.flattenToString())
        }
    }

    companion object {
        private val onComponentChosen = AtomicReference<((String) -> Unit)?>(null)

        fun setCallback(callback: ((String) -> Unit)?) {
            onComponentChosen.set(callback)
        }

        fun clearCallback() {
            onComponentChosen.set(null)
        }
    }
}
