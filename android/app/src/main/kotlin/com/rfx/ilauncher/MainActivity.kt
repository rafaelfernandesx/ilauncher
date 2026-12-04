package com.rfx.ilauncher

import android.app.role.RoleManager
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Rect
import android.graphics.drawable.AdaptiveIconDrawable
import android.graphics.drawable.Drawable
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import kotlin.concurrent.thread
import kotlin.math.min
import kotlin.math.roundToInt

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, NATIVE_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    METHOD_GET_LAUNCHABLE_APPS -> {
                        thread(isDaemon = true) {
                            val outcome = runCatching { queryLaunchableApps() }
                            runOnUiThread {
                                outcome.fold(
                                    onSuccess = { result.success(it) },
                                    onFailure = {
                                        result.error(
                                            "APP_QUERY_FAILED",
                                            it.message ?: "Unable to query launchable apps",
                                            null,
                                        )
                                    },
                                )
                            }
                        }
                    }

                    METHOD_OPEN_HOME_SETTINGS -> result.success(openHomeSettings())

                    else -> result.notImplemented()
                }
            }
    }

    /**
     * Only consume Back when iLauncher is the actual default home app. When
     * the activity was opened manually (or from another app), Android's normal
     * behavior must remain so the user can return to the previous app.
     */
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

    private fun queryLaunchableApps(): List<Map<String, Any?>> {
        val pm = packageManager
        val launcherIntent = Intent(Intent.ACTION_MAIN).apply {
            addCategory(Intent.CATEGORY_LAUNCHER)
        }

        // The manifest's <queries> element makes this return every launcher
        // app, including launchable system apps, without QUERY_ALL_PACKAGES.
        val resolved = pm.queryIntentActivities(launcherIntent, 0)
        val apps = ArrayList<Map<String, Any?>>(resolved.size)
        val seenPackages = HashSet<String>(resolved.size)

        for (resolveInfo in resolved) {
            val activityInfo = resolveInfo.activityInfo ?: continue
            val applicationInfo = activityInfo.applicationInfo ?: continue
            val packageName = applicationInfo.packageName

            if (packageName == this.packageName || !seenPackages.add(packageName)) {
                continue
            }

            val packageInfo = try {
                pm.getPackageInfo(packageName, 0)
            } catch (_: PackageManager.NameNotFoundException) {
                null
            }

            val versionCode = packageInfo?.let {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                    it.longVersionCode
                } else {
                    @Suppress("DEPRECATION")
                    it.versionCode.toLong()
                }
            } ?: 0L

            val icon = try {
                // Some Android skins return a themed, already masked icon from loadIcon().
                // Start with the launcher activity's own resource so we can apply our shape.
                val original = runCatching {
                    val resources = pm.getResourcesForApplication(applicationInfo)
                    val iconId = activityInfo.iconResource
                    resources.getDrawableForDensity(iconId, resources.displayMetrics.densityDpi, null)
                }.getOrNull()
                renderIcon(original ?: applicationInfo.loadIcon(pm))
            } catch (_: Exception) {
                null
            }

            val app = HashMap<String, Any?>()
            app["name"] = pm.getApplicationLabel(applicationInfo).toString()
            app["icon"] = icon
            app["package_name"] = packageName
            app["version_name"] = packageInfo?.versionName ?: ""
            app["version_code"] = versionCode
            app["platform_type"] = "native_or_others"
            app["installed_timestamp"] = packageInfo?.lastUpdateTime ?: 0L
            app["is_system_app"] =
                (applicationInfo.flags and ApplicationInfo.FLAG_SYSTEM) != 0
            app["is_launchable_app"] = true
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                applicationInfo.category != ApplicationInfo.CATEGORY_UNDEFINED
            ) {
                app["category"] = applicationInfo.category
            }
            apps.add(app)
        }

        return apps
    }

    /**
     * Renders background + foreground of an adaptive icon without the Android
     * mask. Flutter clips the result to its own rounded shape. The layer
     * bounds include [AdaptiveIconDrawable.getExtraInsetFraction] so the drawable
     * is not stretched past its designed edge.
     */
    private fun renderIcon(drawable: Drawable): ByteArray? {
        val size = ICON_SIZE_PX
        val bitmap = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
            drawable is AdaptiveIconDrawable
        ) {
            val inset = (size * AdaptiveIconDrawable.getExtraInsetFraction()).roundToInt()
            val layerBounds = Rect(-inset, -inset, size + inset, size + inset)
            val background = drawable.background
            val foreground = drawable.foreground

            if (background != null || foreground != null) {
                background?.let {
                    it.bounds = layerBounds
                    it.draw(canvas)
                }
                foreground?.let {
                    it.bounds = layerBounds
                    it.draw(canvas)
                }
            } else {
                drawLegacyIcon(drawable, canvas, size)
            }
        } else {
            drawLegacyIcon(drawable, canvas, size)
        }

        return ByteArrayOutputStream().use { stream ->
            bitmap.compress(Bitmap.CompressFormat.PNG, 100, stream)
            stream.toByteArray()
        }
    }

    /** Keeps legacy icons at their aspect ratio, centered in a transparent square. */
    private fun drawLegacyIcon(drawable: Drawable, canvas: Canvas, size: Int) {
        val intrinsicWidth = drawable.intrinsicWidth.takeIf { it > 0 } ?: size
        val intrinsicHeight = drawable.intrinsicHeight.takeIf { it > 0 } ?: size
        val scale = min(
            size.toFloat() / intrinsicWidth,
            size.toFloat() / intrinsicHeight,
        )
        val width = (intrinsicWidth * scale).roundToInt().coerceAtLeast(1)
        val height = (intrinsicHeight * scale).roundToInt().coerceAtLeast(1)
        val left = (size - width) / 2
        val top = (size - height) / 2

        drawable.setBounds(left, top, left + width, top + height)
        drawable.draw(canvas)
    }

    private companion object {
        const val NATIVE_CHANNEL = "com.rfx.ilauncher/native"
        const val METHOD_GET_LAUNCHABLE_APPS = "getLaunchableApps"
        const val METHOD_OPEN_HOME_SETTINGS = "openHomeSettings"
        const val ICON_SIZE_PX = 128
    }
}
