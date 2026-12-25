# BeamNG Handy-Controller

Mit diesem Projekt wird dein Handy zu einem **Xbox-Controller** für BeamNG.drive (oder jedes andere Spiel). Das eignet sich zum Beispiel als zweiter Controller im lokalen Splitscreen.

Das Handy öffnet eine Webseite, die auf deinem PC läuft. Der PC gibt die Eingaben als virtuellen Xbox-360-Controller aus.

## Was du brauchst

- Windows 10 oder 11
- Den Treiber **ViGEmBus**: [github.com/nefarius/ViGEmBus/releases](https://github.com/nefarius/ViGEmBus/releases)
- Die Datei **Nefarius.ViGEm.Client.dll** aus dem NuGet-Paket [Nefarius.ViGEm.Client](https://www.nuget.org/packages/Nefarius.ViGEm.Client). Lade das Paket herunter, benenne `.nupkg` in `.zip` um und kopiere `lib/netstandard2.0/Nefarius.ViGEm.Client.dll` in diesen Ordner.
- PC und Handy im selben WLAN

## Starten

1. Installiere ViGEmBus und starte den PC neu.
2. Starte `Starten.bat` mit Doppelklick. Wenn die Firewall fragt, wähle **Zugriff zulassen (privates Netzwerk)**.
3. Öffne auf dem Handy die Adresse, die im Fenster steht, zum Beispiel `http://192.168.178.20:8765`.
4. Halte das Handy quer und tippe auf **Vollbild**.

Falls das Handy keine Verbindung bekommt, gib den Port in der Firewall frei. Dafür PowerShell als Administrator öffnen und ausführen:

```powershell
New-NetFirewallRule -DisplayName "BeamNG Handy-Controller" -Direction Inbound -Protocol TCP -LocalPort 8765 -Action Allow -Profile Private
```

## Belegung

| Handy | Xbox-Controller |
|---|---|
| Lenken (wischen oder neigen) | Linker Stick |
| Gas | Rechter Trigger |
| Bremse | Linker Trigger |
| Handbremse | A |
| Reset | Y |
| Kamera | B |

In BeamNG kannst du die Belegung unter **Optionen → Steuerung** ändern.

## Hinweise

- Die Seite funktioniert nur über die lokale Adresse des PCs, nicht über GitHub Pages. Browser blockieren Verbindungen von https-Seiten zu http-Adressen im Heimnetz.
- Solange der Server läuft, kann jedes Gerät im WLAN den Controller benutzen.
- Bricht die Verbindung ab, gehen alle Eingaben nach etwa 0,6 Sekunden auf null.
