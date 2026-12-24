#! /bin/bash

source SCRIPTS/globals.sh
source SCRIPTS/library.sh

check_user || exit 1
check_file $info_file || exit 1

sudo echo -n ""

show_info_file

echo -e "${COLOR_YELLOW}Remove Cinnamon (if exist):${COLOR_NONE}"
remove cinnamon
echo -e "${COLOR_YELLOW}Remove XFCE4 (if exist):${COLOR_NONE}"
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

time=$((SECONDS-strt_time))
echo "$0: $time sec" > $exec_file

print_summary "Done!"
printf "${COLOR_GREEN}Elepsed time: ${COLOR_BLUE}%02d:%02d${COLOR_NONE}\n\n" $((time/60)) $((time%60))

echo -e "${COLOR_YELLOW}Please run any other ${COLOR_BLUE}./2.xx-script${COLOR_YELLOW} to modify your new iso or continue with ${COLOR_BLUE}./3-mk-iso.sh${COLOR_NONE}"
echo ""

exit $((errors > 0))
