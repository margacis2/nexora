package com.nexora.app

import android.app.Activity
import android.content.ContentUris
import android.content.Context
import android.graphics.Bitmap
import android.media.AudioManager
import android.media.MediaMetadataRetriever
import android.media.ThumbnailUtils
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import android.util.Size
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.util.concurrent.Executors

/**
 * Native MediaStore Video/Audio library scanner, video thumbnail / ID3 album
 * art loader, window brightness & volume helper, and MediaSession bridge.
 */
class NexoraMediaPlugin(private val activity: Activity) {
    companion object {
        const val CHANNEL = "com.nexora.app/media"
    }

    private lateinit var channel: MethodChannel
    private val bgExecutor = Executors.newFixedThreadPool(2)
    private val mainHandler = Handler(Looper.getMainLooper())

    fun register(messenger: BinaryMessenger) {
        channel = MethodChannel(messenger, CHANNEL)
        NexoraMediaService.actionDispatcher = { action, posMs ->
            mainHandler.post {
                channel.invokeMethod(
                    "onMediaSessionAction",
                    mapOf("action" to action, "positionMs" to posMs),
                )
            }
        }

        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "queryMediaStoreVideos" -> {
                    bgExecutor.execute {
                        val rows = queryVideos()
                        mainHandler.post { result.success(rows) }
                    }
                }

                "queryMediaStoreAudio" -> {
                    bgExecutor.execute {
                        val rows = queryAudio()
                        mainHandler.post { result.success(rows) }
                    }
                }

                "loadVideoThumbnail" -> {
                    val uriStr = call.argument<String>("contentUri")
                    val path = call.argument<String>("path")
                    bgExecutor.execute {
                        val bytes = loadVideoThumbBytes(uriStr, path)
                        mainHandler.post { result.success(bytes) }
                    }
                }

                "loadAudioAlbumArt" -> {
                    val albumId = call.argument<String>("albumId")
                    val path = call.argument<String>("path")
                    bgExecutor.execute {
                        val bytes = loadAudioArtBytes(albumId, path)
                        mainHandler.post { result.success(bytes) }
                    }
                }

                "getWindowBrightness" -> {
                    result.success(activity.window.attributes.screenBrightness.toDouble())
                }

                "setWindowBrightness" -> {
                    val value = (call.argument<Number>("brightness")?.toFloat() ?: -1f)
                    val lp = activity.window.attributes
                    lp.screenBrightness = if (value < 0f) -1f else value.coerceIn(0.02f, 1.0f)
                    activity.window.attributes = lp
                    result.success(true)
                }

                "getMusicVolume" -> {
                    val am = activity.getSystemService(Context.AUDIO_SERVICE) as AudioManager
                    val cur = am.getStreamVolume(AudioManager.STREAM_MUSIC).toDouble()
                    val maxVol = am.getStreamMaxVolume(AudioManager.STREAM_MUSIC).coerceAtLeast(1)
                    result.success(cur / maxVol.toDouble())
                }

                "setMusicVolume" -> {
                    val fraction = (call.argument<Number>("volume")?.toDouble() ?: 0.5).coerceIn(0.0, 1.0)
                    val am = activity.getSystemService(Context.AUDIO_SERVICE) as AudioManager
                    val maxVol = am.getStreamMaxVolume(AudioManager.STREAM_MUSIC).coerceAtLeast(1)
                    val target = (fraction * maxVol).toInt().coerceIn(0, maxVol)
                    am.setStreamVolume(AudioManager.STREAM_MUSIC, target, 0)
                    result.success(true)
                }

                "updateMediaSession" -> {
                    val title = call.argument<String>("title") ?: "NEXORA Media"
                    val artist = call.argument<String>("artist") ?: ""
                    val album = call.argument<String>("album") ?: ""
                    val durationMs = (call.argument<Number>("durationMs") ?: 0).toLong()
                    val positionMs = (call.argument<Number>("positionMs") ?: 0).toLong()
                    val isPlaying = call.argument<Boolean>("isPlaying") ?: false
                    val artBytes = call.argument<ByteArray>("artBytes")
                    runCatching {
                        NexoraMediaService.updateNotification(
                            context = activity.applicationContext,
                            title = title,
                            artist = artist,
                            album = album,
                            durationMs = durationMs,
                            positionMs = positionMs,
                            isPlaying = isPlaying,
                            artBytes = artBytes,
                        )
                    }
                    result.success(true)
                }

                "stopMediaSession" -> {
                    runCatching { NexoraMediaService.stopService(activity.applicationContext) }
                    result.success(true)
                }

                else -> result.notImplemented()
            }
        }
    }

    private fun queryVideos(): List<Map<String, Any?>> {
        val list = mutableListOf<Map<String, Any?>>()
        val proj = arrayOf(
            MediaStore.Video.Media._ID,
            MediaStore.Video.Media.DISPLAY_NAME,
            MediaStore.Video.Media.DATA,
            MediaStore.Video.Media.BUCKET_ID,
            MediaStore.Video.Media.BUCKET_DISPLAY_NAME,
            MediaStore.Video.Media.DURATION,
            MediaStore.Video.Media.SIZE,
            MediaStore.Video.Media.WIDTH,
            MediaStore.Video.Media.HEIGHT,
            MediaStore.Video.Media.DATE_MODIFIED,
        )
        runCatching {
            activity.contentResolver.query(
                MediaStore.Video.Media.EXTERNAL_CONTENT_URI,
                proj,
                null,
                null,
                "${MediaStore.Video.Media.DATE_MODIFIED} DESC",
            )?.use { c ->
                val idCol = c.getColumnIndexOrThrow(MediaStore.Video.Media._ID)
                val nameCol = c.getColumnIndexOrThrow(MediaStore.Video.Media.DISPLAY_NAME)
                val dataCol = c.getColumnIndexOrThrow(MediaStore.Video.Media.DATA)
                val bIdCol = c.getColumnIndexOrThrow(MediaStore.Video.Media.BUCKET_ID)
                val bNameCol = c.getColumnIndexOrThrow(MediaStore.Video.Media.BUCKET_DISPLAY_NAME)
                val durCol = c.getColumnIndexOrThrow(MediaStore.Video.Media.DURATION)
                val sizeCol = c.getColumnIndexOrThrow(MediaStore.Video.Media.SIZE)
                val wCol = c.getColumnIndexOrThrow(MediaStore.Video.Media.WIDTH)
                val hCol = c.getColumnIndexOrThrow(MediaStore.Video.Media.HEIGHT)
                val modCol = c.getColumnIndexOrThrow(MediaStore.Video.Media.DATE_MODIFIED)

                while (c.moveToNext() && list.size < 1500) {
                    val id = c.getLong(idCol)
                    val uri = ContentUris.withAppendedId(
                        MediaStore.Video.Media.EXTERNAL_CONTENT_URI,
                        id,
                    ).toString()
                    list.add(
                        mapOf(
                            "uri" to uri,
                            "path" to (c.getString(dataCol) ?: ""),
                            "name" to (c.getString(nameCol) ?: "Video"),
                            "folderId" to (c.getString(bIdCol) ?: "default"),
                            "folderName" to (c.getString(bNameCol) ?: "Videos"),
                            "durationMs" to c.getLong(durCol),
                            "sizeBytes" to c.getLong(sizeCol),
                            "width" to c.getInt(wCol),
                            "height" to c.getInt(hCol),
                            "modifiedMs" to (c.getLong(modCol) * 1000L),
                        ),
                    )
                }
            }
        }
        return list
    }

    private fun queryAudio(): List<Map<String, Any?>> {
        val list = mutableListOf<Map<String, Any?>>()
        val proj = arrayOf(
            MediaStore.Audio.Media._ID,
            MediaStore.Audio.Media.TITLE,
            MediaStore.Audio.Media.DISPLAY_NAME,
            MediaStore.Audio.Media.ARTIST,
            MediaStore.Audio.Media.ALBUM,
            MediaStore.Audio.Media.ALBUM_ID,
            MediaStore.Audio.Media.TRACK,
            MediaStore.Audio.Media.DATA,
            MediaStore.Audio.Media.DURATION,
            MediaStore.Audio.Media.SIZE,
            MediaStore.Audio.Media.DATE_MODIFIED,
        )
        runCatching {
            activity.contentResolver.query(
                MediaStore.Audio.Media.EXTERNAL_CONTENT_URI,
                proj,
                "${MediaStore.Audio.Media.DURATION} > 1000",
                null,
                "${MediaStore.Audio.Media.TITLE} ASC",
            )?.use { c ->
                val idCol = c.getColumnIndexOrThrow(MediaStore.Audio.Media._ID)
                val titleCol = c.getColumnIndexOrThrow(MediaStore.Audio.Media.TITLE)
                val dispCol = c.getColumnIndexOrThrow(MediaStore.Audio.Media.DISPLAY_NAME)
                val artCol = c.getColumnIndexOrThrow(MediaStore.Audio.Media.ARTIST)
                val albCol = c.getColumnIndexOrThrow(MediaStore.Audio.Media.ALBUM)
                val albIdCol = c.getColumnIndexOrThrow(MediaStore.Audio.Media.ALBUM_ID)
                val trkCol = c.getColumnIndexOrThrow(MediaStore.Audio.Media.TRACK)
                val dataCol = c.getColumnIndexOrThrow(MediaStore.Audio.Media.DATA)
                val durCol = c.getColumnIndexOrThrow(MediaStore.Audio.Media.DURATION)
                val sizeCol = c.getColumnIndexOrThrow(MediaStore.Audio.Media.SIZE)
                val modCol = c.getColumnIndexOrThrow(MediaStore.Audio.Media.DATE_MODIFIED)

                while (c.moveToNext() && list.size < 2500) {
                    val id = c.getLong(idCol)
                    val uri = ContentUris.withAppendedId(
                        MediaStore.Audio.Media.EXTERNAL_CONTENT_URI,
                        id,
                    ).toString()
                    val title = c.getString(titleCol)?.takeIf { it.isNotBlank() }
                        ?: c.getString(dispCol)
                        ?: "Track"
                    list.add(
                        mapOf(
                            "uri" to uri,
                            "path" to (c.getString(dataCol) ?: ""),
                            "title" to title,
                            "artist" to (c.getString(artCol) ?: "Unknown Artist"),
                            "album" to (c.getString(albCol) ?: "Unknown Album"),
                            "albumId" to c.getLong(albIdCol).toString(),
                            "track" to c.getInt(trkCol),
                            "durationMs" to c.getLong(durCol),
                            "sizeBytes" to c.getLong(sizeCol),
                            "modifiedMs" to (c.getLong(modCol) * 1000L),
                        ),
                    )
                }
            }
        }
        return list
    }

    private fun loadVideoThumbBytes(uriStr: String?, path: String?): ByteArray? {
        return try {
            val bmp: Bitmap? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q && !uriStr.isNullOrBlank()) {
                activity.contentResolver.loadThumbnail(Uri.parse(uriStr), Size(320, 200), null)
            } else if (!path.isNullOrBlank()) {
                @Suppress("DEPRECATION")
                ThumbnailUtils.createVideoThumbnail(path, MediaStore.Images.Thumbnails.MINI_KIND)
            } else {
                null
            }
            if (bmp == null) return null
            val out = ByteArrayOutputStream()
            bmp.compress(Bitmap.CompressFormat.JPEG, 76, out)
            bmp.recycle()
            out.toByteArray()
        } catch (_: Exception) {
            null
        }
    }

    private fun loadAudioArtBytes(albumId: String?, path: String?): ByteArray? {
        if (!path.isNullOrBlank()) {
            val mmr = MediaMetadataRetriever()
            try {
                mmr.setDataSource(path)
                val embedded = mmr.embeddedPicture
                if (embedded != null && embedded.isNotEmpty()) {
                    return embedded
                }
            } catch (_: Exception) {
            } finally {
                runCatching { mmr.release() }
            }
        }
        if (!albumId.isNullOrBlank()) {
            val artUri = Uri.parse("content://media/external/audio/albumart/$albumId")
            return runCatching {
                activity.contentResolver.openInputStream(artUri)?.use { it.readBytes() }
            }.getOrNull()
        }
        return null
    }
}
