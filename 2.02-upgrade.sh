#! /bin/bash

source SCRIPTS/globals.sh
source SCRIPTS/library.sh

check_user || exit 1
check_file $info_file || exit 1

sudo echo -n ""

echo -e "${COLOR_YELLOW}Get the latest updates:${COLOR_NONE}"
update || abort "No package source is available! Please check your internet connection."
upgrade || abort "The upgrade failed! Please run ./2.06-fix-broken.sh and try it again."

install mc

echo -e "${COLOR_YELLOW}Clean the APT cache:${COLOR_NONE}"
autoremove
apt_clean

time=$((SECONDS-strt_time))
echo "$0: $time sec" > $exec_file

print_summary "Done!"
printf "${COLOR_GREEN}Elepsed time: ${COLOR_BLUE}%02d:%02d${COLOR_NONE}\n\n" $((time/60)) $((time%60))

echo -e "${COLOR_YELLOW}Please run any other ${COLOR_BLUE}./2.xx-script${COLOR_YELLOW} to modify your new iso or continue with ${COLOR_BLUE}./3-mk-iso.sh${COLOR_NONE}"
echo ""

exit $((errors > 0))
