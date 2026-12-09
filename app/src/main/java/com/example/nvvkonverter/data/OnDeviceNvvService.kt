package com.example.nvvkonverter.data

import com.example.nvvkonverter.model.ConversionDirection
import com.google.mlkit.genai.common.DownloadStatus
import com.google.mlkit.genai.common.FeatureStatus
import com.google.mlkit.genai.prompt.Generation
import com.google.mlkit.genai.prompt.GenerativeModel
import com.google.mlkit.genai.prompt.TextPart
import com.google.mlkit.genai.prompt.generateContentRequest
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.map

sealed interface NanoStatus {
    data object Available : NanoStatus
    data object Downloadable : NanoStatus
    data object Downloading : NanoStatus
    data object Unavailable : NanoStatus
}

class OnDeviceNvvService {

    private var generativeModel: GenerativeModel? = null

    private fun getOrCreateModel(): GenerativeModel {
        return generativeModel ?: Generation.getClient().also { generativeModel = it }
    }

    suspend fun checkAvailability(): NanoStatus {
        return try {
            when (getOrCreateModel().checkStatus()) {
                FeatureStatus.AVAILABLE -> NanoStatus.Available
                FeatureStatus.DOWNLOADABLE -> NanoStatus.Downloadable
                FeatureStatus.DOWNLOADING -> NanoStatus.Downloading
                else -> NanoStatus.Unavailable
            }
        } catch (_: Exception) {
            NanoStatus.Unavailable
        }
    }

    fun downloadModel(): Flow<String> {
        return getOrCreateModel().download().map { status ->
            when (status) {
                is DownloadStatus.DownloadStarted -> "Modell-Download gestartet..."
                is DownloadStatus.DownloadProgress -> {
                    val mb = status.totalBytesDownloaded / (1024 * 1024)
                    "Lade Gemini Nano: ${mb} MB..."
                }
                DownloadStatus.DownloadCompleted -> "FERTIG"
                is DownloadStatus.DownloadFailed -> "FEHLER: ${status.e.localizedMessage}"
            }
        }
    }

    suspend fun transformSentence(input: String, direction: ConversionDirection): String {
        val taskInstruction = when (direction) {
            ConversionDirection.VERB_TO_NVV ->
                "Wandle das Vollverb im deutschen Satz in eine passende Nomen-Verb-Verbindung (Funktionsverbgefüge) um. Behalte Zeitform, Person und Sinn exakt bei."
            ConversionDirection.NVV_TO_VERB ->
                "Wandle die Nomen-Verb-Verbindung im deutschen Satz in ein präzises Vollverb um. Behalte Zeitform, Person und Sinn exakt bei."
            ConversionDirection.AUTO ->
                "Erkenne, ob der deutsche Text eher ein Vollverb oder eine Nomen-Verb-Verbindung nutzt, und wandle ihn in das jeweils andere Gegenstück um."
        }

        val prompt = """
            Du bist ein deutscher Grammatik-Experte für Niveau B2/C1.
            Aufgabe: $taskInstruction
            
            Beispiele:
            Eingabe: Wir entscheiden morgen über das Budget.
            Umwandlung: Wir treffen morgen eine Entscheidung über das Budget.
            Hinweis: entscheiden -> eine Entscheidung treffen (über + Akk.)
            
            Eingabe: Die Presse übte scharfe Kritik am Gesetz.
            Umwandlung: Die Presse kritisierte das Gesetz scharf.
            Hinweis: Kritik üben an + Dat. -> kritisieren (+ Akk.)
            
            Antworte kurz auf Deutsch im Format:
            Umwandlung: <umgewandelter Satz>
            Hinweis: <kurze Erklärung>
            
            Eingabe: $input
        """.trimIndent()

        val request = generateContentRequest(TextPart(prompt)) {
            temperature = 0.2f
            topK = 16
            candidateCount = 1
        }

        val response = getOrCreateModel().generateContent(request)
        return response.candidates.firstOrNull()?.text
            ?: "Keine Antwort von Gemini Nano erhalten."
    }

    fun close() {
        generativeModel?.close()
        generativeModel = null
    }
}
