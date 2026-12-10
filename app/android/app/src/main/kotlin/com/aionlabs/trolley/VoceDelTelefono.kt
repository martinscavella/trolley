package com.aionlabs.trolley

import android.os.Handler
import android.os.Looper
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.Locale

/**
 * La voce del telefono (CR-01; tela, 188): «Ascolta» legge la scheda di un
 * luogo con la sintesi vocale di Android. Il testo resta sul telefono.
 * `leggi` risponde quando ha finito, o quando la si ferma. Mai provata su un
 * telefono Android.
 */
class VoceDelTelefono : FlutterPlugin, MethodChannel.MethodCallHandler {
    private lateinit var canale: MethodChannel
    private var sintesi: TextToSpeech? = null
    private var pronta = false
    private var inAttesa: MethodChannel.Result? = null
    private val principale = Handler(Looper.getMainLooper())

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        canale = MethodChannel(binding.binaryMessenger, "trolley/voce")
        canale.setMethodCallHandler(this)
        sintesi = TextToSpeech(binding.applicationContext) { stato ->
            pronta = stato == TextToSpeech.SUCCESS
        }
        sintesi?.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
            override fun onStart(id: String?) {}
            override fun onDone(id: String?) {
                principale.post { finisci() }
            }
            @Deprecated("Deprecated in Java")
            override fun onError(id: String?) {
                principale.post { finisci() }
            }
            override fun onStop(id: String?, interrupted: Boolean) {
                principale.post { finisci() }
            }
        })
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        canale.setMethodCallHandler(null)
        sintesi?.shutdown()
        sintesi = null
    }

    override fun onMethodCall(chiamata: MethodCall, risultato: MethodChannel.Result) {
        when (chiamata.method) {
            "leggi" -> {
                val testo = chiamata.argument<String>("testo")
                val voce = sintesi
                if (testo == null || voce == null || !pronta) {
                    risultato.error("voce", "La voce del telefono non c'è.", null)
                    return
                }
                finisci()
                voce.language = Locale.forLanguageTag(chiamata.argument<String>("lingua") ?: "it-IT")
                inAttesa = risultato
                voce.speak(testo, TextToSpeech.QUEUE_FLUSH, null, "racconto")
            }
            "ferma" -> {
                sintesi?.stop()
                finisci()
                risultato.success(null)
            }
            else -> risultato.notImplemented()
        }
    }

    private fun finisci() {
        inAttesa?.success(null)
        inAttesa = null
    }
}
