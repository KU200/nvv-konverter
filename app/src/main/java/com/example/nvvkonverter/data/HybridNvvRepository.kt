package com.example.nvvkonverter.data

import com.example.nvvkonverter.model.ConversionDirection
import com.example.nvvkonverter.model.ConversionResult
import com.example.nvvkonverter.model.ConversionSource

class HybridNvvRepository(
    val localDataSource: LocalNvvDataSource,
    private val onDeviceService: OnDeviceNvvService,
    private val cloudProService: CloudProService
) {

    suspend fun convert(
        input: String,
        direction: ConversionDirection,
        isProUser: Boolean
    ): ConversionResult {
        val trimmed = input.trim()
        if (trimmed.isEmpty()) {
            return ConversionResult.Error("Bitte gib ein deutsches Verb, eine Nomen-Verb-Verbindung oder einen Satz ein.")
        }

        // 1. Prüfung auf nicht-deutsche Buchstaben (z. B. Kyrillisch, Arabisch) oder reine Zahlen/Symbole
        val hasForeignLetters = trimmed.any { ch ->
            ch.isLetter() && ch !in 'A'..'Z' && ch !in 'a'..'z' && ch !in "äöüÄÖÜß"
        }
        val hasGermanLetter = trimmed.any { ch ->
            ch in 'A'..'Z' || ch in 'a'..'z' || ch in "äöüÄÖÜß"
        }
        if (hasForeignLetters || !hasGermanLetter) {
            return ConversionResult.Error(
                "Ungültige Eingabe: Bitte gib nur deutschen Text ein (keine fremden Alphabete und keine reinen Zahlen/Symbole)."
            )
        }

        // 2. Kurze Eingaben (1–4 Wörter) zuerst in der Offline-Datenbank suchen
        val wordCount = trimmed.split(Regex("\\s+")).size
        if (wordCount <= 4) {
            val matches = localDataSource.searchShortInput(trimmed, direction)
            if (matches.isNotEmpty()) {
                return ConversionResult.DatabaseMatches(matches, direction)
            }
        }

        if (isProUser) {
            return try {
                val (transformed, explanation) = cloudProService.transformWithCloudAi(trimmed, direction)
                ConversionResult.AiTransformation(
                    input = trimmed,
                    outputText = transformed,
                    explanation = explanation,
                    source = ConversionSource.CLOUD_PRO
                )
            } catch (e: Exception) {
                ConversionResult.Error("Cloud-Anfrage fehlgeschlagen: ${e.localizedMessage}")
            }
        }

        // 3. On-Device-KI prüfen; wenn nicht verfügbar, Einzelwörter sauber von ganzen Sätzen trennen
        return when (onDeviceService.checkAvailability()) {
            NanoStatus.Available -> {
                try {
                    val raw = onDeviceService.transformSentence(trimmed, direction)
                    ConversionResult.AiTransformation(
                        input = trimmed,
                        outputText = raw,
                        explanation = "Lokal auf deinem Gerät mit Gemini Nano verarbeitet.",
                        source = ConversionSource.ON_DEVICE_NANO
                    )
                } catch (e: Exception) {
                    ConversionResult.Error("On-Device-KI Fehler: ${e.localizedMessage}")
                }
            }
            NanoStatus.Downloadable -> ConversionResult.Error(
                "Gemini Nano ist auf diesem Gerät verfügbar, muss aber zuerst heruntergeladen werden (siehe Banner oben)."
            )
            NanoStatus.Downloading -> ConversionResult.Error(
                "Gemini Nano wird gerade heruntergeladen. Bitte einen Moment Geduld."
            )
            NanoStatus.Unavailable -> {
                if (wordCount < 3) {
                    ConversionResult.Error(
                        "„$trimmed“ wurde im Offline-Wörterbuch nicht gefunden. Gib ein bekanntes Verb (z. B. „entscheiden“) oder einen ganzen deutschen Satz (ab 3 Wörtern) ein."
                    )
                } else {
                    ConversionResult.PaywallRequired(
                        input = trimmed,
                        reason = "Die Cloud-KI für freie deutsche Sätze ist noch in Planung. Schreib mir gerne an denyskorolenko91@gmail.com, wenn du dir diese Funktion wünschst!"
                    )
                }
            }
        }
    }
}
