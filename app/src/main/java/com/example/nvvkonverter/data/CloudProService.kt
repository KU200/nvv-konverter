package com.example.nvvkonverter.data

import com.example.nvvkonverter.model.ConversionDirection
import kotlinx.coroutines.delay

class CloudProService {
    suspend fun transformWithCloudAi(
        input: String,
        direction: ConversionDirection
    ): Pair<String, String> {
        delay(500)
        return "Cloud-KI Antwort für: \"$input\"" to
            "Später über dein Backend angebunden."
    }
}
