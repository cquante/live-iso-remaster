#! /bin/bash

source SCRIPTS/globals.sh
source SCRIPTS/library.sh

check_user || exit 1
check_file $info_file || exit 1
check_directory $root_dir || exit 1

sudo echo -n ""

echo -e "\n${COLOR_YELLOW}Rebuild the iso file${COLOR_NONE}"

show_info_file

# directory of the kernel and the SquashFS file
live_dir=$(get_live_dir)

# get the language from the chroot environment
lang=$(get_language)
echo -e "${COLOR_YELLOW}Selected language: ${COLOR_BLUE}$lang${COLOR_NONE}"
set_info_in_file "Language" $lang

nfname="${fname##*/}"
nfname="${nfname%.*}"
date=$(date '+%Y%m%d')
volid=$(isoinfo -d -i "$fname"| grep 'Volume id:' | cut -d: -f2 | xargs)

newfname="ISOs/$dist-$ver-$desk-$arch-$lang-$date.iso"
set_info_in_file "NewFName" "$newfname"

get_dist_title
get_desk_title
get_arch_title

md5file="md5sum.txt"

if [ -f $livecd_dir/MD5SUMS ]; then
	md5file=MD5SUMS
	cat << EOF | sudo tee $livecd_dir/MD5SUMS
This file contains the list of md5 checksums of all files on this medium.

You can verify them automatically with the 'integrity-check' boot parameter,
or, manually with: 'md5sum -c MD5SUMS'.


EOF
else
	echo -n "" | sudo tee $livecd_dir/md5sum.txt
fi

# remove everything, which is not needed (or must not be) in the new image
clean_image

unmount_system

remove_resolv_conf

fix_installer_name

fix_installer_launcher

fix_installer_autologin

fix_installer_l10n

fix_manifest_remove

create_manifest || abort "The manifest could not be created!"

# copy the current kernel and initrd image
vmlinuz=""
if [ -L $root_dir/boot/vmlinuz ]; then
	vmlinuz="$root_dir/boot/$(readlink $root_dir/boot/vmlinuz)"
elif [ -L $root_dir/vmlinuz ]; then
	vmlinuz="$root_dir/$(readlink $root_dir/vmlinuz)"
fi
initrd=""
if [ -L $root_dir/boot/initrd.img ]; then
	initrd="$root_dir/boot/$(readlink $root_dir/boot/initrd.img)"
elif [ -L $root_dir/initrd.img ]; then
	initrd="$root_dir/$(readlink $root_dir/initrd.img)"
fi
if [[ -f "$vmlinuz" && -f "$initrd" ]]; then
	remove_file_sudo $livecd_dir/$live_dir/vmlinuz
	copy_file_sudo "$vmlinuz" $livecd_dir/$live_dir/vmlinuz || abort "The kernel could not be copied!"
	chown_user_group $livecd_dir/$live_dir/vmlinuz
	
	remove_file_sudo $livecd_dir/$live_dir/initrd.lz
	copy_file_sudo "$initrd" $livecd_dir/$live_dir/initrd.lz || abort "The initrd could not be copied!"
	chown_user_group $livecd_dir/$live_dir/initrd.lz
fi

# Copy translations of the bootloader config files
# (before creating the md5sum file, because it contains their checksums)
template_ver="$ver"
# the edge version of Linux Mint 21.2 has another boot menu
if [[ "$fname" == *-edge* ]] && [ -d "DATA/$dist/$ver-edge" ]; then
	template_ver="$ver-edge"
fi
copy_translation_files "DATA/$dist/$template_ver/$arch/$lang"

echo -e "${COLOR_YELLOW}Create the new SquashFS file:${COLOR_NONE}"
if [ -f $livecd_dir/$live_dir/filesystem.squashfs ]; then
	remove_file_sudo $livecd_dir/$live_dir/filesystem.squashfs
fi

cd $root_dir || abort "$root_dir does not exist!"

