# Zwischenlicht

Ein isometrischer 2D-Stadtspiel-Prototyp in Godot 4. Du bist als Figur Teil eines
Weilers, den du nach und nach gestaltest. Lebende und Untote sollen später mit
unterschiedlichen Tagesrhythmen und Gewohnheiten zusammenleben.

## Aktueller Stand: Bauprototyp

Öffne `project.godot` in Godot und starte das Projekt mit F5. Getestet mit Godot 4.7.2, ohne .NET oder externe Assets.

| Eingabe | Aktion |
| --- | --- |
| WASD oder Pfeiltasten | Figur über das Raster bewegen |
| 1 / 2 | Wohnstube / Backstube auswählen |
| R | Vorlage um 90 Grad drehen |
| Linksklick | Vorlage auf freier Fläche bauen |
| Rechtsklick oder Esc | Bauauswahl aufheben |
| X | Karte für einen neuen Versuch zurücksetzen |

Es gibt absichtlich kein Baubudget. Ein Grundriss platziert Wände und Türen
auf Zellkanten und Einrichtung auf Zellen. Geschlossene Bereiche mit einer
Tür werden als Räume erkannt, und Möbel geben ihnen ihre Nutzung. Das Modell erlaubt mehrere Nutzungen
im selben Raum. Die Iso-Ansicht und die
Steuerung sind vom Rastermodell getrennt.

## Nächster Spieltest

Ein lebender Haushalt und ein untoter Bäcker ziehen zunächst zu festgelegten
Zeitpunkten ein. Der Bäcker backt nachts aus Gewohnheit; wer nahe am Ofen
schläft, kann sich gestört fühlen. Der Spieler bekommt verständliche Hinweise
und kann frei umbauen. Sieben Tage sind ein Testfenster, kein Zeitlimit fürs
spätere Spiel. Einzelne Wände, NPCs, Lärm und Ressourcen sind noch nicht spielbar.

## Prüfungen

```sh
godot --headless --path . --script res://tests/smoke.gd
godot --headless --path . --quit-after 3
```
