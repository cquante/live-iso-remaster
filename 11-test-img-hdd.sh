#! /bin/bash

source SCRIPTS/globals.sh
source SCRIPTS/library.sh

check_file $info_file || exit 1

sudo echo -n ""

show_info_file

prepare_test

echo -e -n "${COLOR_YELLOW}Create temporary HDD file ${COLOR_BLUE}hdd.qcow2${COLOR_YELLOW}... "
qemu-img create -f qcow2 $tmp_dir/hdd.qcow2 40G > /dev/null 2>&1
print_result $? || abort "The HDD file could not be created!"
	
echo -e "${COLOR_YELLOW}Start QEMU using image file ${COLOR_BLUE}$fname${COLOR_YELLOW} as CDROM${COLOR_NONE}" && \
	echo -e "${COLOR_YELLOW}and ${COLOR_BLUE}$tmp_dir/hdd.qcow2${COLOR_YELLOW} as HDD${COLOR_NONE}" && \
	qemu-system-x86_64 -m 4G -smp 4 -vga $vga $kvm -boot d -hda $tmp_dir/hdd.qcow2 -cdrom $fname

echo -e -n "${COLOR_YELLOW}Delete temporary HDD file ${COLOR_BLUE}hdd.qcow2${COLOR_YELLOW}... " && \
	rm $tmp_dir/hdd.qcow2 > /dev/null 2>&1 && \
	echo -e "${COLOR_GREEN}Ok${COLOR_NONE}" || \
	echo -e "${COLOR_RED}Error${COLOR_NONE}"

finish_test
