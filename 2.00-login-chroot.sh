#! /bin/bash

source SCRIPTS/globals.sh
source SCRIPTS/library.sh

check_user || exit 1
check_file $info_file || exit 1
check_directory $root_dir || exit 1

# check mount points
check_mount $root_dir/proc proc
check_mount $root_dir/sys sys
check_mount $root_dir/dev/pts dev/pts
check_mount $root_dir/dev dev

sudo echo -n ""

echo -e "\n${COLOR_YELLOW}Log into ${COLOR_BLUE}chroot${COLOR_YELLOW} environment${COLOR_NONE}"

show_info_file

echo -e "\n${COLOR_YELLOW}After finishing, please enter ${COLOR_BLUE}exit${COLOR_NONE}!"
echo -e "${COLOR_YELLOW}Then run any other ${COLOR_BLUE}2.xx-script${COLOR_YELLOW} or continue with ${COLOR_BLUE}./3-mk-iso.sh${COLOR_NONE}!"
echo ""

sudo chroot $root_dir /bin/bash
