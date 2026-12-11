package com.example.nvvkonverter.ui

import android.content.ActivityNotFoundException
import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.widget.Toast
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalFocusManager
import androidx.compose.ui.platform.LocalSoftwareKeyboardController
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.ImeAction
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
        Box(
            modifier = Modifier
                .padding(padding)
                .consumeWindowInsets(padding)
                .imePadding()
                .fillMaxSize()
        ) {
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
    val keyboardController = LocalSoftwareKeyboardController.current
    val focusManager = LocalFocusManager.current

    fun submitSearch() {
        keyboardController?.hide()
        focusManager.clearFocus()
        vm.convert()
    }

    LazyColumn(
        modifier = Modifier.fillMaxSize().padding(horizontal = 16.dp),
        contentPadding = PaddingValues(vertical = 12.dp),
        verticalArrangement = Arrangement.spacedBy(10.dp)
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
                minLines = 1,
                maxLines = 3,
                keyboardOptions = KeyboardOptions(imeAction = ImeAction.Search),
                keyboardActions = KeyboardActions(onSearch = { submitSearch() }),
                trailingIcon = {
                    if (state.inputText.isNotEmpty()) {
                        TextButton(onClick = { vm.onInputChange("") }) {
                            Text("✕")
                        }
                    }
                }
            )
        }

        item {
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .horizontalScroll(rememberScrollState()),
                horizontalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                SuggestionChip(
                    onClick = { vm.onInputChange("entscheiden"); submitSearch() },
                    label = { Text("entscheiden", maxLines = 1) }
                )
                SuggestionChip(
                    onClick = { vm.onInputChange("Kritik üben"); submitSearch() },
                    label = { Text("Kritik üben", maxLines = 1) }
                )
                SuggestionChip(
                    onClick = {
                        vm.onInputChange("Wir entscheiden heute über das neue Projekt.")
                        submitSearch()
                    },
                    label = { Text("Ganzer Satz 🔒", maxLines = 1) }
                )
            }
        }

        item {
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .horizontalScroll(rememberScrollState()),
                horizontalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                ConversionDirection.entries.forEach { dir ->
                    FilterChip(
                        selected = state.direction == dir,
                        onClick = { vm.onDirectionChange(dir) },
                        label = { Text(dir.label, maxLines = 1) }
                    )
                }
            }
        }

        item {
            Button(
                onClick = { submitSearch() },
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
                    onClick = {
                        keyboardController?.hide()
                        focusManager.clearFocus()
                        vm.openLockedDialog("Cloud-KI Satzanalyse")
                    },
                    modifier = Modifier.weight(1f)
                ) {
                    Text("🔒 Cloud-KI", maxLines = 1)
                }
                OutlinedButton(
                    onClick = {
                        keyboardController?.hide()
                        focusManager.clearFocus()
                        vm.openLockedDialog("Grammatik-Erklärung & Stil")
                    },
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
    val keyboardController = LocalSoftwareKeyboardController.current
    val focusManager = LocalFocusManager.current

    Column(modifier = Modifier.fillMaxSize().padding(16.dp)) {
        OutlinedTextField(
            value = state.dictionaryFilter,
            onValueChange = { vm.onDictionaryFilterChange(it) },
            label = { Text("Wörterbuch durchsuchen (Verb oder Nomen)...") },
            modifier = Modifier.fillMaxWidth(),
            singleLine = true,
            keyboardOptions = KeyboardOptions(imeAction = ImeAction.Search),
            keyboardActions = KeyboardActions(
                onSearch = {
                    keyboardController?.hide()
                    focusManager.clearFocus()
                }
            ),
            trailingIcon = {
                if (state.dictionaryFilter.isNotEmpty()) {
                    TextButton(onClick = { vm.onDictionaryFilterChange("") }) {
                        Text("✕")
                    }
                }
            }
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
