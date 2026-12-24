#! /bin/bash

run_command ()
{
	if [ $# -lt 1 ]; then
		echo -e "${COLOR_RED}Not enough parameters for run_command!${COLOR_NONE}"
		echo -e "${COLOR_YELLOW}run_command ${COLOR_BLUE}<command+parameters> <comment>${COLOR_NONE}"
		return 1
	fi
	command="$1"
	if [ $# -lt 2 ]; then
		comment="${COLOR_YELLOW}Run ${COLOR_BLUE}$1${COLOR_YELLOW}"
	else
		comment="$2"
	fi
	echo -en "$comment... "
	$command > /dev/null 2>&1
	print_result $?
}

run_command_with_log ()
{
	command="$1"
	comment="$2"
	echo -en "$comment... " && \
		echo -e "\n----\n> $command" > $tmp_file && \
		$command 2>&1 | tee -a $tmp_file | ( ! grep -q -e '^Err:' -e '^[WE]:' )
	ret=$?
	if [ $ret -eq 0 ]; then
		echo -e "${COLOR_GREEN}OK${COLOR_NONE}"
		cat $tmp_file >> $log_file
	else
		echo -e "${COLOR_RED}Error${COLOR_NONE}"
		cat $tmp_file >> $err_file
	fi
	rm -f $tmp_file
}

print_result ()
{
	# print_result <exit status> [<name>]
	if [ $1 -eq 0 ]; then
		echo -e "${COLOR_GREEN}OK${COLOR_NONE}"
	else
		echo -e "${COLOR_RED}Error${COLOR_NONE}"
		errors=$((errors+1))
	fi
	
	return $1
}

print_apt_result ()
{
	# print_apt_result <exit status of apt>
	# The output of apt has to be in $tmp_file. Warnings are shown and logged, but they are not treated as errors.
	if [ $1 -ne 0 ] || grep -q -E "$apt_err_pattern" $tmp_file; then
		result=1
		errors=$((errors+1))
		echo -e "${COLOR_RED}Error${COLOR_NONE}"
		cat $tmp_file >> $err_file
	elif grep -q -E "$apt_warn_pattern" $tmp_file; then
		result=0
		warnings=$((warnings+1))
		echo -e "${COLOR_YELLOW}OK, but with warnings${COLOR_NONE}"
		cat $tmp_file >> $err_file
	else
		result=0
		echo -e "${COLOR_GREEN}OK${COLOR_NONE}"
		cat $tmp_file >> $log_file
	fi
	rm -f $tmp_file
	
	return $result
}

print_summary ()
{
	# print_summary <text, if there are no errors>
	if [ $errors -gt 0 ]; then
		echo -e "${COLOR_RED}Finished with $errors error(s)! Please check the messages above and ${COLOR_BLUE}$err_file${COLOR_RED}!${COLOR_NONE}"
	else
		echo -e "${COLOR_GREEN}$1${COLOR_NONE}"
	fi
	if [ $warnings -gt 0 ]; then
		echo -e "${COLOR_YELLOW}There were $warnings warning(s), see ${COLOR_BLUE}$err_file${COLOR_NONE}"
	fi
}

finish_script ()
{
	# finish_script <script name> <text, if there are no errors> [<hint>] ...
	# show the summary, the elapsed time and the hints and exit
	time=$((SECONDS-strt_time))
	echo "$1: $time sec" > $exec_file
	
	print_summary "$2"
	printf "${COLOR_GREEN}Elapsed time: ${COLOR_BLUE}%02d:%02d${COLOR_NONE}\n\n" $((time/60)) $((time%60))
	
	shift 2
	if [ $# -gt 0 ]; then
		for hint in "$@"; do
			echo -e "${COLOR_YELLOW}$hint${COLOR_NONE}"
		done
		echo ""
	fi
	
	exit $((errors > 0))
}

abort ()
{
	# abort <message>
	echo -e "\n${COLOR_RED}Aborted: $1${COLOR_NONE}"
	echo -e "${COLOR_RED}Please check the messages above and ${COLOR_BLUE}$err_file${COLOR_RED} (if it exists)!${COLOR_NONE}\n"
	exit 1
}

check_user ()
{
	if [ $EUID -lt 1000 ]; then
		echo -e "${COLOR_RED}Please run as normal user!${COLOR_NONE}"
		return 1
	fi
	
	return 0
}

check_param ()
{
	if [ $1 -lt $2 ]; then
		echo -e "${COLOR_RED}Not enough parameters!${COLOR_NONE}"
		echo -e "$0 ${COLOR_BLUE}<image file>${COLOR_NONE}"
		return 1
	fi
	
	return 0
}

check_file ()
{
	if [ ! -f "$1" ]; then
		echo -e "${COLOR_RED}The file ${COLOR_BLUE}$1${COLOR_RED} does not exist!${COLOR_NONE}"
		return 1
	fi
	
	return 0
}

check_directory ()
{
	if [ ! -d $1 ]; then
		echo -e "${COLOR_RED}Directory ${COLOR_BLUE}$1${COLOR_RED} does not exist! Please start from (1)!${COLOR_NONE}"
		return 1
	fi
	
	return 0
}

check_tools ()
{
	# check_tools <command>:<package> ...
	missing=""
	for tool in "$@"; do
		command -v "${tool%%:*}" > /dev/null 2>&1 || missing="$missing ${tool##*:}"
	done
	if [ -n "$missing" ]; then
		echo -e "${COLOR_RED}Some required tools are missing! Please run ${COLOR_BLUE}sudo apt install$missing${COLOR_RED} first!${COLOR_NONE}"
		return 1
	fi
	
	return 0
}

is_mint_since ()
{
	# true, if the image is Linux Mint (not LMDE) with major version $1 or newer
	[ "$dist" == "linuxmint" ] && [ "${ver%%.*}" -ge "$1" ] 2> /dev/null
}

get_media_info ()
{
	# get the information from the file name, e.g. linuxmint-27-cinnamon-64bit or lmde-3-201808-cinnamon-64bit
	dist=$(echo "$1" | cut -d- -f1)
	ver=$(echo "$1" | cut -d- -f2)
	desk=$(echo "$1" | grep -oE '(cinnamon|mate|xfce|lxde|kde)' | head -1)
	arch=$(echo "$1" | grep -oE '(32|64)bit' | head -1)
}

check_create_directories ()
{
	# check directories and create if not exist
	if [ ! -d "$tmp_dir" ]; then
		echo -e "${COLOR_YELLOW}Create ${COLOR_BLUE}$tmp_dir${COLOR_NONE}."
		mkdir "$tmp_dir"
		echo -e "${COLOR_YELLOW}Create ${COLOR_BLUE}$cd_dir${COLOR_NONE}."
		mkdir "$cd_dir"
		echo -e "${COLOR_YELLOW}Create ${COLOR_BLUE}$livecd_dir${COLOR_NONE}."
		mkdir "$livecd_dir"
		echo -e "${COLOR_YELLOW}Create ${COLOR_BLUE}$root_dir${COLOR_NONE}."
		mkdir "$root_dir"
	else
		if [ -d $root_dir ]; then
			echo -e "${COLOR_RED}$root_dir directory still exists! Did you finish the last session?${COLOR_NONE}"
			echo -e "${COLOR_RED}Please run ${COLOR_BLUE}./5-finish.sh${COLOR_RED} or ${COLOR_BLUE}./99-xxx-cancel.sh${COLOR_NONE}."
			echo -e "${COLOR_RED}If you would like to continue editing the previous image, run ${COLOR_BLUE}./4-reopen.sh${COLOR_NONE}."
			return 1
		fi
		
		if [ -d $cd_dir ]; then
			if [ -n "$(ls -A $cd_dir)" ]; then
				echo -e "${COLOR_RED}$cd_dir directory is not empty! Is it still mounted?${COLOR_NONE}"
				echo -e "${COLOR_RED}Please run ${COLOR_BLUE}./5-finish.sh${COLOR_RED} or ${COLOR_BLUE}./99-xxx-cancel.sh${COLOR_NONE}."
				return 1
			fi
		else
			echo -e "${COLOR_YELLOW}Create ${COLOR_BLUE}$cd_dir${COLOR_NONE}."
			mkdir "$cd_dir"
		fi
		
		if [ -d $livecd_dir ]; then
			if [ -n "$(ls -A $livecd_dir)" ]; then
				echo -e "${COLOR_RED}$livecd_dir directory is not empty!${COLOR_NONE}"
				echo -e "${COLOR_RED}Please run ${COLOR_BLUE}./5-finish.sh${COLOR_RED} or ${COLOR_BLUE}./99-xxx-cancel.sh${COLOR_NONE}."
				return 1
			fi
		else
			echo -e "${COLOR_YELLOW}Create ${COLOR_BLUE}$livecd_dir${COLOR_NONE}."
			mkdir "$livecd_dir"
		fi
		
		# remove previous cd information & logs
		rm $tmp_dir/*.log  > /dev/null 2>&1
		rm $tmp_dir/*.txt  > /dev/null 2>&1
	fi
		
	if [ ! -d "$isos" ]; then
		echo -e "${COLOR_YELLOW}Create ${COLOR_BLUE}$isos${COLOR_NONE}."
		mkdir "$isos"
	fi
	
	return 0
}

write_info_file_1st ()
{
	echo "Filename=$fname" > $info_file
	echo "Distribution=$dist" >> $info_file
	echo "Version=$ver" >> $info_file
	echo "Desktop=$desk" >> $info_file
	echo "Architecture=$arch" >> $info_file
	echo "Language=en" >> $info_file
	echo "NewFName=file" >> $info_file
	echo "Kernel=kernel" >> $info_file
}

get_info_from_file ()
{
	echo "$(grep -Po "(?<=$1=).*$" $info_file)"
}

set_info_in_file ()
{
	sed -i -E 's!^'"$1"'=.*$!'"$1"'='"$2"'!' $info_file
}

show_info_file ()
{
	fname=$(get_info_from_file "Filename")
	dist=$(get_info_from_file "Distribution")
	ver=$(get_info_from_file "Version")
	desk=$(get_info_from_file "Desktop")
	arch=$(get_info_from_file "Architecture")
	
	echo ""
	echo -e "${COLOR_YELLOW}File name:     ${COLOR_BLUE}$fname"
	echo -e "${COLOR_YELLOW}Distribution:  ${COLOR_BLUE}$dist"
	echo -e "${COLOR_YELLOW}Version:       ${COLOR_BLUE}$ver"
	echo -e "${COLOR_YELLOW}Desktop:       ${COLOR_BLUE}$desk"
	echo -e "${COLOR_YELLOW}Architecture:  ${COLOR_BLUE}$arch${COLOR_NONE}\n"
}

run_apt ()
{
	# run_apt <message> <apt command> [<options and packages>]
	# run apt-get in the chroot environment (not apt, because apt is a wrapper script on Linux Mint, which needs a
	# terminal in older versions, and its messages differ between the versions)
	message="$1"
	apt_command="$2"
	shift 2
	echo -en "${COLOR_YELLOW}$message... "
	echo -e "\n\n----\n> sudo apt-get $apt_command $*" > $tmp_file
	sudo chroot $root_dir env LC_ALL=C DEBIAN_FRONTEND=noninteractive apt-get $apt_command $apt_opts "$@" >> $tmp_file 2>&1 < /dev/null
}

update ()
{
	run_apt "Update apt list" update -y
	# Single unavailable sources are only a warning, but there is an error if no source is available.
	if grep -q -E '^(Hit|Get)' $tmp_file; then
		sed -i -E 's!^E: !W: !' $tmp_file
		print_apt_result 0
	else
		print_apt_result 1
	fi
}

upgrade ()
{
	# also install new packages, if they are needed for the upgrade (like "apt upgrade")
	run_apt "Upgrade software" upgrade -y -o APT::Get::Upgrade-Allow-New=true
	print_apt_result $?
}

dist_upgrade ()
{
	run_apt "Dist-Upgrade software" dist-upgrade -y
	print_apt_result $?
}

full_upgrade ()
{
	# "apt full-upgrade" is the same as "apt-get dist-upgrade"
	run_apt "Full-Upgrade software" dist-upgrade -y
	print_apt_result $?
}

install ()
{
	run_apt "Install ${COLOR_BLUE}$*${COLOR_YELLOW}" install -y "$@"
	print_apt_result $?
}

is_available ()
{
	# true, if the package $1 can be installed ("apt-cache show" also succeeds for packages, which are only known by name)
	sudo chroot $root_dir env LC_ALL=C apt-cache policy "$1" 2> /dev/null | grep -q -E '^ *Candidate: [^( ]'
}

install_available ()
{
	# like install, but skip packages, which don't exist (e.g. not every package is available for every language)
	available_packages=""
	for package in "$@"; do
		if is_available $package; then
			available_packages="$available_packages $package"
		else
			echo -e "${COLOR_YELLOW}Install ${COLOR_BLUE}$package${COLOR_YELLOW}... Not available${COLOR_NONE}"
		fi
	done
	[ -z "$available_packages" ] || install $available_packages
}

install_kde_l10n ()
{
	# Translations of KDE 4 (Linux Mint 17) for the language of the image. Newer versions of KDE already contain them. There,
	# this package must not be installed: on the KDE edition of Linux Mint 18.3, apt would remove the whole desktop.
	[[ "$(get_info_from_file "Version")" == 17* ]] || return 0
	
	kde_l10n="kde-l10n-$(get_language)"
	if is_available $kde_l10n; then
		install --no-remove $kde_l10n
	fi
}

install_local ()
{
	echo -en "${COLOR_YELLOW}Install ${COLOR_BLUE}$*${COLOR_YELLOW}... "
	echo -e "\n\n----\n> sudo apt-get install -y $*" > $tmp_file
	sudo env LC_ALL=C DEBIAN_FRONTEND=noninteractive apt-get install $apt_opts -y "$@" >> $tmp_file 2>&1 < /dev/null
	print_apt_result $?
}

remove ()
{
	# use the classic solver, the new one (apt 3.x, since Linux Mint 27) is not able to remove cinnamon
	run_apt "Remove ${COLOR_BLUE}$*${COLOR_YELLOW}" remove -y -o APT::Solver=internal "$@"
	result=$?
	if grep -q -E "^E: (Unable to locate package|Couldn't find any package)" $tmp_file; then
		# it's okay, if there is nothing to remove
		echo -e "${COLOR_GREEN}Not available${COLOR_NONE}"
		cat $tmp_file >> $log_file
		rm -f $tmp_file
		return 0
	fi
	print_apt_result $result
}

remove_cinnamon_leftovers ()
{
	# "ii" = installed, "rc" = removed, but config files are still there
	leftovers=$(sudo chroot $root_dir dpkg-query -W -f '${db:Status-Abbrev} ${Package}\n' | grep -E '^(ii|rc)' | awk '{print $2}' | grep -E "$cinnamon_pattern" | xargs)
	if [ -n "$leftovers" ]; then
		echo -e "${COLOR_YELLOW}Remove Cinnamon leftovers:${COLOR_NONE}"
		remove --purge $leftovers
	fi
}

replace_mint_info_cinnamon ()
{
	# Replace mint-info-cinnamon by mint-info-$1. It contains the name of the edition and the default session of lightdm.
	# Both packages contain the same files, so the old one has to be removed first (but only, if the new one is available).
	if sudo chroot $root_dir dpkg-query -W -f '${db:Status-Abbrev}' mint-info-cinnamon 2> /dev/null | grep -q '^ii'; then
		install --download-only mint-info-$1
		if ls $root_dir/var/cache/apt/archives/mint-info-$1_*.deb > /dev/null 2>&1; then
			sudo chroot $root_dir dpkg --purge --force-depends mint-info-cinnamon > /dev/null 2>&1
			install mint-info-$1
		fi
	fi
}

hold_grub ()
{
	# hold_grub <hold or unhold>
	# LMDE: The installer needs exactly the version of grub, which is on the iso file, to install the boot loader for UEFI.
	# So don't upgrade it in the image. The installed system gets the current version with its first update.
	[ "$(get_info_from_file "Distribution")" == "lmde" ] || return 0
	
	grub_packages=$(sudo chroot $root_dir dpkg-query -W -f '${db:Status-Abbrev} ${Package}\n' 'grub*' 2> /dev/null | grep -E '^.i.? *grub(2-common|-common|-pc|-pc-bin)$' | awk '{print $2}' | xargs)
	[ -n "$grub_packages" ] || return 0
	if [ "$1" == "hold" ]; then
		echo -en "${COLOR_YELLOW}Keep the version of ${COLOR_BLUE}grub${COLOR_YELLOW} (needed by the installer)... "
	else
		echo -en "${COLOR_YELLOW}Allow later updates of ${COLOR_BLUE}grub${COLOR_YELLOW}... "
	fi
	sudo chroot $root_dir apt-mark $1 $grub_packages > /dev/null 2>&1
	print_result $?
}

upgrade_image ()
{
	# upgrade_image <function: upgrade, dist_upgrade or full_upgrade>
	echo -e "${COLOR_YELLOW}Get the latest updates:${COLOR_NONE}"
	update || abort "No package source is available! Please check your internet connection."
	hold_grub hold
	$1
	upgrade_result=$?
	hold_grub unhold
	[ $upgrade_result -eq 0 ] || abort "The upgrade failed! Please run ./2.06-fix-broken.sh and try it again."
	
	install mc
	
	echo -e "${COLOR_YELLOW}Clean the APT cache:${COLOR_NONE}"
	autoremove
	apt_clean
}

remove_other_desktops ()
{
	echo -e "${COLOR_YELLOW}Remove Cinnamon (if it exists):${COLOR_NONE}"
	remove cinnamon
	echo -e "${COLOR_YELLOW}Remove Mate (if it exists):${COLOR_NONE}"
	remove '^mate-.*$'
	echo -e "${COLOR_YELLOW}Remove XFCE4 (if it exists):${COLOR_NONE}"
	remove xfce
}

set_sddm ()
{
	# Set sddm as standard display manager, if it is installed. The configuration scripts of sddm use the content of
	# default-display-manager for debconf and for the systemd service, so nothing has to be selected manually.
	[ -x $root_dir/usr/bin/sddm ] || return 0
	
	echo -en "${COLOR_YELLOW}Set ${COLOR_BLUE}sddm${COLOR_YELLOW} as standard display manager... "
	echo -e "\n\n----\n> sudo dpkg-reconfigure sddm" > $tmp_file
	echo "/usr/bin/sddm" | sudo tee $root_dir/etc/X11/default-display-manager > /dev/null
	sudo chroot $root_dir env LC_ALL=C DEBIAN_FRONTEND=noninteractive dpkg-reconfigure sddm >> $tmp_file 2>&1 < /dev/null
	
	# check the result
	[ "$(cat $root_dir/etc/X11/default-display-manager)" == "/usr/bin/sddm" ] \
		&& [[ "$(readlink $root_dir/etc/systemd/system/display-manager.service)" == */sddm.service ]]
	print_result $?
	cat $tmp_file >> $log_file
	rm -f $tmp_file
}

set_kde_session ()
{
	# LMDE: live-config only logs in automatically, if x-session-manager is the one of KDE. But the session manager of
	# Cinnamon is still installed after "apt remove cinnamon" and it has a higher priority.
	[ "$dist" == "lmde" ] || return 0
	
	session_managers=$(sudo chroot $root_dir update-alternatives --list x-session-manager 2> /dev/null)
	session_manager=$(echo "$session_managers" | grep -E '/(startplasma-x11|startkde)$' | head -1)
	echo -en "${COLOR_YELLOW}Set ${COLOR_BLUE}KDE${COLOR_YELLOW} as standard session... "
	[ -n "$session_manager" ] && sudo chroot $root_dir update-alternatives --set x-session-manager "$session_manager" > /dev/null 2>&1
	print_result $?
}

install_kde ()
{
	# install_kde <package: kde-standard or kde-full>
	# Since Linux Mint 27, KDE has to be installed first. Otherwise apt replaces the
	# polkit agent of the removed desktop by gnome-shell and gdm3.
	is_mint_since 27 || remove_other_desktops
	
	echo -e "${COLOR_YELLOW}Install KDE:${COLOR_NONE}"
	if is_mint_since 27; then
		update || abort "No package source is available! Please check your internet connection."
	fi
	
	# Up to Linux Mint 19.3, apt is configured to ignore recommended packages.
	# But without them, important parts of kde-standard are missing (kwin-x11, plasma-nm...).
	kde_packages="$1"
	[ "$1" == "kde-standard" ] && kde_packages="--install-recommends $1"
	# Linux Mint 17 has no sddm, it keeps its own display manager
	is_available sddm && kde_packages="$kde_packages sddm"
	# without sddm-theme-breeze, apt installs the login theme of Ubuntu Budgie
	is_mint_since 27 && kde_packages="$kde_packages sddm-theme-breeze"
	
	install $kde_packages || abort "KDE could not be installed!"
	install_kde_l10n
	
	if is_mint_since 27; then
		remove_other_desktops
		remove_cinnamon_leftovers
	fi
	
	# set desktop to KDE
	sed -i -E 's!^Desktop=.*$!Desktop=kde!' $info_file
	
	set_sddm
	set_kde_session
	
	# work-around for kde error messages when doing updates
	sudo touch $root_dir/etc/skel/.config/debconf-kde-helperrc
}

fix_broken ()
{
	run_apt "Fixing" install -y --fix-broken
	print_apt_result $?
}

autoremove ()
{
	run_apt "Autoremove unused software" autoremove -y
	print_apt_result $?
}

apt_clean ()
{
	run_apt "Clean the apt cache" clean -y
	print_apt_result $?
}

chmod_uw ()
{
	echo -en "${COLOR_YELLOW}Change file permissions of ${COLOR_BLUE}$1${COLOR_YELLOW}... "
	sudo chmod -R u+w "$1" > /dev/null 2>&1
	print_result $?
}

chown_user_group ()
{
	echo -en "${COLOR_YELLOW}Change owner and group of ${COLOR_BLUE}$1${COLOR_YELLOW}... "
	sudo chown $user_name:$group_name "$1" > /dev/null 2>&1
	print_result $?
}

unpack_squash ()
{
	echo -e "${COLOR_YELLOW}Unpack SquashFS file ${COLOR_BLUE}$1${COLOR_YELLOW} to ${COLOR_BLUE}$2${COLOR_YELLOW}...${COLOR_NONE}"
	sudo unsquashfs -d "$2" "$1"
	result=$?
	if [ $result -eq 2 ]; then
		# only non-fatal errors (e.g. unsupported xattrs)
		warnings=$((warnings+1))
		result=0
	fi
	print_result $result
}

repack_squash ()
{
	echo -e "${COLOR_YELLOW}Pack new ${COLOR_BLUE}squashfs.img${COLOR_YELLOW}...${COLOR_NONE}"
	sudo mksquashfs "$1" "$2" -quiet -progress -comp xz -Xdict-size 100% -b 1024k -noappend
	print_result $?
}

mount_bind ()
{
	echo -en "${COLOR_YELLOW}Mount ${COLOR_BLUE}$3${COLOR_YELLOW}... "
	sudo mount -o bind "$1" "$2" > /dev/null 2>&1
	print_result $?
}

mount_system ()
{
	# mount the file systems, which are needed in the chroot environment
	echo -e "${COLOR_YELLOW}Add important mounts:${COLOR_NONE}"
	for name in proc sys dev dev/pts; do
		mount_bind /$name $root_dir/$name $name || abort "/$name could not be mounted!"
	done
}

unmount_system ()
{
	echo -e "${COLOR_YELLOW}Remove mounts:${COLOR_NONE}"
	unmount_l $root_dir/proc proc
	unmount_l $root_dir/sys sys
	unmount $root_dir/dev/pts dev/pts
	unmount $root_dir/dev dev
	
	for name in proc sys dev/pts dev; do
		check_unmount $root_dir/$name $name || exit 1
	done
}

mount_loop ()
{
	echo -en "${COLOR_YELLOW}Mount image file ${COLOR_BLUE}$3${COLOR_YELLOW} r/o... "
	sudo mount -o loop,ro "$1" "$2" > /dev/null 2>&1
	print_result $?
}

mount_loop_rw ()
{
	echo -en "${COLOR_YELLOW}Mount image file ${COLOR_BLUE}$3${COLOR_YELLOW} r/w... "
	sudo mount -o loop,rw "$1" "$2" > /dev/null 2>&1
	print_result $?
}

check_unmount ()
{
	if mountpoint -q $1; then
		echo -e "${COLOR_BLUE}$2${COLOR_RED} is still mounted! Please try again later!${COLOR_NONE}"
		return 1
	fi
	
	return 0
}

check_unmount_no_error ()
{
	if mountpoint -q $1; then
		return 1
	fi
	
	return 0
}

check_mount ()
{
	if ! mountpoint -q $1; then
		echo -e "${COLOR_BLUE}$2${COLOR_RED} is not mounted!${COLOR_NONE}"
		return 1
	fi
	
	return 0
}

check_mount_no_error ()
{
	if ! mountpoint -q $1; then
		return 1
	fi
	
	return 0
}

unmount_l ()
{
	if mountpoint -q $1; then
		echo -en "${COLOR_YELLOW}Unmount ${COLOR_BLUE}$2${COLOR_YELLOW}... " && \
			sudo umount $1 > /dev/null 2>&1
		if [ $? -eq 0 ]; then
			echo -e "${COLOR_GREEN}OK${COLOR_NONE}"
		else
			echo -en "${COLOR_RED}Retry with -l (lazy)... ${COLOR_NONE}"
			sudo umount -l $1 > /dev/null 2>&1
			if [ $? -eq 0 ]; then
				echo -e "${COLOR_GREEN}OK${COLOR_NONE}"
			else
				echo -e "${COLOR_RED}Error${COLOR_NONE}"
			fi
		fi
	fi
}

unmount ()
{
	if mountpoint -q $1; then
		echo -en "${COLOR_YELLOW}Unmount ${COLOR_BLUE}$2${COLOR_YELLOW}... " && \
			sudo umount $1 > /dev/null 2>&1
		if [ $? -eq 0 ]; then
			echo -e "${COLOR_GREEN}OK${COLOR_NONE}"
		else
			echo -e "${COLOR_RED}Error${COLOR_NONE}"
		fi
	fi
}

remove_directory ()
{
	if [ -d $1 ]; then
		echo -en "${COLOR_YELLOW}Remove ${COLOR_BLUE}$1${COLOR_YELLOW}... "
		rm -rf $1 > /dev/null 2>&1
		print_result $?
	fi
}

remove_directory_sudo ()
{
	if [ -d $1 ]; then
		echo -en "${COLOR_YELLOW}Remove ${COLOR_BLUE}$1${COLOR_YELLOW}... "
		sudo rm -rf $1 > /dev/null 2>&1
		print_result $?
	fi
}

remove_file_sudo ()
{
	if [ -f $1 ]; then
		echo -en "${COLOR_YELLOW}Remove ${COLOR_BLUE}$1${COLOR_YELLOW}... "
		sudo rm "$1" > /dev/null 2>&1
		print_result $?
	fi
}

copy_files_directory ()
{
	echo -en "${COLOR_YELLOW}Copy from ${COLOR_BLUE}$1${COLOR_YELLOW} to ${COLOR_BLUE}$2${COLOR_YELLOW}... "
	sudo cp -a "$1" "$2" > /dev/null 2>&1
	print_result $?
}

copy_file_sudo ()
{
	echo -en "${COLOR_YELLOW}Copy ${COLOR_BLUE}$1${COLOR_YELLOW} to ${COLOR_BLUE}$2${COLOR_YELLOW}... "
	sudo cp "$1" "$2" > /dev/null 2>&1
	print_result $?
}

get_resolv_conf_path ()
{
	# Since Linux Mint 27, /etc/resolv.conf is a symlink to a file below /run,
	# which doesn't exist in the chroot environment.
	if [ -L $root_dir/etc/resolv.conf ]; then
		link=$(readlink $root_dir/etc/resolv.conf)
		if [ "${link:0:1}" == "/" ]; then
			echo "$root_dir$link"
		else
			echo "$root_dir/etc/$link"
		fi
	else
		echo "$root_dir/etc/resolv.conf"
	fi
}

add_resolv_conf ()
{
	resolv_conf=$(get_resolv_conf_path)
	sudo mkdir -p "$(dirname "$resolv_conf")"
	copy_file_sudo /etc/resolv.conf "$resolv_conf"
}

remove_resolv_conf ()
{
	# if it is a symlink, only its target is removed and the symlink is kept
	remove_file_sudo "$(get_resolv_conf_path)"
}

rsync_files_directory ()
{
	echo -en "${COLOR_YELLOW}Rsync files from ${COLOR_BLUE}$1${COLOR_YELLOW} to ${COLOR_BLUE}$2${COLOR_YELLOW}... "
	sudo rsync -a "$1" "$2" > /dev/null 2>&1
	print_result $?
}

get_directory_size_mb ()
{
	if [ -d "$1" ]; then
		dir="$(pwd)"
		cd "$1"
		dir_size=$(sudo du --block-size=1M | tail -1 | cut -f1 -d"." | xargs)
		cd "$dir"
		echo "$dir_size"
	else
		echo "0"
	fi
}

create_manifest ()
{
	manifest="$livecd_dir/$live_dir/filesystem.manifest"
	if [ -f $livecd_dir/$live_dir/filesystem.packages ]; then
		# LMDE
		manifest="$livecd_dir/$live_dir/filesystem.packages"
	fi
	echo -en "${COLOR_YELLOW}Create the manifest... "
	( set -o pipefail; sudo chroot $root_dir dpkg-query -W --showformat='${Package} ${Version}\n' \
		| sudo tee $manifest > /dev/null 2>&1 )
	print_result $?
}

make_ext4 ()
{
	echo -en "${COLOR_YELLOW}Make file system on ${COLOR_BLUE}$1${COLOR_YELLOW}... "
	sudo mkfs.ext4 $1 > /dev/null 2>&1
	print_result $?
}

generate_image ()
{
	echo -en "${COLOR_YELLOW}Generate ${COLOR_BLUE}$1${COLOR_YELLOW} with ${COLOR_BLUE}$2 MB${COLOR_YELLOW} size... "
	sudo dd if=/dev/zero of=$1 bs=1M count=$2 > /dev/null 2>&1
	print_result $?
}

prepare_test ()
{
	# get the name of the new image and check for QEMU & KVM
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
	
	# sddm needs a graphics card, which is supported by the kernel of the image. Older kernels only support "virtio",
	# but Linux Mint 17 is too old for it.
	vga="std"
	if [ "$dist" == "lmde" ] || is_mint_since 18; then
		qemu-system-x86_64 -device help 2>&1 | grep -q '"virtio-vga"' && vga="virtio"
	fi
}

finish_test ()
{
	echo -e "\n${COLOR_GREEN}Done!${COLOR_NONE}\n"
	
	if [ -d $root_dir ]; then
		echo -e "${COLOR_YELLOW}You may call ${COLOR_BLUE}./4-reopen.sh${COLOR_YELLOW} to reopen your chroot environment and change some more things.${COLOR_NONE}"
		echo -e "${COLOR_YELLOW}Please run ${COLOR_BLUE}./5-finish.sh${COLOR_YELLOW} to clean all remaining temporary files!${COLOR_NONE}"
		echo ""
	fi
}

get_dist_title ()
{
	if [ "$dist" == "linuxmint" ]; then
		dist_title="Mint"
		dist_title_long="Linux Mint"
		mver=$(echo $ver | cut -d. -f1)
	elif [ "$dist" == "lmde" ]; then
		dist_title="LMDE"
		dist_title_long="LMDE"
		mver=$ver
	fi
}

get_desk_title ()
{
	if [ "$desk" == "mate" ]; then
		desk_title="MATE"
	elif [ "$desk" == "cinnamon" ]; then
		desk_title="Cinnamon"
	elif [ "$desk" == "xfce" ]; then
		desk_title="Xfce"
	elif [ "$desk" == "kde" ]; then
		desk_title="KDE"
	fi
}

get_arch_title ()
{
	if [ "$arch" == "64bit" ]; then
		arch_title="64-bit"
	elif [ "$arch" == "32bit" ]; then
		arch_title="32-bit"
	fi
}

copy_translation_files ()
{
	# copy_translation_files <template directory>
	# copy the bootloader config files and replace their placeholders
	if [ ! -d "$1" ]; then
		return 0
	fi
	
	# casper only accepts the medium with this uuid (since Linux Mint 27)
	uuid=""
	if [ -f $livecd_dir/.disk/casper-uuid-generic ]; then
		uuid=$(cat $livecd_dir/.disk/casper-uuid-generic)
	fi
	
	# <template>:<target>
	for files in grub.cfg:boot/grub/grub.cfg loopback.cfg:boot/grub/loopback.cfg memtest1.cfg:boot/grub/memtest.cfg \
			isolinux.cfg:isolinux/isolinux.cfg live.cfg:isolinux/live.cfg memtest2.cfg:isolinux/memtest.cfg utilities.cfg:isolinux/utilities.cfg; do
		template="$1/${files%%:*}"
		target="$livecd_dir/${files##*:}"
		if [ -f "$template" ]; then
			echo -en "${COLOR_YELLOW}Copy ${COLOR_BLUE}$template${COLOR_YELLOW} to ${COLOR_BLUE}$target${COLOR_YELLOW}... "
			( set -o pipefail; sed -e "s!<Version>!$ver!g" -e "s!<Desktop>!$desk_title!g" -e "s!<UUID>!$uuid!g" -e "s!<Locale>!$(get_locale)!g" "$template" \
				| sudo tee "$target" > /dev/null 2>&1 )
			print_result $?
		fi
	done
}

get_locale ()
{
	# get the locale of the image (not of the host), e.g. de_DE.UTF-8
	image_locale=$(sudo chroot $root_dir cat /etc/default/locale 2> /dev/null | grep -Po '^LANG="?\K[A-Za-z0-9_.@-]+')
	echo "${image_locale:-en_US.UTF-8}"
}

get_language ()
{
	# get the language of the image, "en" if no language is set (e.g. C.UTF-8)
	image_lang=$(get_locale | grep -Po '^[a-z]+(?=_)')
	echo "${image_lang:-en}"
}

get_live_dir ()
{
	# get the directory of the kernel and the SquashFS file: "casper" or "live" (LMDE, except LMDE 6)
	if [ ! -d $livecd_dir/casper ] && [ -d $livecd_dir/live ]; then
		echo "live"
	else
		echo "casper"
	fi
}

get_kernel_version ()
{
	# get the version of the current kernel, e.g. 7.0.0-48-generic or 6.12.48+deb13-amd64 (LMDE)
	if [ -L $root_dir/boot/vmlinuz ]; then
		readlink $root_dir/boot/vmlinuz
	elif [ -L $root_dir/vmlinuz ]; then
		readlink $root_dir/vmlinuz
	fi | sed -E 's!^.*vmlinuz-!!'
}

remove_old_kernels ()
{
	# remove all kernels, which are older than the current one
	kernel=$(get_kernel_version)
	current="${kernel%-*}"
	if [ -z "$current" ]; then
		return 0
	fi
	
	packages=$(sudo chroot $root_dir dpkg-query -W -f '${db:Status-Abbrev} ${Package}\n' | grep '^ii' | awk '{print $2}')
	old_kernels=""
	for version in $(echo "$packages" | grep -Po '^linux-image-(unsigned-)?\K[0-9].*(?=-[a-z0-9]+$)' | sort -u); do
		if sudo chroot $root_dir dpkg --compare-versions "$version" lt "$current"; then
			pattern=$(echo "$version" | sed -E 's![.+]!\\&!g')
			old_kernels="$old_kernels $(echo "$packages" | grep -E "^linux-.*-$pattern(-[a-z0-9]+)?$" | xargs)"
		fi
	done
	if [ -n "$old_kernels" ]; then
		remove --purge $old_kernels
		if [ ! -f $root_dir/boot/vmlinuz-$kernel ] || [ ! -f $root_dir/boot/initrd.img-$kernel ]; then
			abort "The current kernel $kernel is missing after removing the old kernels!"
		fi
	fi
}

clean_image ()
{
	echo -e "${COLOR_YELLOW}Clean the image:${COLOR_NONE}"
	remove_old_kernels
	
	# run it in the chroot environment, so no symlink can point to a file of the host
	echo -en "${COLOR_YELLOW}Remove package lists, log files, command histories and machine ids... "
	sudo chroot $root_dir /bin/sh -e > /dev/null 2>&1 << 'EOCHROOT'
		rm -rf /var/lib/apt/lists/* /var/log/apt/*
		find /var/log -type f \( -name '*.gz' -o -name '*.xz' -o -name '*.old' -o -name '*.log.[0-9]*' -o -name '*.journal' \) -delete
		find /var/log -type f -name '*.log' -exec truncate -s 0 {} +
		
		rm -f /root/.bash_history /root/.python_history /root/.lesshst /root/.viminfo
		rm -f /root/.mc/history /root/.local/share/mc/history /root/.local/share/mc/filepos
		
		# These ids have to be unique, they are created again at the first start.
		if grep -q -E '^[0-9a-f]{32}' /etc/machine-id; then
			: > /etc/machine-id
		fi
		if [ ! -L /var/lib/dbus/machine-id ]; then
			rm -f /var/lib/dbus/machine-id
		fi
		rm -f /var/lib/systemd/random-seed /var/lib/systemd/credential.secret
EOCHROOT
	print_result $?
	
	apt_clean
}

fix_manifest_remove ()
{
	# The installer removes all packages, which are listed in filesystem.manifest-remove (LMDE: filesystem.packages-remove).
	# fdisk may be one of them, but it is needed by partitionmanager (KDE), which would be removed, too.
	if ! sudo chroot $root_dir dpkg-query -W -f '${db:Status-Abbrev}' partitionmanager 2> /dev/null | grep -q '^ii'; then
		return 0
	fi
	for manifest_remove in $livecd_dir/$live_dir/filesystem.manifest-remove $livecd_dir/$live_dir/filesystem.packages-remove; do
		if [ -f $manifest_remove ] && grep -q '^fdisk$' $manifest_remove; then
			echo -en "${COLOR_YELLOW}Keep ${COLOR_BLUE}fdisk${COLOR_YELLOW} (needed by partitionmanager)... "
			sudo sed -i '/^fdisk$/d' $manifest_remove > /dev/null 2>&1
			print_result $?
		fi
	done
}

fix_installer_autologin ()
{
	# live-installer (LMDE and since Linux Mint 27) sets the automatic login only for lightdm. The same applies to the
	# OEM mode, which logs in the user "oem" to finish the installation. Add the same settings for sddm.
	# kde_settings.conf is also used by the system settings of KDE, so the automatic login can be changed there.
	installer="$root_dir/usr/lib/live-installer/installer.py"
	if [ -x $root_dir/usr/bin/sddm ] && [ -f "$installer" ] && ! grep -q 'sddm' "$installer"; then
		echo -en "${COLOR_YELLOW}Add the automatic login of sddm to the installer... "
		# Every line for lightdm is followed by a copy for sddm (r"..." is the command, which is run by the installer)
		sudo sed -i -E \
			-e '/r"sed .*autologin-user.*lightdm\.conf"/ { p; s#r"[^"]*"#r"[ ! -x /usr/bin/sddm ] || ( mkdir -p /etc/sddm.conf.d; printf '"'"'[Autologin]\\nUser={user}\\nSession=plasma.desktop\\n'"'"' > /etc/sddm.conf.d/kde_settings.conf )"# }' \
			-e '/"cp .*90-oem-config\.conf"/ { p; s#"[^"]*"#r"[ ! -x /target/usr/bin/sddm ] || ( mkdir -p /target/etc/sddm.conf.d; printf '"'"'[Autologin]\\nUser=oem\\nSession=oem-session.desktop\\n'"'"' > /target/etc/sddm.conf.d/90-oem-config.conf )"# }' \
			-e '/"rm -f .*90-oem-config\.conf"/ { p; s#"[^"]*"#"rm -f /etc/sddm.conf.d/90-oem-config.conf"# }' \
			"$installer" > /dev/null 2>&1
		grep -q '/etc/sddm.conf.d/kde_settings.conf' "$installer"
		print_result $?
	fi
}

fix_installer_l10n ()
{
	# LMDE: The installer uses the language packs of the iso file, even if the image already contains newer ones. After that,
	# they don't match the applications and apt refuses to work. So keep the newer packages and remove those, which don't match.
	installer="$root_dir/usr/lib/live-installer/installer.py"
	if [ "$dist" == "lmde" ] && [ -f "$installer" ] && grep -A 1 '"cp %s /target/debs/" % l10n' "$installer" | grep -q '"dpkg -i /debs/\*"'; then
		echo -en "${COLOR_YELLOW}Keep newer language packs during the installation... "
		sudo sed -i '\#"cp %s /target/debs/" % l10n# { n; s#"dpkg -i /debs/\*"#"dpkg -i -G /debs/* || DEBIAN_FRONTEND=noninteractive apt-get -y --fix-broken install"# }' "$installer" > /dev/null 2>&1
		grep -q '"dpkg -i -G /debs/\*' "$installer"
		print_result $?
	fi
}

fix_installer_name ()
{
	# live-installer (LMDE and since Linux Mint 27) has no translations for its icon, but ubiquity has
	launcher="$root_dir/usr/share/applications/debian-installer-launcher.desktop"
	if [ -f "$launcher" ] && ! grep -q '^Name\[de\]=' "$launcher"; then
		echo -en "${COLOR_YELLOW}Add the German name of the installer icon... "
		sudo sed -i -e '/^Name=Install Linux Mint$/ a Name[de]=Linux Mint installieren' \
			-e '/^Comment=/ a Comment[de]=Das Betriebssystem auf der Festplatte installieren' "$launcher" > /dev/null 2>&1
		grep -q '^Name\[de\]=' "$launcher"
		print_result $?
	fi
}

fix_installer_launcher ()
{
	# Since Linux Mint 27, the installer icon is always copied to ~/Desktop. The desktop
	# directory has another name in other languages (e.g. ~/Schreibtisch), so use the right one.
	launcher="$root_dir/usr/bin/add-installer-launcher"
	if [ -f "$launcher" ] && grep -q '/home/mint/Desktop' "$launcher"; then
		echo -en "${COLOR_YELLOW}Use the localized desktop directory for the installer icon... "
		sudo sed -i 's!/home/mint/Desktop!$(xdg-user-dirs-update; xdg-user-dir DESKTOP)!g' "$launcher" > /dev/null 2>&1
		print_result $?
	fi
}

get_boot_layout ()
{
	# get the boot options of the original image
	xorriso -indev "$1" -report_el_torito as_mkisofs 2> /dev/null
}

get_efi_image ()
{
	# get the path of the efi boot image: the one of the original image or, if this isn't a file
	# (Linux Mint 21 - 21.2 use an appended partition with the same content), the default path
	if ! get_boot_layout "$1" | grep -q '^-e '; then
		return 0
	fi
	original_efi_img=$(get_boot_layout "$1" | grep -Po "(?<=^-e ')[^']+")
	for efi_path in "${original_efi_img#/}" boot/grub/efi.img efi.img; do
		if [ -f "$livecd_dir/$efi_path" ]; then
			echo "$efi_path"
			return 0
		fi
	done
}

print_iso_result ()
{
	# print_iso_result <exit status of xorriso> <iso file>
	result=$1
	if [ $result -eq 0 ] && [ ! -s "$2" ]; then
		result=1
	fi
	if [ $result -eq 0 ]; then
		cat $tmp_file >> $log_file
	else
		cat $tmp_file >> $err_file
		sudo rm -f "$2"
	fi
	rm -f $tmp_file
	print_result $result
}

build_iso ()
{
	# build_iso <iso file> <volume id> <original iso file>
	# The boot layout has to match the original image, because its mbr is used.
	efi_img=$(get_efi_image "$3")
	if get_boot_layout "$3" | grep -q '^--grub2-mbr'; then
		# GRUB (Linux Mint 21 - 21.2)
		boot_options=(--grub2-mbr $tmp_dir/isohdpfx.bin -partition_offset 16 -c boot.catalog -b boot/grub/i386-pc/eltorito.img \
			-no-emul-boot -boot-load-size 4 -boot-info-table --grub2-boot-info)
		efi_options=(-append_partition 2 0xef "$livecd_dir/$efi_img" -appended_part_as_gpt \
			-eltorito-alt-boot -e --interval:appended_partition_2:all:: -no-emul-boot)
	else
		# ISOLINUX
		boot_options=(-isohybrid-mbr $tmp_dir/isohdpfx.bin -c isolinux/boot.cat -b isolinux/isolinux.bin \
			-no-emul-boot -boot-load-size 4 -boot-info-table)
		efi_options=(-eltorito-alt-boot -e "$efi_img" -no-emul-boot -isohybrid-gpt-basdat -isohybrid-apm-hfsplus)
	fi
	if [ -z "$efi_img" ]; then
		efi_options=()
	fi
	
	# -iso-level 3 is needed for a SquashFS file of 4 GiB or more
	sudo xorriso -as mkisofs -iso-level 3 -r -V "$2" -cache-inodes -J -joliet-long -l -o "$1" \
		"${boot_options[@]}" "${efi_options[@]}" $livecd_dir >> $tmp_file 2>&1
	print_iso_result $? "$1"
}
