#!/bin/bash

echo "                                        __    __       ";
echo "   ___  ___  _    __ ___  ____ ___  ___/ /   / /  __ __";
echo "  / _ \\/ _ \\| |/|/ // -_)/ __// -_)/ _  /   / _ \\/ // /";
echo " / .__/\\___/|__,__/ \\__//_/   \\__/ \\_,_/   /_.__/\\_, / ";
echo "/_/                                             /___/  ";

echo "   ____                                                      _____                              ";
echo "  / ___| __ _ _ __ ___   ___  ___  ___ _ ____   _____ _ __  | ____|_  ___ __  _ __ ___  ___ ___ ";
echo " | |  _ / _\` | '_ \` _ \\ / _ \\/ __|/ _ \\ '__\\ \\ / / _ \\ '__| |  _| \\ \\/ / '_ \\| '__/ _ \\/ __/ __|";
echo " | |_| | (_| | | | | | |  __/\\__ \\  __/ |   \\ V /  __/ |    | |___ >  <| |_) | | |  __/\\__ \\__ \\";
echo "  \\____|\\__,_|_| |_| |_|\\___||___/\\___|_|    \\_/ \\___|_|    |_____/_/\\_\\ .__/|_|  \\___||___/___/";
echo "                                                                       |_|                      ";

set -eu -o pipefail

USERID=${USER_UID:-1000}
GROUPID=${GROUP_UID:-1000}
DONT_VERIFY_EVERY_TIME=${DISABLE_STEAM_APP_VERIFY:-FALSE}
LICENSE_ACCEPTED=${USER_ACCEPTS_STEAM_LICENSE:-FALSE}

if [ "$LICENSE_ACCEPTED" != "TRUE" ]; then
    echo "ERROR: You need to accept the steam EULA (https://store.steampowered.com/subscriber_agreement/) by setting env USER_ACCEPTS_STEAM_LICENSE=TRUE"
    exit 1
fi
set -x

export DEBIAN_FRONTEND=noninteractive

SERVER_FILES_DIR=/home/ubuntu/serverfiles
USER_STEAM_CMD=/home/ubuntu/.local/steamcmd/steamcmd.sh

# enable cache because we want to keep apt-packages for future starts
rm -f /etc/apt/apt.conf.d/docker-clean

mkdir -p $SERVER_FILES_DIR/Steam
mkdir -p $SERVER_FILES_DIR/.wine
mkdir -p /home/ubuntu/.cache

usermod -u ${USERID} ubuntu
groupmod -g ${GROUPID} ubuntu
chown ${USERID}:${GROUPID} -R $SERVER_FILES_DIR
chown ${USERID}:${GROUPID} -R /home/ubuntu

# test access prior to time consuming tasks
su - ubuntu -c 'touch /home/ubuntu/.cache/.WORKING_RW && rm /home/ubuntu/.cache/.WORKING_RW'
su - ubuntu -c "touch $SERVER_FILES_DIR/.WORKING_RW && rm $SERVER_FILES_DIR/.WORKING_RW"

dpkg --add-architecture i386
sed -i 's/main$/main contrib non-free non-free-firmware/g' /etc/apt/sources.list.d/ubuntu.sources
apt-get update


apt-get -y install --no-install-recommends --no-install-suggests wine64 wine32:i386 winbind winetricks wget ca-certificates lib32gcc-s1 xvfb xauth cabextract

su - ubuntu -c '/usr/bin/xvfb-run --auto-servernum --server-args="-screen 0 640x480x24:32" bash -c "WINEARCH=win64 wineboot --init && winetricks -q vcrun2022"'

# on first run: prior steam start to prevent steam issues
if [ -f "/home/ubuntu/serverfiles/StarRuptureServerEOS.exe" ]; then
    if [ "$DONT_VERIFY_EVERY_TIME" == "FALSE" ]; then
        su - ubuntu -c "$USER_STEAM_CMD +@sSteamCmdForcePlatformType windows +force_install_dir $SERVER_FILES_DIR +login anonymous +app_update 3809400 validate +quit"
    fi
else
    su - ubuntu -c "$USER_STEAM_CMD +login anonymous +quit"
    su - ubuntu -c "$USER_STEAM_CMD +@sSteamCmdForcePlatformType windows +force_install_dir $SERVER_FILES_DIR +login anonymous +app_update 3809400 validate +quit"
fi

su - ubuntu -c "/usr/bin/xvfb-run wine ~/serverfiles/StarRuptureServerEOS.exe -Log -Port=${PORT:-7777} -QueryPort=${QUERY_PORT:-27015} -ServerName=\"${SERVER_NAME:-"StarRupture - gameserver-express"}\" -MULTIHOME=${BIND_IP:-0.0.0.0}"

