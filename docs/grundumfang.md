# Zwischenlicht: spielbarer Grundumfang

Zwischenlicht soll als kleines Dorfspiel für sich stehen und zeigen, ob
einfache NPC-Gewohnheiten ein Dorf erkennbar prägen. Es ist kein zweites
Großprojekt und kein Optimierungspuzzle. Die Frontansicht und das Raster
müssen verständlich sein, ein stimmiges Dorf darf aber auch teuer,
umständlich oder ungewöhnlich gebaut sein. Holz bleibt nachsammelbar.

## Etappen und Abnahmekriterien

- [x] **Bauen und umbauen.** Vorlagen bleiben Abkürzungen. Einzelne Wände und
  Türen liegen auf Kanten, Möbel auf Zellen. Umschlossene, über eine Tür
  betretbare Bereiche bekommen ihre Nutzungen durch Möbel; mehrere Nutzungen
  sind möglich. Eine gebaute Wand darf eine Route abschneiden. Der Spieler
  bekommt dann eine Erklärung und kann wieder umbauen.
- [ ] **Erste Nacht lesbar machen.** Die feste erste Woche mit Mara und Ivo
  ist ein Testfall, kein Zeitlimit. Ohne Lärmkarte sollte ein neuer Spieler
  erkennen, warum Mara nicht schlafen konnte, und eine Lösung finden, bei
  der Ivo weiter backt. Wenn das nicht gelingt, zuerst die Rückmeldungen
  verbessern. Automatisierte Tests können diese Wahrnehmung nicht belegen.
- [ ] **Zuzug aus der gebauten Welt ableiten.** Nach der festen Einführung
  erscheinen weitere Bewerber aus zwei Gruppen. Schlafplätze, erreichbare
  Arbeit am Tag oder ein nachts nutzbarer Ort und erwartbare Ruhe beeinflussen,
  wer anklopft. Interesse und langfristiges Wohlbefinden bleiben getrennt.
  Keine Gruppe verlangt eine exklusive Gebäudeart oder ein ideales Layout.
  Zwei Layouts bei identischen Simulationsregeln und gleichen Start-Seeds
  sollen zu sichtbar unterschiedlichen Zuzügen führen. Die Gründe für
  Ankunft, Bleiben und Wegziehen müssen im Spiel auffindbar sein.
- [ ] **Eine Runde am Stück spielen können.** Bauen, einziehen lassen,
  Folgen beobachten und umbauen bilden einen wiederholbaren Ablauf.
  Eine kurze Einführung zeigt die Steuerung im Spiel. Speichern und Laden
  erhalten Karte, Bewohner, Zuweisungen und Zeitstand. Ein Ende-zu-Ende-Test
  prüft den Ablauf; danach bleibt der Weiler offen.

## Möglicher Ausbau: Räume über den Tag teilen

Statt Fraktionszonen einzuführen, können Tätigkeiten Zeitfenster haben.
Eine Küche wird am Tag für einen Haushalt interessant und nachts für
einen Untoten mit einer alten Gewohnheit. Das kann gut zusammenpassen oder
sich gegenseitig stören. Erst testen, ob sich solche Tagesrhythmen ohne
zusätzliche Systeme lesen lassen. Weitere Fraktionen, komplexe Warenketten
und ein Level-Editor gehören nicht zum Grundumfang.

## Was davon in die Sandbox übertragen?

Nach dem Spieltest festhalten, welche Regeln tatsächlich erkennbare
Nachbarschaften, Tagesrhythmen oder Geschichten erzeugt haben. Ein grüner
Test beweist beispielsweise, dass ein Weg existiert oder ein NPC umzieht.
Er beweist nicht, dass der Spieler das Verhalten verstanden hat.
