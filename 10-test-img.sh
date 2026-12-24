#! /bin/bash

source SCRIPTS/globals.sh
source SCRIPTS/library.sh

check_file $info_file || exit 1

sudo echo -n ""

show_info_file

prepare_test

echo -e "${COLOR_YELLOW}Start QEMU using image file ${COLOR_BLUE}$fname${COLOR_YELLOW} as CDROM${COLOR_NONE}" && \
	qemu-system-x86_64 -m 4G -smp 4 -vga $vga $kvm -boot d -cdrom "$fname"

finish_test
