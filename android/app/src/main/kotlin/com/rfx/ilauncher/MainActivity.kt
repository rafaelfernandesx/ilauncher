package com.rfx.ilauncher

import android.app.role.RoleManager
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMethodCodec

class MainActivity : FlutterActivity() {
    private var launcherChannel: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        val messenger = flutterEngine.dartExecutor.binaryMessenger
        val catalog = LauncherCatalog(applicationContext)
        launcherChannel = MethodChannel(
            messenger,
            "com.rfx.ilauncher/native",
            StandardMethodCodec.INSTANCE,
            messenger.makeBackgroundTaskQueue(),
        ).also { channel ->
            channel.setMethodCallHandler { call, result ->
                if (call.method == "openHomeSettings") {
                    runOnUiThread { result.success(openHomeSettings()) }
                } else {
                    try {
                        when (call.method) {
                            "getLaunchableApps" -> result.success(catalog.queryApps())
                            "getAppIcons" -> {
                                val packages = call.argument<List<String>>("packages").orEmpty()
                                val size = call.argument<Int>("size") ?: 128
                                result.success(catalog.loadIcons(packages, size))
                            }
                            else -> result.notImplemented()
                        }
                    } catch (error: Exception) {
                        result.error("APP_QUERY_FAILED", error.message, null)
                    }
                }
            }
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        launcherChannel?.setMethodCallHandler(null)
        launcherChannel = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun popSystemNavigator(): Boolean = isDefaultHome()

    private fun isDefaultHome(): Boolean {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val roleManager = getSystemService(Context.ROLE_SERVICE) as? RoleManager
            if (roleManager != null &&
                roleManager.isRoleAvailable(RoleManager.ROLE_HOME) &&
                roleManager.isRoleHeld(RoleManager.ROLE_HOME)
            ) {
                return true
            }
        }

        val homeIntent = Intent(Intent.ACTION_MAIN).apply {
            addCategory(Intent.CATEGORY_HOME)
        }
        val resolved = packageManager.resolveActivity(
            homeIntent,
            PackageManager.MATCH_DEFAULT_ONLY,
        )
        return resolved?.activityInfo?.packageName == packageName
    }

    private fun openHomeSettings(): Boolean {
        return try {
            startActivity(Intent(Settings.ACTION_HOME_SETTINGS))
            true
        } catch (_: ActivityNotFoundException) {
            false
        } catch (_: SecurityException) {
            false
        }
    }
}
