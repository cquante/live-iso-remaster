#! /bin/bash

source SCRIPTS/globals.sh
source SCRIPTS/library.sh

check_user || exit 1
check_file $info_file || exit 1
check_directory $root_dir || exit 1

sudo echo -n ""

show_info_file

echo -e "${COLOR_YELLOW}Reoopen the ${COLOR_BLUE}chroot${COLOR_YELLOW} environment${COLOR_NONE}"


copy_file_sudo /etc/resolv.conf $root_dir/etc/
	
# Add important mounts
echo -e "${COLOR_YELLOW}Add important mounts:${COLOR_NONE}"
mount_bind /proc $root_dir/proc proc
mount_bind /sys $root_dir/sys sys
mount_bind /dev $root_dir/dev dev
mount_bind /dev/pts $root_dir/dev/pts dev/pts

time=$((SECONDS-strt_time))
echo "$0: $time sec" > $exec_file

echo -e "${COLOR_GREEN}Done!${COLOR_NONE}"
printf "${COLOR_GREEN}Elepsed time: ${COLOR_BLUE}%02d:%02d${COLOR_NONE}\n\n" $((time/60)) $((time%60))

echo -e "${COLOR_YELLOW}Please run any of the ${COLOR_BLUE}./2.xx-scripts${COLOR_YELLOW} to modify your iso!${COLOR_NONE}"
echo ""