repack_squash "." "../$livecd/$live_dir/filesystem.squashfs" || abort "The SquashFS file could not be created!"

# get the filesystem size (this file does not exist in older versions of LMDE)
if [ -f ../$livecd/$live_dir/filesystem.size ]; then
	echo -e "${COLOR_YELLOW}Get the filesystem size of ${COLOR_BLUE}filesystem.squashfs${COLOR_YELLOW}:${COLOR_NONE}"
	echo -e "${COLOR_YELLOW}Old filesystem size is: ${COLOR_BLUE}$(cat ../$livecd/$live_dir/filesystem.size) Bytes${COLOR_NONE}"
	fssize=$(sudo du -b | tail -1 | cut -f1 -d"." | xargs)
	echo "$fssize" | sudo tee ../$livecd/$live_dir/filesystem.size > /dev/null 2>&1
	echo "" | sudo tee -a ../$livecd/$live_dir/filesystem.size > /dev/null 2>&1
	echo -e "${COLOR_YELLOW}New filesystem size is: ${COLOR_BLUE}$fssize Bytes${COLOR_NONE}"
fi

cd ../$livecd || abort "$livecd_dir does not exist!"

sudo chown $user_name:$group_name $live_dir/filesystem.squashfs > /dev/null 2>&1

# without the files, which are changed by xorriso while creating the iso file
echo -en "${COLOR_YELLOW}Create md5sum file... "
( set -o pipefail; sudo find . -type f ! -path "./$md5file" ! -path ./isolinux/isolinux.bin ! -path ./isolinux/boot.cat \
	! -path ./boot/grub/i386-pc/eltorito.img ! -path ./boot.catalog -print0 | sudo xargs -0 md5sum | sudo tee -a $md5file > /dev/null 2>&1 )
print_result $? || abort "The md5 checksums could not be created!"

chown_user_group $md5file

cd ../..

grub_label="$dist_title_long $ver $desk_title $arch_title"
isolinux_title="$grub_label"
isolinux_label="$dist_title_long"

echo -e "${COLOR_YELLOW}Old volume id: ${COLOR_BLUE}$volid${COLOR_NONE}"
echo -e "${COLOR_YELLOW}New volume id: ${COLOR_BLUE}$dist_title $ver $desk_title $arch_title ($lang)${COLOR_NONE}"

if [ -f "$newfname" ]; then
	echo -e "${COLOR_BLUE}$newfname${COLOR_YELLOW} already exists! It will be overwritten!${COLOR_NONE}"
	sudo rm "$newfname"
fi

# Install xorriso (if it isn't already installed)
command -v xorriso > /dev/null 2>&1 || install_local xorriso

# Load the hybrid mbr from the original image
echo -en "${COLOR_YELLOW}Load the hybrid mbr from the original image... "
sudo dd if="$fname" bs=512 count=1 of=$tmp_dir/isohdpfx.bin > /dev/null 2>&1
print_result $? || abort "The original image $fname could not be read!"


echo -en "${COLOR_YELLOW}Create the new ISO file...${COLOR_NONE} "

build_iso "$newfname" "$dist_title $ver $desk_title $arch_title ($lang)" "$fname"
iso_result=$?

remove_file_sudo $tmp_dir/isohdpfx.bin
[ $iso_result -eq 0 ] || abort "The ISO file could not be created!"
sudo chown $user_name:$group_name "$newfname" > /dev/null 2>&1

finish_script "$0" "Done!" \
	"You can test your image using ${COLOR_BLUE}./10-test-img.sh${COLOR_YELLOW} or ${COLOR_BLUE}./11-test-img-hdd.sh${COLOR_YELLOW}." \
	"You may run ${COLOR_BLUE}./4-reopen.sh${COLOR_YELLOW} to reopen your chroot environment and change some more things." \
	"Please run ${COLOR_BLUE}./5-finish.sh${COLOR_YELLOW} to clean all remaining temporary files!"
