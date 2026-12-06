package com.nestin.app

import android.Manifest
import android.app.Activity
import android.app.AlarmManager
import android.app.AppOpsManager
import android.app.NotificationManager
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import org.json.JSONArray
import org.json.JSONObject
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.os.Process
import android.provider.Settings
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.Calendar
import kotlin.math.roundToInt

/**
 * Shared native Android MethodChannel handler for Roo Digital Discipline, Scout Phone Modes,
 * System Settings Safe State Restoration, and Centralized Permission Center.
 * Reports missing permissions or OS refusals honestly without faking success.
 */
class DeviceControlPlugin(
    private val activity: Activity,
    private val channel: MethodChannel
) : MethodChannel.MethodCallHandler {

    companion object {
        const val CHANNEL_NAME = "com.nestin.app/device_control"

        fun register(activity: Activity, flutterEngine: FlutterEngine): DeviceControlPlugin {
            val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_NAME)
            val plugin = DeviceControlPlugin(activity, channel)
            channel.setMethodCallHandler(plugin)
            plugin.syncBackgroundWatcher()
            return plugin
        }
    }

    private val context: Context
        get() = activity.applicationContext

    private val watcherHandler = Handler(Looper.getMainLooper())
    private var watcherRunning = false
    private val watcherRunnable = object : Runnable {
        override fun run() {
            if (!watcherRunning) return
            try {
                val pm = context.getSystemService(Context.POWER_SERVICE) as? PowerManager
                val isInteractive = pm?.isInteractive ?: true
                if (isInteractive && hasUsageStatsAccess()) {
                    val fgPkg = queryCurrentForegroundApp(excludeHostPackage = true)
                    if (!fgPkg.isNullOrBlank()) {
                        NestinAppShieldService.interceptPackageIfNeeded(
                            context,
                            fgPkg,
                            fromAccessibility = false
                        )
                    }
                }
            } catch (_: Exception) {}
            if (watcherRunning) {
                watcherHandler.postDelayed(this, 1100L)
            }
        }
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "inspectCapabilities" -> result.success(buildCapabilitiesMap())
            "readSystemState" -> result.success(buildSystemStateMap())
            "getAppUsageToday" -> {
                @Suppress("UNCHECKED_CAST")
                val packages = call.argument<List<String>>("packages") ?: emptyList()
                val resetHour = (call.argument<Int>("resetHour") ?: 0).coerceIn(0, 23)
                val resetMinute = (call.argument<Int>("resetMinute") ?: 0).coerceIn(0, 59)
                result.success(queryAppUsageToday(packages, resetHour, resetMinute))
            }
            "getInstalledApps" -> {
                val includeSystem = call.argument<Boolean>("includeSystemApps") ?: false
                result.success(queryInstalledApps(includeSystem))
            }
            "syncRestrictionPolicy" -> {
                @Suppress("UNCHECKED_CAST")
                val policies = call.argument<List<Map<String, Any?>>>("policies") ?: emptyList()
                val focusExpiresAtMs = (call.argument<Number>("focusExpiresAtMs")?.toLong()) ?: 0L
                result.success(syncRestrictionPolicy(policies, focusExpiresAtMs))
            }
            "syncUsageLimitRules" -> {
                @Suppress("UNCHECKED_CAST")
                val rules = call.argument<List<Map<String, Any?>>>("rules") ?: emptyList()
                result.success(syncUsageLimitRules(rules))
            }
            "syncMindfulAppPauseConfig" -> {
                @Suppress("UNCHECKED_CAST")
                val configMap = call.arguments as? Map<String, Any?> ?: emptyMap()
                result.success(syncMindfulAppPauseConfig(configMap))
            }
            "consumeMindfulPauseNativeEvents" -> {
                result.success(consumeMindfulPauseNativeEvents())
            }
            "getCurrentForegroundApp" -> {
                result.success(queryCurrentForegroundApp(excludeHostPackage = true))
            }
            "requestFamilyControlsAuthorization" -> {
                result.success(false)
            }
            "setDndEnabled" -> {
                val enable = call.argument<Boolean>("enable") ?: false
                result.success(setDndFilter(if (enable) NotificationManager.INTERRUPTION_FILTER_PRIORITY else NotificationManager.INTERRUPTION_FILTER_ALL))
            }
            "restoreDndFilter" -> {
                val filter = call.argument<Int>("filter") ?: NotificationManager.INTERRUPTION_FILTER_ALL
                result.success(setDndFilter(filter))
            }
            "setScreenBrightness" -> {
                val percent = call.argument<Int>("percent") ?: 50
                val clamped = percent.coerceIn(1, 100)
                val raw = ((clamped / 100.0) * 255.0).roundToInt().coerceIn(1, 255)
                result.success(writeBrightnessRaw(raw, "$clamped%"))
            }
            "restoreBrightness" -> {
                val raw = (call.argument<Int>("brightnessRaw") ?: 128).coerceIn(1, 255)
                result.success(writeBrightnessRaw(raw, "raw:$raw"))
            }
            "setScreenTimeoutSeconds" -> {
                val seconds = (call.argument<Int>("seconds") ?: 30).coerceIn(15, 1800)
                result.success(writeScreenTimeoutMs(seconds * 1000))
            }
            "restoreScreenTimeoutMs" -> {
                val timeoutMs = (call.argument<Int>("timeoutMs") ?: 30000).coerceIn(15000, 1800000)
                result.success(writeScreenTimeoutMs(timeoutMs))
            }
            "openPermissionSettings" -> {
                val kind = call.argument<String>("permission") ?: ""
                result.success(openSettingsForPermission(kind))
            }
            "openSystemModesOrWellbeing" -> {
                result.success(openSystemModesOrWellbeing())
            }
            else -> result.notImplemented()
        }
    }

    private fun hasUsageStatsAccess(): Boolean {
        val appOps = context.getSystemService(Context.APP_OPS_SERVICE) as? AppOpsManager ?: return false
        val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            appOps.unsafeCheckOpNoThrow(AppOpsManager.OPSTR_GET_USAGE_STATS, Process.myUid(), context.packageName)
        } else {
            @Suppress("DEPRECATION")
            appOps.checkOpNoThrow(AppOpsManager.OPSTR_GET_USAGE_STATS, Process.myUid(), context.packageName)
        }
        return mode == AppOpsManager.MODE_ALLOWED
    }

    private fun hasDndAccess(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return false
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return false
        return nm.isNotificationPolicyAccessGranted
    }

    private fun canWriteSettings(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            Settings.System.canWrite(context)
        } else {
            true
        }
    }

    private fun hasOverlayPermission(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            Settings.canDrawOverlays(context)
        } else {
            true
        }
    }

    private fun hasExactAlarmPermission(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return true
        val am = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return false
        return am.canScheduleExactAlarms()
    }

    private fun canUseFullScreenIntent(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.UPSIDE_DOWN_CAKE) return true
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return true
        return nm.canUseFullScreenIntent()
    }

    private fun hasNotificationsPermission(): Boolean {
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return false
        val enabledInSystem = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            nm.areNotificationsEnabled()
        } else {
            true
        }
        val runtimeGranted = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED
        } else {
            true
        }
        return enabledInSystem && runtimeGranted
    }

    private fun isBatteryOptimizationExempt(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return true
        val pm = context.getSystemService(Context.POWER_SERVICE) as? PowerManager ?: return false
        return pm.isIgnoringBatteryOptimizations(context.packageName)
    }

    private fun hasAccessibilityServiceEnabled(): Boolean {
        return try {
            val enabled = Settings.Secure.getInt(context.contentResolver, Settings.Secure.ACCESSIBILITY_ENABLED, 0)
            if (enabled != 1) return false
            val services = Settings.Secure.getString(context.contentResolver, Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES) ?: ""
            services.contains(context.packageName)
        } catch (_: Exception) {
            false
        }
    }

    private fun hasLocationPermission(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return true
        return context.checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) == PackageManager.PERMISSION_GRANTED ||
            context.checkSelfPermission(Manifest.permission.ACCESS_COARSE_LOCATION) == PackageManager.PERMISSION_GRANTED
    }

    private fun hasBackgroundLocationPermission(): Boolean {
        if (!hasLocationPermission()) return false
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            context.checkSelfPermission(Manifest.permission.ACCESS_BACKGROUND_LOCATION) == PackageManager.PERMISSION_GRANTED
        } else {
            true
        }
    }

    private fun currentDndFilter(): Int {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return 1
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return 1
        return nm.currentInterruptionFilter
    }

    private fun currentBrightnessRaw(): Int {
        return try {
            Settings.System.getInt(context.contentResolver, Settings.System.SCREEN_BRIGHTNESS, 128)
        } catch (_: Exception) {
            128
        }
    }

    private fun currentScreenTimeoutMs(): Int {
        return try {
            Settings.System.getInt(context.contentResolver, Settings.System.SCREEN_OFF_TIMEOUT, 30000)
        } catch (_: Exception) {
            30000
        }
    }

    private fun buildSystemStateMap(): Map<String, Any> {
        return mapOf(
            "dndFilter" to currentDndFilter(),
            "brightnessRaw" to currentBrightnessRaw(),
            "screenTimeoutMs" to currentScreenTimeoutMs(),
            "hasUsageStats" to hasUsageStatsAccess(),
            "hasDndAccess" to hasDndAccess(),
            "canWriteSettings" to canWriteSettings(),
            "hasOverlayPermission" to hasOverlayPermission(),
            "hasAccessibilityService" to hasAccessibilityServiceEnabled(),
            "hasExactAlarm" to hasExactAlarmPermission(),
            "canUseFullScreenIntent" to canUseFullScreenIntent(),
            "hasNotifications" to hasNotificationsPermission(),
            "isBatteryOptimizationExempt" to isBatteryOptimizationExempt(),
            "hasFamilyControlsEntitlement" to false
        )
    }

    private fun buildCapabilitiesMap(): Map<String, Any> {
        return buildSystemStateMap() + mapOf(
            "platform" to "android",
            "manufacturer" to (Build.MANUFACTURER ?: "unknown"),
            "brand" to (Build.BRAND ?: "unknown"),
            "model" to (Build.MODEL ?: "unknown"),
            "osVersion" to (Build.VERSION.RELEASE ?: "unknown"),
            "sdkInt" to Build.VERSION.SDK_INT,
            "hasLocation" to hasLocationPermission(),
            "hasBackgroundLocation" to hasBackgroundLocationPermission()
        )
    }

    private fun consumeBypassedPackages(): List<String> {
        val bypassPrefs = context.getSharedPreferences(NestinAppShieldService.PREFS_NAME, Context.MODE_PRIVATE)
        val bypassedPackages = mutableListOf<String>()
        bypassPrefs.all.forEach { (key, _) ->
            if (key.startsWith("bypassed_at_")) {
                val pkg = key.removePrefix("bypassed_at_")
                bypassedPackages.add(pkg)
            }
        }
        if (bypassedPackages.isNotEmpty()) {
            val editor = bypassPrefs.edit()
            bypassedPackages.forEach { editor.remove("bypassed_at_$it") }
            editor.apply()
        }
        return bypassedPackages
    }

    private fun queryAppUsageToday(
        targetPackages: List<String>,
        resetHour: Int = 0,
        resetMinute: Int = 0
    ): Map<String, Any> {
        val bypassed = consumeBypassedPackages()
        if (!hasUsageStatsAccess()) {
            return mapOf(
                "permissionGranted" to false,
                "boundaryMessage" to "Usage Access permission is not granted. Enable it in Permission Center for real Android app screen time.",
                "records" to emptyList<Map<String, Any>>(),
                "bypassedPackages" to bypassed
            )
        }

        val usm = context.getSystemService(Context.USAGE_STATS_SERVICE) as? UsageStatsManager
            ?: return mapOf(
                "permissionGranted" to false,
                "boundaryMessage" to "UsageStatsManager service is unavailable on this device.",
                "records" to emptyList<Map<String, Any>>(),
                "bypassedPackages" to bypassed
            )

        val nowCal = Calendar.getInstance()
        val cal = Calendar.getInstance().apply {
            set(Calendar.HOUR_OF_DAY, resetHour)
            set(Calendar.MINUTE, resetMinute)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
            if (after(nowCal)) {
                add(Calendar.DAY_OF_YEAR, -1)
            }
        }
        val startMs = cal.timeInMillis
        val endMs = System.currentTimeMillis()
        val aggregated = usm.queryAndAggregateUsageStats(startMs, endMs) ?: emptyMap()

        val launchCounts = mutableMapOf<String, Int>()
        try {
            val events = usm.queryEvents(startMs, endMs)
            val event = UsageEvents.Event()
            val resumeEventType = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                UsageEvents.Event.ACTIVITY_RESUMED
            } else {
                @Suppress("DEPRECATION")
                UsageEvents.Event.MOVE_TO_FOREGROUND
            }
            while (events.hasNextEvent()) {
                events.getNextEvent(event)
                if (event.eventType == resumeEventType) {
                    val pkg = event.packageName
                    if (targetPackages.isEmpty() || targetPackages.contains(pkg)) {
                        launchCounts[pkg] = (launchCounts[pkg] ?: 0) + 1
                    }
                }
            }
        } catch (_: Exception) {
            // UsageEvents may be empty under OEM restrictions; keep foreground stats intact.
        }

        val pm = context.packageManager
        val packagesToReport = if (targetPackages.isNotEmpty()) targetPackages else aggregated.keys.toList()
        val records = packagesToReport.mapNotNull { pkg ->
            val stat = aggregated[pkg]
            val usedMinutes = if (stat != null) (stat.totalTimeInForeground / 60000L).toInt() else 0
            val launches = launchCounts[pkg] ?: 0
            val appName = try {
                pm.getApplicationLabel(pm.getApplicationInfo(pkg, 0)).toString()
            } catch (_: Exception) {
                pkg
            }
            mapOf(
                "packageName" to pkg,
                "appName" to appName,
                "usedMinutesToday" to usedMinutes,
                "launchCountToday" to launches,
                "lastTimeUsedMs" to (stat?.lastTimeUsed ?: 0L)
            )
        }

        return mapOf(
            "permissionGranted" to true,
            "boundaryMessage" to "",
            "records" to records,
            "bypassedPackages" to bypassed
        )
    }

    private fun setDndFilter(targetFilter: Int): Map<String, Any?> {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) {
            return mapOf(
                "support" to "unsupported",
                "succeeded" to false,
                "message" to "Do Not Disturb policy control requires Android 6.0+."
            )
        }
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
            ?: return mapOf(
                "support" to "unsupported",
                "succeeded" to false,
                "message" to "NotificationManager unavailable."
            )
        if (!nm.isNotificationPolicyAccessGranted) {
            return mapOf(
                "support" to "permissionRequired",
                "succeeded" to false,
                "message" to "Do Not Disturb Access permission has not been granted."
            )
        }
        val prev = nm.currentInterruptionFilter
        return try {
            nm.setInterruptionFilter(targetFilter)
            val actual = nm.currentInterruptionFilter
            mapOf(
                "support" to "directlySupported",
                "succeeded" to true,
                "message" to if (targetFilter == NotificationManager.INTERRUPTION_FILTER_ALL) "Do Not Disturb disabled." else "Do Not Disturb enabled.",
                "previousRawValue" to prev,
                "appliedRawValue" to actual
            )
        } catch (e: SecurityException) {
            mapOf(
                "support" to "permissionRequired",
                "succeeded" to false,
                "message" to "OS rejected Do Not Disturb change: ${e.message}"
            )
        }
    }

    private fun writeBrightnessRaw(targetRaw: Int, label: String): Map<String, Any?> {
        if (!canWriteSettings()) {
            return mapOf(
                "support" to "permissionRequired",
                "succeeded" to false,
                "message" to "Modify System Settings (WRITE_SETTINGS) permission is missing."
            )
        }
        return try {
            val prev = currentBrightnessRaw()
            Settings.System.putInt(
                context.contentResolver,
                Settings.System.SCREEN_BRIGHTNESS_MODE,
                Settings.System.SCREEN_BRIGHTNESS_MODE_MANUAL
            )
            val wrote = Settings.System.putInt(
                context.contentResolver,
                Settings.System.SCREEN_BRIGHTNESS,
                targetRaw
            )
            val actual = currentBrightnessRaw()
            mapOf(
                "support" to "directlySupported",
                "succeeded" to wrote,
                "message" to if (wrote) "Screen brightness set to $label." else "OS declined brightness write.",
                "previousRawValue" to prev,
                "appliedRawValue" to actual
            )
        } catch (e: Exception) {
            mapOf(
                "support" to "permissionRequired",
                "succeeded" to false,
                "message" to "Could not modify screen brightness: ${e.message}"
            )
        }
    }

    private fun writeScreenTimeoutMs(timeoutMs: Int): Map<String, Any?> {
        if (!canWriteSettings()) {
            return mapOf(
                "support" to "permissionRequired",
                "succeeded" to false,
                "message" to "Modify System Settings (WRITE_SETTINGS) permission is missing."
            )
        }
        return try {
            val prev = currentScreenTimeoutMs()
            val wrote = Settings.System.putInt(
                context.contentResolver,
                Settings.System.SCREEN_OFF_TIMEOUT,
                timeoutMs
            )
            val actual = currentScreenTimeoutMs()
            mapOf(
                "support" to "directlySupported",
                "succeeded" to wrote,
                "message" to if (wrote) "Screen timeout set to ${timeoutMs / 1000}s." else "OS declined screen timeout write.",
                "previousRawValue" to prev,
                "appliedRawValue" to actual
            )
        } catch (e: Exception) {
            mapOf(
                "support" to "permissionRequired",
                "succeeded" to false,
                "message" to "Could not modify screen timeout: ${e.message}"
            )
        }
    }

    private fun openSettingsForPermission(kind: String): Boolean {
        val pkgUri = Uri.parse("package:${context.packageName}")
        val intent: Intent = when (kind) {
            "usageStats" -> Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS)
            "notificationPolicy" -> if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                Intent(Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS)
            } else {
                Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, pkgUri)
            }
            "writeSettings" -> if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                Intent(Settings.ACTION_MANAGE_WRITE_SETTINGS, pkgUri)
            } else {
                Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, pkgUri)
            }
            "systemAlertWindow" -> if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION, pkgUri)
            } else {
                Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, pkgUri)
            }
            "exactAlarm" -> if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM, pkgUri)
            } else {
                Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, pkgUri)
            }
            "fullScreenIntent" -> if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                Intent(Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT, pkgUri)
            } else {
                Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, pkgUri)
            }
            "notifications" -> if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).apply {
                    putExtra(Settings.EXTRA_APP_PACKAGE, context.packageName)
                }
            } else {
                Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, pkgUri)
            }
            "batteryOptimizationExempt" -> if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)
            } else {
                Intent(Settings.ACTION_SETTINGS)
            }
            "accessibilityService" -> Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS)
            else -> Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, pkgUri)
        }
        return try {
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            activity.startActivity(intent)
            true
        } catch (_: Exception) {
            try {
                val fallback = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, pkgUri)
                fallback.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                activity.startActivity(fallback)
                true
            } catch (_: Exception) {
                false
            }
        }
    }

    private fun openSystemModesOrWellbeing(): Boolean {
        val pm = context.packageManager
        val candidates = listOf(
            "com.samsung.android.app.routines",
            "com.samsung.android.forest",
            "com.google.android.apps.wellbeing"
        )
        for (pkg in candidates) {
            val launch = pm.getLaunchIntentForPackage(pkg)
            if (launch != null) {
                return try {
                    launch.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    activity.startActivity(launch)
                    true
                } catch (_: Exception) {
                    false
                }
            }
        }
        return try {
            val intent = Intent(Settings.ACTION_SETTINGS)
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            activity.startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun queryInstalledApps(includeSystemApps: Boolean): List<Map<String, Any>> {
        val pm = context.packageManager
        val launcherIntent = Intent(Intent.ACTION_MAIN, null).apply {
            addCategory(Intent.CATEGORY_LAUNCHER)
        }
        val launchable = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            pm.queryIntentActivities(launcherIntent, PackageManager.ResolveInfoFlags.of(0))
        } else {
            @Suppress("DEPRECATION")
            pm.queryIntentActivities(launcherIntent, 0)
        }

        val seen = mutableSetOf<String>()
        val results = mutableListOf<Map<String, Any>>()
        for (ri in launchable) {
            val pkg = ri.activityInfo?.packageName ?: continue
            if (pkg == context.packageName) continue
            if (!seen.add(pkg)) continue
            if (NestinAppShieldService.isEssentialPackage(pkg, context.packageName)) continue

            val appInfo = ri.activityInfo?.applicationInfo
            val isSystem = appInfo != null && ((appInfo.flags and ApplicationInfo.FLAG_SYSTEM) != 0)
            if (isSystem && !includeSystemApps) {
                // Keep popular launchable preinstalled apps (e.g. YouTube) unless strict exclude requested
                val hasLaunch = pm.getLaunchIntentForPackage(pkg) != null
                if (!hasLaunch) continue
            }

            val label = ri.loadLabel(pm)?.toString()?.trim()?.takeIf { it.isNotEmpty() } ?: pkg
            val category = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && appInfo != null) {
                when (appInfo.category) {
                    ApplicationInfo.CATEGORY_SOCIAL -> "social"
                    ApplicationInfo.CATEGORY_VIDEO -> "video"
                    ApplicationInfo.CATEGORY_GAME -> "gaming"
                    ApplicationInfo.CATEGORY_PRODUCTIVITY -> "productivity"
                    else -> "other"
                }
            } else {
                "other"
            }

            results.add(
                mapOf(
                    "packageName" to pkg,
                    "appName" to label,
                    "category" to category,
                    "isSystemApp" to isSystem
                )
            )
        }

        results.sortBy { (it["appName"] as String).lowercase() }
        return results
    }

    private fun syncRestrictionPolicy(
        policies: List<Map<String, Any?>>,
        focusExpiresAtMs: Long
    ): Boolean {
        return try {
            val arr = JSONArray()
            for (policy in policies) {
                val obj = JSONObject()
                for ((k, v) in policy) {
                    obj.put(k, v)
                }
                arr.put(obj)
            }
            val prefs = context.getSharedPreferences(NestinAppShieldService.PREFS_NAME, Context.MODE_PRIVATE)
            prefs.edit()
                .putString(NestinAppShieldService.KEY_POLICIES_JSON, arr.toString())
                .putLong(NestinAppShieldService.KEY_FOCUS_EXPIRES_AT_MS, focusExpiresAtMs)
                .apply()
            syncBackgroundWatcher()
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun syncUsageLimitRules(rules: List<Map<String, Any?>>): Boolean {
        return try {
            val arr = JSONArray()
            for (rule in rules) {
                val obj = JSONObject()
                for ((k, v) in rule) {
                    obj.put(k, v)
                }
                arr.put(obj)
            }
            val prefs = context.getSharedPreferences(NestinAppShieldService.PREFS_NAME, Context.MODE_PRIVATE)
            prefs.edit()
                .putString("usage_limit_rules_json", arr.toString())
                .apply()
            syncBackgroundWatcher()
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun syncMindfulAppPauseConfig(configMap: Map<String, Any?>): Boolean {
        return try {
            val obj = JSONObject()
            val isEnabled = configMap["isEnabled"] as? Boolean ?: false
            obj.put("isEnabled", isEnabled)

            val packages = (configMap["monitoredPackages"] as? List<*>)?.mapNotNull { it?.toString() } ?: emptyList()
            val pkgArray = JSONArray()
            packages.forEach { pkgArray.put(it) }
            obj.put("monitoredPackages", pkgArray)

            val namesMap = configMap["monitoredAppNames"] as? Map<*, *> ?: emptyMap<Any?, Any?>()
            val namesObj = JSONObject()
            namesMap.forEach { (k, v) ->
                if (k != null && v != null) {
                    namesObj.put(k.toString(), v.toString())
                }
            }
            obj.put("monitoredAppNames", namesObj)

            obj.put("pauseDurationSeconds", (configMap["pauseDurationSeconds"] as? Number)?.toInt() ?: 4)
            obj.put("cooldownGraceMinutes", (configMap["cooldownGraceMinutes"] as? Number)?.toInt() ?: 15)
            obj.put("vulnerableHoursOnly", configMap["vulnerableHoursOnly"] as? Boolean ?: false)
            obj.put("vulnerableStartHour", (configMap["vulnerableStartHour"] as? Number)?.toInt() ?: 22)
            obj.put("vulnerableEndHour", (configMap["vulnerableEndHour"] as? Number)?.toInt() ?: 6)
            val snoozedUntilMs = (configMap["snoozedUntilMs"] as? Number)?.toLong() ?: 0L
            obj.put("snoozedUntilMs", snoozedUntilMs)
            obj.put("strictBlockMode", configMap["strictBlockMode"] as? Boolean ?: false)
            obj.put(
                "myWhy",
                (configMap["myWhy"] as? String)
                    ?: "You chose to pause and check in with yourself before opening this app."
            )

            val prefs = context.getSharedPreferences(NestinAppShieldService.PREFS_NAME, Context.MODE_PRIVATE)
            val editor = prefs.edit()
                .putString(NestinAppShieldService.KEY_BTC_MINDFUL_PAUSE_JSON, obj.toString())
                .putLong(NestinAppShieldService.KEY_BTC_SNOOZED_UNTIL_MS, snoozedUntilMs)

            val cooldownsMap = configMap["packageCooldownsMs"] as? Map<*, *>
            cooldownsMap?.forEach { (k, v) ->
                val pkg = k?.toString() ?: return@forEach
                val untilMs = (v as? Number)?.toLong() ?: 0L
                if (pkg.isNotBlank() && untilMs > 0L) {
                    editor.putLong("${NestinAppShieldService.KEY_BTC_GRACE_PREFIX}$pkg", untilMs)
                }
            }
            editor.apply()
            syncBackgroundWatcher()
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun consumeMindfulPauseNativeEvents(): Map<String, Any> {
        return try {
            val prefs = context.getSharedPreferences(NestinAppShieldService.PREFS_NAME, Context.MODE_PRIVATE)
            val stepBacks = prefs.getInt(NestinAppShieldService.KEY_BTC_STEP_BACK_COUNT, 0)
            val snoozedUntilMs = prefs.getLong(NestinAppShieldService.KEY_BTC_SNOOZED_UNTIL_MS, 0L)
            val gracePackagesMs = mutableMapOf<String, Long>()
            val nowMs = System.currentTimeMillis()
            prefs.all.forEach { (key, value) ->
                if (key.startsWith(NestinAppShieldService.KEY_BTC_GRACE_PREFIX)) {
                    val pkg = key.removePrefix(NestinAppShieldService.KEY_BTC_GRACE_PREFIX)
                    val until = (value as? Number)?.toLong() ?: 0L
                    if (pkg.isNotBlank() && until > nowMs) {
                        gracePackagesMs[pkg] = until
                    }
                }
            }
            if (stepBacks > 0) {
                prefs.edit().putInt(NestinAppShieldService.KEY_BTC_STEP_BACK_COUNT, 0).apply()
            }
            mapOf(
                "stepBackCount" to stepBacks,
                "snoozedUntilMs" to snoozedUntilMs,
                "gracePackagesMs" to gracePackagesMs
            )
        } catch (_: Exception) {
            emptyMap()
        }
    }

    private fun syncBackgroundWatcher() {
        try {
            val prefs = context.getSharedPreferences(NestinAppShieldService.PREFS_NAME, Context.MODE_PRIVATE)
            val policiesJson = prefs.getString(NestinAppShieldService.KEY_POLICIES_JSON, null)
            val hasRooPolicies = !policiesJson.isNullOrBlank() && policiesJson != "[]"
            val rulesJson = prefs.getString("usage_limit_rules_json", null)
            val hasUsageRules = !rulesJson.isNullOrBlank() && rulesJson != "[]"
            val btcJson = prefs.getString(NestinAppShieldService.KEY_BTC_MINDFUL_PAUSE_JSON, null)
            val hasBtc = if (!btcJson.isNullOrBlank()) {
                val obj = JSONObject(btcJson)
                obj.optBoolean("isEnabled", false) &&
                    (obj.optJSONArray("monitoredPackages")?.length() ?: 0) > 0
            } else {
                false
            }
            val shouldRun = hasRooPolicies || hasUsageRules || hasBtc
            if (shouldRun && !watcherRunning) {
                watcherRunning = true
                watcherHandler.postDelayed(watcherRunnable, 1000L)
            } else if (!shouldRun && watcherRunning) {
                watcherRunning = false
                watcherHandler.removeCallbacks(watcherRunnable)
            }
        } catch (_: Exception) {}
    }

    private fun queryCurrentForegroundApp(excludeHostPackage: Boolean = false): String? {
        if (!hasUsageStatsAccess()) return null
        val usm = context.getSystemService(Context.USAGE_STATS_SERVICE) as? UsageStatsManager ?: return null
        val endMs = System.currentTimeMillis()
        val startMs = endMs - 15_000L
        return try {
            val events = usm.queryEvents(startMs, endMs)
            val event = UsageEvents.Event()
            var latestPkg: String? = null
            var latestTs = 0L
            var latestExternalPkg: String? = null
            var latestExternalTs = 0L
            val resumeEventType = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                UsageEvents.Event.ACTIVITY_RESUMED
            } else {
                @Suppress("DEPRECATION")
                UsageEvents.Event.MOVE_TO_FOREGROUND
            }
            while (events.hasNextEvent()) {
                events.getNextEvent(event)
                if (event.eventType == resumeEventType) {
                    val pkg = event.packageName
                    if (event.timeStamp >= latestTs) {
                        latestTs = event.timeStamp
                        latestPkg = pkg
                    }
                    if (pkg != context.packageName && event.timeStamp >= latestExternalTs) {
                        latestExternalTs = event.timeStamp
                        latestExternalPkg = pkg
                    }
                }
            }
            if (excludeHostPackage && latestPkg == context.packageName) {
                latestExternalPkg
            } else {
                latestPkg
            }
        } catch (_: Exception) {
            null
        }
    }
}
