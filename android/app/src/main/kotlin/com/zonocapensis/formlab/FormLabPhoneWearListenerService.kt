package com.zonocapensis.formlab

import android.util.Log
import com.google.android.gms.wearable.MessageEvent
import com.google.android.gms.wearable.WearableListenerService
import java.nio.charset.StandardCharsets

/**
 * Background Wear OS Data Layer listener service on the phone.
 *
 * Captures incoming watch workout actions (`+1 set`, `next exercise`, `finish session`)
 * even while MainActivity is backgrounded, forwarding or buffering them in [WearSyncBridge].
 */
class FormLabPhoneWearListenerService : WearableListenerService() {
    override fun onMessageReceived(messageEvent: MessageEvent) {
        val path = messageEvent.path
        if (path != WearSyncBridge.PATH_WATCH_EVENT &&
            path != WearSyncBridge.PATH_COMPLETED_SET
        ) {
            super.onMessageReceived(messageEvent)
            return
        }
        try {
            val payload = String(messageEvent.data, StandardCharsets.UTF_8)
            WearSyncBridge.dispatchIncomingWatchMessage(path, payload)
        } catch (e: Exception) {
            Log.w("FormLabWearService", "Failed decoding incoming watch payload: ${e.message}")
        }
    }
}
