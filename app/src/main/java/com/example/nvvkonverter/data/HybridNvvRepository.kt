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
            return ConversionResult.Error("Bitte gib ein Verb, eine Nomen-Verb-Verbindung oder einen Satz ein.")
        }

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
            NanoStatus.Unavailable -> ConversionResult.PaywallRequired(
                input = trimmed,
                reason = "Die Cloud-KI für freie Sätze ist noch in Planung. Schreib mir gerne an denyskorolenko91@gmail.com, wenn du dir diese Funktion wünschst!"
            )
        }
    }
}
