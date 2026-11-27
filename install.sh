#!/bin/bash
set +e #
# Boot configuration file: Volumio uses userconfig.txt, Raspberry Pi OS Bookworm uses /boot/firmware/config.txt
if [ -f /boot/userconfig.txt ]; then BOOTCFG=/boot/userconfig.txt #
elif [ -f /boot/firmware/config.txt ]; then BOOTCFG=/boot/firmware/config.txt #
else BOOTCFG=/boot/config.txt; fi #
# VolumioUI install directory = the directory this script lives in (works wherever the repository is cloned)
APP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)" #
case "$APP_DIR" in *" "*) echo "The install path must not contain spaces: $APP_DIR"; exit 1;; esac #
echo -e "\e[92m _    __      __                _       __  ______\e[0m" #
echo -e "\e[92m| |  / /___  / /_  ______ ___  (_)___  / / / /  _/\e[0m" #
echo -e "\e[92m| | / / __ \/ / / / / __ \`__ \/ / __ \/ / / // /  \e[0m" #
echo -e "\e[92m| |/ / /_/ / / /_/ / / / / / / / /_/ / /_/ // /   \e[0m" #
echo -e "\e[92m|___/\____/_/\__,_/_/ /_/ /_/_/\____/\____/___/   \e[0m" #
echo "" #
echo -e "\e[92mSeting up...\e[0m" #
echo "" #
echo "_________________________________________________________ " #
sudo dpkg-reconfigure tzdata #
sudo apt-get update #
sudo apt-get install -y python3 python3-venv python3-dev python3-pip build-essential libfreetype6-dev libjpeg-dev zlib1g-dev libopenjp2-7 git autoconf automake make libtool pkg-config libfftw3-dev libasound2-dev libncursesw5-dev libpulse-dev libiniparser-dev #
sudo apt-get install -y liblgpio-dev swig || true # optional: only needed if no prebuilt lgpio wheel is available
sudo usermod -a -G gpio,spi,i2c volumio # GPIO/SPI/I2C access for the service user
cd #
sudo chmod +x $APP_DIR/PreConfiguration.sh #
sudo chmod +x $APP_DIR/ftp.sh #
echo "dtparam=spi=on" | sudo tee -a "$BOOTCFG" > /dev/null #
echo "dtparam=i2c=on" | sudo tee -a "$BOOTCFG" > /dev/null #
echo "_________________________________________________________________ " #
echo " " #
echo " " #
echo " " #
echo " " #
echo -e "\e[92m _    __      __                _       __  ______\e[0m" #
echo -e "\e[92m| |  / /___  / /_  ______ ___  (_)___  / / / /  _/\e[0m" #
echo -e "\e[92m| | / / __ \/ / / / / __ \`__ \/ / __ \/ / / // /  \e[0m" #
echo -e "\e[92m| |/ / /_/ / / /_/ / / / / / / / /_/ / /_/ // /   \e[0m" #
echo -e "\e[92m|___/\____/_/\__,_/_/ /_/ /_/_/\____/\____/___/   \e[0m" #
echo "" #
echo -e "\e[92mConfiguration Part 1...\e[0m" #
echo " " #
echo -e "\e[4;92mDo you want to deactivate (onboard-)Bluetooth?\e[0;0m" #
echo " " #
echo "______________________ " #
echo -e "\e[93mValid selections are: \e[0m" #
echo -e "1 -> \e[92mYes\e[0m" #
echo -e "2 -> \e[91mNo\e[0m" #
echo -e "\e[93m--->\e[0m" #
getBluetooth() { #
  read -p "Enter your decision: " Bluetooth #
  case "$Bluetooth" in #
    1) #    
      echo "dtoverlay=disable-bt" | sudo tee -a "$BOOTCFG" > /dev/null #
      echo " " #
      echo -e "\e[92m(onboard-) Bluetooth is disabled...\e[0m" #
      return 0 #
      ;; #
    2) #
      echo " " #
      echo -e "\e[92m(onboard-) Bluetooth stays active...\e[0m" #
      return 0 #
      ;; #        
    *) #
      printf %s\\n "Please enter '1' or '2'" #
      return 1 #
      ;; #
  esac #
} #
until getBluetooth; do : ; done #
echo "_______________________________________________ " #
echo " " #
echo -e "\e[4;92mDo you want to deactivate (onboard-) WiFi?\e[0m" #
echo " " #
echo "______________________ " #
echo " " #
echo -e "\e[93mValid selections are: \e[0m" #
echo -e "1 -> \e[92mYes\e[0m" #
echo -e "2 -> \e[91mNo\e[0m" #
echo -e "\e[93m--->\e[0m" #
getWiFi() { #
  read -p "Enter your decision: " WiFi #
  case "$WiFi" in #
    1) #    
      echo "dtoverlay=disable-wifi" | sudo tee -a "$BOOTCFG" > /dev/null #
      echo " " #
      echo -e "\e[92m(onboard-) WiFi is disabled...\e[0m" #
      return 0 #
      ;; #
    2) #
      echo " " #
      echo -e "\e[92m(onboard-) WiFi stays active...\e[0m" #
      return 0 #
      ;; #        
    *) #
      printf %s\\n "Please enter '1' or '2'" #
      return 1 #
      ;; #
  esac #
} #
until getWiFi; do : ; done #
echo "_______________________________________________________ " #
echo " " #
echo -e "\e[4;92mDo you want to activate Touch-Display-Support?\e[0;0m" #
echo -e "\e[92mNeeded for "'"unofficial"'" displays...\e[0m" #
echo "" #
echo -e "\e[91m---> Touchdisplay Plugin in Volumio needed!!! \e[0m" #
echo -e "\e[91m------> Please install Plugin after Setup. \e[0m" #
echo " " #
echo "______________________ " #
echo -e "\e[93mValid selections are: \e[0m" #
echo -e "1 -> \e[92m5-Inch / 800x480 Pixel\e[0m" #
echo -e "2 -> \e[92m7-Inch / 1024x600 Pixel\e[0m" #
echo -e "3 -> \e[91mNo Touchscreen\e[0m" #
echo -e "\e[93m--->" #
getDisp() { #
  read -p "Enter your decision: " Disp #
  case "$Disp" in #
    1) #    
      echo "hdmi_force_hotplug=1" | sudo tee -a "$BOOTCFG" > /dev/null #
      echo "hdmi_group=2" | sudo tee -a "$BOOTCFG" > /dev/null #
      echo "hdmi_mode=87" | sudo tee -a "$BOOTCFG" > /dev/null #
      echo "hdmi_cvt=800 480 60 6 0 0 0" | sudo tee -a "$BOOTCFG" > /dev/null #
      echo "hdmi_drive=1" | sudo tee -a "$BOOTCFG" > /dev/null #
      echo " " #
      echo -e "\e[92mTouch-Display-Support enabled...\e[0m" #
      return 0 #
      ;; #
    2) #    
      echo "hdmi_force_hotplug=1" | sudo tee -a "$BOOTCFG" > /dev/null #
      echo "hdmi_group=2" | sudo tee -a "$BOOTCFG" > /dev/null #
      echo "hdmi_mode=87" | sudo tee -a "$BOOTCFG" > /dev/null #
      echo "hdmi_cvt=1024 600 60 6 0 0 0" | sudo tee -a "$BOOTCFG" > /dev/null #
      echo "hdmi_drive=1" | sudo tee -a "$BOOTCFG" > /dev/null #
      echo " " #
      echo -e "\e[92mTouch-Display-Support enabled...\e[0m" #
      return 0 #
      ;; #
    3) #
      echo " " #
      echo -e "\e[92mTouch-Display-Support disabled...\e[0m" #
      return 0 #
      ;; #        
    *) #
      printf %s\\n "Please enter '1', '2' or '3'" #
      return 1 #
      ;; #
  esac #
} #
until getDisp; do : ; done #
echo "_________________________________________________________ " #
echo " " #
echo -e "\e[4;92mDo you want to use Spectrum/VU-Meter?\e[0;0m" #
echo -e "\e[92m(This enables two CAVA instances)\e[0m" #
echo "" #
echo -e "\e[91m---> This needs some resources!!! " #
echo -e "-> Better use Pi3 or above.\e[0m" #
echo " " #
echo "______________________ " #
echo " " #
echo -e "\e[93mValid selections are: \e[0m" #
echo -e "1 -> \e[92mYes\e[0m" #
echo -e "2 -> \e[91mNo\e[0m" #
echo -e "\e[93m--->\e[0m" #" #
getCAVATag() { #
  read -p "Enter your decision: " CAVATag #
  case "$CAVATag" in #
    1) #    
      sed -i 's/\(SpectrumActive = \)\(.*\)/\1True/' $APP_DIR/ConfigurationFiles/PreConfiguration.py #
      echo " " #
      echo -e "\e[92mCAVA/Spectrum will be installed...\e[0m" #
      return 0 #
      ;; #
    2) #
      sed -i 's/\(SpectrumActive = \)\(.*\)/\1False/' $APP_DIR/ConfigurationFiles/PreConfiguration.py #
      echo " " #
      echo -e "\e[92mCAVA/Spectrum won't be installed...\e[0m" #
      return 0 #
      ;; #        
    *) #
      printf %s\\n "Please enter '1' or '2'" #
      return 1 #
      ;; #
  esac #
} #
until getCAVATag; do : ; done #
echo "________________________________________________________________________ " #
echo " " #
echo " " #
echo -e "\e[4;92mDo you want to activate Album-Art-Tool for NR1-UI-Remote?\e[0;0m" #
echo " " #
echo -e "More informations under: \e[93mhttps://github.com/Maschine2501/NR1-UI-Remote\e[0m" #
echo " " #
echo -e "\e[25;91mIf you select YES you'll get a promt, select: "'"Standalone"'" \e[0;0m" #
echo "______________________ " #
echo " " #
echo -e "\e[93mValid selections are: \e[0m" #
echo -e "1 -> \e[92mYes\e[0m" #
echo -e "2 -> \e[91mNo\e[0m" #
echo -e "\e[93m--->\e[0m" #
cd #
getRemote() { #
  read -p "Enter your decision: " Remote #
  case "$Remote" in #
    1) #    
      sed -i 's/\(NR1UIRemoteActive = \)\(.*\)/\1True/' $APP_DIR/ConfigurationFiles/PreConfiguration.py #
      sudo apt install -y proftpd-basic #
      sudo cp $APP_DIR/ConfigurationFiles/proftpd/proftpd.conf /etc/proftpd #
      sudo cp $APP_DIR/ConfigurationFiles/proftpd/proftp-custom.conf /etc/proftpd/conf.d #
      sudo mkdir /home/volumio/proftpd #
      sudo chmod 777 /home/volumio/proftpd #
      sudo cp $APP_DIR/ConfigurationFiles/proftpd/controls.log /home/volumio/proftpd  #
      sudo cp $APP_DIR/ConfigurationFiles/proftpd/proftpd.log /home/volumio/proftpd #
      sudo service proftpd restart #
      echo " " #
      echo -e "\e[92mAlbum-Art-Tool is activated...\e[0m" #
      return 0 #
      ;; #
    2) #
      sed -i 's/\(NR1UIRemoteActive = \)\(.*\)/\1False/' $APP_DIR/ConfigurationFiles/PreConfiguration.py
      echo " " #
      echo -e "\e[92mAlbum-Art-Tool is not active...\e[0m" #
      return 0 #
      ;; #        
    *) #
      printf %s\\n "Please enter '1' or '2'" #
      return 1 #
      ;; #
  esac #
} #
until getRemote; do : ; done #
echo -e "\e[92mSetting up the Python virtual environment...\e[0m" #
if ! python3 -c 'import sys; sys.exit(0 if sys.version_info >= (3, 9) else 1)'; then #
    echo -e "\e[91mPython 3.9 or newer is required (found: $(python3 --version 2>&1)).\e[0m" #
    echo -e "\e[91mPlease use a current Volumio release (Debian Bookworm based).\e[0m" #
    exit 1 #
