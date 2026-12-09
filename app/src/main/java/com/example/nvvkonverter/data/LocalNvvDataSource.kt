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
