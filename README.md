# Kuchnia Robsa — Kambuz ECHO3

2D mobilna i webowa gra zręcznościowa w **Godot 4.7** (GL Compatibility / HTML5).
Robs McWovich — 6-macek kucharz i mechanik na statku **ECHO3** — gotuje jednocześnie na **6 palnikach**!

## Jak grać
- **Telefon / mysz:** kliknij składnik na bocznych taśmach (leci do aktywnego garnka) lub przeciągnij składnik bezpośrednio na wybrany garnek. Kliknij gotowy garnek albo **`PODAWAJ!`**.
- **Klawiatura (PC):**
  - `1`–`6` — wybór palnika / zamieszanie palącego się garnka / podanie gotowego
  - `Q` / `A` / `Z` — lewa taśma (`MIĘSO`, `WARZYWA`, `OWOCE`)
  - `P` / `L` / `<` (lub `,`) — prawa taśma (`WODA`, `CUKIER`, `PRZYPRAWY`)
  - `Spacja` — **PODAWAJ!** (oraz przejście dalej na planszy poziomu)
  - `Backspace` — **WYRZUĆ / OPRÓŻNIJ**

## Poziomy i zasady
- Startujesz na **2 palnikach** i odblokowujesz kolejne po **5, 20, 40, 70 i 100** wydanych daniach (aż do 6/6).
- Czas na wydanie kolejnego dania (ekran między szafkami) maleje z każdym poziomem: **10s → 9s → 8s → 7s → 6s → 5s**.
- Co **10 nietrafionych składników** tracisz 1 serduszko (licznik na lewej szafce); bilans `+` / `-` serduszek widać na prawej szafce.

## Wersja webowa na telefon (GitHub Pages)
Zbudowana wersja HTML5 znajduje się w folderze `docs/`.
Aby uruchomić ją w przeglądarce na telefonie przez **GitHub Pages**:
1. Wypchnij repozytorium na GitHuba (`main`).
2. Wejdź w **Settings → Pages → Build and deployment**:
   - Source: **Deploy from a branch**
   - Branch: **`main`**, Folder: **`/docs`** → **Save**.
3. Po ~1 minucie otwórz link `https://<TWOJ-LOGIN>.github.io/<NAZWA-REPO>/` na telefonie!

## Ponowny eksport Web z linii poleceń
```powershell
& "D:\godot\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path "D:\godot\kuchnia-robsa" --export-release "Web (Mobile)" "docs/index.html"
```
