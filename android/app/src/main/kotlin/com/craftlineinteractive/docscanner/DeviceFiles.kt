package com.craftlineinteractive.docscanner

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.ClipData
import android.content.ContentValues
import android.content.Intent
import android.database.Cursor
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.ImageDecoder
import android.graphics.Paint
import android.graphics.Rect
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.CancellationSignal
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.os.ParcelFileDescriptor
import android.os.ext.SdkExtensions
import android.print.PageRange
import android.print.PrintAttributes
import android.print.PrintDocumentAdapter
import android.print.PrintDocumentInfo
import android.print.PrintManager
import android.provider.DocumentsContract
import android.provider.MediaStore
import android.provider.OpenableColumns
import androidx.core.content.FileProvider
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream
import java.io.IOException
import java.io.InputStream
import java.io.OutputStream
import java.util.concurrent.Executors
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

/**
 * Everything the app does with files outside its private folder: choosing,
 * reading in, sharing, printing and storing for the user. Nothing here needs a
 * storage permission. Error codes are fixed words without names or paths.
 */
class DeviceFiles(private val activity: Activity, messenger: BinaryMessenger) {
    private class Problem(val code: String) : Exception(code)

    private val channel = MethodChannel(messenger, CHANNEL)
    private val work = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())

    /** The one picker or camera that is open, and what to do with its answer. */
    private var waiting: MethodChannel.Result? = null
    private var answer: ((Int, Intent?) -> Any?)? = null
    private var answerInBackground = false

    init {
        channel.setMethodCallHandler { call, result ->
            try {
                handle(call, result)
            } catch (e: Exception) {
                result.error(codeOf(e), null, null)
            }
        }
    }

    fun close() {
        channel.setMethodCallHandler(null)
        waiting = null
        work.shutdown()
    }

    private fun handle(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "pickImages" -> pickImages(call.argument<Int>("max")!!, result)
            "pickFiles" -> pickFiles(result)
            "takePhoto" -> takePhoto(call.argument<String>("path")!!, result)
            "copyIn" -> inBackground(result) {
                copyIn(
                    Uri.parse(call.argument<String>("uri")!!),
                    File(call.argument<String>("path")!!),
                    call.argument<Number>("maxBytes")!!.toLong(),
                )
            }
            "toJpeg" -> inBackground(result) {
                toJpeg(
                    File(call.argument<String>("path")!!),
                    File(call.argument<String>("out")!!),
                    call.argument<Int>("longSide")!!,
                )
            }
            "encodePixels" -> inBackground(result) {
                encodePixels(
                    call.argument<ByteArray>("bgra")!!,
                    call.argument<Int>("width")!!,
                    call.argument<Int>("height")!!,
                    File(call.argument<String>("out")!!),
                )
            }
            "drawSheet" -> inBackground(result) {
                drawSheet(
                    call.argument<List<String>>("paths")!!,
                    call.argument<List<Int>>("places")!!,
                    File(call.argument<String>("out")!!),
                    call.argument<Int>("width")!!,
                    call.argument<Int>("height")!!,
                )
            }
            "joinImages" -> inBackground(result) {
                joinImages(
                    call.argument<List<String>>("paths")!!,
                    File(call.argument<String>("out")!!),
                    call.argument<Int>("width")!!,
                    call.argument<Boolean>("png")!!,
                    call.argument<Int>("quality")!!,
                )
            }
            "share" -> {
                share(call.argument<List<String>>("paths")!!, call.argument<String>("mime")!!)
                result.success(null)
            }
            "open" -> {
                val uri = shared(call.argument<String>("path")!!)
                start(
                    Intent(Intent.ACTION_VIEW)
                        .setDataAndType(uri, call.argument<String>("mime")!!)
                        .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION),
                )
                result.success(null)
            }
            "print" -> {
                print(File(call.argument<String>("path")!!), call.argument<String>("title")!!)
                result.success(null)
            }
            "saveToDownloads" -> saveToDownloads(
                call.argument<List<String>>("paths")!!,
                call.argument<String>("mime")!!,
                result,
            )
            "addToGallery" -> {
                if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) throw Problem("unsupported")
                inBackground(result) {
                    storeAll(
                        call.argument<List<String>>("paths")!!,
                        call.argument<String>("mime")!!,
                        MediaStore.Images.Media.EXTERNAL_CONTENT_URI,
                        Environment.DIRECTORY_PICTURES,
                    )
                }
            }
            else -> result.notImplemented()
        }
    }

    private fun inBackground(result: MethodChannel.Result, job: () -> Any?) {
        work.execute {
            try {
                // The channel cannot send "nothing" as Kotlin has it.
                val value = job().takeIf { it != Unit }
                main.post { result.success(value) }
            } catch (e: Throwable) {
                // Also running out of memory with a huge picture.
                main.post { result.error(codeOf(e), null, null) }
            }
        }
    }

    private fun codeOf(e: Throwable): String = when {
        e is Problem -> e.code
        e is ActivityNotFoundException -> "no_app"
        e is SecurityException -> "denied"
        e is OutOfMemoryError -> "too_large"
        generateSequence(e) { it.cause }.any { it.message?.contains("ENOSPC") == true } -> "full"
        e is IOException -> "unreadable"
        else -> "failed"
    }

    // Choosing and taking

    private fun ask(
        intent: Intent,
        result: MethodChannel.Result,
        background: Boolean = false,
        onAnswer: (Int, Intent?) -> Any?,
    ) {
        if (waiting != null) throw Problem("busy")
        waiting = result
        answer = onAnswer
        answerInBackground = background
        try {
            activity.startActivityForResult(intent, REQUEST)
        } catch (e: Exception) {
            waiting = null
            throw e
        }
    }

    /** `true` when the answer belonged to a picker of this class. */
    fun onActivityResult(request: Int, code: Int, data: Intent?): Boolean {
        if (request != REQUEST) return false
        val result = waiting ?: return true
        val job = answer
        waiting = null
        answer = null
        if (answerInBackground) {
            inBackground(result) { job?.invoke(code, data) }
        } else {
            try {
                result.success(job?.invoke(code, data))
            } catch (e: Exception) {
                result.error(codeOf(e), null, null)
            }
        }
        return true
    }

    private fun pickImages(most: Int, result: MethodChannel.Result) {
        val hasPhotoPicker = Build.VERSION.SDK_INT >= Build.VERSION_CODES.R &&
            SdkExtensions.getExtensionVersion(Build.VERSION_CODES.R) >= 2
        val intent = if (hasPhotoPicker) {
            val limit = min(most, MediaStore.getPickImagesMaxLimit())
            Intent(MediaStore.ACTION_PICK_IMAGES).setType("image/*").apply {
                // A limit of one is not a limit but another picker.
                if (limit > 1) putExtra(MediaStore.EXTRA_PICK_IMAGES_MAX, limit)
            }
        } else {
            openDocuments("image/*", arrayOf("image/*"))
        }
        ask(intent, result, background = true) { code, data -> picked(code, data) }
    }

    private fun pickFiles(result: MethodChannel.Result) =
        ask(
            openDocuments("*/*", arrayOf("application/pdf", "image/*")),
            result,
            background = true,
        ) { code, data -> picked(code, data) }

    private fun openDocuments(type: String, types: Array<String>) =
        Intent(Intent.ACTION_OPEN_DOCUMENT)
            .addCategory(Intent.CATEGORY_OPENABLE)
            .setType(type)
            .putExtra(Intent.EXTRA_MIME_TYPES, types)
            .putExtra(Intent.EXTRA_ALLOW_MULTIPLE, true)

    private fun picked(code: Int, data: Intent?): List<Map<String, Any?>> {
        if (code != Activity.RESULT_OK || data == null) return emptyList()
        val uris = LinkedHashSet<Uri>()
        data.clipData?.let { clip ->
            for (i in 0 until clip.itemCount) clip.getItemAt(i).uri?.let(uris::add)
        }
        data.data?.let(uris::add)
        return uris.map(::describe)
    }

    private fun describe(uri: Uri): Map<String, Any?> {
        var name: String? = null
        var size: Long? = null
        try {
            activity.contentResolver.query(uri, null, null, null, null)?.use { c: Cursor ->
                if (c.moveToFirst()) {
                    val n = c.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                    val s = c.getColumnIndex(OpenableColumns.SIZE)
                    if (n >= 0) name = c.getString(n)
                    if (s >= 0 && !c.isNull(s)) size = c.getLong(s)
                }
            }
        } catch (_: Exception) {
            // The size is counted while copying.
        }
        return mapOf(
            "uri" to uri.toString(),
            "name" to name,
            "bytes" to size,
            "mime" to activity.contentResolver.getType(uri),
        )
    }

    /** Lets the phone's camera app write a photo to [path]. */
    private fun takePhoto(path: String, result: MethodChannel.Result) {
        val uri = shared(path)
        val intent = Intent(MediaStore.ACTION_IMAGE_CAPTURE)
            .putExtra(MediaStore.EXTRA_OUTPUT, uri)
            .addFlags(
                Intent.FLAG_GRANT_WRITE_URI_PERMISSION or Intent.FLAG_GRANT_READ_URI_PERMISSION,
            )
        intent.clipData = ClipData.newRawUri(null, uri)
        ask(intent, result) { code, _ ->
            code == Activity.RESULT_OK && File(path).length() > 0
        }
    }

    // Reading in

    private fun copyIn(uri: Uri, to: File, most: Long): Long {
        // Only files another app handed over, never this app's own.
        if (uri.scheme != "content" || uri.authority == authority) throw Problem("unreadable")
        to.parentFile?.mkdirs()
        try {
            val from = activity.contentResolver.openInputStream(uri) ?: throw Problem("unreadable")
            from.use { input ->
                FileOutputStream(to).use { return copy(input, it, most) }
            }
        } catch (e: Exception) {
            to.delete()
            throw if (e is IllegalArgumentException || e is IllegalStateException) {
                Problem("unreadable")
            } else {
                e
            }
        }
    }

    private fun copy(from: InputStream, to: OutputStream, most: Long = Long.MAX_VALUE): Long {
        val buffer = ByteArray(256 * 1024)
        var sum = 0L
        while (true) {
            val n = from.read(buffer)
            if (n < 0) return sum
            sum += n
            if (sum > most) throw Problem("too_large")
            to.write(buffer, 0, n)
        }
    }

    /** Pictures only Android can read, such as HEIC. The result has no metadata. */
    private fun toJpeg(from: File, to: File, longSide: Int) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.P) throw Problem("unsupported")
        val bitmap = try {
            ImageDecoder.decodeBitmap(ImageDecoder.createSource(from)) { decoder, info, _ ->
                decoder.allocator = ImageDecoder.ALLOCATOR_SOFTWARE
                decoder.setTargetColorSpace(
                    android.graphics.ColorSpace.get(android.graphics.ColorSpace.Named.SRGB),
                )
                val scale = longSide.toDouble() / max(info.size.width, info.size.height)
                if (scale < 1) {
                    decoder.setTargetSize(
                        max(1, (info.size.width * scale).roundToInt()),
                        max(1, (info.size.height * scale).roundToInt()),
                    )
                }
            }
        } catch (e: IOException) {
            throw Problem("unreadable")
        }
        try {
            FileOutputStream(to).use { bitmap.compress(Bitmap.CompressFormat.JPEG, 95, it) }
        } finally {
            bitmap.recycle()
        }
    }

    /** Writes a drawn page, four bytes per pixel with blue first, as a JPEG. */
    private fun encodePixels(bgra: ByteArray, width: Int, height: Int, to: File) {
        for (i in bgra.indices step 4) {
            val blue = bgra[i]
            bgra[i] = bgra[i + 2]
            bgra[i + 2] = blue
        }
        val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        try {
            bitmap.copyPixelsFromBuffer(java.nio.ByteBuffer.wrap(bgra))
            FileOutputStream(to).use { bitmap.compress(Bitmap.CompressFormat.JPEG, 92, it) }
        } finally {
            bitmap.recycle()
        }
    }

    private fun drawSheet(
        paths: List<String>,
        places: List<Int>,
        to: File,
        width: Int,
        height: Int,
    ) {
        val sheet = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        try {
            val canvas = Canvas(sheet)
            canvas.drawColor(Color.WHITE)
            val paint = Paint(Paint.FILTER_BITMAP_FLAG)
            for ((i, path) in paths.withIndex()) {
                val picture = BitmapFactory.decodeFile(path) ?: throw Problem("unreadable")
                val (x, y, w, h) = places.subList(i * 4, i * 4 + 4)
                canvas.drawBitmap(picture, null, Rect(x, y, x + w, y + h), paint)
                picture.recycle()
            }
            FileOutputStream(to).use { sheet.compress(Bitmap.CompressFormat.JPEG, 95, it) }
        } finally {
            sheet.recycle()
        }
    }

    /** All pages below each other in one picture. Returns its height. */
    private fun joinImages(
        paths: List<String>,
        to: File,
        wanted: Int,
        png: Boolean,
        quality: Int,
    ): Int {
        val sizes = paths.map { path ->
            BitmapFactory.Options().apply {
                inJustDecodeBounds = true
                BitmapFactory.decodeFile(path, this)
                if (outWidth <= 0 || outHeight <= 0) throw Problem("unreadable")
            }
        }
        val tall = sizes.sumOf { it.outHeight.toDouble() / it.outWidth }
        // As sharp as memory and the JPEG format allow.
        val width = min(
            wanted.toDouble(),
            min(MOST_HEIGHT / tall, Math.sqrt(MOST_PIXELS / tall)),
        ).toInt()
        if (width < 200) throw Problem("too_large")
        val tops = ArrayList<Int>()
        var height = 0
        for (s in sizes) {
            tops.add(height)
            height += max(1, (width.toDouble() * s.outHeight / s.outWidth).roundToInt())
        }
        tops.add(height)
        val all = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        try {
            val canvas = Canvas(all)
            canvas.drawColor(Color.WHITE)
            val paint = Paint(Paint.FILTER_BITMAP_FLAG)
            for ((i, path) in paths.withIndex()) {
                val options = BitmapFactory.Options()
                options.inSampleSize = max(1, Integer.highestOneBit(max(1, sizes[i].outWidth / width)))
                val page = BitmapFactory.decodeFile(path, options) ?: throw Problem("unreadable")
                canvas.drawBitmap(page, null, Rect(0, tops[i], width, tops[i + 1]), paint)
                page.recycle()
            }
            val format = if (png) Bitmap.CompressFormat.PNG else Bitmap.CompressFormat.JPEG
            FileOutputStream(to).use { all.compress(format, quality, it) }
        } finally {
            all.recycle()
        }
        return height
    }

    // Giving away

    private val authority get() = "${activity.packageName}.files"

    /** Only folders listed in file_paths.xml can be shared. */
    private fun shared(path: String): Uri =
        try {
            FileProvider.getUriForFile(activity, authority, File(path))
        } catch (_: IllegalArgumentException) {
            throw Problem("denied")
        }

    private fun start(intent: Intent) = activity.startActivity(intent)

    private fun share(paths: List<String>, mime: String) {
        val uris = ArrayList(paths.map(::shared))
        val intent = if (uris.size == 1) {
            Intent(Intent.ACTION_SEND).putExtra(Intent.EXTRA_STREAM, uris.first())
        } else {
            Intent(Intent.ACTION_SEND_MULTIPLE)
                .putParcelableArrayListExtra(Intent.EXTRA_STREAM, uris)
        }
        val clip = ClipData.newRawUri(null, uris.first())
        for (uri in uris.drop(1)) clip.addItem(ClipData.Item(uri))
        intent.setType(mime).addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        intent.clipData = clip
        start(Intent.createChooser(intent, null))
    }

    private fun print(file: File, title: String) {
        val manager = activity.getSystemService(Activity.PRINT_SERVICE) as? PrintManager
            ?: throw Problem("no_app")
        manager.print(
            title,
            object : PrintDocumentAdapter() {
                override fun onLayout(
                    old: PrintAttributes?,
                    new: PrintAttributes,
                    cancel: CancellationSignal,
                    callback: LayoutResultCallback,
                    extras: Bundle?,
                ) {
                    if (cancel.isCanceled) return callback.onLayoutCancelled()
                    callback.onLayoutFinished(
                        PrintDocumentInfo.Builder("$title.pdf")
                            .setContentType(PrintDocumentInfo.CONTENT_TYPE_DOCUMENT)
                            .build(),
                        old != new,
                    )
                }

                override fun onWrite(
                    pages: Array<out PageRange>,
                    to: ParcelFileDescriptor,
                    cancel: CancellationSignal,
                    callback: WriteResultCallback,
                ) {
                    try {
                        FileInputStream(file).use { from ->
                            FileOutputStream(to.fileDescriptor).use { copy(from, it) }
                        }
                        callback.onWriteFinished(arrayOf(PageRange.ALL_PAGES))
                    } catch (_: IOException) {
                        callback.onWriteFailed(null)
                    }
                }
            },
            null,
        )
    }

    private fun saveToDownloads(paths: List<String>, mime: String, result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            return inBackground(result) {
                storeAll(
                    paths,
                    mime,
                    MediaStore.Downloads.EXTERNAL_CONTENT_URI,
                    Environment.DIRECTORY_DOWNLOADS,
                )
                true
            }
        }
        // Older phones would need a storage permission; there the user chooses.
        ask(Intent(Intent.ACTION_OPEN_DOCUMENT_TREE), result, background = true) { code, data ->
            val tree = data?.data
            if (code != Activity.RESULT_OK || tree == null) return@ask false
            val folder = DocumentsContract.buildDocumentUriUsingTree(
                tree,
                DocumentsContract.getTreeDocumentId(tree),
            )
            for (path in paths) {
                val file = File(path)
                val target = DocumentsContract.createDocument(
                    activity.contentResolver, folder, mime, file.name,
                ) ?: throw Problem("denied")
                write(file, target)
            }
            true
        }
    }

    private fun write(file: File, target: Uri) {
        try {
            FileInputStream(file).use { from ->
                (activity.contentResolver.openOutputStream(target) ?: throw Problem("denied"))
                    .use { copy(from, it) }
            }
        } catch (e: Exception) {
            // No half file for the user to find.
            try {
                if (DocumentsContract.isDocumentUri(activity, target)) {
                    DocumentsContract.deleteDocument(activity.contentResolver, target)
                } else {
                    activity.contentResolver.delete(target, null, null)
                }
            } catch (_: Exception) {
            }
            throw e
        }
    }

    /** Hidden from other apps until complete. A failure takes back all files. */
    private fun storeAll(paths: List<String>, mime: String, into: Uri, folder: String) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) throw Problem("unsupported")
        val resolver = activity.contentResolver
        val done = ArrayList<Uri>()
        try {
            for (path in paths) {
                val file = File(path)
                val target = resolver.insert(
                    into,
                    ContentValues().apply {
                        put(MediaStore.MediaColumns.DISPLAY_NAME, file.name)
                        put(MediaStore.MediaColumns.MIME_TYPE, mime)
                        put(MediaStore.MediaColumns.RELATIVE_PATH, "$folder/$FOLDER")
                        put(MediaStore.MediaColumns.IS_PENDING, 1)
                    },
                ) ?: throw Problem("failed")
                done.add(target)
                write(file, target)
            }
            for (target in done) {
                resolver.update(
                    target,
                    ContentValues().apply { put(MediaStore.MediaColumns.IS_PENDING, 0) },
                    null,
                    null,
                )
            }
        } catch (e: Exception) {
            for (target in done) {
                try {
                    resolver.delete(target, null, null)
                } catch (_: Exception) {
                }
            }
            throw e
        }
    }

    private companion object {
        const val CHANNEL = "com.craftlineinteractive.docscanner/files"
        const val FOLDER = "Doc Scanner"
        const val REQUEST = 4711
        const val MOST_HEIGHT = 60000.0
        const val MOST_PIXELS = 30_000_000.0
    }
}
