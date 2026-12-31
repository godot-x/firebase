package com.godotx.firebase.analytics

import android.os.Bundle
import android.util.Log
import com.google.firebase.analytics.FirebaseAnalytics
import org.godotengine.godot.Godot
import org.godotengine.godot.plugin.GodotPlugin
import org.godotengine.godot.plugin.SignalInfo
import org.godotengine.godot.plugin.UsedByGodot
import org.json.JSONObject
import org.godotengine.godot.Dictionary

class FirebaseAnalyticsPlugin(godot: Godot) : GodotPlugin(godot) {

    private var firebaseAnalytics: FirebaseAnalytics? = null

    companion object {
        val TAG = FirebaseAnalyticsPlugin::class.java.simpleName
    }

    init {
        Log.v(TAG, "Firebase Analytics plugin loaded")
    }

    override fun getPluginName(): String {
        return "GodotxFirebaseAnalytics"
    }

    override fun getPluginSignals(): Set<SignalInfo> {
        return setOf(
            SignalInfo(
                "analytics_initialized",
                Boolean::class.javaObjectType
            ),
            SignalInfo(
                "analytics_event_logged",
                String::class.java
            ),
            SignalInfo(
                "analytics_error",
                String::class.java
            )
        )
    }

    @UsedByGodot
    fun initialize() {
        try {
            val ctx = activity
            if (ctx == null) {
                Log.e(TAG, "Activity is null")
                emitSignal("analytics_initialized", false)
                emitSignal("analytics_error", "activity_null")
                return
            }
            firebaseAnalytics = FirebaseAnalytics.getInstance(ctx)
            Log.d(TAG, "Firebase Analytics initialized")
            emitSignal("analytics_initialized", true)
        } catch (e: Exception) {
            Log.e(TAG, "Firebase Analytics init failed", e)
            emitSignal("analytics_initialized", false)
            emitSignal("analytics_error", e.message ?: "init_error")
        }
    }

    @UsedByGodot
    fun set_user_id(user_id: String) {
        val analytics = firebaseAnalytics
        if (analytics == null) {
            emitSignal("analytics_error", "analytics_not_initialized")
            return
        }

        try {
            analytics.setUserId(user_id.ifEmpty { null })
        } catch (e: Exception) {
            emitSignal("analytics_error", e.message ?: "set_user_id_failed")
        }
    }

    @UsedByGodot
    fun set_user_property(name: String, value: String) {
        val analytics = firebaseAnalytics
        if (analytics == null) {
            emitSignal("analytics_error", "analytics_not_initialized")
            return
        }

        try {
            analytics.setUserProperty(name, value.ifEmpty { null })
        } catch (e: Exception) {
            emitSignal("analytics_error", e.message ?: "set_user_property_failed")
        }
    }

    @UsedByGodot
    fun reset_analytics_data() {
        val analytics = firebaseAnalytics
        if (analytics == null) {
            emitSignal("analytics_error", "analytics_not_initialized")
            return
        }

        try {
            analytics.resetAnalyticsData()
        } catch (e: Exception) {
            emitSignal("analytics_error", e.message ?: "reset_analytics_data_failed")
        }
    }

    @UsedByGodot
    fun log_event(event_name: String, params: Dictionary) {
        val analytics = firebaseAnalytics
        if (analytics == null) {
            Log.e(TAG, "Firebase Analytics not initialized")
            emitSignal("analytics_error", "analytics_not_initialized")
            return
        }

        try {
            val bundle = Bundle()

            for (key in params.keys) {
                val value = params[key]

                // firebase parameter names must be strings
                if (key !is String || value == null) {
                    continue
                }

                when (value) {
                    is Int -> bundle.putInt(key, value)
                    is Long -> bundle.putLong(key, value)
                    is Float -> bundle.putDouble(key, value.toDouble())
                    is Double -> bundle.putDouble(key, value)
                    is Boolean -> {
                        // firebase analytics does NOT support boolean
                        bundle.putInt(key, if (value) 1 else 0)
                    }
                    is String -> bundle.putString(key, value)
                    else -> {
                        // unsupported types are silently ignored
                        Log.w(TAG, "Unsupported param type for key=$key (${value::class.java})")
                    }
                }
            }

            analytics.logEvent(event_name, bundle)
            Log.d(TAG, "Event logged: $event_name")
            emitSignal("analytics_event_logged", event_name)
        } catch (e: Exception) {
            Log.e(TAG, "Failed to log event", e)
            emitSignal("analytics_error", e.message ?: "event_log_error")
        }
    }

    @UsedByGodot
    fun set_consent(consent: Dictionary) {
        val ctx = activity ?: run {
            emitSignal("analytics_error", "activity_null")
            return
        }
        val map = mutableMapOf<FirebaseAnalytics.ConsentType, FirebaseAnalytics.ConsentStatus>()
        fun put(key: String, type: FirebaseAnalytics.ConsentType) {
            if (consent.containsKey(key)) {
                map[type] = if (consent[key] == "granted")
                    FirebaseAnalytics.ConsentStatus.GRANTED
                else FirebaseAnalytics.ConsentStatus.DENIED
            }
        }
        put("analytics_storage", FirebaseAnalytics.ConsentType.ANALYTICS_STORAGE)
        put("ad_storage", FirebaseAnalytics.ConsentType.AD_STORAGE)
        put("ad_user_data", FirebaseAnalytics.ConsentType.AD_USER_DATA)
        put("ad_personalization", FirebaseAnalytics.ConsentType.AD_PERSONALIZATION)
        if (map.isNotEmpty()) {
            FirebaseAnalytics.getInstance(ctx).setConsent(map)
        }
    }

    @UsedByGodot
    fun set_analytics_collection_enabled(enabled: Boolean) {
        val ctx = activity ?: run {
            emitSignal("analytics_error", "activity_null")
            return
        }
        FirebaseAnalytics.getInstance(ctx).setAnalyticsCollectionEnabled(enabled)
    }
}

