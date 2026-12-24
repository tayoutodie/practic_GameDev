package ru.practice.coinquest.network

import java.io.Closeable
import java.net.InetSocketAddress
import java.net.Socket
import java.util.concurrent.LinkedBlockingQueue
import java.util.concurrent.atomic.AtomicBoolean

/** Desktop JVM example: never access SpriteBatch or UI from this worker.
 * Supply onMain = { task -> Gdx.app.postRunnable(task) } from CoinQuest.create(). */
class ScoreClient(private val host: String, private val port: Int = 7778,
                  private val onMain: (Runnable) -> Unit,
                  private val onScore: (Int) -> Unit,
                  private val onError: (String) -> Unit) : Closeable {
    private val open = AtomicBoolean(true)
    private val queue = LinkedBlockingQueue<String>(16)
    private val socket = Socket()
    private val thread = Thread({
        try {
            socket.connect(InetSocketAddress(host, port), 3000)
            socket.soTimeout = 3000
            val reader = socket.getInputStream().bufferedReader()
            val writer = socket.getOutputStream().bufferedWriter()
            while (open.get()) {
                val command = queue.take()
                writer.write(command); writer.newLine(); writer.flush()
                val value = reader.readLine()?.toIntOrNull() ?: error("Invalid answer")
                onMain(Runnable { if (open.get()) onScore(value) })
            }
        } catch (e: Exception) {
            if (open.get()) onMain(Runnable { onError(e.message ?: "Network error") })
        } finally { open.set(false); socket.close() }
    }, "coinquest-network").apply { isDaemon = true; start() }
    fun refresh(): Boolean = open.get() && queue.offer("GET")
    override fun close() { open.set(false); socket.close(); thread.interrupt() }
}
