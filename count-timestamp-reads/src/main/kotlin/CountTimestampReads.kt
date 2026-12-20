import java.nio.file.Files
import java.util.UUID
import kotlin.io.path.createTempDirectory
import kotlin.io.path.writeText
import kotlin.time.measureTimedValue

/** Counts the `lastModified()` calls in one sort of n files by timestamp. */
fun main() {
    for (n in listOf(100, 1_000, 10_000)) {
        val directory = createTempDirectory("fus")
        repeat(n) {
            val id = UUID.randomUUID()
            directory.resolve("$id-$id.kotlin-profile").writeText("x")
            // Distinct timestamps, as files written by separate builds have.
            if (n <= 1_000) Thread.sleep(1)
        }
        val files = Files.newDirectoryStream(directory).use { stream -> stream.map { it.toFile() } }
        var calls = 0
        val (_, duration) = measureTimedValue {
            // The same call as in BuildSessionLogger.listProfileFiles.
            files.sortedBy {
                calls++
                it.lastModified()
            }
        }
        println("n=$n lastModified calls=$calls sort ms=${duration.inWholeMilliseconds}")
    }
}
