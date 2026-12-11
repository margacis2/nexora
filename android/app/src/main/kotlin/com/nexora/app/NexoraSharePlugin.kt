package com.nexora.app

import android.content.Context
import android.net.nsd.NsdManager
import android.net.nsd.NsdServiceInfo
import android.os.Environment
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject
import java.io.BufferedInputStream
import java.io.BufferedOutputStream
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream
import java.net.InetSocketAddress
import java.net.ServerSocket
import java.net.Socket
import java.security.MessageDigest
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean

/**
 * Lightweight local-network device discovery (mDNS/NSD `_nexora._tcp.`) and
 * SHA-256 verified TCP file transfer plugin with zero external dependencies.
 */
class NexoraSharePlugin(private val context: Context) {
    companion object {
        const val CHANNEL = "com.nexora.app/share"
        private const val SERVICE_TYPE = "_nexora._tcp."
    }

    private lateinit var channel: MethodChannel
    private val nsdManager by lazy {
        context.getSystemService(Context.NSD_SERVICE) as NsdManager
    }
    private val mainHandler = Handler(Looper.getMainLooper())
    private val executor = Executors.newCachedThreadPool()

    private var serverSocket: ServerSocket? = null
    private val serverRunning = AtomicBoolean(false)
    private var activePairingCode: String = ""
    private var registrationListener: NsdManager.RegistrationListener? = null
    private var discoveryListener: NsdManager.DiscoveryListener? = null

