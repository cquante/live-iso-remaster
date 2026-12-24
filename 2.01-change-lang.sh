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

lang=$(get_language)
echo -e "${COLOR_YELLOW}Selected language: ${COLOR_BLUE}$lang${COLOR_NONE}"

update

# install additional language packs for $lang
echo -e "${COLOR_YELLOW}Install additional language packs for ${COLOR_BLUE}$lang${COLOR_NONE}:"
if [ "$lang" == "en" ]; then
	# English is the default language of all programs
	install_available libreoffice-help-en-us
else
	install_available libreoffice-help-$lang libreoffice-l10n-$lang manpages-$lang
fi
if [ "$(get_info_from_file "Distribution")" == "lmde" ]; then
	# LMDE (Debian) has other package names and no language packs
	[ "$lang" == "en" ] || install_available firefox-l10n-$lang thunderbird-l10n-$lang
else
	install_available language-pack-$lang language-pack-$lang-base language-pack-gnome-$lang language-pack-gnome-$lang-base
	install_available firefox-locale-$lang thunderbird-locale-$lang
fi
if [ "$(get_info_from_file "Desktop")" == "kde" ]; then
	install_kde_l10n
fi

finish_script "$0" "Done!" "$next_step_hint"
