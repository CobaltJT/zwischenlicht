# Zwischenlicht

Ein 2D-Stadtspiel-Prototyp in Godot 4. Du bist als Figur Teil eines Weilers,
den du nach und nach gestaltest. Mara lebt nach dem Rhythmus der Sonne.
Der untote Bäcker Ivo backt dagegen nachts, weil er es schon immer so getan hat.

## Start

Öffne `project.godot` in Godot und drücke F5. Getestet mit Godot 4.7.2,
ohne .NET und ohne externe Assets. In der frontalen ¾-Ansicht entsprechen
die Pfeiltasten den Bildschirmrichtungen. Niedrige Wände lassen Räume einsehbar.

| Eingabe | Aktion |
| --- | --- |
| WASD oder Pfeile | Figur über das Raster bewegen |
| 1 / 2 | Wohnstube (5 Holz) / Backstube (4 Holz) wählen |
| R | Vorlage um 90 Grad drehen |
| 3 / 4 | Wand / Tür wählen, dann eine Zellkante anklicken |
| 5 / 6 | Bett / Ofen wählen, dann eine Zelle anklicken |
| 7 / 8 | Kante / Möbel entfernen |
| Linksklick | Vorlage auf freier Fläche bauen |
| Rechtsklick oder Esc | Bauauswahl aufheben |
| E über einem Raum mit Bett | Mara eine Wohnstube zuweisen |
| F über einem Raum mit Ofen | Ivo für die nächste Nacht eine Backstube zuweisen |
| G am Holzstapel links oben | 4 Holz sammeln; der Vorrat dort ist unbegrenzt |
| Leertaste | Zur Nacht oder zum nächsten Morgen wechseln |
| L | Lärmkarte ein-/ausschalten (standardmäßig aus) |
| X | Neustart |

## Erste Woche

Mara wartet am Dorfweg auf ein Zuhause. Ivo kommt am zweiten Tag und
benutzt nachts das vorhandene Backhaus, selbst wenn niemand Brot bestellt.
Wer nah am benutzten Ofen schläft, kann sich gestört fühlen. Der Ofen zeigt seine Aktivität direkt auf der Karte. Das Dorfjournal
berichtet, was Mara gehört hat; mit der Maus über dem betroffenen Bett
oder dem benutzten Ofen lässt sich die letzte unruhige Nacht nachlesen.
Bei anhaltendem Lärm will Mara ausziehen. Ist der Weg versperrt, bleibt sie
vor Ort und versucht es beim nächsten Zeitwechsel erneut. Nach dem Auszug
kannst du sie durch Zuweisung eines neuen Zuhauses zurückholen.

Du kannst Mara weiter weg unterbringen oder Ivo eine andere Backstube
zuweisen. Es gibt keine vorgeschriebene Anordnung, und Holz lässt sich
jederzeit nachholen. Nach sieben Tagen bekommst du eine Rückmeldung, kannst
aber einfach weiterspielen.

## Modell und nächster Ausbau

Vorlagen platzieren Wände und Türen auf Zellkanten und Möbel auf Zellen.
Möbel bestimmen die Nutzung eines erreichbaren Raums. Der Raum kann
mehrere Nutzungen zugleich haben. Alles aus einer Vorlage kann einzeln
verändert werden. Eine Kante oder ein Möbel lässt sich kostenlos entfernen;
neue Bauteile kosten Holz. Der Tag-Nacht-Wechsel ist absichtlich manuell, damit sich
dieselbe Situation gezielt und ohne Zeitdruck testen lässt. Die Zuzüge sind
fest; gewichtete Zuwanderung folgt erst nach diesem Spieltest.

Der [Grundumfang und die nächsten Etappen](docs/grundumfang.md) beschreiben,
welche Fragen der Prototyp noch beantworten soll.

## Prüfungen

```sh
godot --headless --path . --script res://tests/smoke.gd
godot --headless --path . --script res://tests/week.gd
godot --headless --path . --quit-after 3
```
