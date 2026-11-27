# VolumioUI: inventarul funcționalităților

Document obținut din analiza codului din acest repository, fork al proiectului [Maschine2501/NR1-UI](https://github.com/Maschine2501/NR1-UI). Descrie ce face codul în forma lui actuală.

> **Platforma țintă:** Raspbian 12 (Bookworm), **Python 3.11** (testat și cu 3.13). Codul a fost migrat de pe Python 3.8.5 compilat manual pe un venv peste Python-ul din sistem (vezi secțiunea 8 și [Jurnalul migrării](#10-jurnalul-migrării)).

---

## 1. Arhitectură generală

| Componentă | Fișier | Rol |
|---|---|---|
| Aplicația principală | [volumioui.py](volumioui.py) (~4400 linii) | Comunicarea cu Volumio, mașina de stări, randarea ecranelor, butoanele, firele de execuție |
| Client Socket.IO | [modules/volumiosocket.py](modules/volumiosocket.py) | Conexiunea cu Volumio (`on` / `emit` / `wait`), cu reîncercare până când Volumio răspunde |
| Configurare utilizator | [ConfigurationFiles/PreConfiguration.py](ConfigurationFiles/PreConfiguration.py) | Display, layout, GPIO, standby, timpi (scris de installer prin `sed`) |
| Layout salvat | [ConfigurationFiles/LayoutSet.txt](ConfigurationFiles/LayoutSet.txt) | Ultimul layout ales manual, păstrat după repornire |
| Configurare per display | `ConfigurationFiles/ScreenConfig{1306,1322,1351,7735,Braun}.py` | Coordonate pentru text/iconițe, culori, dimensiuni pentru bare și spectru, viteza de scroll, logo-uri |
| Driver de display | `modules/display{1306,1322,1351,7735,Braun}.py` | `show_logo`, `load_font`, `textsize`, clasele `Screen`, `StaticText`, `ScrollText`, `Bar` |
| Intrări | [modules/pushbutton.py](modules/pushbutton.py), [modules/rotaryencoder.py](modules/rotaryencoder.py) | Buton cu măsurarea duratei apăsării; encoder rotativ în cuadratură |
| Vizualizare audio | `ConfigurationFiles/cava1/config`, `cava2/config` + servicii | Două instanțe CAVA care scriu în FIFO-uri |
| Standby hardware | [Standby ATTiny85/Braun-NR1-StandBy.ino](Standby%20ATTiny85/Braun-NR1-StandBy.ino) | Microcontroler care comandă releul de alimentare al Pi-ului |
| Instalare | [install.sh](install.sh), [PreConfiguration.sh](PreConfiguration.sh) | Instalare interactivă și reconfigurare |
| Utilitare | [ftp.sh](ftp.sh), [samba.sh](samba.sh) | ProFTPd pentru NR1-UI-Remote, partajare Samba |
| Servicii systemd | `service-files/*.service` | `volumioui`, `cava1`, `cava2` |
| Dependențe Python | [requirements.txt](requirements.txt) | Instalate în `venv/` din directorul aplicației |

### Dependențe Python
| Pachet | Rol |
|---|---|
| `Pillow` ≥ 10 | Randarea imaginilor și a textului |
| `luma.core`, `luma.oled`, `luma.lcd` | Driverele pentru display-uri (SPI/I2C) |
| `cbor2` < 6 | Dependență luma.core; 6.x ar cere compilator Rust pe Pi |
| `python-socketio[client]` 4.x, `python-engineio` 3.x | Socket.IO 2.x, protocolul serverului Volumio |
| `requests` | REST API (collectionstats) |
| `rpi-lgpio` | Modulul `RPi.GPIO` peste lgpio (funcționează pe kernelurile Bookworm) |

Pentru armv7 / Python 3.11 toate au wheels gata compilate pe piwheels.org.

---

## 2. Comunicarea cu Volumio

### 2.1 Socket.IO (`localhost:3000`)
| Direcție | Eveniment | Utilizare |
|---|---|---|
| ← primit | `pushState` | Starea playerului → `onPushState()` |
| ← primit | `pushQueue` | Lista de redare → `oled.queue` (numele pieselor) |
| → trimis | `getState` | La pornire și **în fiecare secundă** (firul `PlaypositionHelper`) |
| → trimis | `getQueue`, `listPlaylist` | La pornire |
| → trimis | `play`, `pause`, `stop`, `prev`, `next` | Din butoane |
| → trimis | `play {value: index}` | Redarea unei piese alese din coadă |
| → trimis | `setRepeat`, `setRandom` | Apăsare lungă pe C / D |
| → trimis | `shutdown` | Din logica de standby |
| → trimis | `callMethod music_service/mpd createMPDFile` | Regenerează `mpd.conf` dacă lipsesc ieșirile FIFO pentru CAVA |

La pornire, clientul reîncearcă conectarea la fiecare 2 s până când Volumio răspunde. După conectare, `python-socketio` se reconectează automat.

### 2.2 REST API
- `GET http://localhost:3000/api/v1/collectionstats` (prin `requests`, timeout 5 s): numărul de artiști, albume și piese și durata totală a bibliotecii, pentru ecranul Media Library Info.

### 2.3 Câmpurile din `pushState` folosite
`title`, `artist`, `album`, `trackType`, `samplerate`, `bitdepth`, `bitrate`, `position`, `status`, `volume`, `mute`, `repeat`, `repeatSingle`, `random`, `duration`, `seek`, `albumart`.

Cazuri speciale tratate:
- `title == 'HiFiBerry ADC'` → afișat ca **„Bluetooth-Audio”**, cu artistul „Line-Input:” și formatul „Live-Stream”.
- `trackType == True` (stream) → formatul este afișat ca **„WebRadio”**.
- `duration == 0` sau lipsă → tratat ca **stream fără durată** (radio sau podcast live). Pentru acest caz fiecare layout are o variantă fără bară de progres.
- Valorile `None` primite de la Volumio sunt înlocuite cu șiruri goale.

---

## 3. Hardware suportat

### 3.1 Display-uri (`DisplayTechnology`)
| Valoare | Controller | Interfață | Rezoluție | Culoare |
|---|---|---|---|---|
| `i2c1306` | SSD1306 | I2C `0x3C` | 128×64 | Monocrom |
| `spi1322` | SSD1322 | SPI0 | 256×64 | Nuanțe de gri (RGB în PIL) |
| `Braun` | SSD1322 | SPI0 | 256×64 | Ca 1322, cu decalaj de centrare de +36 px și linii adaptate unei carcase Braun |
| `spi1351` | SSD1351 | SPI0 | 128×128 | Color |
| `st7735` | ST7735 (LCD) | SPI0, DC=GPIO14, RST=GPIO24 | 160×128 | Color |

- Rotire 0° sau 180° (`oledrotation` = 0 / 2), aleasă la instalare.
- Fonturi încărcate din `fonts/`: NotoSans TC/CJK (cu suport pentru caractere asiatice), Oxanium, DSG (ceas cu 7 segmente), Entypo și FontAwesome (iconițe).
- Logo-uri la pornire și la oprire. Dacă imaginea nu are mărimea display-ului, este centrată pe fundal negru.

### 3.2 Butoane și encoder (GPIO BCM, configurabile)
| Intrare | Implicit | Variabilă |
|---|---|---|
| Buton A | GPIO 4 | `oledBtnA` |
| Buton B | GPIO 17 | `oledBtnB` |
| Buton C | GPIO 5 | `oledBtnC` |
| Buton D | GPIO 6 | `oledBtnD` |
| Encoder stânga / dreapta | GPIO 22 / 23 | `oledRtrLeft`, `oledRtrRight` |
| Butonul encoderului | GPIO 27 | `oledRtrBtn` |

- Butoane cu pull-down, detecție pe ambele fronturi, debounce de 0,05 s și măsurarea duratei apăsării (maximum 2 s). **Apăsare scurtă** < 2 s; **apăsare lungă** ≥ 2 s.
- Encoder cu decodare pe tabel de stări, 4 impulsuri pe treaptă și pull-up.

### 3.3 Circuitul de standby (`StandbyActive`)
- Pi → ATTiny: **GPIO 13** ieșire, ținută HIGH cât timp VolumioUI rulează.
- ATTiny → Pi: **GPIO 26** intrare. Firul `StandByWatcher` o citește în fiecare secundă; dacă este LOW: `stop` → GPIO13 LOW → logo de oprire → `shutdown` către Volumio.
- `SIGTERM` (oprirea serviciului): `stop`, GPIO13 LOW, logo de oprire.
- Firmware-ul ATTiny85: butonul de pornire comută releul de alimentare. La pornire așteaptă 80 s să pornească Pi-ul. La o nouă apăsare semnalează Pi-ului să se oprească și taie releul după 30 s. Dacă Pi-ul se oprește singur, taie alimentarea după 30 s.

> LED-urile de stare (PCF8574 / GPIO: bargraf CPU, LED Play, LED Stereo) au fost **eliminate** din cod.

---

## 4. Ecrane și mașina de stări

```
STATE_PLAYER (0)        → NowPlayingScreen  (redare SAU standby/ceas dacă status == stop)
STATE_QUEUE_MENU (1)    → MenuScreen        (lista de redare)
STATE_LIBRARY_INFO (2)  → MediaLibrarayInfo (statistici bibliotecă)
STATE_SCREEN_MENU (3)   → ScreenSelectMenu  (alegerea layoutului)
```

Randarea: firul `display_update_service` redesenează `oled.modal` la fiecare **~34 ms (~30 fps)** într-un buffer PIL, apoi îl trimite la display. O eroare într-un cadru (de exemplu o stare schimbată de firul Socket.IO în timpul desenării) sare doar acel cadru și nu oprește randarea.

### 4.1 Ecranul de standby (status `stop`)
- Ceas mare `HH:MM:SS` (verde pe display-urile color).
- Data `dd.mm.YYYY`.
- **Adresa IP**: `eth0` are prioritate, apoi `wlan0`, altfel „no ip”. Se citește la pornire.
- Iconiță care indică faptul că butonul D deschide Media Library Info.

### 4.2 Layouturile Now Playing

| Display | Layouturi disponibile (cu spectru activ) | Fără spectru |
|---|---|---|
| ssd1322 / Braun | `Spectrum-Center`, `No-Spectrum`, `Modern`, `VU-Meter-2`, `VU-Meter-Bar` | `No-Spectrum` |
| ssd1351 / st7735 | `No-Spectrum`, `Spectrum-Center` | `No-Spectrum` |
| ssd1306 | `Progress-Bar`, `Essential`, `Spectrum-Screen` | `Progress-Bar`, `Essential` |

Elemente comune:
- **Artist și titlu** cu scroll orizontal continuu dacă textul nu încape și centrate dacă încape. Viteza și marginea se setează în `ScreenConfig*.py`.
- Iconița Play/Pause.
- Format (FLAC, MP3, WebRadio…), samplerate / bitdepth, iar la streamuri bitrate.
- Timpul scurs (`H:MM:SS`), durata totală și **bara de progres** cu cursor.
- Pentru streamuri fără durată se folosește un sub-layout separat, fără bară de progres.

Specificul fiecărui layout:
- **Spectrum-Center**: analizor de spectru cu 64 de bare (CAVA 1) sub text. Bara de progres apare doar când există durată; la stream spectrul ocupă toată lățimea. Spectrul se oprește pe pauză.
- **No-Spectrum** (1322): artist, titlu, rândul de stare cu **volum („Vol.: xx %”)**, iconiță de mute/volum, **repeat** (cu „1” pentru repeat-single), **shuffle**, play/pause, format, rate și bară de progres. Pentru podcast sau stream fără durată elementele sunt repoziționate pe un rând de jos.
- **Modern**: spectru deasupra, linii decorative (variantă specială Braun), **VU-metru stereo** cu segmente (CAVA 2) și artist + titlu pe un singur rând.
- **VU-Meter-2**: fundal grafic de VU-metru analogic (`img/vu2.png`) cu **două ace** (stânga/dreapta). Coordonatele acelor sunt precalculate în `Screen7leftVUcoordinates` și `Screen7rightVUcoordinates`.
- **VU-Meter-Bar**: fundal `img/vudig.png`, VU digital cu bare în gradient de gri și **indicator de vârf (peak hold)** care coboară treptat.
- **No-Spectrum (1351 / st7735)**: **alternează la fiecare 10 s** între ecranul cu text și ecranul cu **coperta albumului** (90×90 px, `/home/volumio/album.bmp`), pe baza temporizatoarelor `ScreenTimer10` și `ScreenTimer20`. Specificațiile au scroll dacă nu încap.
- **ssd1306**: `Progress-Bar` (clasic), `Essential` (titlu mare, artist mic, specificații mici) și `Spectrum-Screen` (spectru).

### 4.3 Coperta albumului (activă când `NR1UIRemoteActive = True`)
- Albumart local: extrage `path=` din URL, caută prima imagine `jpg/jpeg/gif/png/bmp` din `/mnt/<path>/` și o redimensionează la 90×90 (filtru Lanczos).
- Albumart HTTP pentru WebRadio: o descarcă (fără verificarea certificatului SSL) și o redimensionează.
- Rezerva este `NoCover.bmp`.
- Rezultatul se salvează în `/home/volumio/album.bmp`. Ecranele color îl afișează, iar aplicația NR1-UI-Remote îl preia prin FTP (ProFTPd).

### 4.4 Meniul Queue (lista de redare)
- Se deschide la **rotirea encoderului** din ecranul Now Playing.
- Afișează piesele din coadă, cu cea curentă evidențiată și scroll automat al ferestrei vizibile.
- Rotirea mută selecția. **Apăsarea butonului encoderului** confirmă: `stop`, apoi `play` pe indexul ales.
- Dacă lista este goală se afișează textul `oledEmptyListText`.

### 4.5 Meniul de alegere a layoutului
- Se deschide cu **butonul C în standby**.
- Rotirea alege layoutul; **apăsarea encoderului** îl salvează în `LayoutSet.txt` și revine la player.
- La pornire, layoutul din `LayoutSet.txt` are prioritate față de cel din `PreConfiguration.py`. Dacă nu este valid pentru display-ul sau setarea de spectru curentă, se revine la cel implicit (`No-Spectrum` / `Progress-Bar`).

### 4.6 Media Library Info
- Se deschide cu **butonul D în standby**; tot D revine la ecranul de standby.
- Afișează numărul de artiști, albume, piese și durata totală, fiecare cu iconiță.

---

## 5. Maparea butoanelor

| Control | Context | Apăsare scurtă | Apăsare lungă (≥ 2 s) |
|---|---|---|---|
| **A** | Redare (cu durată) | Play ↔ Pause | – |
| **A** | Stream (fără durată) | Stop | – |
| **B** | Redare | Stop | – |
| **C** | Redare | Piesa anterioară | Comută Repeat ⚠️ |
| **C** | Standby | Meniul de layout | – |
| **D** | Redare | Piesa următoare | Comută Random ⚠️ |
| **D** | Standby | Media Library Info | – |
| **D** | Library Info | Înapoi | – |
| **Rotire encoder** | Player | Deschide Queue | – |
| **Rotire encoder** | Queue / Layout | Navighează | – |
| **Apăsare encoder** | Queue | Redă piesa selectată | – |
| **Apăsare encoder** | Meniul de layout | Salvează layoutul + stop | – |

⚠️ Vezi secțiunea 9: apăsarea lungă pe C/D aruncă o excepție.

---

## 6. Logică automată și temporizări

- **Trecere automată din pauză în stop**: după `oledPause2StopTime` secunde în pauză (implicit 15 s, configurabil la instalare) se trimite `stop` și se afișează ecranul de standby.
- **Sondarea stării**: `getState` în fiecare secundă, care actualizează și data.
- **Ceasul din standby** se actualizează în bucla principală (~0,1–0,3 s).
- **Resetarea scroll-ului** la schimbarea piesei, artistului sau albumului.
- **Alternarea text ↔ copertă** la 10 s pe 1351 / st7735.
- **Protecție la pornire pentru CAVA**: dacă `/etc/mpd.conf` nu conține `/tmp/mpd.fifo` sau `/tmp/mpd2.fifo`, cere Volumio să regenereze fișierul (altfel CAVA ar bloca citirea).
- La pornire există o pauză de 5 s pentru a aștepta Volumio, apoi logo-ul de boot (2 s).
- Încearcă să încarce `oledConfigurationFiles.json` (indexul ultimei piese), dar rezultatul nu este folosit mai departe.

---

## 7. Vizualizare audio (CAVA)

- **cava1** (`/usr/local/bin/cava`): 64 de bare, intrare FIFO `/tmp/mpd.fifo`, ieșire ASCII în `/tmp/cava_fifo`, interval 0–30, 20 fps. Alimentează **spectrul**.
- **cava2** (`/home/volumio/CAVA2/bin/cava`): 2 bare (L/R), ieșire în `/tmp/cava2_fifo`, interval 0–32. Alimentează **VU-metrele**.
- Sursele sunt fork-uri Maschine2501 (`cava`, `cava2`). Installerul copiază `mpd.conf.tmpl` în pluginul MPD din Volumio ca să adauge ieșirile FIFO.

---

## 8. Instalare și servicii

Repository-ul poate fi clonat în orice director fără spații (recomandat `/home/volumio/VolumioUI`). Scripturile își determină directorul singure (`APP_DIR`), iar codul Python își găsește fișierele relativ la `volumioui.py`.

### `install.sh`
Pașii interactivi:
1. Fusul orar și pachetele de sistem: `python3-venv`, `python3-dev`, bibliotecile pentru Pillow, toolchain-ul pentru CAVA și, opțional, `liblgpio-dev`. Adaugă utilizatorul `volumio` în grupurile `gpio`, `spi`, `i2c`.
2. Activează SPI și I2C în fișierul de boot, detectat automat: `/boot/userconfig.txt` (Volumio), `/boot/firmware/config.txt` (Bookworm) sau `/boot/config.txt`.
3. Opțional: dezactivarea Bluetooth-ului sau WiFi-ului integrat (`dtoverlay=disable-bt` / `disable-wifi`).
4. Opțional: suport pentru display touch HDMI 5" (800×480) sau 7" (1024×600).
5. Spectru/VU (compilează și instalează CAVA × 2 și serviciile lor).
6. Album-Art-Tool pentru NR1-UI-Remote (ProFTPd).
7. Verifică dacă există Python ≥ 3.9, creează `venv` și instalează `requirements.txt` (cu piwheels.org ca sursă suplimentară).
8. Tipul display-ului, layoutul inițial și rotirea.
9. Circuitul de standby.
10. Pinii GPIO pentru butoane și encoder (implicit sau introduși manual).
11. Timpul pentru trecerea din pauză în stop.
12. Dezinstalează `nr1ui.service` de la o instalare NR1-UI mai veche (dacă există), apoi generează din șablon, instalează și activează `volumioui.service`.

- `PreConfiguration.sh`: doar reconfigurarea, fără reinstalare.
- `ftp.sh`: instalează și configurează separat ProFTPd pentru NR1-UI-Remote.
- `samba.sh`: partajare Samba `VolumioUI-Samba` pe `/home/volumio`, cu drept de scriere.

### Servicii systemd
| Serviciu | Comandă |
|---|---|
| `volumioui.service` | `<APP_DIR>/venv/bin/python -u <APP_DIR>/volumioui.py`, pornit după `volumio.service`, repornit automat la eroare |
| `cava1.service` / `cava2.service` | Instanțele CAVA cu configurațiile din `ConfigurationFiles/` |

Fișierele din `service-files/` conțin placeholder-ul `@APP_DIR@`; installerul îl înlocuiește și le scrie în `/etc/systemd/system/`. Toate rulează ca utilizatorul `volumio`, cu log în journal (`journalctl -u volumioui`).

---

## 9. Probleme cunoscute (nerezolvate)

1. **Apăsarea lungă pe C/D nu funcționează.** `repeatTag` și `randomTag` sunt atribuite în funcție fără `global`, deci dau `UnboundLocalError`. Există `oled.repeat` / `oled.shuffle`, care ar trebui folosite în loc.
2. **Timeout-ul meniului Queue nu expiră practic.** În `display_update_service`, `dt = time() - prevTime` se calculează imediat după `prevTime = time()`, deci este ~0. Meniul se închide doar prin apăsarea encoderului.
3. **Normalizarea albumului este greșită.** Verificările `None` / `''` pentru `album` sunt în ramura `else`, deci valorile goale primite de la Volumio nu devin „No Album”.
4. **Installerul pentru 1322 / Braun scrie un șir gol** în `LayoutSet.txt` când se alege layoutul `Modern`.
5. **Butoanele „standard” din installer** folosesc `sed` pe `oledBtn = `, care nu se potrivește cu `oledBtnA`…`oledBtnD`. Funcționează doar pentru că valorile implicite sunt deja în fișier.
6. După ieșirea din meniuri apare o dată mesajul „render error” și ecranul se oprește ~1 s: noul ecran nu are imagine până la următoarea actualizare.
7. Pe ssd1322 `No-Spectrum`, iconița de shuffle se suprapune parțial cu formatul (`Screen4text06 = 115` vs `Screen4text35 = 104`).
8. Cod duplicat masiv: fiecare layout este scris de două ori (cu și fără durată) pentru fiecare display, iar logica de scroll se repetă de zeci de ori.
9. FIFO-urile CAVA se deschid la fiecare cadru, fără să fie închise.
10. Adresa IP se citește doar la pornire, deci nu se actualizează la schimbarea rețelei.
11. Bannerul ASCII din scripturile de instalare afișează încă „NR1-UI”.

---

## 10. Jurnalul migrării

### Eliminat
- LED-urile de stare: `modules/StatusLED{empty,gpio,pcf}.py`, `pcf-i2c-adress-config.sh`, setările `ledActive` / `ledTechnology`, întrebările LED din installer și dependențele `pcf8574`, `psutil`, `gpiozero`, `readchar`.
- Compilarea OpenSSL 1.1.1b și Python 3.8.5: `ConfigurationFiles/python/Setup`, `ConfigurationFiles/ldconf/libc.conf`.
- Installerele vechi `installbuster.sh`, `install-buildfix.sh` și `service-files/nr1uibuster.service`.

### Redenumit
- `NR1-UI` → `VolumioUI` în căi, scripturi, servicii și mesaje. Au rămas neschimbate linkurile externe `github.com/Maschine2501/NR1-UI…`, numele aplicației separate **NR1-UI-Remote** și atribuirea din README/LICENSE. Fișierul principal a devenit `volumioui.py`, serviciul `volumioui.service`, iar share-ul Samba `VolumioUI-Samba`. Variabila `NR1UIRemoteActive` a rămas, pentru că se referă la aplicația NR1-UI-Remote.

### Migrat la Python 3.11+
| Înainte | Acum |
|---|---|
| Python 3.8.5 compilat în `/home/volumio/src` | `venv` peste `python3` din sistem + `requirements.txt` |
| `socketIO-client` (nemenținut) | `python-socketio` 4.x prin `modules/volumiosocket.py` |
| `pycurl` | `requests` |
| `numpy` (doar pentru `linspace`) | Funcție proprie `linspace()` |
| `ImageDraw.textsize()` (eliminat în Pillow 10) | `textsize()` bazat pe `textbbox()`, cu aceleași dimensiuni |
| `Image.ANTIALIAS` (eliminat în Pillow 10) | `Image.LANCZOS` |
| `RPi.GPIO` (fără detecție de fronturi pe kernel 6.6+) | `rpi-lgpio` |
| `spi(..., cs_high=True)` (ignorat de luma.core recent) | Parametrul eliminat |
| `open(...).write(...)` + `.close` fără paranteze | `save_layout()` cu `with open(...)` |
| `from __future__`, `from time import *`, importuri nefolosite | Importuri explicite |
| `StandardOutput=syslog` (depreciat) | `StandardOutput=journal` |
| `sudo echo ... >> /boot/userconfig.txt` (scrierea nu se făcea ca root) | `echo ... \| sudo tee -a "$BOOTCFG"` cu detecția fișierului |

### Erori preexistente reparate (găsite la testare)
- `ScreenConfig1322.py`: commit-ul `032f495` ștersese 24 de variabile încă folosite (meniuri, VU-Meter-2/-Bar, Library Info), care au fost readăugate cu valorile originale. Tot acolo, linia `Screen8barX = Screen4text60 = 120, 50` (rezultatul unei lipiri accidentale) făcea VU-Meter-Bar să crape și suprascria poziția `Screen4text60 = 105, 50` setată pentru podcast. A fost refăcută ca `Screen8barX = 40`.
- Braun: logo-ul de boot de 128×128 pe un display de 256×64 oprea aplicația la pornire. Acum logo-urile sunt centrate.
- ssd1351: scroll-ul pentru specificații ducea la `UnboundLocalError` (lipseau declarațiile `global`), iar ecranul îngheța.
- Firul de randare murea la orice excepție în afară de `AttributeError`, de exemplu la trecerea de la o piesă la radio în timpul desenării.

### Cum a fost testat
- Pe Python 3.11 și 3.13 cu Pillow 13, luma.core 2.6, python-socketio 4.6.1. Hardware-ul (GPIO, SPI/I2C), Volumio și FIFO-urile CAVA au fost simulate, iar display-urile au fost înlocuite cu dispozitivul „dummy” din luma.
- Pentru toate cele 5 display-uri, cu spectrul activ și inactiv: standby, toate layouturile (redare, pauză, stream, ecranul alternativ cu copertă), meniul Queue, meniul de layout, Library Info și butoanele. Fără excepții; cadrele randate au fost verificate vizual.
- `modules/volumiosocket.py` a fost testat contra unui server python-socketio 4.x, care folosește același protocol ca Volumio: evenimente cu și fără date, Unicode, push de la server.
- **Netestat pe un Raspberry Pi real**: rpi-lgpio, SPI/I2C reale, CAVA și conexiunea cu Volumio.
