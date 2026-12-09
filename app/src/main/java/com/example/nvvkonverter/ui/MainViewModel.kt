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
