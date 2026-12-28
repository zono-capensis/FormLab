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
import java.util.concurrent.CopyOnWriteArrayList
import java.util.concurrent.atomic.AtomicInteger

/**
 * Native Android Wear Data Layer bridge for FormLab phone app.
 *
 * Degrades cleanly (returns false / empty) on devices without Google Play Services
 * or without a paired Wear OS watch so active workout sessions are never blocked.
 */
class WearSyncBridge(
    context: Context,
) : MethodChannel.MethodCallHandler, MessageClient.OnMessageReceivedListener {

    private val appContext: Context = context.applicationContext
    private var methodChannel: MethodChannel? = null
    private var listenerRegistered: Boolean = false

    companion object {
        private const val TAG = "FormLabWearBridge"
        const val CHANNEL_NAME = "com.zonocapensis.formlab/wear_sync"

        const val PATH_ACTIVE_WORKOUT = "/formlab/active_workout"
        const val PATH_WATCH_EVENT = "/formlab/watch_event"
        const val PATH_COMPLETED_SET = "/formlab/completed_set"

        private val mainHandler = Handler(Looper.getMainLooper())
        @Volatile
        private var activeChannel: MethodChannel? = null
        private val pendingWatchEvents = CopyOnWriteArrayList<Map<String, String>>()

        /**
         * Dispatches an incoming watch Data Layer message either directly to the live
         * Flutter engine or into a small in-memory queue until Dart attaches.
         */
        fun dispatchIncomingWatchMessage(path: String, payloadJson: String) {
            val event = mapOf(
                "path" to path,
                "payload" to payloadJson,
            )
            val channel = activeChannel
            if (channel != null) {
                mainHandler.post {
                    try {
                        channel.invokeMethod("onWatchMessage", event)
                    } catch (e: Exception) {
                        Log.w(TAG, "Failed forwarding watch message to Dart: ${e.message}")
                        enqueuePendingEvent(event)
                    }
                }
            } else {
                enqueuePendingEvent(event)
            }
        }

        private fun enqueuePendingEvent(event: Map<String, String>) {
            // Avoid unbounded memory growth if phone UI stays closed for long periods.
            if (pendingWatchEvents.size >= 32) {
                pendingWatchEvents.removeAt(0)
            }
            pendingWatchEvents.add(event)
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
                Log.w(TAG, "Error removing Wear MessageClient listener: ${e.message}")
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
            "isWatchConnected", "isWearConnected" -> handleIsWatchConnected(result)
            "sendActiveWorkout", "sendActiveSession" -> {
                val payload = call.argument<String>("payload")
                if (payload.isNullOrBlank()) {
                    result.success(false)
                    return
                }
                handleSendActiveWorkout(payload, result)
            }
            "getPendingWatchEvents" -> {
                val drained = ArrayList(pendingWatchEvents)
                pendingWatchEvents.clear()
                result.success(drained)
            }
            else -> result.notImplemented()
        }
    }

    override fun onMessageReceived(messageEvent: MessageEvent) {
        val path = messageEvent.path
        if (path != PATH_WATCH_EVENT && path != PATH_COMPLETED_SET) {
            return
        }
        val payload = String(messageEvent.data, StandardCharsets.UTF_8)
        dispatchIncomingWatchMessage(path, payload)
    }

    private fun isPlayServicesAvailable(): Boolean {
        return try {
            val status = GoogleApiAvailability
                .getInstance()
                .isGooglePlayServicesAvailable(appContext)
            status == ConnectionResult.SUCCESS
        } catch (e: Exception) {
            Log.w(TAG, "Google Play Services check failed: ${e.message}")
            false
        }
    }

    private fun handleIsWatchConnected(result: MethodChannel.Result) {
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
                    Log.w(TAG, "Wear NodeClient check failed (degrading cleanly): ${e.message}")
                    result.success(false)
                }
        } catch (e: Exception) {
            Log.w(TAG, "Wear NodeClient threw (degrading cleanly): ${e.message}")
            result.success(false)
        }
    }

    private fun handleSendActiveWorkout(payloadJson: String, result: MethodChannel.Result) {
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
                            .sendMessage(node.id, PATH_ACTIVE_WORKOUT, bytes)
                            .addOnSuccessListener {
                                succeeded.incrementAndGet()
                                if (remaining.decrementAndGet() == 0) {
                                    result.success(succeeded.get() > 0)
                                }
                            }
                            .addOnFailureListener { e ->
                                Log.w(TAG, "Failed sending workout to node ${node.id}: ${e.message}")
                                if (remaining.decrementAndGet() == 0) {
                                    result.success(succeeded.get() > 0)
                                }
                            }
                    }
                }
                .addOnFailureListener { e ->
                    Log.w(TAG, "Failed listing connected Wear nodes: ${e.message}")
                    result.success(false)
                }
        } catch (e: Exception) {
            Log.w(TAG, "Wear MessageClient send threw (degrading cleanly): ${e.message}")
            result.success(false)
        }
    }
}
