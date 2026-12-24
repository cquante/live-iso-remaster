#! /bin/bash

source SCRIPTS/globals.sh
source SCRIPTS/library.sh

check_file $info_file || exit 1

sudo echo -n ""

show_info_file

fname=$(get_info_from_file "NewFName")

check_file "$fname" || exit 1

# check if qemu exists
qemu-system-x86_64 --version > /dev/null 2>&1
if [ $? -ne 0 ]; then
	echo -e "${COLOR_RED}QEMU is not installed! Please install ${COLOR_BLUE}qemu-system-x86${COLOR_RED} to test your image!${COLOR_NONE}"
	exit 1
fi

#check for KVM
if [ ! -e /dev/kvm ]; then
	echo -e "${COLOR_YELLOW}KVM is not available for QEMU! Using QEMU without KVM.${COLOR_NONE}"
	kvm=""
else
	kvm="--enable-kvm"
fi

echo -e -n "${COLOR_YELLOW}Create temprary HDD file ${COLOR_BLUE}hdd.qcow2${COLOR_YELLOW}... " && \
	qemu-img create -f qcow2 TEMP/hdd.qcow2 40G > /dev/null 2>&1 && \
	echo -e "${COLOR_GREEN}Ok${COLOR_NONE}" || \
	echo -e "${COLOR_RED}Error${COLOR_NONE}"
	
echo -e "${COLOR_YELLOW}Start QEMU using image file ${COLOR_BLUE}$fname${COLOR_YELLOW} as CDROM${COLOR_NONE}" && \
	echo -e "${COLOR_YELLOW}and ${COLOR_BLUE}TEMP/hdd.qcow2${COLOR_YELLOW} as HDD${COLOR_NONE}" && \
	qemu-system-x86_64 -m 4G -smp 4 -vga std $kvm -boot d -hda TEMP/hdd.qcow2 -cdrom $fname

echo -e -n "${COLOR_YELLOW}Delete temprary HDD file ${COLOR_BLUE}hdd.qcow2${COLOR_YELLOW}... " && \
	rm TEMP/hdd.qcow2 > /dev/null 2>&1 && \
	echo -e "${COLOR_GREEN}Ok${COLOR_NONE}" || \
	echo -e "${COLOR_RED}Error${COLOR_NONE}"

echo -e "\n${COLOR_GREEN}Done!${COLOR_NONE}\n"

if [ -d TEMP/NEW ]; then
	echo -e "${COLOR_YELLOW}You may call ${COLOR_BLUE}./4-reopen.sh${COLOR_YELLOW} to reopen your chroot environment and change some more things.${COLOR_NONE}"
	echo -e "${COLOR_YELLOW}Please run ${COLOR_BLUE}./5-finish.sh${COLOR_YELLOW} to clean all remaining temporary files!${COLOR_NONE}"
	echo ""
fi
