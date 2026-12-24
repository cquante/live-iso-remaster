#! /bin/bash

source SCRIPTS/globals.sh
source SCRIPTS/library.sh

check_user || exit 1
check_file $info_file || exit 1

sudo echo -n ""

show_info_file

# set desktop to KDE
sed -i -E 's!^Desktop=.*$!Desktop=kde!' $info_file

echo -e "${COLOR_YELLOW}Remove Cinnamon (if exist):${COLOR_NONE}"
remove cinnamon
echo -e "${COLOR_YELLOW}Remove Mate (if exist):${COLOR_NONE}"
remove '^mate-.*$'
echo -e "${COLOR_YELLOW}Remove XFCE4 (if exist):${COLOR_NONE}"
remove xfce

echo -e "${COLOR_YELLOW}Install KDE:${COLOR_NONE}"
install kde-standard

# reconfigure to set sddm as standard display manager
sudo chroot $root_dir dpkg-reconfigure sddm

# work-around for kde error messages when doing updates
sudo touch $root_dir/etc/skel/.config/debconf-kde-helperrc

time=$((SECONDS-strt_time))
echo "$0: $time sec" > $exec_file

echo -e "${COLOR_GREEN}Done!${COLOR_NONE}"
printf "${COLOR_GREEN}Elepsed time: ${COLOR_BLUE}%02d:%02d${COLOR_NONE}\n\n" $((time/60)) $((time%60))

echo -e "${COLOR_YELLOW}Please run any other ${COLOR_BLUE}./2.xx-script${COLOR_YELLOW} to modify your new iso or continue with ${COLOR_BLUE}./3-mk-iso.sh${COLOR_NONE}"
echo ""
