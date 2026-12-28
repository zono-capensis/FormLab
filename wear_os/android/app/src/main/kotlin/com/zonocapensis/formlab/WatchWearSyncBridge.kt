package com.zonocapensis.formlab

import android.content.Context
import android.os.Handler
import android.os.Looper
import android.util.Log
import com.google.android.gms.common.ConnectionResult
import com.google.android.gms.common.GoogleApiAvailability
import com.google.android.gms.wearable.MessageClient
import com.google.android.gms.wearable.MessageEvent
import com.google.android.gms.wearable.Wearable
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.nio.charset.StandardCharsets
import java.util.concurrent.atomic.AtomicInteger

/**
 * Native Wear OS Data Layer bridge for the watch companion app.
 *
 * Receives active workout sessions from the FormLab phone app (`/formlab/active_workout`)
 * and forwards watch actions (`+1 set`, `next exercise`, `finish session`) back to the phone.
 */
class WatchWearSyncBridge(
    context: Context,
) : MethodChannel.MethodCallHandler, MessageClient.OnMessageReceivedListener {

    private val appContext: Context = context.applicationContext
    private var methodChannel: MethodChannel? = null
    private var listenerRegistered: Boolean = false

    companion object {
        private const val TAG = "FormLabWatchBridge"
        const val CHANNEL_NAME = "com.zonocapensis.formlab/wear_sync"

        const val PATH_ACTIVE_WORKOUT = "/formlab/active_workout"
        const val PATH_WATCH_EVENT = "/formlab/watch_event"
        const val PATH_COMPLETED_SET = "/formlab/completed_set"

        private val mainHandler = Handler(Looper.getMainLooper())
        @Volatile
        private var activeChannel: MethodChannel? = null
        @Volatile
        private var latestWorkoutPayload: String? = null

        fun dispatchIncomingWorkout(payloadJson: String) {
            latestWorkoutPayload = payloadJson
            val channel = activeChannel ?: return
            mainHandler.post {
                try {
                    channel.invokeMethod("onActiveWorkoutReceived", payloadJson)
                } catch (e: Exception) {
                    Log.w(TAG, "Failed delivering workout payload to watch UI: ${e.message}")
                }
            }
        }
    }

    fun attach(messenger: BinaryMessenger) {
        val channel = MethodChannel(messenger, CHANNEL_NAME)
        channel.setMethodCallHandler(this)
        methodChannel = channel
        activeChannel = channel

        if (isPlayServicesAvailable()) {
            try {
                Wearable.getMessageClient(appContext).addListener(this)
                listenerRegistered = true
            } catch (e: Exception) {
                Log.w(TAG, "Wear MessageClient listener unavailable: ${e.message}")
                listenerRegistered = false
            }
        }
    }

    fun detach() {
        if (listenerRegistered) {
            try {
                Wearable.getMessageClient(appContext).removeListener(this)
            } catch (e: Exception) {
                Log.w(TAG, "Error removing watch MessageClient listener: ${e.message}")
            }
            listenerRegistered = false
        }
        methodChannel?.setMethodCallHandler(null)
        if (activeChannel === methodChannel) {
            activeChannel = null
        }
        methodChannel = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "isPhoneConnected", "isWatchConnected", "isWearConnected" -> {
                handleIsPhoneConnected(result)
            }
            "getPendingWorkoutPayload" -> {
                result.success(latestWorkoutPayload)
            }
            "syncFromWatch", "sendWatchEvent" -> {
                val payload = call.argument<String>("payload")
                val path = call.argument<String>("path") ?: PATH_WATCH_EVENT
                if (payload.isNullOrBlank()) {
                    result.success(false)
                    return
                }
                handleSendToPhone(path, payload, result)
            }
            else -> result.notImplemented()
        }
    }

    override fun onMessageReceived(messageEvent: MessageEvent) {
        if (messageEvent.path != PATH_ACTIVE_WORKOUT) {
            return
        }
        val payload = String(messageEvent.data, StandardCharsets.UTF_8)
        dispatchIncomingWorkout(payload)
    }

    private fun isPlayServicesAvailable(): Boolean {
        return try {
            val status = GoogleApiAvailability
                .getInstance()
                .isGooglePlayServicesAvailable(appContext)
            status == ConnectionResult.SUCCESS
        } catch (e: Exception) {
            Log.w(TAG, "Play Services check failed on watch: ${e.message}")
            false
        }
    }

    private fun handleIsPhoneConnected(result: MethodChannel.Result) {
        if (!isPlayServicesAvailable()) {
            result.success(false)
            return
        }
        try {
            Wearable.getNodeClient(appContext)
                .connectedNodes
                .addOnSuccessListener { nodes ->
                    result.success(!nodes.isNullOrEmpty())
                }
                .addOnFailureListener { e ->
                    Log.w(TAG, "Connected phone check failed: ${e.message}")
                    result.success(false)
                }
        } catch (e: Exception) {
            Log.w(TAG, "NodeClient threw on watch: ${e.message}")
            result.success(false)
        }
    }

    private fun handleSendToPhone(
        path: String,
        payloadJson: String,
        result: MethodChannel.Result,
    ) {
        if (!isPlayServicesAvailable()) {
            result.success(false)
            return
        }
        try {
            val bytes = payloadJson.toByteArray(StandardCharsets.UTF_8)
            val nodeClient = Wearable.getNodeClient(appContext)
            val messageClient = Wearable.getMessageClient(appContext)

            nodeClient.connectedNodes
                .addOnSuccessListener { nodes ->
                    if (nodes.isNullOrEmpty()) {
                        result.success(false)
                        return@addOnSuccessListener
                    }

                    val remaining = AtomicInteger(nodes.size)
                    val succeeded = AtomicInteger(0)
                    for (node in nodes) {
                        messageClient
                            .sendMessage(node.id, path, bytes)
                            .addOnSuccessListener {
                                succeeded.incrementAndGet()
                                if (remaining.decrementAndGet() == 0) {
                                    result.success(succeeded.get() > 0)
                                }
                            }
                            .addOnFailureListener { e ->
                                Log.w(TAG, "Failed sending watch event to ${node.id}: ${e.message}")
                                if (remaining.decrementAndGet() == 0) {
                                    result.success(succeeded.get() > 0)
                                }
                            }
                    }
                }
                .addOnFailureListener { e ->
                    Log.w(TAG, "Failed listing connected phone nodes: ${e.message}")
                    result.success(false)
                }
        } catch (e: Exception) {
            Log.w(TAG, "MessageClient threw on watch: ${e.message}")
            result.success(false)
        }
    }
}
