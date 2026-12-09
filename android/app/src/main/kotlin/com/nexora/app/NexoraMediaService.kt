package com.nexora.app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.graphics.BitmapFactory
import android.media.MediaMetadata
import android.media.session.MediaSession
import android.media.session.PlaybackState
import android.os.Build
import android.os.IBinder
import android.view.KeyEvent

/**
 * Lightweight native Android MediaSession + MediaStyle notification foreground
 * service using platform API 26+ APIs cleanly with zero external dependency bloat.
 */
class NexoraMediaService : Service() {

    companion object {
        const val CHANNEL_ID = "nexora_media_playback"
        const val NOTIFICATION_ID = 7041

        const val ACTION_PLAY = "com.nexora.app.media.PLAY"
        const val ACTION_PAUSE = "com.nexora.app.media.PAUSE"
        const val ACTION_NEXT = "com.nexora.app.media.NEXT"
        const val ACTION_PREV = "com.nexora.app.media.PREV"
        const val ACTION_STOP = "com.nexora.app.media.STOP"

        @Volatile
        var actionDispatcher: ((String, Long?) -> Unit)? = null

        fun updateNotification(
            context: Context,
            title: String,
            artist: String,
            album: String,
            durationMs: Long,
            positionMs: Long,
            isPlaying: Boolean,
            artBytes: ByteArray? = null,
        ) {
            val intent = Intent(context, NexoraMediaService::class.java).apply {
                putExtra("title", title)
                putExtra("artist", artist)
                putExtra("album", album)
                putExtra("durationMs", durationMs)
                putExtra("positionMs", positionMs)
                putExtra("isPlaying", isPlaying)
                if (artBytes != null && artBytes.size < 256 * 1024) {
                    putExtra("artBytes", artBytes)
                }
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        }

        fun stopService(context: Context) {
            context.stopService(Intent(context, NexoraMediaService::class.java))
        }
    }

    private var mediaSession: MediaSession? = null

    override fun onCreate() {
        super.onCreate()
        createNotificationChannel()
        val session = MediaSession(this, "NexoraMediaSession").apply {
            setCallback(object : MediaSession.Callback() {
                override fun onPlay() {
                    actionDispatcher?.invoke("play", null)
                }

                override fun onPause() {
                    actionDispatcher?.invoke("pause", null)
                }

                override fun onSkipToNext() {
                    actionDispatcher?.invoke("next", null)
                }

                override fun onSkipToPrevious() {
                    actionDispatcher?.invoke("prev", null)
                }

                override fun onSeekTo(pos: Long) {
                    actionDispatcher?.invoke("seek", pos)
                }

                override fun onStop() {
                    actionDispatcher?.invoke("stop", null)
                    stopSelf()
                }

                override fun onMediaButtonEvent(mediaButtonIntent: Intent): Boolean {
                    val event = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                        mediaButtonIntent.getParcelableExtra(Intent.EXTRA_KEY_EVENT, KeyEvent::class.java)
                    } else {
                        @Suppress("DEPRECATION")
                        mediaButtonIntent.getParcelableExtra(Intent.EXTRA_KEY_EVENT)
                    }
                    if (event?.action == KeyEvent.ACTION_DOWN) {
                        when (event.keyCode) {
                            KeyEvent.KEYCODE_MEDIA_PLAY -> actionDispatcher?.invoke("play", null)
                            KeyEvent.KEYCODE_MEDIA_PAUSE -> actionDispatcher?.invoke("pause", null)
                            KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE -> actionDispatcher?.invoke("toggle", null)
                            KeyEvent.KEYCODE_MEDIA_NEXT -> actionDispatcher?.invoke("next", null)
                            KeyEvent.KEYCODE_MEDIA_PREVIOUS -> actionDispatcher?.invoke("prev", null)
                        }
                    }
                    return super.onMediaButtonEvent(mediaButtonIntent)
                }
            })
            isActive = true
        }
        mediaSession = session
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_PLAY -> actionDispatcher?.invoke("play", null)
            ACTION_PAUSE -> actionDispatcher?.invoke("pause", null)
            ACTION_NEXT -> actionDispatcher?.invoke("next", null)
            ACTION_PREV -> actionDispatcher?.invoke("prev", null)
            ACTION_STOP -> {
                actionDispatcher?.invoke("stop", null)
                stopSelf()
                return START_NOT_STICKY
            }
        }

