package com.nexora.app

import android.Manifest
import android.annotation.SuppressLint
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.location.LocationRequest
import android.os.Build
import android.os.Bundle
import android.os.CancellationSignal
import android.os.Looper
import android.provider.Settings
import androidx.core.content.ContextCompat
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

/**
 * Lightweight Android foreground location & compass plugin built solely on
 * framework `LocationManager` (preferring `FUSED_PROVIDER` high-accuracy on
 * API 31+, falling back to `GPS_PROVIDER` + `NETWORK_PROVIDER` on API 26–30)
 * plus optional `SensorManager` rotation-vector compass heading. Zero Play
 * Services SDK bloat.
 */
class NexoraLocationPlugin(private val context: Context) :
    EventChannel.StreamHandler, SensorEventListener {

    companion object {
        const val METHOD_CHANNEL = "com.nexora.app/location"
        const val EVENT_CHANNEL = "com.nexora.app/location_updates"
    }

    private val locationManager =
        context.getSystemService(Context.LOCATION_SERVICE) as LocationManager
    private val sensorManager =
        context.getSystemService(Context.SENSOR_SERVICE) as? SensorManager

    private var eventSink: EventChannel.EventSink? = null
    private var activeLocationListener: LocationListener? = null
    private var lastLocation: Location? = null
    private var latestCompassDeg: Float? = null
    private val rotationMatrix = FloatArray(9)
    private val orientationAngles = FloatArray(3)
    private var singleShotCancel: CancellationSignal? = null

    fun register(messenger: BinaryMessenger) {
        MethodChannel(messenger, METHOD_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "hasLocationPermission" -> {
                    result.success(
                        mapOf(
                            "fine" to hasPerm(Manifest.permission.ACCESS_FINE_LOCATION),
                            "coarse" to hasPerm(Manifest.permission.ACCESS_COARSE_LOCATION),
                        ),
                    )
                }
                "isLocationEnabled" -> {
                    result.success(isLocationServicesEnabled())
                }
                "openLocationSettings" -> {
                    try {
                        val intent = Intent(Settings.ACTION_LOCATION_SOURCE_SETTINGS).apply {
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        context.startActivity(intent)
                        result.success(true)
                    } catch (_: Exception) {
                        result.success(false)
                    }
                }
                "getCurrentLocation" -> {
                    fetchCurrentLocation(result)
                }
                "stopTracking" -> {
                    stopInternal()
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
        EventChannel(messenger, EVENT_CHANNEL).setStreamHandler(this)
    }

    private fun hasPerm(permission: String): Boolean =
        ContextCompat.checkSelfPermission(context, permission) ==
            PackageManager.PERMISSION_GRANTED

    private fun hasAnyLocationPerm(): Boolean =
        hasPerm(Manifest.permission.ACCESS_FINE_LOCATION) ||
            hasPerm(Manifest.permission.ACCESS_COARSE_LOCATION)

    @Suppress("DEPRECATION")
    private fun isLocationServicesEnabled(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            locationManager.isLocationEnabled
        } else {
            try {
                Settings.Secure.getInt(
                    context.contentResolver,
                    Settings.Secure.LOCATION_MODE,
                ) != Settings.Secure.LOCATION_MODE_OFF
            } catch (_: Exception) {
                false
            }
        }
    }

    private fun chooseBestProvider(): String? {
        val providers = try {
            locationManager.allProviders
        } catch (_: Exception) {
            emptyList()
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
            providers.contains(LocationManager.FUSED_PROVIDER)
        ) {
            return LocationManager.FUSED_PROVIDER
        }
        if (hasPerm(Manifest.permission.ACCESS_FINE_LOCATION) &&
            providers.contains(LocationManager.GPS_PROVIDER) &&
            locationManager.isProviderEnabled(LocationManager.GPS_PROVIDER)
        ) {
            return LocationManager.GPS_PROVIDER
        }
        if (providers.contains(LocationManager.NETWORK_PROVIDER) &&
            locationManager.isProviderEnabled(LocationManager.NETWORK_PROVIDER)
        ) {
            return LocationManager.NETWORK_PROVIDER
        }
        if (providers.contains(LocationManager.PASSIVE_PROVIDER)) {
            return LocationManager.PASSIVE_PROVIDER
        }
        return null
    }

    @SuppressLint("MissingPermission")
    private fun getBestLastKnown(): Location? {
        if (!hasAnyLocationPerm()) return null
        val candidates = mutableListOf<Location>()
        val list = listOfNotNull(
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) LocationManager.FUSED_PROVIDER else null,
            LocationManager.GPS_PROVIDER,
            LocationManager.NETWORK_PROVIDER,
            LocationManager.PASSIVE_PROVIDER,
        )
        for (p in list) {
            try {
                if (locationManager.allProviders.contains(p)) {
                    locationManager.getLastKnownLocation(p)?.let { candidates.add(it) }
                }
            } catch (_: SecurityException) {
            } catch (_: Exception) {
            }
        }
        return candidates.maxWithOrNull { a, b ->
            val timeDiff = a.time - b.time
            when {
                timeDiff > 60_000 -> 1
                timeDiff < -60_000 -> -1
                a.hasAccuracy() && b.hasAccuracy() -> b.accuracy.compareTo(a.accuracy)
                else -> timeDiff.compareTo(0L)
            }
        }
    }

    @SuppressLint("MissingPermission")
    private fun fetchCurrentLocation(result: MethodChannel.Result) {
        if (!hasAnyLocationPerm()) {
            result.error("PERMISSION_DENIED", "Location permission not granted", null)
            return
        }
        val last = getBestLastKnown()
        val nowMs = System.currentTimeMillis()
        if (last != null && (nowMs - last.time) < 20_000 && last.hasAccuracy() && last.accuracy <= 35f) {
            lastLocation = last
            result.success(toMap(last, false))
            return
        }

        val provider = chooseBestProvider()
        if (provider == null) {
            if (last != null) {
                result.success(toMap(last, false))
            } else {
                result.error("NO_PROVIDER", "No enabled location provider found", null)
            }
            return
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            singleShotCancel?.cancel()
            val cancel = CancellationSignal()
            singleShotCancel = cancel
            try {
                locationManager.getCurrentLocation(
                    provider,
                    cancel,
                    context.mainExecutor,
                ) { loc ->
                    if (loc != null) {
                        lastLocation = loc
                        result.success(toMap(loc, false))
                    } else if (last != null) {
                        result.success(toMap(last, false))
                    } else {
                        result.error("FIX_TIMEOUT", "Could not acquire GPS fix yet", null)
                    }
                }
                return
            } catch (_: Exception) {
            }
        }

        if (last != null) {
            result.success(toMap(last, false))
        } else {
            @Suppress("DEPRECATION")
            try {
                var replied = false
                locationManager.requestSingleUpdate(
                    provider,
                    object : LocationListener {
                        override fun onLocationChanged(loc: Location) {
                            if (!replied) {
                                replied = true
                                lastLocation = loc
                                result.success(toMap(loc, false))
                            }
                        }

                        @Deprecated("Deprecated in Android")
                        override fun onStatusChanged(p: String?, s: Int, e: Bundle?) {}
                        override fun onProviderEnabled(p: String) {}
                        override fun onProviderDisabled(p: String) {}
                    },
                    Looper.getMainLooper(),
                )
            } catch (e: Exception) {
                result.error("LOCATION_ERROR", e.message, null)
            }
        }
    }

    @SuppressLint("MissingPermission")
    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
        if (!hasAnyLocationPerm()) {
            events?.error("PERMISSION_DENIED", "Location permission not granted", null)
            return
        }
        stopInternal()
        eventSink = events

        getBestLastKnown()?.let { initial ->
            lastLocation = initial
            events?.success(toMap(initial, false))
        }

        val listener = object : LocationListener {
            override fun onLocationChanged(loc: Location) {
                lastLocation = loc
                eventSink?.success(toMap(loc, false))
            }

            @Deprecated("Deprecated in Android")
            override fun onStatusChanged(p: String?, s: Int, e: Bundle?) {}
            override fun onProviderEnabled(p: String) {}
            override fun onProviderDisabled(p: String) {}
        }
        activeLocationListener = listener

        val providers = try {
            locationManager.allProviders
        } catch (_: Exception) {
            emptyList()
        }

        var registered = false
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
            providers.contains(LocationManager.FUSED_PROVIDER)
        ) {
            try {
                val req = LocationRequest.Builder(2000L)
                    .setQuality(LocationRequest.QUALITY_HIGH_ACCURACY)
                    .setMinUpdateIntervalMillis(1000L)
                    .setMinUpdateDistanceMeters(2f)
                    .build()
                locationManager.requestLocationUpdates(
                    LocationManager.FUSED_PROVIDER,
                    req,
                    context.mainExecutor,
                    listener,
                )
                registered = true
            } catch (_: Exception) {
            }
        }

        if (!registered) {
            if (hasPerm(Manifest.permission.ACCESS_FINE_LOCATION) &&
                providers.contains(LocationManager.GPS_PROVIDER)
            ) {
                try {
                    locationManager.requestLocationUpdates(
                        LocationManager.GPS_PROVIDER,
                        2000L,
                        2f,
                        listener,
                        Looper.getMainLooper(),
                    )
                    registered = true
                } catch (_: Exception) {
                }
            }
            if (providers.contains(LocationManager.NETWORK_PROVIDER)) {
                try {
                    locationManager.requestLocationUpdates(
                        LocationManager.NETWORK_PROVIDER,
                        4000L,
                        10f,
                        listener,
                        Looper.getMainLooper(),
                    )
                    registered = true
                } catch (_: Exception) {
                }
            }
        }

        if (!registered && lastLocation == null) {
            events?.error("NO_PROVIDER", "No active location provider available", null)
        }

        // Optional rotation-vector sensor for heading when stationary
        sensorManager?.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)?.let { rot ->
            sensorManager.registerListener(this, rot, SensorManager.SENSOR_DELAY_UI)
        }
    }

    override fun onCancel(arguments: Any?) {
        stopInternal()
    }

    fun dispose() {
        stopInternal()
        singleShotCancel?.cancel()
    }

    @SuppressLint("MissingPermission")
    private fun stopInternal() {
        activeLocationListener?.let { l ->
            try {
                locationManager.removeUpdates(l)
            } catch (_: Exception) {
            }
        }
        activeLocationListener = null
        try {
            sensorManager?.unregisterListener(this)
        } catch (_: Exception) {
        }
        eventSink = null
    }

    override fun onSensorChanged(event: SensorEvent) {
        if (event.sensor.type == Sensor.TYPE_ROTATION_VECTOR) {
            SensorManager.getRotationMatrixFromVector(rotationMatrix, event.values)
            SensorManager.getOrientation(rotationMatrix, orientationAngles)
            val deg = ((Math.toDegrees(orientationAngles[0].toDouble()) + 360.0) % 360.0).toFloat()
            val prev = latestCompassDeg
            if (prev == null || kotlin.math.abs(deg - prev) >= 5f) {
                latestCompassDeg = deg
                lastLocation?.let { loc ->
                    if (!loc.hasSpeed() || loc.speed < 1.0f) {
                        eventSink?.success(toMap(loc, true))
                    }
                }
            }
        }
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}

    private fun toMap(loc: Location, headingOnlyFromSensor: Boolean): Map<String, Any?> {
        val useGpsBearing = loc.hasBearing() && loc.hasSpeed() && loc.speed >= 1.0f
        val heading = when {
            useGpsBearing -> loc.bearing.toDouble()
            latestCompassDeg != null -> latestCompassDeg!!.toDouble()
            loc.hasBearing() -> loc.bearing.toDouble()
            else -> 0.0
        }
        val hasHeading = useGpsBearing || latestCompassDeg != null || loc.hasBearing()
        return mapOf(
            "latitude" to loc.latitude,
            "longitude" to loc.longitude,
            "accuracyMeters" to (if (loc.hasAccuracy()) loc.accuracy.toDouble() else 999.0),
            "altitudeMeters" to (if (loc.hasAltitude()) loc.altitude else 0.0),
            "speedMps" to (if (loc.hasSpeed()) loc.speed.toDouble() else 0.0),
            "bearingDeg" to heading,
            "hasBearing" to hasHeading,
            "coarseOnly" to (!hasPerm(Manifest.permission.ACCESS_FINE_LOCATION) && hasPerm(Manifest.permission.ACCESS_COARSE_LOCATION)),
            "provider" to (if (headingOnlyFromSensor) "${loc.provider ?: "gps"}+compass" else (loc.provider ?: "unknown")),
            "timestampMs" to loc.time,
        )
    }
}
