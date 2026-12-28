package com.zonocapensis.formlab

import android.content.Intent
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    companion object {
        private const val DEEP_LINK_CHANNEL = "com.zonocapensis.formlab/deep_links"
    }

    private var deepLinkChannel: MethodChannel? = null
    private var wearSyncBridge: WearSyncBridge? = null
    private var initialDeepLink: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        initialDeepLink = extractDeepLink(intent)

        deepLinkChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            DEEP_LINK_CHANNEL,
        ).also { channel ->
            channel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "getInitialLink" -> {
                        result.success(initialDeepLink)
                        initialDeepLink = null
                    }
                    else -> result.notImplemented()
                }
            }
        }

        wearSyncBridge?.detach()
        wearSyncBridge = WearSyncBridge(this).also { bridge ->
            bridge.attach(flutterEngine.dartExecutor.binaryMessenger)
        }
    }

    override fun onDestroy() {
        wearSyncBridge?.detach()
        wearSyncBridge = null
        super.onDestroy()
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val incoming = extractDeepLink(intent)
        if (incoming != null) {
            deepLinkChannel?.invokeMethod("onLink", incoming)
        }
    }

    private fun extractDeepLink(intent: Intent?): String? {
        if (intent?.action != Intent.ACTION_VIEW) {
            return null
        }
        val uri = intent.data ?: return null
        return if (uri.scheme.equals("formlab", ignoreCase = true)) {
            uri.toString()
        } else {
            null
        }
    }
}
