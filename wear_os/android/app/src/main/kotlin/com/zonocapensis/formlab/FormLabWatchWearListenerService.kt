package com.zonocapensis.formlab

import android.util.Log
import com.google.android.gms.wearable.MessageEvent
import com.google.android.gms.wearable.WearableListenerService
import java.nio.charset.StandardCharsets

/**
 * Background Wear OS listener service on the watch.
 *
 * Receives active workout sessions pushed from the FormLab phone app
 * (`/formlab/active_workout`) and updates [WatchWearSyncBridge].
 */
class FormLabWatchWearListenerService : WearableListenerService() {
    override fun onMessageReceived(messageEvent: MessageEvent) {
        if (messageEvent.path != WatchWearSyncBridge.PATH_ACTIVE_WORKOUT) {
            super.onMessageReceived(messageEvent)
            return
        }
        try {
            val payload = String(messageEvent.data, StandardCharsets.UTF_8)
            WatchWearSyncBridge.dispatchIncomingWorkout(payload)
        } catch (e: Exception) {
            Log.w("FormLabWatchService", "Failed decoding workout payload: ${e.message}")
        }
    }
}