    fun register(messenger: BinaryMessenger) {
        channel = MethodChannel(messenger, CHANNEL)
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "startReceiver" -> {
                    val deviceName = call.argument<String>("deviceName") ?: "NEXORA Device"
                    val pairingCode = call.argument<String>("pairingCode") ?: "0000"
                    startReceiver(deviceName, pairingCode, result)
                }

                "stopReceiver" -> {
                    stopReceiver()
                    result.success(true)
                }

                "startDiscovery" -> {
                    startDiscovery()
                    result.success(true)
                }

                "stopDiscovery" -> {
                    stopDiscovery()
                    result.success(true)
                }

                "sendFile" -> {
                    val host = call.argument<String>("host") ?: ""
                    val port = (call.argument<Number>("port") ?: 0).toInt()
                    val filePath = call.argument<String>("filePath") ?: ""
                    val pairingCode = call.argument<String>("pairingCode") ?: ""
                    if (host.isBlank() || port <= 0 || filePath.isBlank()) {
                        result.error("INVALID_ARGS", "Missing host, port, or filePath", null)
                        return@setMethodCallHandler
                    }
                    executor.execute {
                        sendFileTcp(host, port, filePath, pairingCode, result)
                    }
                }

                else -> result.notImplemented()
            }
        }
    }

    private fun startReceiver(
        deviceName: String,
        pairingCode: String,
        result: MethodChannel.Result,
    ) {
        stopReceiver()
        activePairingCode = pairingCode
        try {
            val ss = ServerSocket(0)
            serverSocket = ss
            serverRunning.set(true)
            val boundPort = ss.localPort

            executor.execute {
                while (serverRunning.get() && !ss.isClosed) {
                    try {
                        val client = ss.accept()
                        executor.execute { handleIncomingClient(client) }
                    } catch (_: Throwable) {
                        break
                    }
                }
            }

            val info = NsdServiceInfo().apply {
                serviceName = deviceName.take(40)
                serviceType = SERVICE_TYPE
                port = boundPort
            }
            val listener = object : NsdManager.RegistrationListener {
                override fun onServiceRegistered(nsdServiceInfo: NsdServiceInfo) {
                    mainHandler.post {
                        runCatching {
                            channel.invokeMethod(
                                "onReceiverState",
                                mapOf(
                                    "active" to true,
                                    "port" to boundPort,
                                    "serviceName" to nsdServiceInfo.serviceName,
                                ),
                            )
                        }
                    }
                }

                override fun onRegistrationFailed(serviceInfo: NsdServiceInfo, errorCode: Int) {}
                override fun onServiceUnregistered(arg0: NsdServiceInfo) {}
                override fun onUnregistrationFailed(serviceInfo: NsdServiceInfo, errorCode: Int) {}
            }
            registrationListener = listener
            nsdManager.registerService(info, NsdManager.PROTOCOL_DNS_SD, listener)
            result.success(boundPort)
        } catch (e: Exception) {
            result.error("SHARE_START_ERR", e.message, null)
        }
    }

    private fun stopReceiver() {
        serverRunning.set(false)
        runCatching { serverSocket?.close() }
        serverSocket = null
        registrationListener?.let { l ->
            runCatching { nsdManager.unregisterService(l) }
        }
        registrationListener = null
    }

    private fun startDiscovery() {
        stopDiscovery()
        val listener = object : NsdManager.DiscoveryListener {
            override fun onDiscoveryStarted(regType: String) {}
            override fun onServiceFound(service: NsdServiceInfo) {
                if (service.serviceType != SERVICE_TYPE) return
                @Suppress("DEPRECATION")
                nsdManager.resolveService(
                    service,
                    object : NsdManager.ResolveListener {
                        override fun onResolveFailed(serviceInfo: NsdServiceInfo, errorCode: Int) {}
                        override fun onServiceResolved(resolved: NsdServiceInfo) {
                            @Suppress("DEPRECATION")
                            val host = resolved.host?.hostAddress ?: return
                            val port = resolved.port
                            val name = resolved.serviceName
                            mainHandler.post {
                                runCatching {
                                    channel.invokeMethod(
                                        "onPeerFound",
                                        mapOf(
                                            "name" to name,
                                            "host" to host,
                                            "port" to port,
                                        ),
                                    )
                                }
                            }
                        }
                    },
                )
            }

            override fun onServiceLost(service: NsdServiceInfo) {
                mainHandler.post {
                    runCatching {
                        channel.invokeMethod("onPeerLost", mapOf("name" to service.serviceName))
                    }
                }
            }

            override fun onDiscoveryStopped(serviceType: String) {}
            override fun onStartDiscoveryFailed(serviceType: String, errorCode: Int) {
                runCatching { nsdManager.stopServiceDiscovery(this) }
            }

            override fun onStopDiscoveryFailed(serviceType: String, errorCode: Int) {
                runCatching { nsdManager.stopServiceDiscovery(this) }
            }
        }
        discoveryListener = listener
        runCatching {
            nsdManager.discoverServices(SERVICE_TYPE, NsdManager.PROTOCOL_DNS_SD, listener)
        }
    }

    private fun stopDiscovery() {
        discoveryListener?.let { l ->
            runCatching { nsdManager.stopServiceDiscovery(l) }
        }
        discoveryListener = null
    }

    private fun handleIncomingClient(socket: Socket) {
        socket.use { s ->
            val input = BufferedInputStream(s.getInputStream())
            val headerBytes = ArrayList<Byte>()
            while (true) {
                val b = input.read()
                if (b == -1 || b == '\n'.code) break
                headerBytes.add(b.toByte())
                if (headerBytes.size > 16384) return
            }
            val headerStr = String(headerBytes.toByteArray(), Charsets.UTF_8)
            val meta = runCatching { JSONObject(headerStr) }.getOrNull() ?: return
            val code = meta.optString("pairingCode")
            if (activePairingCode.isNotEmpty() && code != activePairingCode) {
                s.getOutputStream().write("ERR_PAIRING\n".toByteArray())
                return
            }

            val rawName = File(meta.optString("fileName", "received.bin")).name
            val safeName = rawName.replace(Regex("[^a-zA-Z0-9._-]"), "_")
            val expectedSize = meta.optLong("size", -1L)
            val expectedSha = meta.optString("sha256", "")
            if (expectedSize < 0) return

            val dlRoot = File(
                Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS),
                "Nexora/Share",
            )
            if (!dlRoot.exists()) dlRoot.mkdirs()
            val partFile = File(dlRoot, "$safeName.part")
            val finalFile = File(dlRoot, safeName)

            val digest = MessageDigest.getInstance("SHA-256")
            var received = 0L
            val buf = ByteArray(64 * 1024)
            FileOutputStream(partFile).use { fos ->
                while (received < expectedSize) {
                    val toRead = minOf(buf.size.toLong(), expectedSize - received).toInt()
                    val n = input.read(buf, 0, toRead)
                    if (n <= 0) break
                    fos.write(buf, 0, n)
                    digest.update(buf, 0, n)
                    received += n
                }
            }

            val actualSha = digest.digest().joinToString("") { "%02x".format(it) }
            if (received == expectedSize &&
                (expectedSha.isEmpty() || expectedSha.equals(actualSha, ignoreCase = true))
            ) {
                if (finalFile.exists()) finalFile.delete()
                partFile.renameTo(finalFile)
                s.getOutputStream().write("OK\n".toByteArray())
                mainHandler.post {
                    runCatching {
                        channel.invokeMethod(
                            "onFileReceived",
                            mapOf(
                                "fileName" to safeName,
                                "path" to finalFile.absolutePath,
                                "size" to received,
                                "sha256" to actualSha,
                            ),
                        )
                    }
                }
            } else {
                partFile.delete()
                s.getOutputStream().write("ERR_HASH\n".toByteArray())
            }
        }
    }

    private fun sendFileTcp(
        host: String,
        port: Int,
        filePath: String,
        pairingCode: String,
        result: MethodChannel.Result,
    ) {
        try {
            val file = File(filePath)
            if (!file.exists() || !file.isFile) {
                mainHandler.post { result.error("FILE_NOT_FOUND", "File missing", null) }
                return
            }
            val sha = sha256File(file)
            val total = file.length()

            Socket().use { s ->
                s.connect(InetSocketAddress(host, port), 8000)
                val out = BufferedOutputStream(s.getOutputStream())
                val header = JSONObject().apply {
                    put("fileName", file.name)
                    put("size", total)
                    put("sha256", sha)
                    put("pairingCode", pairingCode)
                }.toString() + "\n"
                out.write(header.toByteArray(Charsets.UTF_8))
                out.flush()

                val buf = ByteArray(64 * 1024)
                var sent = 0L
                val startNs = System.nanoTime()
                FileInputStream(file).use { fis ->
                    while (true) {
                        val n = fis.read(buf)
                        if (n <= 0) break
                        out.write(buf, 0, n)
                        sent += n
                        val elapsedSec = maxOf(0.001, (System.nanoTime() - startNs) / 1e9)
                        val bps = (sent / elapsedSec).toLong()
                        mainHandler.post {
                            runCatching {
                                channel.invokeMethod(
                                    "onTransferProgress",
                                    mapOf(
                                        "fileName" to file.name,
                                        "sent" to sent,
                                        "total" to total,
                                        "bps" to bps,
                                    ),
                                )
                            }
                        }
                    }
                }
                out.flush()
                val resp = s.getInputStream().bufferedReader().readLine() ?: ""
                mainHandler.post {
                    if (resp == "OK") {
                        result.success(mapOf("ok" to true, "bytes" to sent, "sha256" to sha))
                    } else {
                        result.error("TRANSFER_REJECTED", "Receiver responded: $resp", null)
                    }
                }
            }
        } catch (e: Exception) {
            mainHandler.post { result.error("SEND_ERR", e.message, null) }
        }
    }

    private fun sha256File(file: File): String {
        val digest = MessageDigest.getInstance("SHA-256")
        val buf = ByteArray(64 * 1024)
        FileInputStream(file).use { fis ->
            while (true) {
                val n = fis.read(buf)
                if (n <= 0) break
                digest.update(buf, 0, n)
            }
        }
        return digest.digest().joinToString("") { "%02x".format(it) }
    }
}
