#! /bin/bash

source SCRIPTS/globals.sh
source SCRIPTS/library.sh

check_user || exit 1
check_file $info_file || exit 1

sudo echo -n ""

show_info_file

echo -e "${COLOR_YELLOW}Remove Cinnamon (if it exists):${COLOR_NONE}"
remove cinnamon
echo -e "${COLOR_YELLOW}Remove XFCE4 (if it exists):${COLOR_NONE}"
remove xfce

echo -e "${COLOR_YELLOW}Install Mate:${COLOR_NONE}"
if is_mint_since 27; then
	update || abort "No package source is available! Please check your internet connection."
	# mate-desktop-environment-extras (Ubuntu) isn't compatible with mate-desktop-environment (Mint)
	install mate-desktop mate-desktop-common mate-desktop-environment \
	        mate-desktop-environment-core || abort "Mate could not be installed!"
	remove_cinnamon_leftovers
	replace_mint_info_cinnamon mate
else
	install mate-desktop mate-desktop-common mate-desktop-environment \
	        mate-desktop-environment-core mate-desktop-environment-extras || abort "Mate could not be installed!"
fi

# set desktop to Mate
sed -i -E 's!^Desktop=.*$!Desktop=mate!' $info_file 

finish_script "$0" "Done!" "$next_step_hint"
