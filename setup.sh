#!/usr/bin/env bash
set -e

mkdir -p .github/workflows
mkdir -p app/src/main/java/com/example/nvvkonverter/model
mkdir -p app/src/main/java/com/example/nvvkonverter/data
mkdir -p app/src/main/java/com/example/nvvkonverter/ui
mkdir -p app/src/main/res/drawable

cat << 'EOF' > settings.gradle.kts
pluginManagement {
    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}
dependencyResolutionManagement {
    repositoriesMode.set(RepositoriesMode.FAIL_ON_PROJECT_REPOS)
    repositories {
        google()
        mavenCentral()
    }
}
rootProject.name = "NvvKonverter"
include(":app")
EOF

cat << 'EOF' > build.gradle.kts
plugins {
    id("com.android.application") version "8.11.2" apply false
    id("org.jetbrains.kotlin.android") version "2.1.0" apply false
    id("org.jetbrains.kotlin.plugin.compose") version "2.1.0" apply false
}
EOF

cat << 'EOF' > gradle.properties
org.gradle.jvmargs=-Xmx2048m -Dfile.encoding=UTF-8
android.useAndroidX=true
kotlin.code.style=official
android.nonTransitiveRClass=true
EOF

cat << 'EOF' > app/build.gradle.kts
plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    id("org.jetbrains.kotlin.plugin.compose")
}

