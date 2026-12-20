#!/bin/bash

set -euo pipefail

# params
MODE="${1:-unset}"
REMOTE_USER="${2:-$USER}"
REMOTE_IP=192.168.50.151

if [[ ( -z "$MODE" ) || ( "$MODE" != "down" && "$MODE" != "up") ]]; then
    echo "\$1 must be set to 'up' or 'down'"
    exit
fi

# test connection
if ssh -q -o BatchMode=yes -o ConnectTimeout=5 $REMOTE_USER@$REMOTE_IP exit; then
    echo "Connection verified."
else
    echo "Connection failed."
    exit 1
fi

# color for clearer output
echo_green () {
    echo -e "\033[0;32m$1\033[0m"
};

# rsync command to use
RSYNC_OPTS="rsync -avz -e ssh --no-links"

# tuples of directories to sync (remote local)
DIRS=(
    "/home/$REMOTE_USER/RetroPie/BIOS/ ./data/bios/"
    "/home/$REMOTE_USER/RetroPie/roms/ ./data/roms/"
    "/home/$REMOTE_USER/.emulationstation/downloaded_images/ ./data/downloaded_images/"
    "/home/$REMOTE_USER/.emulationstation/downloaded_media/ ./data/downloaded_media/"
    "/home/$REMOTE_USER/.emulationstation/gamelists/ ./data/gamelists/"
    "/home/$REMOTE_USER/.emulationstation/es_settings.cfg ./data/es_settings.cfg"
    "/home/$REMOTE_USER/.emulationstation/es_input.cfg ./data/es_input.cfg"
)


# stop emulation station if uploading files
if [ "$MODE" == "up" ]; then
    echo_green "Stopping emulationstation"
    ssh $REMOTE_USER@$REMOTE_IP killall emulationstation
    echo ""
fi

# sync local and remote directories
for i in "${DIRS[@]}"
do
    set -- $i
    mkdir -p $2
    if [ "$MODE" == "down" ]; then
        echo_green "Downloading from $1 to $2"
        $RSYNC_OPTS $REMOTE_USER@$REMOTE_IP:$1 $2
    elif [ "$MODE" == "up" ]; then
        echo_green "Uploading from $2 to $1"
        $RSYNC_OPTS $2 $REMOTE_USER@$REMOTE_IP:$1
    fi
    echo ""
done

# re-start emulation station if uploaded files
if [ "$MODE" == "up" ]; then
    echo_green "Starting emulationstation"
    ssh -tt $REMOTE_USER@$REMOTE_IP nohup emulationstation &
    ssh $REMOTE_USER@$REMOTE_IP ps -aux | grep emulationstation
    echo ""
fi

