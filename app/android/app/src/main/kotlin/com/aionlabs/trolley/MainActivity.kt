package com.aionlabs.trolley

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Il canale `trolley/documenti` (ADR-008), come AppDelegate su iOS.
        flutterEngine.plugins.add(DocumentiDelTelefono())
        // La bussola, per il cono del puntino nella guida.
        flutterEngine.plugins.add(BussolaDelTelefono())
        // La voce, per «Ascolta» nei racconti dei luoghi.
        flutterEngine.plugins.add(VoceDelTelefono())
        // Le foto, per i momenti del racconto del viaggio: non lasciano il telefono.
        flutterEngine.plugins.add(FotoDelTelefono())
    }
}
