// Paket adınız (com.karaosman.turkiye_radyo)
package com.karaosman.turkiye_radyo

// 1. Flutter'ın standart Activity'sini import ediyoruz
import io.flutter.embedding.android.FlutterActivity
// 2. Flutter motorunu (Engine) import ediyoruz
import io.flutter.embedding.engine.FlutterEngine
// 3. Tüm eklentileri kaydeden 'GeneratedPluginRegistrant'ı import ediyoruz
import io.flutter.plugins.GeneratedPluginRegistrant

class MainActivity: FlutterActivity() {

    // 4. 'configureFlutterEngine' metodunu override ediyoruz
    // Bu metod, 'audio_service' ve 'google_mobile_ads' gibi
    // tüm eklentilerin motor başladığında kaydedilmesini sağlar.
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        GeneratedPluginRegistrant.registerWith(flutterEngine)
    }
}