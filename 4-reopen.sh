#! /bin/bash

source SCRIPTS/globals.sh
source SCRIPTS/library.sh

check_user || exit 1
check_file $info_file || exit 1
check_directory $root_dir || exit 1

sudo echo -n ""

show_info_file

echo -e "${COLOR_YELLOW}Reopen the ${COLOR_BLUE}chroot${COLOR_YELLOW} environment${COLOR_NONE}"


add_resolv_conf
	
mount_system

# the package lists were removed by 3-mk-iso.sh
update

finish_script "$0" "Done!" \
	"Please run any of the ${COLOR_BLUE}./2.xx-scripts${COLOR_YELLOW} to modify your iso!"