        val title = intent?.getStringExtra("title") ?: "NEXORA Media"
        val artist = intent?.getStringExtra("artist") ?: ""
        val album = intent?.getStringExtra("album") ?: ""
        val durationMs = intent?.getLongExtra("durationMs", 0L) ?: 0L
        val positionMs = intent?.getLongExtra("positionMs", 0L) ?: 0L
        val isPlaying = intent?.getBooleanExtra("isPlaying", false) ?: false
        val artBytes = intent?.getByteArrayExtra("artBytes")
        val artBitmap = if (artBytes != null) {
            runCatching { BitmapFactory.decodeByteArray(artBytes, 0, artBytes.size) }.getOrNull()
        } else {
            null
        }

        val session = mediaSession
        if (session != null) {
            val metaBuilder = MediaMetadata.Builder()
                .putString(MediaMetadata.METADATA_KEY_TITLE, title)
                .putString(MediaMetadata.METADATA_KEY_ARTIST, artist)
                .putString(MediaMetadata.METADATA_KEY_ALBUM, album)
                .putLong(MediaMetadata.METADATA_KEY_DURATION, durationMs)
            if (artBitmap != null) {
                metaBuilder.putBitmap(MediaMetadata.METADATA_KEY_ALBUM_ART, artBitmap)
            }
            session.setMetadata(metaBuilder.build())

            val stateCode = if (isPlaying) PlaybackState.STATE_PLAYING else PlaybackState.STATE_PAUSED
            val actions = PlaybackState.ACTION_PLAY or
                PlaybackState.ACTION_PAUSE or
                PlaybackState.ACTION_PLAY_PAUSE or
                PlaybackState.ACTION_SKIP_TO_NEXT or
                PlaybackState.ACTION_SKIP_TO_PREVIOUS or
                PlaybackState.ACTION_SEEK_TO or
                PlaybackState.ACTION_STOP
            session.setPlaybackState(
                PlaybackState.Builder()
                    .setActions(actions)
                    .setState(stateCode, positionMs, 1.0f)
                    .build(),
            )
        }

        val launchIntent = packageManager.getLaunchIntentForPackage(packageName)
        val contentPending = if (launchIntent != null) {
            PendingIntent.getActivity(
                this,
                0,
                launchIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
        } else {
            null
        }

        fun serviceActionIntent(action: String, code: Int): PendingIntent {
            val actIntent = Intent(this, NexoraMediaService::class.java).apply { this.action = action }
            return PendingIntent.getService(
                this,
                code,
                actIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
        }

        val notifBuilder = Notification.Builder(this, CHANNEL_ID)
            .setSmallIcon(android.R.drawable.ic_media_play)
            .setContentTitle(title)
            .setContentText(if (artist.isNotEmpty()) artist else album)
            .setOngoing(isPlaying)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setContentIntent(contentPending)
            .addAction(
                Notification.Action.Builder(
                    android.R.drawable.ic_media_previous,
                    "Previous",
                    serviceActionIntent(ACTION_PREV, 1),
                ).build(),
            )
            .addAction(
                Notification.Action.Builder(
                    if (isPlaying) android.R.drawable.ic_media_pause else android.R.drawable.ic_media_play,
                    if (isPlaying) "Pause" else "Play",
                    serviceActionIntent(if (isPlaying) ACTION_PAUSE else ACTION_PLAY, 2),
                ).build(),
            )
            .addAction(
                Notification.Action.Builder(
                    android.R.drawable.ic_media_next,
                    "Next",
                    serviceActionIntent(ACTION_NEXT, 3),
                ).build(),
            )

        if (artBitmap != null) {
            notifBuilder.setLargeIcon(artBitmap)
        }
        val style = Notification.MediaStyle()
            .setMediaSession(mediaSession?.sessionToken)
            .setShowActionsInCompactView(0, 1, 2)
        notifBuilder.style = style

        val notification = notifBuilder.build()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(
                NOTIFICATION_ID,
                notification,
                android.content.pm.ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK,
            )
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
        return START_NOT_STICKY
    }

    override fun onDestroy() {
        mediaSession?.isActive = false
        mediaSession?.release()
        mediaSession = null
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (nm.getNotificationChannel(CHANNEL_ID) == null) {
                nm.createNotificationChannel(
                    NotificationChannel(
                        CHANNEL_ID,
                        "Media Playback",
                        NotificationManager.IMPORTANCE_LOW,
                    ),
                )
            }
        }
    }
}
