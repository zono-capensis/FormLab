package com.zonocapensis.formlab

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    private var wearSyncBridge: WatchWearSyncBridge? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        wearSyncBridge?.detach()
        wearSyncBridge = WatchWearSyncBridge(this).also { bridge ->
            bridge.attach(flutterEngine.dartExecutor.binaryMessenger)
        }
    }

    override fun onDestroy() {
        wearSyncBridge?.detach()
        wearSyncBridge = null
        super.onDestroy()
    }
}
