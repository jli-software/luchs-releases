# luchs – Releases

Fertige, signierte Dateien von **luchs**, einem Werkzeug von JLI Software,
das ein Netzwerk und die Software auf einem Rechner prüft (nur hinschauen,
keine Angriffe). Der Quelltext ist nicht öffentlich; hier liegen nur die
Releases, aus denen sich luchs selbst aktualisiert.

## Linux installieren

```bash
curl -fsSL https://raw.githubusercontent.com/jli-software/luchs-releases/main/install-linux.sh | bash
```

Braucht `minisign` (`sudo pacman -S minisign` bzw. `sudo apt install
minisign`). Das Skript prüft Prüfsumme und Ed25519-Signatur, legt luchs
nach `~/.local/bin/luchs` und einen Startmenü-Eintrag an. Entfernen:
`… | bash -s -- --entfernen`.

## Dateien je Release

| Datei | Inhalt |
| --- | --- |
| `luchs.exe` | Windows x64, Oberfläche und Befehlszeile |
| `luchs-linux-x64.tar.gz` | Linux x64 |
| `*.minisig` | Signatur Ed25519 (minisign) |
| `*.minisig2` | Signatur SLH-DSA-SHA2-128s (minisign 2, Post-Quantum) |
| `SHA256SUMS.txt` | Prüfsummen |

Jede Datei ist **doppelt signiert**. luchs installiert eine neue Version
nur, wenn **beide** Signaturen stimmen und beide genau diese Version und
diesen Dateinamen nennen (`luchs 0.4.10 luchs.exe`). Ältere Versionen
werden nie installiert.

## Von Hand prüfen

Mit [minisign](https://jedisct1.github.io/minisign/) (ab Version 0.13 für
SLH-DSA):

```bash
minisign -Vm luchs.exe -P <Ed25519-Schlüssel>
minisign -Vm luchs.exe -x luchs.exe.minisig2 -P <SLH-DSA-Schlüssel>
```

Öffentliche Schlüssel:

```text
Ed25519: RWT2Vny80ru5m1HNsafIXwqwNkPVzjjde2SUBFnYIaMe1Tufdvtkuv4Y
SLH-DSA: U0x2yhhIEg8P/RA3MeKjftt874RhjujUiIoLHCojJSjPkWFVva99RSlH
```

## Updates abschalten

In luchs unter **Info** „Automatisch nach Updates suchen“ ausschalten, oder
für Server und verwaltete Rechner die Umgebungsvariable `LUCHS_UPDATE=aus`
setzen (gewinnt immer).
