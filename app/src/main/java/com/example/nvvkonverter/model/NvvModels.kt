package com.example.nvvkonverter.model

enum class ConversionDirection(val label: String) {
    AUTO("Automatisch"),
    VERB_TO_NVV("Verb → NVV"),
    NVV_TO_VERB("NVV → Verb")
}

enum class ConversionSource(val badgeText: String) {
    LOCAL_DATABASE("Offline-Datenbank (0 €)"),
    ON_DEVICE_NANO("On-Device KI • Gemini Nano (0 €)"),
    CLOUD_PRO("Cloud Pro KI")
}

data class NvvEntry(
    val id: Int,
    val verb: String,
    val nomenVerb: String,
    val searchStems: List<String>,
    val prepositionCase: String,
    val voiceNuance: String,
    val level: String,
    val exampleVerb: String,
    val exampleNvv: String
)

sealed interface ConversionResult {
    data class DatabaseMatches(
        val entries: List<NvvEntry>,
        val direction: ConversionDirection
    ) : ConversionResult

    data class AiTransformation(
        val input: String,
        val outputText: String,
        val explanation: String,
        val source: ConversionSource
    ) : ConversionResult

    data class PaywallRequired(
        val input: String,
        val reason: String
    ) : ConversionResult

    data class Error(val message: String) : ConversionResult
}