fi #
python3 -m venv $APP_DIR/venv #
$APP_DIR/venv/bin/pip install --upgrade pip setuptools wheel #
$APP_DIR/venv/bin/pip install --extra-index-url https://www.piwheels.org/simple -r $APP_DIR/requirements.txt #
echo -e "\e[92mAll Python related modules are installed...\e[0m" #
cd #
if [[ $CAVATag -eq 1 ]];
then
    echo -e "\e[92mInstalling Cava...\e[0m"
    git clone https://github.com/Maschine2501/cava.git #
    cd cava #
    sudo bash autogen.sh #
    ./configure && make -j4 && sudo make install #
    cd #
    git clone https://github.com/Maschine2501/cava2.git /home/volumio/CAVAinstall #
    cd /home/volumio/CAVAinstall #
    sudo bash ./autogen.sh #
    ./configure --prefix=/home/volumio/CAVA2 && make -j4 && sudo make install #
    cd #
    sed "s#@APP_DIR@#$APP_DIR#g" "$APP_DIR/service-files/cava1.service" | sudo tee /etc/systemd/system/cava1.service > /dev/null #
    sed "s#@APP_DIR@#$APP_DIR#g" "$APP_DIR/service-files/cava2.service" | sudo tee /etc/systemd/system/cava2.service > /dev/null #
    sudo systemctl daemon-reload #
    sudo systemctl enable cava1.service #
    sudo systemctl enable cava2.service #
