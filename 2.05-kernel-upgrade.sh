#! /bin/bash

source SCRIPTS/globals.sh
source SCRIPTS/library.sh

check_user || exit 1

sudo echo -n ""

echo -e "${COLOR_YELLOW}Get the latest updates:${COLOR_NONE}"
update || abort "No package source is available! Please check your internet connection."

echo -e "${COLOR_YELLOW}Install the latest kernel:${COLOR_NONE}"
install linux-image-generic linux-headers-generic || abort "The kernel could not be installed!"

echo -e "${COLOR_YELLOW}Clean the APT cache:${COLOR_NONE}"
autoremove
apt_clean

finish_script "$0" "Done!" "$next_step_hint"
