package com.rfx.ilauncher

import android.content.Context
import android.content.Intent
import android.content.pm.ActivityInfo
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Rect
import android.graphics.drawable.AdaptiveIconDrawable
import android.graphics.drawable.Drawable
import android.os.Build
import android.os.Trace
import java.io.ByteArrayOutputStream
import kotlin.math.min
import kotlin.math.roundToInt

/** Called serially on the launcher channel's background task queue. */
internal class LauncherCatalog(private val context: Context) {
    private val pm = context.packageManager
    private var activities: Map<String, ActivityInfo> = emptyMap()

    fun queryApps(): List<Map<String, Any?>> {
        Trace.beginSection("iLauncher.catalog")
        try {
            val launcherIntent = Intent(Intent.ACTION_MAIN).apply {
                addCategory(Intent.CATEGORY_LAUNCHER)
            }
            val nextActivities = linkedMapOf<String, ActivityInfo>()
            for (resolved in pm.queryIntentActivities(launcherIntent, 0)) {
                val activity = resolved.activityInfo ?: continue
                val packageName = activity.applicationInfo?.packageName ?: continue
                if (packageName != context.packageName) {
                    nextActivities.putIfAbsent(packageName, activity)
                }
            }

            val catalog = nextActivities.map { (packageName, activity) ->
                val info = activity.applicationInfo
                val pkg = try {
                    pm.getPackageInfo(packageName, 0)
                } catch (_: PackageManager.NameNotFoundException) {
                    null
                }
                val version = pkg?.let {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                        it.longVersionCode
                    } else {
                        @Suppress("DEPRECATION")
                        it.versionCode.toLong()
                    }
                }
                mapOf(
                    "name" to pm.getApplicationLabel(info).toString(),
                    "package_name" to packageName,
                    "version_name" to (pkg?.versionName ?: ""),
                    "version_code" to (version ?: 0L),
                    "installed_timestamp" to (pkg?.lastUpdateTime ?: 0L),
                    "is_system_app" to ((info.flags and ApplicationInfo.FLAG_SYSTEM) != 0),
                    "is_launchable_app" to true,
                    "category" to if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        info.category
                    } else {
                        null
                    },
                )
            }
            activities = nextActivities
            return catalog
        } finally {
            Trace.endSection()
        }
    }

    fun loadIcons(packages: List<String>, size: Int): Map<String, ByteArray> {
        Trace.beginSection("iLauncher.icons")
        try {
            val result = mutableMapOf<String, ByteArray>()
            for (packageName in packages.take(8)) {
                val activity = activities[packageName] ?: continue
                val drawable = loadOriginalIcon(activity) ?: continue
                val icon = renderIcon(drawable, size.coerceIn(64, 192)) ?: continue
                result[packageName] = icon
            }
            return result
        } finally {
            Trace.endSection()
        }
    }

    private fun loadOriginalIcon(activity: ActivityInfo): Drawable? {
        val info = activity.applicationInfo
        return try {
            // Some Android skins already mask the drawable returned by loadIcon().
            val original = runCatching {
                val resources = pm.getResourcesForApplication(info)
                resources.getDrawableForDensity(
                    activity.iconResource,
                    resources.displayMetrics.densityDpi,
                    null,
                )
            }.getOrNull()
            original ?: info.loadIcon(pm)
        } catch (_: Exception) {
            null
        }
    }

    private fun renderIcon(drawable: Drawable, size: Int): ByteArray? {
        val bitmap = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
        try {
            val canvas = Canvas(bitmap)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                drawable is AdaptiveIconDrawable
            ) {
                val inset = (size * AdaptiveIconDrawable.getExtraInsetFraction()).roundToInt()
                val bounds = Rect(-inset, -inset, size + inset, size + inset)
                for (layer in listOfNotNull(drawable.background, drawable.foreground)) {
                    layer.bounds = bounds
                    layer.draw(canvas)
                }
            } else {
                val width = drawable.intrinsicWidth.takeIf { it > 0 } ?: size
                val height = drawable.intrinsicHeight.takeIf { it > 0 } ?: size
                val scale = min(size.toFloat() / width, size.toFloat() / height)
                val fittedWidth = (width * scale).roundToInt().coerceAtLeast(1)
                val fittedHeight = (height * scale).roundToInt().coerceAtLeast(1)
                val left = (size - fittedWidth) / 2
                val top = (size - fittedHeight) / 2
                drawable.setBounds(left, top, left + fittedWidth, top + fittedHeight)
                drawable.draw(canvas)
            }
            return ByteArrayOutputStream().use { stream ->
                if (bitmap.compress(Bitmap.CompressFormat.PNG, 100, stream)) {
                    stream.toByteArray()
                } else {
                    null
                }
            }
        } catch (_: Exception) {
            return null
        } finally {
            bitmap.recycle()
        }
    }
}