fi
echo -e "\e[92mInstalling VolumioUI...\e[0m"
chmod +x "$APP_DIR/volumioui.py" #
if systemctl list-unit-files nr1ui.service > /dev/null 2>&1; then # remove the service of the old NR1-UI installation
    sudo systemctl disable --now nr1ui.service #
    sudo rm -f /lib/systemd/system/nr1ui.service /etc/systemd/system/nr1ui.service #
fi #
sed "s#@APP_DIR@#$APP_DIR#g" "$APP_DIR/service-files/volumioui.service" | sudo tee /etc/systemd/system/volumioui.service > /dev/null #
sudo systemctl daemon-reload #
sudo systemctl enable volumioui.service #
if [[ $CAVATag -eq 1 ]];
then
    sudo cp $APP_DIR/ConfigurationFiles/mpd.conf.tmpl /volumio/app/plugins/music_service/mpd #
    echo " " #
    echo " " #
    echo -e "\e[92mFifo-Audio-Outputs for Cava has been added to mpd.conf\e[0m"
    echo " " #
    echo " " #
    sudo service mpd restart #
fi
echo "_________________________________________________________________ " #
echo " " #
echo " " #
echo " " #
echo " " #
echo -e "\e[92m _    __      __                _       __  ______\e[0m" #
echo -e "\e[92m| |  / /___  / /_  ______ ___  (_)___  / / / /  _/\e[0m" #
echo -e "\e[92m| | / / __ \/ / / / / __ \`__ \/ / __ \/ / / // /  \e[0m" #
echo -e "\e[92m| |/ / /_/ / / /_/ / / / / / / / /_/ / /_/ // /   \e[0m" #
echo -e "\e[92m|___/\____/_/\__,_/_/ /_/ /_/_/\____/\____/___/   \e[0m" #
echo "" #
echo -e "\e[92mConfiguration Part 2...\e[0m" #
echo "" #
echo "" #
echo "" #
echo -e "\e[4;92mPlease select your Display-Type.\e[0;0m" #
echo " " #
echo " " #
echo "_____________________ " #
echo -e "\e[93mValid selections are:\e[0m" #
echo -e "1 -> for \e[92mssd1306\e[0m" #
echo -e "2 -> for \e[92mssd1322\e[0m" #
echo -e "3 -> for \e[92mBraun-specific\e[0m" #
echo -e "4 -> for \e[92mssd1351\e[0m" #
echo -e "5 -> for \e[92mst7735\e[0m" #
echo -e "\e[93m---> \e[0m" #
getDisplayType() { #
  read -p "Enter your decision: " DisplayNumber #
  case "$DisplayNumber" in #
    1) #
      sed -i 's/\(DisplayTechnology = \)\(.*\)/\1"'"i2c1306"'"/' $APP_DIR/ConfigurationFiles/PreConfiguration.py # 
      echo " " #
      echo -e "\e[92mSet Display-Type as ssd1306\e[0m" #
      return 0 #
      ;; #
    2) #
      sed -i 's/\(DisplayTechnology = \)\(.*\)/\1"'"spi1322"'"/' $APP_DIR/ConfigurationFiles/PreConfiguration.py #
      echo " " #
      echo -e "\e[92mSet Display-Type as ssd1322\e[0m" #
      return 0 #
      ;; #         
    3) #
      sed -i 's/\(DisplayTechnology = \)\(.*\)/\1"'"Braun"'"/' $APP_DIR/ConfigurationFiles/PreConfiguration.py #
      echo " " #
      echo -e "\e[92mSet Display-Type as Braun-Specific\e[0m" #
      return 0 #
      ;; # 
    4) #
      sed -i 's/\(DisplayTechnology = \)\(.*\)/\1"'"spi1351"'"/' $APP_DIR/ConfigurationFiles/PreConfiguration.py #
      sed -i 's/\(NR1UIRemoteActive = \)\(.*\)/\1True/' $APP_DIR/ConfigurationFiles/PreConfiguration.py #
      echo " " #
      echo -e "\e[92mSet Display-Type as ssd1351\e[0m" #
      return 0 #
      ;; #         
    5) #
      sed -i 's/\(DisplayTechnology = \)\(.*\)/\1"'"st7735"'"/' $APP_DIR/ConfigurationFiles/PreConfiguration.py #
      sed -i 's/\(NR1UIRemoteActive = \)\(.*\)/\1True/' $APP_DIR/ConfigurationFiles/PreConfiguration.py #
      echo " " #
      echo -e "\e[92mSet Display-Type as st7735\e[0m" #
      return 0 #
      ;; #          
    *) #
      printf %s\\n "Please enter '1' or '2' or '3' or '4' or '5'" #
      return 1 #
      ;; #
  esac #
} #
until getDisplayType; do : ; done #
echo "_________________________________________________________________ " #
echo " " #
getScreenLayout1306() { #
  read -p "Enter your decision: " DisplayNumber #
  case "$DisplayNumber" in #
    1) #    
      sed -i 's/\(NowPlayingLayout = \)\(.*\)/\1"'"Spectrum-Screen"'"/' $APP_DIR/ConfigurationFiles/PreConfiguration.py # 
      echo "Spectrum-Screen" > $APP_DIR/ConfigurationFiles/LayoutSet.txt #
      echo " " #
      echo -e "\e[92mSet Layout as Spectrum-Screen\e[0m" #
      return 0 #
      ;; #
    2) #
      sed -i 's/\(NowPlayingLayout = \)\(.*\)/\1"'"Progress-Bar"'"/' $APP_DIR/ConfigurationFiles/PreConfiguration.py #
      echo "Progress-Bar" > $APP_DIR/ConfigurationFiles/LayoutSet.txt #
      echo " " #
      echo -e "\e[92mSet Layout as Progress-Bar\e[0m" #
      return 0 #
      ;; #         
    *) #
      printf %s\\n "Please enter a number between '1' and '2'" #
      return 1 #
      ;; #
  esac #
} #
getScreenLayout1351() { #
  read -p "Enter your decision: " DisplayNumber #
  case "$DisplayNumber" in #
    1) #    
      sed -i 's/\(NowPlayingLayout = \)\(.*\)/\1"'"Spectrum-Center"'"/' $APP_DIR/ConfigurationFiles/PreConfiguration.py # 
      echo "Spectrum-Center" > $APP_DIR/ConfigurationFiles/LayoutSet.txt #
      echo " " #
      echo -e "\e[92mSet Layout as Spectrum-Center\e[0m" #
      return 0 #
      ;; #
    2) #
      sed -i 's/\(NowPlayingLayout = \)\(.*\)/\1"'"No-Spectrum"'"/' $APP_DIR/ConfigurationFiles/PreConfiguration.py #
      echo "No-Spectrum" > $APP_DIR/ConfigurationFiles/LayoutSet.txt #
      echo " " #
      echo -e "\e[92mSet Layout as No-Spectrum\e[0m" #
      return 0 #
      ;; #         
    *) #
      printf %s\\n "Please enter '1' or '2'" #
      return 1 #
      ;; #
  esac #
} #
getScreenLayout7735() { #
  read -p "Enter your decision: " DisplayNumber #
  case "$DisplayNumber" in #
    1) #    
      sed -i 's/\(NowPlayingLayout = \)\(.*\)/\1"'"Spectrum-Center"'"/' $APP_DIR/ConfigurationFiles/PreConfiguration.py # 
      echo "Spectrum-Center" > $APP_DIR/ConfigurationFiles/LayoutSet.txt #
      echo " " #
      echo -e "\e[92mSet Layout as Spectrum-Center\e[0m" #
      return 0 #
      ;; #
    2) #
      sed -i 's/\(NowPlayingLayout = \)\(.*\)/\1"'"No-Spectrum"'"/' $APP_DIR/ConfigurationFiles/PreConfiguration.py #
      echo "No-Spectrum" > $APP_DIR/ConfigurationFiles/LayoutSet.txt #
      echo " " #
      echo -e "\e[92mSet Layout as No-Spectrum\e[0m" #
      return 0 #
      ;; #         
    *) #
      printf %s\\n "Please enter '1' or '2'" #
      return 1 #
      ;; #
  esac #
}
getScreenLayout1322() { #
  read -p "Enter your decision: " DisplayNumber #
  case "$DisplayNumber" in #
    1) #    
      sed -i 's/\(NowPlayingLayout = \)\(.*\)/\1"'"Spectrum-Center"'"/' $APP_DIR/ConfigurationFiles/PreConfiguration.py #
      echo "Spectrum-Center" > $APP_DIR/ConfigurationFiles/LayoutSet.txt #
      echo " " #
      echo -e "\e[92mSet Screen Layout as Spectrum-Center\e[0m" #
      return 0 #
      ;; #         
    2) #
      sed -i 's/\(NowPlayingLayout = \)\(.*\)/\1"'"No-Spectrum"'"/' $APP_DIR/ConfigurationFiles/PreConfiguration.py # 
      echo "No-Spectrum" > $APP_DIR/ConfigurationFiles/LayoutSet.txt #
      echo " " #
      echo -e "\e[92mSet Screen Layout as No-Spectrum\e[0m" #
      return 0 #
      ;; #
    3) #
      sed -i 's/\(NowPlayingLayout = \)\(.*\)/\1"'"Modern"'"/' $APP_DIR/ConfigurationFiles/PreConfiguration.py #
      echo "" > $APP_DIR/ConfigurationFiles/LayoutSet.txt #
      echo " " #
      echo -e "\e[92mSet Screen Layout as Modern\e[0m" #
      return 0 #
      ;; #         
    4) #    
      sed -i 's/\(NowPlayingLayout = \)\(.*\)/\1"'"VU-Meter-2"'"/' $APP_DIR/ConfigurationFiles/PreConfiguration.py # 
      echo "VU-Meter-2" > $APP_DIR/ConfigurationFiles/LayoutSet.txt #
      echo " " #
      echo -e "\e[92mSet Screen Layout as VU-Meter-2\e[0m" #
      return 0 #
      ;; #
    5) #
      sed -i 's/\(NowPlayingLayout = \)\(.*\)/\1"'"VU-Meter-Bar"'"/' $APP_DIR/ConfigurationFiles/PreConfiguration.py #
      echo "VU-Meter-Bar" > $APP_DIR/ConfigurationFiles/LayoutSet.txt #
      echo " " #
      echo -e "\e[92mSet Screen Layout as VU-Meter-Bar\e[0m" #
      return 0 #
      ;; #         
    *) #
      printf %s\\n "Please enter a number between '1' and '9'" #
      return 1 #
      ;; #
  esac #
} #
if [[ $CAVATag -eq 2 && $DisplayNumber -eq 1 ]];
then #
    sed -i 's/\(NowPlayingLayout = \)\(.*\)/\1"'"Progress-Bar"'"/' $APP_DIR/ConfigurationFiles/PreConfiguration.py #
    echo "Progress-Bar" > $APP_DIR/ConfigurationFiles/LayoutSet.txt #
