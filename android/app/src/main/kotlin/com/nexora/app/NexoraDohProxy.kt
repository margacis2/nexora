package com.nexora.app

import android.content.Context
import android.os.Handler
import android.os.Looper
import androidx.webkit.ProxyConfig
import androidx.webkit.ProxyController
import androidx.webkit.WebViewFeature
import java.io.BufferedInputStream
import java.io.ByteArrayOutputStream
import java.io.IOException
import java.io.InputStream
import java.io.OutputStream
import java.net.HttpURLConnection
import java.net.InetAddress
import java.net.InetSocketAddress
import java.net.Proxy
import java.net.ServerSocket
import java.net.Socket
import java.net.URL
import java.util.Locale
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean

/**
 * Lightweight local HTTP/HTTPS CONNECT loopback proxy resolving hostnames via
 * DNS-over-HTTPS (RFC 8484 wireformat) and attached to WebViews via
 * [ProxyController]. Affects app WebViews only, never system-wide DNS.
 */
class NexoraDohProxy(private val context: Context) {

    data class DnsCacheEntry(
        val addresses: List<InetAddress>,
        val expiresAtMs: Long,
    )

    private val running = AtomicBoolean(false)
    private val cache = ConcurrentHashMap<String, DnsCacheEntry>()
    private var serverSocket: ServerSocket? = null
    private var acceptThread: Thread? = null
    private var workers: ExecutorService? = null

    @Volatile
    private var activeDohUrl: String? = null

    @Volatile
    private var activePort: Int = -1

    @Volatile
    private var fallbackToSystemDns: Boolean = true

    fun start(
        dohUrl: String,
        fallbackSystem: Boolean = true,
        onComplete: (Boolean, Int, String?) -> Unit,
    ) {
        if (!WebViewFeature.isFeatureSupported(WebViewFeature.PROXY_OVERRIDE)) {
            onComplete(false, -1, "WebView ProxyController PROXY_OVERRIDE is not supported on this device.")
            return
        }
        val cleanUrl = dohUrl.trim()
        if (!cleanUrl.startsWith("https://")) {
            onComplete(false, -1, "DoH URL must use https://")
            return
        }

        stopInternal(clearProxy = false)
        cache.clear()
        activeDohUrl = cleanUrl
        fallbackToSystemDns = fallbackSystem

        try {
            val server = ServerSocket(0, 64, InetAddress.getLoopbackAddress())
            serverSocket = server
            val port = server.localPort
            activePort = port
            running.set(true)
            val pool = Executors.newCachedThreadPool()
            workers = pool

            acceptThread = Thread {
                while (running.get() && !server.isClosed) {
                    try {
                        val client = server.accept()
                        pool.execute { handleClient(client) }
                    } catch (_: IOException) {
                        if (!running.get()) break
                    }
                }
            }.apply {
                name = "NexoraDohAccept"
                isDaemon = true
                start()
            }

            val config = ProxyConfig.Builder()
                .addProxyRule("127.0.0.1:$port")
                .addBypassRule("127.0.0.1")
                .addBypassRule("localhost")
                .build()

            val mainHandler = Handler(Looper.getMainLooper())
            mainHandler.post {
                try {
                    ProxyController.getInstance().setProxyOverride(
                        config,
                        { r -> mainHandler.post(r) },
                        { onComplete(true, port, null) },
                    )
                } catch (e: Throwable) {
                    stopInternal(clearProxy = false)
                    onComplete(false, -1, e.message ?: "Failed to attach WebView ProxyController")
                }
            }
        } catch (e: Throwable) {
            stopInternal(clearProxy = false)
            onComplete(false, -1, e.message ?: "Failed to bind loopback DoH proxy")
        }
    }

    fun stop(onComplete: (() -> Unit)? = null) {
        stopInternal(clearProxy = true, onComplete = onComplete)
    }

