#! /bin/bash

source SCRIPTS/globals.sh
source SCRIPTS/library.sh

check_user || exit 1
check_file $info_file || exit 1

sudo echo -n ""

echo -e "${COLOR_YELLOW}Set the language${COLOR_NONE}"
sudo chroot $root_dir dpkg-reconfigure locales
sudo chroot $root_dir dpkg-reconfigure keyboard-configuration
sudo chroot $root_dir dpkg-reconfigure tzdata

lang=$(sudo chroot $root_dir locale | grep LANG | cut -d= -f2 | cut -d_ -f1)
echo -e "${COLOR_YELLOW}Selected language: ${COLOR_BLUE}$lang${COLOR_NONE}"

update

# install additional language packs for $lang
echo -e "${COLOR_YELLOW}Install additional language packs for ${COLOR_BLUE}$lang${COLOR_NONE}:"
install language-pack-$lang language-pack-$lang-base language-pack-gnome-$lang language-pack-gnome-$lang-base
install libreoffice-help-$lang libreoffice-l10n-$lang
install firefox-locale-$lang thunderbird-locale-$lang
install manpages-$lang 

time=$((SECONDS-strt_time))
echo "$0: $time sec" > $exec_file

echo -e "${COLOR_GREEN}Done!${COLOR_NONE}"
printf "${COLOR_GREEN}Elepsed time: ${COLOR_BLUE}%02d:%02d${COLOR_NONE}\n\n" $((time/60)) $((time%60))

echo -e "${COLOR_YELLOW}Please run any other ${COLOR_BLUE}./2.xx-script${COLOR_YELLOW} to modify your new iso or continue with ${COLOR_BLUE}./3-mk-iso.sh${COLOR_NONE}"
echo ""
