# VolumioUI

VolumioUI is a fork of [NR1-UI](https://github.com/Maschine2501/NR1-UI) developed by Maschine2501, inspired by diehardsk/Volumio-OledUI.

It drives an OLED/LCD display, push buttons and a rotary encoder connected to a Raspberry Pi running Volumio.

## Requirements

- A current Volumio release with Python 3.9 or newer (tested with Python 3.13).
- The repository can be cloned to any directory without spaces; `/home/volumio/VolumioUI` is recommended.

## Installation

```bash
cd /home/volumio
git clone <this repository> VolumioUI
bash /home/volumio/VolumioUI/install.sh
```

`install.sh` creates a virtual environment in `/home/volumio/VolumioUI/venv`, installs the packages from `requirements.txt` and registers `volumioui.service` (logs: `journalctl -u volumioui`). Run `PreConfiguration.sh` later to change the configuration.

See [FUNCTIONALITATI.md](FUNCTIONALITATI.md) for the full feature list.