    private fun stopInternal(clearProxy: Boolean, onComplete: (() -> Unit)? = null) {
        running.set(false)
        activePort = -1
        try {
            serverSocket?.close()
        } catch (_: Exception) {
        }
        serverSocket = null
        workers?.shutdownNow()
        workers = null

        val hasProxyFeature = runCatching {
            WebViewFeature.isFeatureSupported(WebViewFeature.PROXY_OVERRIDE)
        }.getOrDefault(false)
        if (clearProxy && hasProxyFeature) {
            val mainHandler = Handler(Looper.getMainLooper())
            mainHandler.post {
                try {
                    ProxyController.getInstance().clearProxyOverride(
                        { r -> mainHandler.post(r) },
                        { onComplete?.invoke() },
                    )
                } catch (_: Throwable) {
                    onComplete?.invoke()
                }
            }
        } else {
            onComplete?.invoke()
        }
    }

    fun status(): Map<String, Any?> = mapOf(
        "active" to running.get(),
        "port" to activePort,
        "dohUrl" to activeDohUrl,
        "supported" to WebViewFeature.isFeatureSupported(WebViewFeature.PROXY_OVERRIDE),
    )

    fun testResolve(dohUrl: String, domain: String): Map<String, Any?> {
        val started = System.currentTimeMillis()
        return try {
            val ips = queryDoh(dohUrl.trim(), domain.trim())
            val elapsed = System.currentTimeMillis() - started
            if (ips.isEmpty()) {
                mapOf(
                    "success" to false,
                    "latencyMs" to elapsed,
                    "error" to "No A/AAAA records returned by DoH endpoint.",
                )
            } else {
                mapOf(
                    "success" to true,
                    "ips" to ips.map { it.hostAddress },
                    "latencyMs" to elapsed,
                )
            }
        } catch (e: Exception) {
            mapOf(
                "success" to false,
                "latencyMs" to (System.currentTimeMillis() - started),
                "error" to (e.message ?: "DoH resolution failed"),
            )
        }
    }

    private fun handleClient(client: Socket) {
        try {
            client.soTimeout = 20_000
            val input = BufferedInputStream(client.getInputStream())
            val output = client.getOutputStream()

            val headerLines = readHttpHeaders(input)
            if (headerLines.isEmpty()) {
                client.close()
                return
            }

            val requestLine = headerLines.first()
            val parts = requestLine.split(' ')
            if (parts.size < 3) {
                client.close()
                return
            }

            val method = parts[0].uppercase(Locale.US)
            val target = parts[1]

            if (method == "CONNECT") {
                val (host, port) = parseHostPort(target, 443)
                val upstream = connectViaDoh(host, port)
                if (upstream == null) {
                    output.write("HTTP/1.1 502 Bad Gateway\r\nConnection: close\r\n\r\n".toByteArray())
                    output.flush()
                    client.close()
                    return
                }
                output.write("HTTP/1.1 200 Connection Established\r\nProxy-Agent: NexoraDoH\r\n\r\n".toByteArray())
                output.flush()
                relayBidirectional(client, input, output, upstream)
            } else {
                val parsed = runCatching { URL(target) }.getOrNull()
                val hostHeader = headerLines.firstOrNull {
                    it.startsWith("Host:", ignoreCase = true)
                }?.substringAfter(':')?.trim()
                val host = parsed?.host ?: hostHeader?.substringBefore(':') ?: ""
                val port = when {
                    parsed != null && parsed.port > 0 -> parsed.port
                    target.startsWith("https://", ignoreCase = true) -> 443
                    else -> 80
                }
                if (host.isEmpty()) {
                    client.close()
                    return
                }
                val upstream = connectViaDoh(host, port)
                if (upstream == null) {
                    output.write("HTTP/1.1 502 Bad Gateway\r\nConnection: close\r\n\r\n".toByteArray())
                    output.flush()
                    client.close()
                    return
                }
                val pathAndQuery = if (parsed != null) {
                    buildString {
                        append(if (parsed.path.isNullOrEmpty()) "/" else parsed.path)
                        if (!parsed.query.isNullOrEmpty()) append("?${parsed.query}")
                    }
                } else {
                    target
                }
                val rebuilt = StringBuilder()
                rebuilt.append("$method $pathAndQuery ${parts[2]}\r\n")
                for (i in 1 until headerLines.size) {
                    val h = headerLines[i]
                    if (!h.startsWith("Proxy-", ignoreCase = true)) {
                        rebuilt.append(h).append("\r\n")
                    }
                }
                rebuilt.append("\r\n")
                val upOut = upstream.getOutputStream()
                upOut.write(rebuilt.toString().toByteArray(Charsets.ISO_8859_1))
                upOut.flush()
                relayBidirectional(client, input, output, upstream)
            }
        } catch (_: Exception) {
            try {
                client.close()
            } catch (_: Exception) {
            }
        }
    }