fi #
if [[ $CAVATag -eq 2 && $DisplayNumber -eq 2 ]];
then
#else
    sed -i 's/\(NowPlayingLayout = \)\(.*\)/\1"'"No-Spectrum"'"/' $APP_DIR/ConfigurationFiles/PreConfiguration.py #
    echo "No-Spectrum" > $APP_DIR/ConfigurationFiles/LayoutSet.txt #
fi #
if [[ $CAVATag -eq 2 && $DisplayNumber -eq 4 ]];
then
#else
    sed -i 's/\(NowPlayingLayout = \)\(.*\)/\1"'"No-Spectrum"'"/' $APP_DIR/ConfigurationFiles/PreConfiguration.py #
    echo "No-Spectrum" > $APP_DIR/ConfigurationFiles/LayoutSet.txt #
fi #
if [[ $CAVATag -eq 2 && $DisplayNumber -eq 5 ]];
then
#else
    sed -i 's/\(NowPlayingLayout = \)\(.*\)/\1"'"No-Spectrum"'"/' $APP_DIR/ConfigurationFiles/PreConfiguration.py #
    echo "No-Spectrum" > $APP_DIR/ConfigurationFiles/LayoutSet.txt #
fi #
if [[ $CAVATag -eq 1 ]];
then
    echo "" #
    echo -e "\e[4;92mPlease select your Screen Layout.\e[0;;0m" #
    echo ""#
    echo -e "\e[93mYou can find Previews/Screenshots here: \e[0m" #
    echo -e "\e[93mhttps://github.com/Maschine2501/NR1-UI \e[0m" #
    if [ $DisplayNumber -eq 1 ]; #
    then #
       echo "_____________________" #
       echo -e "\e[93mValid selections are:\e[0m" #
       echo -e "1 -> \e[92mSpectrum-Screen\e[0m" #
       echo -e "2 -> \e[92mProgress-Bar\e[0m" #
       echo -e "\e[93m---> \e[0m" #
       until getScreenLayout1306; do : ; done #
    fi #
    if [ $DisplayNumber -eq 2 ]; #
    then #
       echo "_____________________ " #   
       echo -e "\e[93mValid selections are:\e[0m" #
       echo -e "1 -> for \e[92mSpectrum-Center\e[0m" #
       echo -e "2 -> for \e[92mNo-Spectrum\e[0m" #
       echo -e "3 -> for \e[92mModern\e[0m" #
       echo -e "4 -> for \e[92mVU-Meter-2\e[0m" #
       echo -e "5 -> for \e[92mVU-Meter-Bar\e[0m" #
       echo -e "\e[93m---> \e[0m" #
       until getScreenLayout1322; do : ; done #
    fi #
    if [ $DisplayNumber -eq 3 ]; #
    then #
       echo "_____________________ " #   
       echo -e "\e[93mValid selections are:\e[0m" #
       echo -e "1 -> for \e[92mSpectrum-Center\e[0m" #
       echo -e "2 -> for \e[92mNo-Spectrum\e[0m" #
       echo -e "3 -> for \e[92mModern\e[0m" #
       echo -e "4 -> for \e[92mVU-Meter-2\e[0m" #
       echo -e "5 -> for \e[92mVU-Meter-Bar\e[0m" #
       echo -e "\e[93m---> \e[0m" #
       until getScreenLayout1322; do : ; done #
    fi #
    if [ $DisplayNumber -eq 4 ]; #
    then #
       echo "_____________________" #
       echo -e "\e[93mValid selections are:\e[0m" #
       echo -e "1 -> \e[92mSpectrum-Center\e[0m" #
       echo -e "2 -> \e[92mNo-Spectrum\e[0m" #
       echo -e "\e[93m---> \e[0m" #
       until getScreenLayout1351; do : ; done #
    fi #
    if [ $DisplayNumber -eq 5 ]; #
    then #
       echo "_____________________" #
       echo -e "\e[93mValid selections are:\e[0m" #
       echo -e "1 -> \e[92mSpectrum-Center\e[0m" #
       echo -e "2 -> \e[92mNo-Spectrum\e[0m" #
       echo -e "\e[93m---> \e[0m" #
       until getScreenLayout7735; do : ; done #
    fi