android {
    namespace = "com.example.nvvkonverter"
    compileSdk = 36

    defaultConfig {
        applicationId = "de.korolenko.nvvkonverter"
        minSdk = 26
        targetSdk = 36
        versionCode = 1
        versionName = "1.0"
    }

    signingConfigs {
        create("release") {
            val keystorePath = System.getenv("KEYSTORE_FILE")
            if (!keystorePath.isNullOrEmpty()) {
                storeFile = file(keystorePath)
                storePassword = System.getenv("KEYSTORE_PASSWORD")
                keyAlias = System.getenv("KEY_ALIAS")
                keyPassword = System.getenv("KEY_PASSWORD")
            }
        }
    }

    buildTypes {
        release {
            isMinifyEnabled = false
            signingConfig = signingConfigs.getByName("release")
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = "17"
    }

    buildFeatures {
        compose = true
    }
}

dependencies {
    implementation("androidx.core:core-ktx:1.15.0")
    implementation("androidx.lifecycle:lifecycle-runtime-ktx:2.8.7")
    implementation("androidx.activity:activity-compose:1.10.1")
    implementation(platform("androidx.compose:compose-bom:2025.12.01"))
    implementation("androidx.compose.ui:ui")
    implementation("androidx.compose.ui:ui-graphics")
    implementation("androidx.compose.material3:material3")
    implementation("androidx.lifecycle:lifecycle-viewmodel-compose:2.8.7")
    implementation("com.google.mlkit:genai-prompt:1.0.0-beta5")
}
EOF

cat << 'EOF' > app/src/main/AndroidManifest.xml
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android">

    <uses-permission android:name="android.permission.INTERNET" />

    <application
        android:allowBackup="true"
        android:icon="@drawable/ic_launcher"
        android:label="NVV-Konverter"
        android:supportsRtl="true"
        android:theme="@android:style/Theme.Material.Light.NoActionBar">
        <activity
            android:name=".MainActivity"
            android:exported="true">
            <intent-filter>
                <action android:name="android.intent.action.MAIN" />
                <category android:name="android.intent.category.LAUNCHER" />
            </intent-filter>
        </activity>
    </application>
</manifest>
EOF

cat << 'EOF' > app/src/main/res/drawable/ic_launcher.xml
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="108dp"
    android:height="108dp"
    android:viewportWidth="108"
    android:viewportHeight="108">
    <path
        android:fillColor="#1E5AA8"
        android:pathData="M0,0h108v108h-108z" />
    <path
        android:fillColor="#FFFFFF"
        android:pathData="M30,36 L44,36 L64,62 L64,36 L76,36 L76,72 L62,72 L42,46 L42,72 L30,72 Z" />
</vector>
EOF

cat << 'EOF' > .github/workflows/build-aab.yml
name: Build AAB & APK

on:
  workflow_dispatch:

jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-java@v4
        with:
          distribution: temurin
          java-version: 17
      - name: Setup Gradle
        uses: gradle/actions/setup-gradle@v6
        with:
          gradle-version: '8.13'
      - name: Decode Keystore if present
        env:
          KEYSTORE_BASE64: ${{ secrets.KEYSTORE_BASE64 }}
        run: |
          if [ -n "$KEYSTORE_BASE64" ]; then
            echo "$KEYSTORE_BASE64" | base64 -d > app/release.jks
            echo "KEYSTORE_FILE=release.jks" >> $GITHUB_ENV
          fi
      - name: Build Debug APK & Release AAB
        env:
          KEYSTORE_PASSWORD: ${{ secrets.KEYSTORE_PASSWORD }}
          KEY_ALIAS: ${{ secrets.KEY_ALIAS }}
          KEY_PASSWORD: ${{ secrets.KEY_PASSWORD }}
        run: gradle assembleDebug bundleRelease
      - uses: actions/upload-artifact@v4
        with:
          name: nvv-konverter-builds
          path: |
            app/build/outputs/bundle/release/*.aab
            app/build/outputs/apk/debug/*.apk
EOF

cat << 'EOF' > app/src/main/java/com/example/nvvkonverter/model/NvvModels.kt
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
EOF

cat << 'EOF' > app/src/main/java/com/example/nvvkonverter/data/LocalNvvDataSource.kt
package com.example.nvvkonverter.data

import com.example.nvvkonverter.model.ConversionDirection
import com.example.nvvkonverter.model.NvvEntry

class LocalNvvDataSource {

    val allEntries: List<NvvEntry> = listOf(
        NvvEntry(1, "entscheiden", "eine Entscheidung treffen", listOf("entscheid", "entscheidung"), "über + Akk.", "Aktiv", "B2",
            "Der Vorstand entscheidet heute über den Plan.", "Der Vorstand trifft heute eine Entscheidung über den Plan."),
        NvvEntry(2, "kritisieren", "Kritik üben", listOf("kritisier", "kritik"), "an + Dat.", "Aktiv", "B2",
            "Die Presse kritisiert die neue Regelung.", "Die Presse übt Kritik an der neuen Regelung."),
        NvvEntry(3, "beantragen", "einen Antrag stellen", listOf("beantrag", "antrag"), "auf + Akk.", "Aktiv", "B2",
            "Sie beantragt ein Stipendium.", "Sie stellt einen Antrag auf ein Stipendium."),
        NvvEntry(4, "vereinbaren", "eine Vereinbarung treffen", listOf("vereinbar", "vereinbarung"), "mit + Dat. / über + Akk.", "Aktiv", "B2",
            "Beide Firmen vereinbaren einen Termin.", "Beide Firmen treffen eine Vereinbarung über einen Termin."),
        NvvEntry(5, "diskutieren", "eine Diskussion führen", listOf("diskutier", "diskussion"), "über + Akk.", "Aktiv", "B2",
            "Wir diskutieren lange über das Thema.", "Wir führen eine lange Diskussion über das Thema."),
        NvvEntry(6, "informieren", "Auskunft erteilen", listOf("informier", "auskunft"), "über + Akk.", "Aktiv (formell)", "C1",
            "Das Amt informiert die Bürger.", "Das Amt erteilt den Bürgern Auskunft."),
        NvvEntry(7, "abstimmen lassen", "zur Abstimmung bringen", listOf("abstimm", "abstimmung"), "über + Akk.", "Kausativ", "C1",
            "Die Vorsitzende lässt über den Antrag abstimmen.", "Die Vorsitzende bringt den Antrag zur Abstimmung."),
        NvvEntry(8, "abgestimmt werden", "zur Abstimmung kommen", listOf("abstimm", "abstimmung"), "–", "Passiv-Ersatz", "C1",
            "Über das Gesetz wird morgen abgestimmt.", "Das Gesetz kommt morgen zur Abstimmung."),
        NvvEntry(9, "beachten", "Rücksicht nehmen", listOf("beacht", "rücksicht", "rücksichtnehm"), "auf + Akk.", "Aktiv", "B2",
            "Bitte beachten Sie die Nachbarn.", "Bitte nehmen Sie Rücksicht auf die Nachbarn."),
        NvvEntry(10, "zweifeln", "in Zweifel ziehen", listOf("zweifel"), "Akkusativ", "Aktiv (gehoben)", "C1",
            "Niemand zweifelt an seiner Kompetenz.", "Niemand zieht seine Kompetenz in Zweifel."),
        NvvEntry(11, "beenden", "zu Ende bringen", listOf("beend", "ende"), "Akkusativ", "Aktiv", "B2",
            "Er beendet das Projekt pünktlich.", "Er bringt das Projekt pünktlich zu Ende."),
        NvvEntry(12, "ablehnen", "auf Ablehnung stoßen", listOf("ablehn", "ablehnung"), "bei + Dat.", "Passiv-Ersatz", "C1",
            "Der Vorschlag wird vom Team abgelehnt.", "Der Vorschlag stößt beim Team auf Ablehnung."),
        NvvEntry(13, "helfen", "Hilfe leisten", listOf("helf", "hilf", "hilfe"), "Dativ", "Aktiv", "B2",
            "Die Nachbarn helfen der Familie sofort.", "Die Nachbarn leisten der Familie sofort Hilfe."),
        NvvEntry(14, "fragen", "eine Frage stellen", listOf("frag", "frage"), "an + Akk. / Dat.", "Aktiv", "B1",
            "Der Student fragt die Professorin.", "Der Student stellt der Professorin eine Frage."),
        NvvEntry(15, "antworten", "eine Antwort geben", listOf("antwort"), "auf + Akk.", "Aktiv", "B1",
            "Sie antwortet mir sehr schnell.", "Sie gibt mir sehr schnell eine Antwort."),
        NvvEntry(16, "versprechen", "ein Versprechen geben", listOf("versprech", "versprich", "versprechen"), "Dativ", "Aktiv", "B2",
            "Er verspricht ihr Pünktlichkeit.", "Er gibt ihr das Versprechen, pünktlich zu sein."),
        NvvEntry(17, "vorschlagen", "einen Vorschlag machen", listOf("vorschlag", "schläg"), "Dativ", "Aktiv", "B2",
            "Ich schlage euch eine Pause vor.", "Ich mache euch einen Vorschlag für eine Pause."),
        NvvEntry(18, "beeinflussen", "Einfluss nehmen / ausüben", listOf("beeinfluss", "einfluss"), "auf + Akk.", "Aktiv", "C1",
            "Medien beeinflussen die öffentliche Meinung.", "Medien üben Einfluss auf die öffentliche Meinung aus."),
        NvvEntry(19, "verhandeln", "Verhandlungen führen", listOf("verhandel", "verhandl", "verhandlung"), "mit + Dat. / über + Akk.", "Aktiv", "C1",
            "Die Gewerkschaft verhandelt über höhere Löhne.", "Die Gewerkschaft führt Verhandlungen über höhere Löhne."),
        NvvEntry(20, "beweisen", "unter Beweis stellen", listOf("beweis", "bewies"), "Akkusativ", "Aktiv (gehoben)", "C1",
            "Sie beweist ihr Talent im Wettbewerb.", "Sie stellt ihr Talent im Wettbewerb unter Beweis."),
        NvvEntry(21, "anklagen", "Anklage erheben", listOf("anklag", "anklage"), "gegen + Akk.", "Aktiv (Justiz)", "C1",
            "Die Staatsanwaltschaft klagt den Verdächtigen an.", "Die Staatsanwaltschaft erhebt Anklage gegen den Verdächtigen."),
        NvvEntry(22, "verantwortlich machen", "zur Verantwortung ziehen", listOf("verantwort"), "Akkusativ / für + Akk.", "Aktiv", "C1",
            "Man macht den Manager für den Fehler verantwortlich.", "Man zieht den Manager für den Fehler zur Verantwortung."),
        NvvEntry(23, "verstehen", "Verständnis zeigen / aufbringen", listOf("versteh", "verständnis"), "für + Akk.", "Aktiv", "B2",
            "Sie versteht seine schwierige Lage.", "Sie bringt Verständnis für seine schwierige Lage auf."),
        NvvEntry(24, "anfangen / beginnen", "den Anfang machen", listOf("anfang", "beginn", "anfäng"), "mit + Dat.", "Aktiv", "B2",
            "Wer fängt mit der Präsentation an?", "Wer macht den Anfang mit der Präsentation?"),
        NvvEntry(25, "lösen", "eine Lösung finden", listOf("lös", "lösung"), "für + Akk.", "Aktiv", "B2",
            "Gemeinsam lösen wir das Problem.", "Gemeinsam finden wir eine Lösung für das Problem.")
    )

    fun searchShortInput(query: String, direction: ConversionDirection): List<NvvEntry> {
        val clean = query.trim().lowercase()
        if (clean.isEmpty()) return emptyList()

        return allEntries.filter { entry ->
            val verbMatch = entry.verb.lowercase().contains(clean) ||
                entry.searchStems.any { stem -> clean.contains(stem) }
            val nvvMatch = entry.nomenVerb.lowercase().contains(clean) ||
                entry.searchStems.any { stem -> clean.contains(stem) }

            when (direction) {
                ConversionDirection.VERB_TO_NVV -> verbMatch
                ConversionDirection.NVV_TO_VERB -> nvvMatch
                ConversionDirection.AUTO -> verbMatch || nvvMatch
            }
        }
    }
}
EOF

cat << 'EOF' > app/src/main/java/com/example/nvvkonverter/data/OnDeviceNvvService.kt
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
EOF

cat << 'EOF' > app/src/main/java/com/example/nvvkonverter/data/CloudProService.kt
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
EOF

cat << 'EOF' > app/src/main/java/com/example/nvvkonverter/data/HybridNvvRepository.kt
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
EOF

cat << 'EOF' > app/src/main/java/com/example/nvvkonverter/ui/MainViewModel.kt
package com.example.nvvkonverter.ui

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.example.nvvkonverter.data.CloudProService
import com.example.nvvkonverter.data.HybridNvvRepository
import com.example.nvvkonverter.data.LocalNvvDataSource
import com.example.nvvkonverter.data.NanoStatus
import com.example.nvvkonverter.data.OnDeviceNvvService
import com.example.nvvkonverter.model.ConversionDirection
import com.example.nvvkonverter.model.ConversionResult
import com.example.nvvkonverter.model.NvvEntry
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch

data class MainUiState(
    val inputText: String = "",
    val direction: ConversionDirection = ConversionDirection.AUTO,
    val isProUser: Boolean = false,
    val isLoading: Boolean = false,
    val nanoStatus: NanoStatus = NanoStatus.Unavailable,
    val nanoDownloadMessage: String? = null,
    val result: ConversionResult? = null,
    val showLockedDialog: Boolean = false,
    val lockedFeatureTitle: String = "Geplante Funktion",
    val selectedTab: Int = 0,
    val dictionaryFilter: String = "",
    val dictionaryEntries: List<NvvEntry> = emptyList()
)

class MainViewModel : ViewModel() {

    private val localDataSource = LocalNvvDataSource()
    private val onDeviceService = OnDeviceNvvService()
    private val cloudProService = CloudProService()
    private val repository = HybridNvvRepository(localDataSource, onDeviceService, cloudProService)

    private val _uiState = MutableStateFlow(
        MainUiState(dictionaryEntries = localDataSource.allEntries)
    )
    val uiState: StateFlow<MainUiState> = _uiState.asStateFlow()

    init {
        checkNanoAvailability()
    }

    private fun checkNanoAvailability() {
        viewModelScope.launch {
            val status = onDeviceService.checkAvailability()
            _uiState.update { it.copy(nanoStatus = status) }
        }
    }

    fun onInputChange(text: String) {
        _uiState.update { it.copy(inputText = text) }
    }

    fun onDirectionChange(direction: ConversionDirection) {
        _uiState.update { it.copy(direction = direction) }
    }

    fun onTabSelected(index: Int) {
        _uiState.update { it.copy(selectedTab = index) }
    }

    fun onDictionaryFilterChange(query: String) {
        val filtered = if (query.isBlank()) {
            localDataSource.allEntries
        } else {
            localDataSource.searchShortInput(query, ConversionDirection.AUTO)
        }
        _uiState.update { it.copy(dictionaryFilter = query, dictionaryEntries = filtered) }
    }

    fun convert() {
        val state = _uiState.value
        viewModelScope.launch {
            _uiState.update { it.copy(isLoading = true, result = null) }
            val res = repository.convert(state.inputText, state.direction, state.isProUser)
            _uiState.update {
                it.copy(
                    isLoading = false,
                    result = res,
                    showLockedDialog = res is ConversionResult.PaywallRequired,
                    lockedFeatureTitle = if (res is ConversionResult.PaywallRequired) {
                        "Cloud-KI Satzumwandlung"
                    } else {
                        it.lockedFeatureTitle
                    }
                )
            }
        }
    }

    fun downloadGeminiNano() {
        viewModelScope.launch {
            _uiState.update { it.copy(nanoStatus = NanoStatus.Downloading) }
            onDeviceService.downloadModel().collect { msg ->
                if (msg == "FERTIG") {
                    _uiState.update { it.copy(nanoStatus = NanoStatus.Available, nanoDownloadMessage = null) }
                } else {
                    _uiState.update { it.copy(nanoDownloadMessage = msg) }
                }
            }
        }
    }

    fun openLockedDialog(featureTitle: String) {
        _uiState.update {
            it.copy(
                showLockedDialog = true,
                lockedFeatureTitle = featureTitle
            )
        }
    }

    fun dismissLockedDialog() {
        _uiState.update { it.copy(showLockedDialog = false) }
    }

    override fun onCleared() {
        super.onCleared()
        onDeviceService.close()
    }
}
EOF

cat << 'EOF' > app/src/main/java/com/example/nvvkonverter/ui/NvvAppScreen.kt
package com.example.nvvkonverter.ui

import android.content.ActivityNotFoundException
import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.widget.Toast
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.lifecycle.viewmodel.compose.viewModel
import com.example.nvvkonverter.data.NanoStatus
import com.example.nvvkonverter.model.ConversionDirection
import com.example.nvvkonverter.model.ConversionResult
import com.example.nvvkonverter.model.NvvEntry

private const val CONTACT_EMAIL = "denyskorolenko91@gmail.com"

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun NvvAppScreen(vm: MainViewModel = viewModel()) {
    val state by vm.uiState.collectAsState()
    val context = LocalContext.current

    Scaffold(
        topBar = {
            TopAppBar(
                title = { Text("NVV-Konverter") },
                actions = {
                    FilledTonalButton(
                        onClick = { vm.openLockedDialog("Geplante Pro-Funktionen") },
                        modifier = Modifier.padding(end = 8.dp),
                        contentPadding = PaddingValues(horizontal = 12.dp, vertical = 6.dp)
                    ) {
                        Text("🔒 Bald verfügbar")
                    }
                }
            )
        },
        bottomBar = {
            NavigationBar {
                NavigationBarItem(
                    selected = state.selectedTab == 0,
                    onClick = { vm.onTabSelected(0) },
                    icon = { Text("⇄") },
                    label = { Text("Konverter") }
                )
                NavigationBarItem(
                    selected = state.selectedTab == 1,
                    onClick = { vm.onTabSelected(1) },
                    icon = { Text("📖") },
                    label = { Text("Wörterbuch") }
                )
                NavigationBarItem(
                    selected = state.selectedTab == 2,
                    onClick = { vm.onTabSelected(2) },
                    icon = { Text("🔒") },
                    label = { Text("Quiz (Bald)") }
                )
            }
        }
    ) { padding ->
        Box(modifier = Modifier.padding(padding).fillMaxSize()) {
            when (state.selectedTab) {
                0 -> ConverterTab(state = state, vm = vm)
                1 -> DictionaryTab(state = state, vm = vm)
                else -> LockedScreenTab(
                    title = "Lern-Quiz & Trainer",
                    onContactClick = { openEmailClient(context, "Lern-Quiz & Trainer") },
                    onCopyEmailClick = { copyEmailToClipboard(context) }
                )
            }
        }
    }

    if (state.showLockedDialog) {
        AlertDialog(
            onDismissRequest = { vm.dismissLockedDialog() },
            title = { Text("🔒 ${state.lockedFeatureTitle}") },
            text = {
                Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                    Text(
                        "Diese Funktion befindet sich noch in Planung.",
                        fontWeight = FontWeight.SemiBold
                    )
                    Text(
                        "Geplante Erweiterungen:\n" +
                            "• Cloud-KI für beliebige Sätze auf jedem Gerät\n" +
                            "• Ausführliche Grammatik- & Kasus-Erklärungen\n" +
                            "• Interaktives Lern-Quiz (B2/C1)"
                    )
                    Surface(
                        color = MaterialTheme.colorScheme.secondaryContainer,
                        shape = MaterialTheme.shapes.medium,
                        modifier = Modifier.fillMaxWidth()
                    ) {
                        Column(Modifier.padding(12.dp)) {
                            Text(
                                "Möchtest du zeigen, dass du dir diese Funktion wünschst? Schreib mir gerne kurz per E-Mail – so sehe ich, was am meisten gefragt ist:",
                                style = MaterialTheme.typography.bodySmall
                            )
                            Spacer(Modifier.height(6.dp))
                            Text(
                                text = CONTACT_EMAIL,
                                style = MaterialTheme.typography.bodyMedium,
                                fontWeight = FontWeight.Bold,
                                color = MaterialTheme.colorScheme.primary
                            )
                        }
                    }
                }
            },
            confirmButton = {
                Button(onClick = { openEmailClient(context, state.lockedFeatureTitle) }) {
                    Text("E-Mail senden")
                }
            },
            dismissButton = {
                Row {
                    TextButton(onClick = { copyEmailToClipboard(context) }) {
                        Text("Kopieren")
                    }
                    TextButton(onClick = { vm.dismissLockedDialog() }) {
                        Text("Schließen")
                    }
                }
            }
        )
    }
}

@Composable
private fun ConverterTab(state: MainUiState, vm: MainViewModel) {
    LazyColumn(
        modifier = Modifier.fillMaxSize().padding(16.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp)
    ) {
        item {
            NanoStatusBanner(
                status = state.nanoStatus,
                downloadMessage = state.nanoDownloadMessage,
                onDownloadClick = { vm.downloadGeminiNano() }
            )
        }

        item {
            OutlinedTextField(
                value = state.inputText,
                onValueChange = { vm.onInputChange(it) },
                label = { Text("Verb, NVV oder Satz eingeben") },
                placeholder = { Text("z. B. entscheiden, Kritik üben, ...") },
                modifier = Modifier.fillMaxWidth(),
                minLines = 2,
                maxLines = 4
            )
        }

        item {
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                SuggestionChip(
                    onClick = { vm.onInputChange("entscheiden"); vm.convert() },
                    label = { Text("entscheiden") }
                )
                SuggestionChip(
                    onClick = { vm.onInputChange("Kritik üben"); vm.convert() },
                    label = { Text("Kritik üben") }
                )
                SuggestionChip(
                    onClick = {
                        vm.onInputChange("Wir entscheiden heute über das neue Projekt.")
                        vm.convert()
                    },
                    label = { Text("Ganzer Satz 🔒") }
                )
            }
        }

        item {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                ConversionDirection.entries.forEach { dir ->
                    FilterChip(
                        selected = state.direction == dir,
                        onClick = { vm.onDirectionChange(dir) },
                        label = { Text(dir.label) }
                    )
                }
            }
        }

        item {
            Button(
                onClick = { vm.convert() },
                enabled = !state.isLoading && state.inputText.isNotBlank(),
                modifier = Modifier.fillMaxWidth()
            ) {
                if (state.isLoading) {
                    CircularProgressIndicator(
                        modifier = Modifier.size(18.dp),
                        strokeWidth = 2.dp,
                        color = MaterialTheme.colorScheme.onPrimary
                    )
                    Spacer(Modifier.width(8.dp))
                    Text("Verarbeite...")
                } else {
                    Text("Umwandeln")
                }
            }
        }

        item {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                OutlinedButton(
                    onClick = { vm.openLockedDialog("Cloud-KI Satzanalyse") },
                    modifier = Modifier.weight(1f)
                ) {
                    Text("🔒 Cloud-KI", maxLines = 1)
                }
                OutlinedButton(
                    onClick = { vm.openLockedDialog("Grammatik-Erklärung & Stil") },
                    modifier = Modifier.weight(1f)
                ) {
                    Text("🔒 Erklärung", maxLines = 1)
                }
            }
        }

        item {
            when (val res = state.result) {
                is ConversionResult.DatabaseMatches -> {
                    Text(
                        "Gefunden in Offline-Datenbank (${res.entries.size}):",
                        style = MaterialTheme.typography.titleSmall
                    )
                    Spacer(Modifier.height(8.dp))
                    res.entries.forEach { entry ->
                        NvvEntryCard(entry = entry)
                        Spacer(Modifier.height(8.dp))
                    }
                }
                is ConversionResult.AiTransformation -> {
                    Card(
                        colors = CardDefaults.cardColors(
                            containerColor = MaterialTheme.colorScheme.secondaryContainer
                        ),
                        modifier = Modifier.fillMaxWidth()
                    ) {
                        Column(Modifier.padding(16.dp)) {
                            AssistChip(onClick = {}, label = { Text(res.source.badgeText) })
                            Spacer(Modifier.height(8.dp))
                            Text(res.outputText, style = MaterialTheme.typography.bodyLarge, fontWeight = FontWeight.Medium)
                            Spacer(Modifier.height(8.dp))
                            Text(res.explanation, style = MaterialTheme.typography.bodySmall)
                        }
                    }
                }
                is ConversionResult.PaywallRequired -> {
                    Card(
                        colors = CardDefaults.cardColors(
                            containerColor = MaterialTheme.colorScheme.tertiaryContainer
                        ),
                        modifier = Modifier.fillMaxWidth()
                    ) {
                        Column(Modifier.padding(16.dp)) {
                            Text("🔒 Geplante Funktion", fontWeight = FontWeight.Bold)
                            Spacer(Modifier.height(4.dp))
                            Text(res.reason, style = MaterialTheme.typography.bodyMedium)
                            Spacer(Modifier.height(8.dp))
                            Button(onClick = { vm.openLockedDialog("Cloud-KI Satzumwandlung") }) {
                                Text("Kontakt: $CONTACT_EMAIL")
                            }
                        }
                    }
                }
                is ConversionResult.Error -> {
                    Text(res.message, color = MaterialTheme.colorScheme.error)
                }
                null -> Unit
            }
        }
    }
}

@Composable
private fun DictionaryTab(state: MainUiState, vm: MainViewModel) {
    Column(modifier = Modifier.fillMaxSize().padding(16.dp)) {
        OutlinedTextField(
            value = state.dictionaryFilter,
            onValueChange = { vm.onDictionaryFilterChange(it) },
            label = { Text("Wörterbuch durchsuchen (Verb oder Nomen)...") },
            modifier = Modifier.fillMaxWidth(),
            singleLine = true
        )
        Spacer(Modifier.height(12.dp))
        LazyColumn(verticalArrangement = Arrangement.spacedBy(8.dp)) {
            items(state.dictionaryEntries, key = { it.id }) { entry ->
                NvvEntryCard(entry = entry)
            }
            item {
                Card(
                    onClick = { vm.openLockedDialog("Erweiterter C1-Wortschatz (500+ NVVs)") },
                    colors = CardDefaults.cardColors(
                        containerColor = MaterialTheme.colorScheme.surfaceVariant
                    ),
                    modifier = Modifier.fillMaxWidth().padding(top = 4.dp)
                ) {
                    Column(Modifier.padding(16.dp)) {
                        Text(
                            "🔒 500+ weitere C1/Wissenschafts-NVVs (in Planung)",
                            fontWeight = FontWeight.Bold
                        )
                        Spacer(Modifier.height(4.dp))
                        Text(
                            "Wünschst du dir mehr Einträge? Schreib mir gerne an $CONTACT_EMAIL!",
                            style = MaterialTheme.typography.bodySmall
                        )
                    }
                }
            }
        }
    }
}

@Composable
private fun LockedScreenTab(
    title: String,
    onContactClick: () -> Unit,
    onCopyEmailClick: () -> Unit
) {
    Box(
        modifier = Modifier.fillMaxSize().padding(24.dp),
        contentAlignment = Alignment.Center
    ) {
        Card(
            modifier = Modifier.fillMaxWidth(),
            colors = CardDefaults.cardColors(
                containerColor = MaterialTheme.colorScheme.surfaceVariant
            )
        ) {
            Column(
                modifier = Modifier.padding(24.dp),
                horizontalAlignment = Alignment.CenterHorizontally,
                verticalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                Text("🔒", style = MaterialTheme.typography.displayMedium)
                Text(
                    text = "$title (bald verfügbar)",
                    style = MaterialTheme.typography.titleLarge,
                    fontWeight = FontWeight.Bold,
                    textAlign = TextAlign.Center
                )
                Text(
                    text = "Diese Funktion ist noch in Entwicklung. Damit ich abschätzen kann, wie groß das Interesse daran ist, schreib mir gerne eine kurze E-Mail:",
                    style = MaterialTheme.typography.bodyMedium,
                    textAlign = TextAlign.Center
                )
                Surface(
                    color = MaterialTheme.colorScheme.background,
                    shape = MaterialTheme.shapes.small
                ) {
                    Text(
                        text = CONTACT_EMAIL,
                        modifier = Modifier.padding(horizontal = 16.dp, vertical = 10.dp),
                        fontWeight = FontWeight.Bold,
                        color = MaterialTheme.colorScheme.primary
                    )
                }
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    Button(onClick = onContactClick) {
                        Text("E-Mail senden")
                    }
                    OutlinedButton(onClick = onCopyEmailClick) {
                        Text("Kopieren")
                    }
                }
            }
        }
    }
}

@Composable
private fun NvvEntryCard(entry: NvvEntry) {
    Card(modifier = Modifier.fillMaxWidth()) {
        Column(Modifier.padding(16.dp)) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween
            ) {
                Text(
                    "${entry.verb}  ⇄  ${entry.nomenVerb}",
                    style = MaterialTheme.typography.titleMedium,
                    fontWeight = FontWeight.Bold,
                    modifier = Modifier.weight(1f)
                )
                Badge { Text(entry.level) }
            }
            Spacer(Modifier.height(6.dp))
            Text(
                "Anschluss: ${entry.prepositionCase} • ${entry.voiceNuance}",
                style = MaterialTheme.typography.labelMedium,
                color = MaterialTheme.colorScheme.primary
            )
            Spacer(Modifier.height(8.dp))
            Text("• ${entry.exampleVerb}", style = MaterialTheme.typography.bodyMedium)
            Text("• ${entry.exampleNvv}", style = MaterialTheme.typography.bodyMedium)
        }
    }
}

@Composable
private fun NanoStatusBanner(
    status: NanoStatus,
    downloadMessage: String?,
    onDownloadClick: () -> Unit
) {
    val text = when (status) {
        NanoStatus.Available -> "On-Device KI (Gemini Nano): Bereit (Kostenlos)"
        NanoStatus.Downloadable -> "On-Device KI: Auf diesem Gerät verfügbar (Download nötig)"
        NanoStatus.Downloading -> downloadMessage ?: "Lade Gemini Nano herunter..."
        NanoStatus.Unavailable -> "Offline-Wörterbuch aktiv (Erweiterte Features 🔒)"
    }

    Surface(
        color = MaterialTheme.colorScheme.surfaceVariant,
        shape = MaterialTheme.shapes.medium,
        modifier = Modifier.fillMaxWidth()
    ) {
        Row(
            modifier = Modifier.padding(12.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.SpaceBetween
        ) {
            Text(text, style = MaterialTheme.typography.bodySmall, modifier = Modifier.weight(1f))
            if (status == NanoStatus.Downloadable) {
                Spacer(Modifier.width(8.dp))
                TextButton(onClick = onDownloadClick) {
                    Text("Laden")
                }
            }
        }
    }
}

private fun openEmailClient(context: Context, featureName: String) {
    val intent = Intent(Intent.ACTION_SENDTO).apply {
        data = Uri.parse("mailto:$CONTACT_EMAIL")
        putExtra(Intent.EXTRA_SUBJECT, "Interesse NVV-Konverter: $featureName")
        putExtra(
            Intent.EXTRA_TEXT,
            "Hallo Denys,\n\nich würde mich sehr über die Funktion \"$featureName\" in der NVV-Konverter App freuen!\n\nViele Grüße"
        )
    }
    try {
        context.startActivity(intent)
    } catch (_: ActivityNotFoundException) {
        copyEmailToClipboard(context)
        Toast.makeText(
            context,
            "Keine E-Mail-App gefunden – $CONTACT_EMAIL wurde kopiert.",
            Toast.LENGTH_LONG
        ).show()
    }
}

private fun copyEmailToClipboard(context: Context) {
    val clipboard = context.getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
    val clip = ClipData.newPlainText("E-Mail-Adresse", CONTACT_EMAIL)
    clipboard.setPrimaryClip(clip)
    Toast.makeText(context, "E-Mail kopiert: $CONTACT_EMAIL", Toast.LENGTH_SHORT).show()
}
EOF

cat << 'EOF' > app/src/main/java/com/example/nvvkonverter/MainActivity.kt
package com.example.nvvkonverter

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.material3.MaterialTheme
import com.example.nvvkonverter.ui.NvvAppScreen

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        setContent {
            MaterialTheme {
                NvvAppScreen()
            }
        }
    }
}
EOF

git config user.name "Denys Korolenko"
git config user.email "denyskorolenko91@gmail.com"
git add .
git commit -m "Komplette NVV-Konverter App erstellt"
git push

echo "FERTIG! Alle Dateien wurden erstellt und auf GitHub hochgeladen."