    private fun connectViaDoh(host: String, port: Int): Socket? {
        val addresses = resolveHost(host)
        for (addr in addresses) {
            val s = Socket()
            try {
                s.connect(InetSocketAddress(addr, port), 8_000)
                s.soTimeout = 30_000
                return s
            } catch (_: Exception) {
                try {
                    s.close()
                } catch (_: Exception) {
                }
            }
        }
        return null
    }

    private fun resolveHost(host: String): List<InetAddress> {
        val clean = host.trim().lowercase(Locale.US)
        val ipLiteral = parseIpLiteralOrNull(clean)
        if (ipLiteral != null) return listOf(ipLiteral)

        val now = System.currentTimeMillis()
        val cached = cache[clean]
        if (cached != null && cached.expiresAtMs > now) {
            return cached.addresses
        }

        val dohUrl = activeDohUrl
        if (!dohUrl.isNullOrBlank()) {
            try {
                val resolved = queryDoh(dohUrl, clean)
                if (resolved.isNotEmpty()) {
                    if (cache.size > 512) cache.clear()
                    cache[clean] = DnsCacheEntry(resolved, now + 60_000L)
                    return resolved
                }
            } catch (_: Exception) {
            }
        }

        if (fallbackToSystemDns) {
            return runCatching { InetAddress.getAllByName(clean).toList() }
                .getOrDefault(emptyList())
        }
        return emptyList()
    }

    private fun parseIpLiteralOrNull(host: String): InetAddress? {
        val v4 = Regex("""^\d{1,3}(\.\d{1,3}){3}$""")
        if (v4.matches(host) || host.contains(":")) {
            return runCatching { InetAddress.getByName(host) }.getOrNull()
        }
        return null
    }

    private fun queryDoh(dohUrl: String, domain: String): List<InetAddress> {
        val dnsPacket = buildDnsAQuery(domain)
        val conn = (URL(dohUrl).openConnection(Proxy.NO_PROXY) as HttpURLConnection).apply {
            requestMethod = "POST"
            connectTimeout = 5_000
            readTimeout = 5_000
            doOutput = true
            setRequestProperty("Content-Type", "application/dns-message")
            setRequestProperty("Accept", "application/dns-message")
        }
        return try {
            conn.outputStream.use { it.write(dnsPacket) }
            if (conn.responseCode !in 200..299) return emptyList()
            val body = conn.inputStream.use { it.readBytes() }
            parseDnsResponseIps(body)
        } finally {
            conn.disconnect()
        }
    }

    private fun buildDnsAQuery(domain: String): ByteArray {
        val out = ByteArrayOutputStream()
        // Header: ID=0x1234, Flags=0x0100 (standard query, RD=1), QDCOUNT=1
        out.write(0x12)
        out.write(0x34)
        out.write(0x01)
        out.write(0x00)
        out.write(0x00)
        out.write(0x01)
        out.write(0x00)
        out.write(0x00)
        out.write(0x00)
        out.write(0x00)
        out.write(0x00)
        out.write(0x00)

        for (label in domain.split('.').filter { it.isNotEmpty() }) {
            val bytes = label.toByteArray(Charsets.US_ASCII)
            out.write(bytes.size.coerceAtMost(63))
            out.write(bytes, 0, bytes.size.coerceAtMost(63))
        }
        out.write(0x00) // Root label
        out.write(0x00)
        out.write(0x01) // QTYPE = A (1)
        out.write(0x00)
        out.write(0x01) // QCLASS = IN (1)
        return out.toByteArray()
    }