fi #
#if [[ $CAVATag -eq 2 ]]; #
#then #
#    if [ $DisplayNumber -eq 1 ];
#    then #
#        sed -i 's/\(NowPlayingLayout = \)\(.*\)/\1"'"Progress-Bar"'"/' $APP_DIR/ConfigurationFiles/PreConfiguration.py #
#        echo "Progress-Bar" > $APP_DIR/ConfigurationFiles/LayoutSet.txt #
#    #fi
#    #if [ $DisplayNumber -eq 2 ]; #
#    else
#        sed -i 's/\(NowPlayingLayout = \)\(.*\)/\1"'"No-Spectrum"'"/' $APP_DIR/ConfigurationFiles/PreConfiguration.py # 
#        echo "No-Spectrum" > $APP_DIR/ConfigurationFiles/LayoutSet.txt #
#    fi
#fi #
echo "_________________________________________________________________ " #
echo " " #
echo -e "\e[4;92mShould the Display be rotated? \e[0;0m" #
echo " " #
echo "_____________________ " #
echo -e "\e[93mValid selections are:\e[0m" #
echo -e "1 -> \e[92mDisplay not rotated\e[0m" #
echo -e "2 -> \e[92mDisplay rotated 180 degrees \e[0m" #
echo -e "\e[93m---> \e[0m" #
getDisplayRotation() { #
  read -p "Enter your decision: " RotationNumber #
  case "$RotationNumber" in #
    1) #    
      sed -i 's/\(oledrotation = \)\(.*\)/\10/' $APP_DIR/ConfigurationFiles/PreConfiguration.py # 
      echo " " #
      echo -e "\e[92mSet Display-Rotation to zero Rotation.\e[0m" #
      return 0 #
      ;; #
    2) #
      sed -i 's/\(oledrotation = \)\(.*\)/\12/' $APP_DIR/ConfigurationFiles/PreConfiguration.py #
      echo " " #
      echo -e "\e[92mSet Display-Rotation to 180 degrees Rotation\e[0m" #
      return 0 #
      ;; #         
    *) #
      printf %s\\n "Please enter '1' or '2'" #
      return 1 #
      ;; #
  esac #
} #
until getDisplayRotation; do : ; done #
echo "_________________________________________________________________ " #
echo " " #
echo -e "\e[4;92mDo you use the Standby-Circuit?\e[0;0m" #
echo " " #
echo -e "\e[93mMore informations here: \e[0m" #
echo -e "\e[93mhttps://github.com/Maschine2501/NR1-UI/wiki/Standby-Module \e[0;0m" #
echo " " #
echo -e "\e[4;91mWARNING: Do not select YES if you do not have connected the circuit!!!\e[0;0m" #
echo " " #
echo "______________________ " #
echo -e "\e[93mValid selections are:\e[0m" #
echo -e "1 -> \e[92mYes\e[0m" #
echo -e "2 -> \e[91mNo\e[0m" #
echo -e "\e[93m----> \e[0m" #
StandbyUsage() { #
  read -p "Enter your decision: " StandbyNumber #
  case "$StandbyNumber" in #
    1) #   
      sed -i 's/\(StandbyActive = \)\(.*\)/\1True/' $APP_DIR/ConfigurationFiles/PreConfiguration.py #
      echo "dtoverlay=gpio-shutdown" | sudo tee -a "$BOOTCFG" > /dev/null #
      echo " " #
      echo -e "\e[92mActivated Standby-Function\e[0m" #
      return 0 #
      ;; #
    2) #
      sed -i 's/\(StandbyActive = \)\(.*\)/\1False/' $APP_DIR/ConfigurationFiles/PreConfiguration.py #
      echo " " #
      echo -e "\e[92mDeactivated Standby-Function\e[0m" #
      return 0 #
      ;; #         
    *) #
      printf %s\\n "Please enter '1' or '2'" #
      return 1 #
      ;; #
  esac #
} #
until StandbyUsage; do : ; done #
echo "_________________________________________________________________ " #
echo " " #
echo -e "\e[4;92mPlease select your Button- / Rotary- configuration\e[0;0m" #
echo " " #
echo -e "\e[93m*standard*-configuration means a conection like this: \e[0m" #
echo -e "\e[93mhttps://raw.githubusercontent.com/Maschine2501/NR1-UI/master/wiki/wiring/Wiring.jpg\e[0m" #
echo " " #
echo "_____________________" #
echo -e "\e[93mValid selections are:\e[0m" #
echo -e "\e[92m1 -> standard\e[0m" #
echo -e "\e[91m2 -> custom\e[0m" #
echo -e "\e[93m--->\e[0m" #
getGPIONumberA() { #
  read -p "Please enter the BCM Number for Button A :" ANumber #
  case "$ANumber" in #
    0|1|2|3|4|5|6|7|8|9|10|11|12|13|14|15|16|17|18|19|20|21|22|23|24|25|26|27) #    
      sed -i "s/\(oledBtnA = \)\(.*\)/\1$ANumber/" $APP_DIR/ConfigurationFiles/PreConfiguration.py #
      echo " " #
      return 0 #
      ;; #
    *) #
      printf %s\\n "Number was out of range...(must be 0-27)" #
      return 1 #
      ;; #
  esac #
} #
getGPIONumberB() { #
  read -p "Please enter the BCM Number for Button B :" BNumber #
  case "$BNumber" in #
    0|1|2|3|4|5|6|7|8|9|10|11|12|13|14|15|16|17|18|19|20|21|22|23|24|25|26|27) #    
      sed -i "s/\(oledBtnB = \)\(.*\)/\1$BNumber/" $APP_DIR/ConfigurationFiles/PreConfiguration.py #
      echo " " #
      return 0 #
      ;; #
    *) #
      printf %s\\n "Number was out of range...(must be 0-27)" #
      return 1 #
      ;; #
  esac #
} #
getGPIONumberC() { #
  read -p "Please enter the BCM Number for Button C :" CNumber #
  case "$CNumber" in #
    0|1|2|3|4|5|6|7|8|9|10|11|12|13|14|15|16|17|18|19|20|21|22|23|24|25|26|27) #    
      sed -i "s/\(oledBtnC = \)\(.*\)/\1$CNumber/" $APP_DIR/ConfigurationFiles/PreConfiguration.py #
      echo " " #
      return 0 #
      ;; #
    *) #
      printf %s\\n "Number was out of range...(must be 0-27)" #
      return 1 #
      ;; #
  esac #
} #
getGPIONumberD() { #
  read -p "Please enter the BCM Number for Button D :" DNumber #
  case "$DNumber" in #
    0|1|2|3|4|5|6|7|8|9|10|11|12|13|14|15|16|17|18|19|20|21|22|23|24|25|26|27) #    
      sed -i "s/\(oledBtnD = \)\(.*\)/\1$DNumber/" $APP_DIR/ConfigurationFiles/PreConfiguration.py #
      echo " " #
      return 0 #
      ;; #
    *) #
      printf %s\\n "Number was out of range...(must be 0-27)" #
      return 1 #
      ;; #
  esac #
} #
getGPIONumberL() { #
  read -p "Please enter the BCM Number for Rotary-Left :" LNumber #
  case "$LNumber" in #
    0|1|2|3|4|5|6|7|8|9|10|11|12|13|14|15|16|17|18|19|20|21|22|23|24|25|26|27) #    
      sed -i "s/\(oledRtrLeft = \)\(.*\)/\1$LNumber/" $APP_DIR/ConfigurationFiles/PreConfiguration.py #
      echo " " #
      return 0 #
      ;; #
    *) #
      printf %s\\n "Number was out of range...(must be 0-27)" #
      return 1 #
      ;; #
  esac #
} #
getGPIONumberR() { #
  read -p "Please enter the BCM Number for Rotary-Right :" RNumber #
  case "$RNumber" in #
    0|1|2|3|4|5|6|7|8|9|10|11|12|13|14|15|16|17|18|19|20|21|22|23|24|25|26|27) #    
      sed -i "s/\(oledRtrRight = \)\(.*\)/\1$RNumber/" $APP_DIR/ConfigurationFiles/PreConfiguration.py #
      echo " " #
      return 0 #
      ;; #
    *) #
      printf %s\\n "Number was out of range...(must be 0-27)" #
      return 1 #
      ;; #
  esac #
} #
getGPIONumberRB() { #
  read -p "Please enter the BCM Number for Rotary-Button :" RBNumber #
  case "$RBNumber" in #
    0|1|2|3|4|5|6|7|8|9|10|11|12|13|14|15|16|17|18|19|20|21|22|23|24|25|26|27) #    
      sed -i "s/\(oledRtrBtn = \)\(.*\)/\1$RBNumber/" $APP_DIR/ConfigurationFiles/PreConfiguration.py #
      echo " " #
      return 0 #
      ;; #
    *) #
      printf %s\\n "Number was out of range...(must be 0-27)" #
      return 1 #
      ;; #
  esac #
}
getButtonLayout() { #
  read -p "Enter your decision: " ButonNumber #
  case "$ButonNumber" in #
    1) #    
      sed -i 's/\(oledBtn = \)\(.*\)/\14/' $APP_DIR/ConfigurationFiles/PreConfiguration.py #
      sed -i 's/\(oledBtn = \)\(.*\)/\117/' $APP_DIR/ConfigurationFiles/PreConfiguration.py # 
      sed -i 's/\(oledBtn = \)\(.*\)/\15/' $APP_DIR/ConfigurationFiles/PreConfiguration.py # 
      sed -i 's/\(oledBtn = \)\(.*\)/\16/' $APP_DIR/ConfigurationFiles/PreConfiguration.py # 
      sed -i 's/\(oledRtrLeft = \)\(.*\)/\122/' $APP_DIR/ConfigurationFiles/PreConfiguration.py # 
      sed -i 's/\(oledRtrRight = \)\(.*\)/\123/' $APP_DIR/ConfigurationFiles/PreConfiguration.py # 
      sed -i 's/\(oledRtrBtn = \)\(.*\)/\127/' $APP_DIR/ConfigurationFiles/PreConfiguration.py #  
      echo " " #
      echo -e "\e[92mSet standard-buttonlayout\e[0m" #
      return 0 #
      ;; #
    2) #
      echo -e "\e[4;92mPlease Enter the BCM-(GPIO) Number for each Button.\e[0;0m" #
      echo " " #
      echo -e "\e[93mFor BCM2 enter 2, for BCM17 enter 17...\e[0m" #
      echo -e "\e[93mBCM-list: https://de.pinout.xyz/#\e[0m" #
      echo " " #
      echo -e "\e[91mthe input is not filtered!!!\e[0m" #
      echo -e "\e[91m-> if you enter something wrong, something wrong will happen!\e[0m" #
      echo " " #
      until getGPIONumberA; do : ; done #
      until getGPIONumberB; do : ; done #
      until getGPIONumberC; do : ; done #
      until getGPIONumberD; do : ; done #     
      until getGPIONumberL; do : ; done #
      until getGPIONumberR; do : ; done #
      until getGPIONumberRB; do : ; done #      
      echo " " #
      echo -e "\e[92mSet custom-buttonlayout\e[0m" #
      return 0 #
      ;; #        
    *) #
      printf %s\\n "Please enter '1' or '2'" #
      return 1 #
      ;; #
  esac #
} #
until getButtonLayout; do : ; done #
echo "_________________________________________________________________" #
echo " " #
echo -e "\e[4;92mPlease enter a Value for Pause -> to -> Stop -Time.\e[0;0m" #
echo " " #
echo -e "\e[93mValue is in Seconds = 15 = 15 Seconds.\e[0m" #
echo -e "\e[93mAfter this time, while playback is paused, player will Stop and return to Standby-Screen.\e[0;0m" #
echo " " #
echo "____________________________________________ " #
echo -e "\e[93mValid values are numbers between 1 and 86400\e[0m" #
echo -e "\e[93m86400 seconds are 24 hours...\e[0m" #
echo " " #
getPlay2PauseTime() { #
  read -p "Enter a Time (in seconds): " Play2PauseT #
  case "$Play2PauseT" in #
    [1-9]|[1-9][0-9]|[1-9][0-9][0-9]|[1-9][0-9][0-9][0-9]|[1-8][0-6][0-3][0-9][0-9]|86400) #     
      sed -i "s/\(oledPause2StopTime = \)\(.*\)/\1$Play2PauseT.0/" $APP_DIR/ConfigurationFiles/PreConfiguration.py #
      echo " " #
      echo -n "Set Play-to-Pause timer to "; echo -n "${Play2PauseT} "; echo -n "seconds" #
      return 0 #
      ;; #
    *) #
      printf %s\\n "Please enter a number between '1' and '86400'" #
      return 1 #
      ;; #
  esac #
} #
until getPlay2PauseTime; do : ; done #
echo " " #
echo " " #
echo " " #
echo " " #
echo -e "\e[4;92mConfiguration has finished, congratulations!\e[0;0m" #
echo " " #
echo " " #
echo -e "\e[93mPlease have a look in the Installation instructions to finish setup.\e[0m" #                                                                                                                      
echo " " #
echo -e "\e[93mhttps://github.com/Maschine2501/NR1-UI/wiki\e[0m" #
echo " " #
echo " " #
echo -e "\e[25;91mIf you use CAVA/Spectrum: \e[0;0m" #
echo " " #
echo -e "\e[91mPlease set Audio-Output to HDMI or Headphones and save setting.\e[0m" #
echo -e "\e[91mNow Select your DAC/Playback device and save aggain.\e[0m" #
exit 0 #
