#! /bin/bash

source SCRIPTS/globals.sh
source SCRIPTS/library.sh

# check user and parameters
check_user || exit 1
check_param $# 1 || exit 2
check_file "$1" || exit 3

# parse file name & path
fname="$1"
ffname="${fname##*/}"
nfname="${ffname%.*}"

# get $dist,$ver,$desk,$arch
get_media_info $nfname || exit 4

sudo echo -n ""

# check & create directories
check_create_directories || exit 5

########################################################################
# Preparation
########################################################################

write_info_file_1st

echo ""
echo -e "${COLOR_YELLOW}File name:    ${COLOR_BLUE}$fname${COLOR_NONE}"
echo -e "${COLOR_YELLOW}Distribution: ${COLOR_BLUE}$dist${COLOR_NONE}"
echo -e "${COLOR_YELLOW}Version:      ${COLOR_BLUE}$ver${COLOR_NONE}"
echo -e "${COLOR_YELLOW}Desktop:      ${COLOR_BLUE}$desk${COLOR_NONE}"
echo -e "${COLOR_YELLOW}Architecture: ${COLOR_BLUE}$arch${COLOR_NONE}"
echo ""

# mount iso file
mount_loop "$fname" $cd_dir "$ffname"

# Copy the contents
rsync_files_directory $cd_dir/. $livecd_dir

chmod_uw $livecd_dir

# Unpack files from the SquashFS file
unpack_squash $livecd_dir/casper/filesystem.squashfs $root_dir

copy_file_sudo /etc/resolv.conf $root_dir/etc/
	
# Add important mounts
echo -e "${COLOR_YELLOW}Add important mounts:${COLOR_NONE}"
mount_bind /proc $root_dir/proc proc
mount_bind /sys $root_dir/sys sys
mount_bind /dev $root_dir/dev dev
mount_bind /dev/pts $root_dir/dev/pts dev/pts

# get kernel's version string
version_string=""
if [ -L $root_dir/boot/vmlinuz ]; then
	version_string="$(readlink $root_dir/boot/vmlinuz | grep -Po "[.0-9]+-[0-9]+(-[a-z]+)?")"
elif [ -L $root_dir/vmlinuz ]; then
	version_string="$(readlink $root_dir/vmlinuz | grep -Po "[.0-9]+-[0-9]+(-[a-z]+)?")"
fi
if [ $version_string == "" ]; then
	echo -e "${COLOR_RED}Version number not found!{COLOR_NONE}."
else
	echo -e "${COLOR_YELLOW}Kernel version: ${COLOR_BLUE}$version_string${COLOR_NONE}"
	sed -i -E 's!^Kernel=.*$!Kernel='"$version_string"'!' $info_file 
fi

time=$((SECONDS-strt_time))
echo "$0: $time sec" > $exec_file

echo -e "${COLOR_GREEN}Done!${COLOR_NONE}"
printf "${COLOR_GREEN}Elepsed time: ${COLOR_BLUE}%02d:%02d${COLOR_NONE}\n\n" $((time/60)) $((time%60))

echo -e "${COLOR_YELLOW}Please run any of the ${COLOR_BLUE}./2.xx-scripts${COLOR_YELLOW} to modify your new iso!${COLOR_NONE}"
echo ""
