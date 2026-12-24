#! /bin/bash

source SCRIPTS/globals.sh
source SCRIPTS/library.sh

check_user || exit 1

sudo echo -n ""

unmount_system
unmount "$cd_dir" cd
check_unmount "$cd_dir" cd || exit 1

echo -e "${COLOR_YELLOW}Delete files and directories:${COLOR_NONE}"
remove_directory "$cd_dir"
remove_directory_sudo "$livecd_dir"
remove_directory_sudo "$root_dir"
remove_file_sudo "$tmp_dir/isohdpfx.bin"

finish_script "$0" "Finished!"
