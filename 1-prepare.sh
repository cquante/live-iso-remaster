#! /bin/bash

source SCRIPTS/globals.sh
source SCRIPTS/library.sh

# check user and parameters
check_user || exit 1
check_param $# 1 || exit 2
check_file "$1" || exit 3
check_tools unsquashfs:squashfs-tools mksquashfs:squashfs-tools xorriso:xorriso isoinfo:genisoimage rsync:rsync || exit 6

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
mount_loop "$fname" $cd_dir "$ffname" || abort "The image file could not be mounted!"

# Copy the contents
rsync_files_directory $cd_dir/. $livecd_dir || abort "The files of the image could not be copied!"

chmod_uw $livecd_dir

# Unpack files from the SquashFS file
live_dir=$(get_live_dir)
unpack_squash $livecd_dir/$live_dir/filesystem.squashfs $root_dir || abort "The SquashFS file could not be unpacked!"

add_resolv_conf
	
mount_system

# get kernel's version string
version_string="$(get_kernel_version)"
if [ "$version_string" == "" ]; then
	echo -e "${COLOR_RED}Version number not found!${COLOR_NONE}"
else
	echo -e "${COLOR_YELLOW}Kernel version: ${COLOR_BLUE}$version_string${COLOR_NONE}"
	sed -i -E 's!^Kernel=.*$!Kernel='"$version_string"'!' $info_file 
fi

finish_script "$0" "Done!" \
	"Please run any of the ${COLOR_BLUE}./2.xx-scripts${COLOR_YELLOW} to modify your new iso!"
