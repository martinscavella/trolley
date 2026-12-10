package com.aionlabs.trolley

import android.Manifest
import android.app.Activity
import android.content.ContentUris
import android.content.Context
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.media.ExifInterface
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import android.util.Size
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.PluginRegistry
import java.io.ByteArrayOutputStream
import java.util.concurrent.Executors

/**
 * Le foto del telefono, per i momenti del racconto del viaggio (CR-08; 10,
 * regola 11), come FotoDelTelefono.swift. Non lasciano il telefono: si
 * leggono solo quando e dove sono state scattate, e un'anteprima. Mai
 * provata su un telefono Android.
 */
class FotoDelTelefono :
    FlutterPlugin,
    ActivityAware,
    MethodChannel.MethodCallHandler,
    PluginRegistry.RequestPermissionsResultListener {

    private lateinit var canale: MethodChannel
    private lateinit var contesto: Context
    private var attivita: Activity? = null
    private var legame: ActivityPluginBinding? = null
    private var inAttesa: MethodChannel.Result? = null
    private val lavoro = Executors.newSingleThreadExecutor()
    private val principale = Handler(Looper.getMainLooper())

    private val codice = 7310

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        contesto = binding.applicationContext
        canale = MethodChannel(binding.binaryMessenger, "trolley/foto")
        canale.setMethodCallHandler(this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        canale.setMethodCallHandler(null)
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        attivita = binding.activity
        legame = binding
        binding.addRequestPermissionsResultListener(this)
    }

    override fun onDetachedFromActivity() {
        legame?.removeRequestPermissionsResultListener(this)
        legame = null
        attivita = null
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) =
        onAttachedToActivity(binding)

    override fun onDetachedFromActivityForConfigChanges() = onDetachedFromActivity()

    private fun concesso(permesso: String) =
        contesto.checkSelfPermission(permesso) == PackageManager.PERMISSION_GRANTED

    private val preferenze get() = contesto.getSharedPreferences("trolley_foto", Context.MODE_PRIVATE)

    private fun stato(): String = when {
        Build.VERSION.SDK_INT >= 33 && concesso(Manifest.permission.READ_MEDIA_IMAGES) -> "tutte"
        Build.VERSION.SDK_INT < 33 && concesso(Manifest.permission.READ_EXTERNAL_STORAGE) -> "tutte"
        Build.VERSION.SDK_INT >= 34 &&
            concesso(Manifest.permission.READ_MEDIA_VISUAL_USER_SELECTED) -> "alcune"
        preferenze.getBoolean("chiesto", false) -> "negato"
        else -> "nonChiesto"
    }

    private fun daChiedere(): Array<String> = when {
        Build.VERSION.SDK_INT >= 34 -> arrayOf(
            Manifest.permission.READ_MEDIA_IMAGES,
            Manifest.permission.READ_MEDIA_VISUAL_USER_SELECTED,
            Manifest.permission.ACCESS_MEDIA_LOCATION,
        )
        Build.VERSION.SDK_INT >= 33 -> arrayOf(
            Manifest.permission.READ_MEDIA_IMAGES,
            Manifest.permission.ACCESS_MEDIA_LOCATION,
        )
        Build.VERSION.SDK_INT >= 29 -> arrayOf(
            Manifest.permission.READ_EXTERNAL_STORAGE,
            Manifest.permission.ACCESS_MEDIA_LOCATION,
        )
        else -> arrayOf(Manifest.permission.READ_EXTERNAL_STORAGE)
    }

    override fun onMethodCall(chiamata: MethodCall, risultato: MethodChannel.Result) {
        when (chiamata.method) {
            "permesso" -> risultato.success(stato())
            "chiediPermesso" -> {
                val a = attivita
                if (a == null || inAttesa != null) {
                    risultato.success(stato())
                    return
                }
                preferenze.edit().putBoolean("chiesto", true).apply()
                inAttesa = risultato
                a.requestPermissions(daChiedere(), codice)
            }
            "scattate" -> {
                val da = (chiamata.argument<Number>("da") ?: 0).toLong()
                val a = (chiamata.argument<Number>("a") ?: 0).toLong()
                lavoro.execute {
                    val elenco = try { scattate(da, a) } catch (_: Exception) { emptyList() }
                    principale.post { risultato.success(elenco) }
                }
            }
            "anteprima" -> {
                val id = chiamata.argument<String>("id")
                val lato = chiamata.argument<Int>("lato") ?: 600
                if (id == null) {
                    risultato.error("argomenti", null, null)
                    return
                }
                lavoro.execute {
                    val dati = try { anteprima(id, lato) } catch (_: Exception) { null }
                    principale.post { risultato.success(dati) }
                }
            }
            else -> risultato.notImplemented()
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ): Boolean {
        if (requestCode != codice) return false
        inAttesa?.success(stato())
        inAttesa = null
        return true
    }

    /** Solo quando e dove: il resto della foto non si legge. */
    private fun scattate(da: Long, a: Long): List<Map<String, Any>> {
        if (stato() == "negato" || stato() == "nonChiesto") return emptyList()
        val elenco = mutableListOf<Map<String, Any>>()
        val colonne = arrayOf(MediaStore.Images.Media._ID, MediaStore.Images.Media.DATE_TAKEN)
        contesto.contentResolver.query(
            MediaStore.Images.Media.EXTERNAL_CONTENT_URI,
            colonne,
            "${MediaStore.Images.Media.DATE_TAKEN} >= ? AND ${MediaStore.Images.Media.DATE_TAKEN} < ?",
            arrayOf(da.toString(), a.toString()),
            "${MediaStore.Images.Media.DATE_TAKEN} ASC",
        )?.use { righe ->
            val colId = righe.getColumnIndexOrThrow(MediaStore.Images.Media._ID)
            val colIl = righe.getColumnIndexOrThrow(MediaStore.Images.Media.DATE_TAKEN)
            while (righe.moveToNext()) {
                val id = righe.getLong(colId)
                val riga = mutableMapOf<String, Any>("id" to id.toString(), "il" to righe.getLong(colIl))
                dove(id)?.let { (lat, lon) ->
                    riga["lat"] = lat
                    riga["lon"] = lon
                }
                elenco.add(riga)
            }
        }
        return elenco
    }

    /** Dove è stata scattata, dall'EXIF dell'originale (serve ACCESS_MEDIA_LOCATION). */
    private fun dove(id: Long): Pair<Double, Double>? {
        var uri = ContentUris.withAppendedId(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, id)
        if (Build.VERSION.SDK_INT >= 29) {
            if (!concesso(Manifest.permission.ACCESS_MEDIA_LOCATION)) return null
            uri = MediaStore.setRequireOriginal(uri)
        }
        return try {
            contesto.contentResolver.openInputStream(uri)?.use { flusso ->
                val coordinate = FloatArray(2)
                if (ExifInterface(flusso).getLatLong(coordinate)) {
                    Pair(coordinate[0].toDouble(), coordinate[1].toDouble())
                } else {
                    null
                }
            }
        } catch (_: Exception) {
            null
        }
    }

    private fun anteprima(id: String, lato: Int): ByteArray? {
        val numero = id.toLongOrNull() ?: return null
        val uri = ContentUris.withAppendedId(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, numero)
        val corto = lato.coerceIn(64, 2000)
        val immagine: Bitmap = if (Build.VERSION.SDK_INT >= 29) {
            contesto.contentResolver.loadThumbnail(uri, Size(corto * 2, corto * 2), null)
        } else {
            @Suppress("DEPRECATION")
            MediaStore.Images.Thumbnails.getThumbnail(
                contesto.contentResolver, numero, MediaStore.Images.Thumbnails.MINI_KIND, null,
            ) ?: return null
        }
        val uscita = ByteArrayOutputStream()
        immagine.compress(Bitmap.CompressFormat.JPEG, 82, uscita)
        return uscita.toByteArray()
    }
}