    private fun parseDnsResponseIps(msg: ByteArray): List<InetAddress> {
        if (msg.size < 12) return emptyList()
        val qdCount = ((msg[4].toInt() and 0xFF) shl 8) or (msg[5].toInt() and 0xFF)
        val anCount = ((msg[6].toInt() and 0xFF) shl 8) or (msg[7].toInt() and 0xFF)
        var pos = 12

        fun skipName() {
            while (pos < msg.size) {
                val len = msg[pos].toInt() and 0xFF
                if (len == 0) {
                    pos++
                    break
                }
                if ((len and 0xC0) == 0xC0) {
                    pos += 2
                    break
                }
                pos += 1 + len
            }
        }

        for (i in 0 until qdCount) {
            skipName()
            pos += 4 // QTYPE + QCLASS
        }

        val ips = mutableListOf<InetAddress>()
        for (i in 0 until anCount) {
            if (pos >= msg.size) break
            skipName()
            if (pos + 10 > msg.size) break
            val type = ((msg[pos].toInt() and 0xFF) shl 8) or (msg[pos + 1].toInt() and 0xFF)
            val rdLength = ((msg[pos + 8].toInt() and 0xFF) shl 8) or (msg[pos + 9].toInt() and 0xFF)
            pos += 10
            if (pos + rdLength > msg.size) break
            if ((type == 1 && rdLength == 4) || (type == 28 && rdLength == 16)) {
                val addrBytes = msg.copyOfRange(pos, pos + rdLength)
                runCatching { InetAddress.getByAddress(addrBytes) }.getOrNull()?.let(ips::add)
            }
            pos += rdLength
        }
        return ips
    }

    private fun readHttpHeaders(input: BufferedInputStream): List<String> {
        val lines = mutableListOf<String>()
        val lineBuf = ByteArrayOutputStream()
        while (true) {
            val b = input.read()
            if (b == -1) break
            if (b == '\n'.code) {
                val raw = lineBuf.toByteArray()
                lineBuf.reset()
                var str = String(raw, Charsets.ISO_8859_1)
                if (str.endsWith("\r")) str = str.dropLast(1)
                if (str.isEmpty()) break
                lines.add(str)
            } else {
                lineBuf.write(b)
                if (lineBuf.size() > 16 * 1024) break
            }
        }
        return lines
    }

    private fun parseHostPort(target: String, defaultPort: Int): Pair<String, Int> {
        val lastColon = target.lastIndexOf(':')
        if (lastColon <= 0 || target.endsWith("]")) {
            return target.trim('[', ']') to defaultPort
        }
        val host = target.substring(0, lastColon).trim('[', ']')
        val port = target.substring(lastColon + 1).toIntOrNull() ?: defaultPort
        return host to port
    }

    private fun relayBidirectional(
        client: Socket,
        clientIn: InputStream,
        clientOut: OutputStream,
        upstream: Socket,
    ) {
        val upIn = upstream.getInputStream()
        val upOut = upstream.getOutputStream()

        val t1 = Thread {
            pipe(clientIn, upOut)
            runCatching { upstream.shutdownOutput() }
        }
        val t2 = Thread {
            pipe(upIn, clientOut)
            runCatching { client.shutdownOutput() }
        }
        t1.start()
        t2.start()
        runCatching { t1.join() }
        runCatching { t2.join() }
        runCatching { client.close() }
        runCatching { upstream.close() }
    }

    private fun pipe(src: InputStream, dst: OutputStream) {
        val buf = ByteArray(16 * 1024)
        try {
            while (true) {
                val n = src.read(buf)
                if (n <= 0) break
                dst.write(buf, 0, n)
                dst.flush()
            }
        } catch (_: Exception) {
        }
    }
}
