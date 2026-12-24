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
	echo -en "$comment... " && \
		$command > /dev/null 2>&1 && \
		echo -e "${COLOR_GREEN}Ok${COLOR_NONE}" || \
		echo -e "${COLOR_RED}Error${COLOR_NONE}"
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
		echo -e "${COLOR_RED}Directory ${COLOR_BLUE}$1${COLOR_RED} does not extist! Please start from (1)!${COLOR_NONE}"
		return 1
	fi
	
	return 0
}

get_media_info ()
{
	dist=$(echo "$1" | cut -d- -f1)
	ver=$(echo "$1" | cut -d- -f2)
	desk=$(echo "$1" | cut -d- -f3)
	arch=$(echo "$1" | cut -d- -f4)
}

check_create_directories ()
{
	# check directories and create if not exist
	if [ ! -d "$tmp_dir" ]; then
		echo -e "${COLOR_YELLOW}Create ${COLOR_BLUE}$temp_dir${COLOR_NONE}."
		mkdir "$tmp_dir"
		echo -e "${COLOR_YELLOW}Create ${COLOR_BLUE}$cd_dir${COLOR_NONE}."
		mkdir "$cd_dir"
		echo -e "${COLOR_YELLOW}Create ${COLOR_BLUE}$livecd_dir${COLOR_NONE}."
		mkdir "$livecd_dir"
		echo -e "${COLOR_YELLOW}Create ${COLOR_BLUE}$root_img_dir${COLOR_NONE}."
		mkdir "$root_img_dir"
		echo -e "${COLOR_YELLOW}Create ${COLOR_BLUE}$root_dir${COLOR_NONE}."
		mkdir "$root_dir"
	else
		if [ -d $root_dir ]; then
			echo -e "${COLOR_RED}$root_dir directory still exists! Did you finished the last session?${COLOR_NONE}"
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
		
		# remove previous cd informations & logs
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

update ()
{
    echo -en "${COLOR_YELLOW}Update apt list... "
    echo -e "\n\n----\n> sudo apt update -y" > $tmp_file
    sudo chroot $root_dir apt update -y 2>&1 | tee -a $tmp_file | ( ! grep -q -e '^Err:' -e '^[WE]:' )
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

upgrade ()
{
    sudo chroot $root_dir /bin/bash -- << EOCHROOT

    echo -en "${COLOR_YELLOW}Upgrade software... "
    echo -e "\n\n----\n> sudo apt upgrade -y" > /inst_tmp.log
    
    DEBIAN_FRONTEND=noninteractive apt upgrade -y 2>&1 | tee -a /inst_tmp.log | ( ! grep -q -e '^Err:' -e '^[WE]:' )
    ret=\$?
    if [ \$ret -eq 0 ]; then
		echo -e "${COLOR_GREEN}OK${COLOR_NONE}"
		cat /inst_tmp.log >> /install.log
    else
		echo -e "${COLOR_RED}Error${COLOR_NONE}"
		cat /inst_tmp.log >> /error.log
    fi
    rm -f /inst_tmp.log
    
EOCHROOT

	if [ -f $root_dir/install.log ]; then
		cat $root_dir/install.log >> $log_file
		sudo rm $root_dir/install.log
	fi
	if [ -f $root_dir/error.log ]; then
		cat $root_dir/error.log >> $err_file
		sudo rm $root_dir/error.log
	fi
}

dist_upgrade ()
{
    sudo chroot $root_dir /bin/bash -- << EOCHROOT

    echo -en "${COLOR_YELLOW}Dist-Upgrade software... "
    echo -e "\n\n----\n> sudo apt dist-upgrade -y" > /inst_tmp.log
    
    DEBIAN_FRONTEND=noninteractive apt dist-upgrade -y 2>&1 | tee -a /inst_tmp.log | ( ! grep -q -e '^Err:' -e '^[WE]:' )
    ret=\$?
    if [ \$ret -eq 0 ]; then
		echo -e "${COLOR_GREEN}OK${COLOR_NONE}"
		cat /inst_tmp.log >> /install.log
    else
		echo -e "${COLOR_RED}Error${COLOR_NONE}"
		cat /inst_tmp.log >> /error.log
    fi
    rm -f /inst_tmp.log
    
EOCHROOT

	if [ -f $root_dir/install.log ]; then
		cat $root_dir/install.log >> $log_file
		sudo rm $root_dir/install.log
	fi
	if [ -f $root_dir/error.log ]; then
		cat $root_dir/error.log >> $err_file
		sudo rm $root_dir/error.log
	fi
}

full_upgrade ()
{
    sudo chroot $root_dir /bin/bash -- << EOCHROOT

    echo -en "${COLOR_YELLOW}Full-Upgrade software... "
    echo -e "\n\n----\n> sudo apt full-upgrade -y" > /inst_tmp.log
    
    DEBIAN_FRONTEND=noninteractive apt full-upgrade -y 2>&1 | tee -a /inst_tmp.log | ( ! grep -q -e '^Err:' -e '^[WE]:' )
    ret=\$?
    if [ \$ret -eq 0 ]; then
		echo -e "${COLOR_GREEN}OK${COLOR_NONE}"
		cat /inst_tmp.log >> /install.log
    else
		echo -e "${COLOR_RED}Error${COLOR_NONE}"
		cat /inst_tmp.log >> /error.log
    fi
    rm -f /inst_tmp.log
    
EOCHROOT

	if [ -f $root_dir/install.log ]; then
		cat $root_dir/install.log >> $log_file
		sudo rm $root_dir/install.log
	fi
	if [ -f $root_dir/error.log ]; then
		cat $root_dir/error.log >> $err_file
		sudo rm $root_dir/error.log
	fi
}

install ()
{
    sudo chroot $root_dir /bin/bash -- << EOCHROOT

    echo -en "${COLOR_YELLOW}Install ${COLOR_BLUE}$*${COLOR_YELLOW}... "
    echo -e "\n\n----\n> sudo apt install -y $*" > /inst_tmp.log
    
    DEBIAN_FRONTEND=noninteractive apt install -y $* 2>&1 | tee -a /inst_tmp.log | ( ! grep -q -e '^Err:' -e '^[WE]:' )
    ret=\$?
    if [ \$ret -eq 0 ]; then
		echo -e "${COLOR_GREEN}OK${COLOR_NONE}"
		cat /inst_tmp.log >> /install.log
    else
		echo -e "${COLOR_RED}Error${COLOR_NONE}"
		cat /inst_tmp.log >> /error.log
    fi
    rm -f /inst_tmp.log
    
EOCHROOT

	if [ -f $root_dir/install.log ]; then
		cat $root_dir/install.log >> $log_file
		sudo rm $root_dir/install.log
	fi
	if [ -f $root_dir/error.log ]; then
		cat $root_dir/error.log >> $err_file
		sudo rm $root_dir/error.log
	fi
}

install_local ()
{
    echo -en "${COLOR_YELLOW}Install ${COLOR_BLUE}$*${COLOR_YELLOW}... "
    echo -e "\n\n----\n> sudo apt install -y $*" > $tmp_file

    DEBIAN_FRONTEND=noninteractive apt install -y $* 2>&1 | tee -a $tmp_file | ( ! grep -q -e '^Err:' -e '^[WE]:' )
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

remove ()
{
    sudo chroot $root_dir /bin/bash -- << EOCHROOT

    echo -en "${COLOR_YELLOW}Remove ${COLOR_BLUE}$*${COLOR_YELLOW}... "
    echo -e "\n\n----\n> sudo apt remove -y $*" > /inst_tmp.log
    
    DEBIAN_FRONTEND=noninteractive apt remove -y $* 2>&1 | tee -a /inst_tmp.log | ( ! grep -q -e '^Err:' -e '^[WE]:' )
    ret=\$?
    if [ \$ret -eq 0 ]; then
		echo -e "${COLOR_GREEN}OK${COLOR_NONE}"
		cat /inst_tmp.log >> /install.log
    else
		echo -e "${COLOR_RED}Error${COLOR_NONE}"
		cat /inst_tmp.log >> /error.log
    fi
    rm -f /inst_tmp.log
    
EOCHROOT

	if [ -f $root_dir/install.log ]; then
		cat $root_dir/install.log >> $log_file
		sudo rm $root_dir/install.log
	fi
	if [ -f $root_dir/error.log ]; then
		cat $root_dir/error.log >> $err_file
		sudo rm $root_dir/error.log
	fi
}

fix_broken ()
{
    sudo chroot $root_dir /bin/bash -- << EOCHROOT

    echo -en "${COLOR_YELLOW}Fixing... "
    echo -e "\n\n----\n> sudo apt install --fix-broken" > /inst_tmp.log
    
    DEBIAN_FRONTEND=noninteractive apt install --fix-broken 2>&1 | tee -a /inst_tmp.log | ( ! grep -q -e '^Err:' -e '^[WE]:' )
    ret=\$?
    if [ \$ret -eq 0 ]; then
		echo -e "${COLOR_GREEN}OK${COLOR_NONE}"
		cat /inst_tmp.log >> /install.log
    else
		echo -e "${COLOR_RED}Error${COLOR_NONE}"
		cat /inst_tmp.log >> /error.log
    fi
    rm -f /inst_tmp.log
    
EOCHROOT

	if [ -f $root_dir/install.log ]; then
		cat $root_dir/install.log >> $log_file
		sudo rm $root_dir/install.log
	fi
	if [ -f $root_dir/error.log ]; then
		cat $root_dir/error.log >> $err_file
		sudo rm $root_dir/error.log
	fi
}

autoremove ()
{
    echo -en "${COLOR_YELLOW}Autoremove unused software... "
    echo -e "\n\n----\n> sudo apt autoremove -y" > $tmp_file
    sudo chroot $root_dir apt autoremove -y 2>&1 | tee -a $tmp_file | ( ! grep -q -e '^Err:' -e '^[WE]:' )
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

apt_clean ()
{
    echo -en "${COLOR_YELLOW}Clean the apt cache... "
    echo -e "\n\n----\n> sudo apt clean -y" > $tmp_file
    sudo chroot $root_dir apt clean -y 2>&1 | tee -a $tmp_file | ( ! grep -q -e '^Err:' -e '^[WE]:' )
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

chmod_uw ()
{
	echo -en "${COLOR_YELLOW}Change file permissions of ${COLOR_BLUE}$1${COLOR_YELLOW}... " && \
		sudo chmod -R u+w "$1" > /dev/null 2>&1 && \
		echo -e "${COLOR_GREEN}Ok${COLOR_NONE}" || \
		echo -e "${COLOR_RED}Error${COLOR_NONE}"
}

chown_user_group ()
{
	echo -en "${COLOR_YELLOW}Change owner and group of ${COLOR_BLUE}$1${COLOR_YELLOW}... " && \
		sudo chown $user_name:$group_name "$1" > /dev/null 2>&1 && \
		echo -e "${COLOR_GREEN}Ok${COLOR_NONE}" || \
		echo -e "${COLOR_RED}Error${COLOR_NONE}"
}

unpack_squash ()
{
	echo -e "${COLOR_YELLOW}Unpack SquashFS file ${COLOR_BLUE}$1${COLOR_YELLOW} to ${COLOR_BLUE}$2${COLOR_YELLOW}...${COLOR_NONE}" && \
		sudo unsquashfs -d "$2" "$1" && \
		echo -e "${COLOR_GREEN}Ok${COLOR_NONE}" || \
		echo -e "${COLOR_RED}Error${COLOR_NONE}"
}

repack_squash ()
{
	echo -e "${COLOR_YELLOW}Pack new ${COLOR_BLUE}squashfs.img${COLOR_YELLOW}...${COLOR_NONE}" && \
		sudo mksquashfs "$1" "$2" -quiet -progress -comp xz -Xdict-size 100% -b 1024k -noappend && \
		echo -e "${COLOR_GREEN}Ok${COLOR_NONE}" || \
		echo -e "${COLOR_RED}Error${COLOR_NONE}"
}

mount_bind ()
{
	echo -en "${COLOR_YELLOW}Mount ${COLOR_BLUE}$3${COLOR_YELLOW}... " && \
		sudo mount -o bind "$1" "$2" > /dev/null 2>&1 && \
		echo -e "${COLOR_GREEN}Ok${COLOR_NONE}" || \
		echo -e "${COLOR_RED}Error${COLOR_NONE}"
}

mount_loop ()
{
	echo -en "${COLOR_YELLOW}Mount image file ${COLOR_BLUE}$3${COLOR_YELLOW} r/o... " && \
		sudo mount -o loop,ro "$1" "$2" > /dev/null 2>&1 && \
		echo -e "${COLOR_GREEN}Ok${COLOR_NONE}" || \
		echo -e "${COLOR_RED}Error${COLOR_NONE}"
}

mount_loop_rw ()
{
	echo -en "${COLOR_YELLOW}Mount image file ${COLOR_BLUE}$3${COLOR_YELLOW} r/w... " && \
		sudo mount -o loop,rw "$1" "$2" > /dev/null 2>&1 && \
		echo -e "${COLOR_GREEN}Ok${COLOR_NONE}" || \
		echo -e "${COLOR_RED}Error${COLOR_NONE}"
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
		echo -en "${COLOR_YELLOW}Remove ${COLOR_BLUE}$1${COLOR_YELLOW}... " && \
			rm -rf $1 > /dev/null 2>&1 && \
			echo -e "${COLOR_GREEN}Ok${COLOR_NONE}" || \
			echo -e "${COLOR_RED}Error${COLOR_NONE}"
	fi
}

remove_directory_sudo ()
{
	if [ -d $1 ]; then
		echo -en "${COLOR_YELLOW}Remove ${COLOR_BLUE}$1${COLOR_YELLOW}... " && \
			sudo rm -rf $1 > /dev/null 2>&1 && \
			echo -e "${COLOR_GREEN}Ok${COLOR_NONE}" || \
			echo -e "${COLOR_RED}Error${COLOR_NONE}"
	fi
}

remove_file_sudo ()
{
	if [ -f $1 ]; then
		echo -en "${COLOR_YELLOW}Remove ${COLOR_BLUE}$1${COLOR_YELLOW}... " && \
			sudo rm "$1" > /dev/null 2>&1 && \
			echo -e "${COLOR_GREEN}Ok${COLOR_NONE}" || \
			echo -e "${COLOR_RED}Error${COLOR_NONE}"
	fi
}

copy_files_directory ()
{
	echo -en "${COLOR_YELLOW}Copy from ${COLOR_BLUE}$1${COLOR_YELLOW} to ${COLOR_BLUE}$2${COLOR_YELLOW}... " && \
		sudo cp -a "$1" "$2" > /dev/null 2>&1 && \
		echo -e "${COLOR_GREEN}Ok${COLOR_NONE}" || \
		echo -e "${COLOR_RED}Error${COLOR_NONE}"
}

copy_file_sudo ()
{
	echo -en "${COLOR_YELLOW}Copy ${COLOR_BLUE}$1${COLOR_YELLOW} to ${COLOR_BLUE}$2${COLOR_YELLOW}... " && \
		sudo cp "$1" "$2" > /dev/null 2>&1 && \
		echo -e "${COLOR_GREEN}Ok${COLOR_NONE}" || \
		echo -e "${COLOR_RED}Error${COLOR_NONE}"
}

rsync_files_directory ()
{
	echo -en "${COLOR_YELLOW}Rsync files from ${COLOR_BLUE}$1${COLOR_YELLOW} to ${COLOR_BLUE}$2${COLOR_YELLOW}... " && \
		sudo rsync -a "$1" "$2" > /dev/null 2>&1 && \
		echo -e "${COLOR_GREEN}Ok${COLOR_NONE}" || \
		echo -e "${COLOR_RED}Error${COLOR_NONE}"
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
	echo -en "${COLOR_YELLOW}Create the manifest... " && \
		sudo chroot $root_dir dpkg-query -W --showformat='${Package} ${Version}\n' \
		| sudo tee $livecd_dir/casper/filesystem.manifest > /dev/null 2>&1 && \
		echo -e "${COLOR_GREEN}Ok${COLOR_NONE}" || \
		echo -e "${COLOR_RED}Error${COLOR_NONE}"
}

make_ext4 ()
{
	echo -en "${COLOR_YELLOW}Make file system on ${COLOR_BLUE}$1${COLOR_YELLOW}... " && \
		sudo mkfs.ext4 $1 > /dev/null 2>&1 && \
		echo -e "${COLOR_GREEN}Ok${COLOR_NONE}" || \
		echo -e "${COLOR_RED}Error${COLOR_NONE}"
}

generate_image ()
{
	echo -en "${COLOR_YELLOW}Generate ${COLOR_BLUE}$1${COLOR_YELLOW} with ${COLOR_BLUE}$2 MB${COLOR_YELLOW} size... " && \
		sudo dd if=/dev/zero of=$1 bs=1M count=$2 > /dev/null 2>&1 && \
		echo -e "${COLOR_GREEN}Ok${COLOR_NONE}" || \
		echo -e "${COLOR_RED}Error${COLOR_NONE}"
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
	if [ -d "$1" ]; then
		dpath="$1"
		
		if [ -f "$dpath/grub.cfg" ]; then
			echo -e "${COLOR_YELLOW}Copy ${COLOR_BLUE}grub.cfg${COLOR_YELLOW} from ${COLOR_BLUE}$dpath${COLOR_YELLOW} to ${COLOR_BLUE}$livecd_dir/boot/grub${COLOR_NONE}"
			sudo cp "$dpath/grub.cfg" $livecd_dir/boot/grub > /dev/null 2>&1
			sudo sed -i -E "s!<Version>!$ver!" $livecd_dir/boot/grub/grub.cfg > /dev/null 2>&1
			sudo sed -i -E "s!<Desktop>!$desk_title!" $livecd_dir/boot/grub/grub.cfg > /dev/null 2>&1
		fi
		
		if [ -f "$dpath/loopback.cfg" ]; then
			echo -e "${COLOR_YELLOW}Copy ${COLOR_BLUE}loopback.cfg${COLOR_YELLOW} from ${COLOR_BLUE}$dpath${COLOR_YELLOW} to ${COLOR_BLUE}$livecd_dir/boot/grub${COLOR_NONE}"
			sudo cp "$dpath/loopback.cfg" $livecd_dir/boot/grub > /dev/null 2>&1
			sudo sed -i -E "s!<Version>!$ver!" $livecd_dir/boot/grub/loopback.cfg > /dev/null 2>&1
			sudo sed -i -E "s!<Desktop>!$desk_title!" $livecd_dir/boot/grub/loopback.cfg > /dev/null 2>&1
		fi
		
		if [ -f "$dpath/memtest1.cfg" ]; then
			echo -e "${COLOR_YELLOW}Copy ${COLOR_BLUE}memtest1.cfg${COLOR_YELLOW} from ${COLOR_BLUE}$dpath${COLOR_YELLOW} to ${COLOR_BLUE}$livecd_dir/boot/grub/memtest.cfg${COLOR_NONE}"
			sudo cp "$dpath/memtest1.cfg" $livecd_dir/boot/grub/memtest.cfg > /dev/null 2>&1
		fi
		
		if [ -f "$dpath/isolinux.cfg" ]; then
			echo -e "${COLOR_YELLOW}Copy ${COLOR_BLUE}isolinux.cfg${COLOR_YELLOW} from ${COLOR_BLUE}$dpath${COLOR_YELLOW} to ${COLOR_BLUE}$livecd_dir/isolinux${COLOR_NONE}"
			sudo cp "$dpath/isolinux.cfg" $livecd_dir/isolinux > /dev/null 2>&1
			sudo sed -i -E "s!<Version>!$ver!" $livecd_dir/isolinux/isolinux.cfg > /dev/null 2>&1
			sudo sed -i -E "s!<Desktop>!$desk_title!" $livecd_dir/isolinux/isolinux.cfg > /dev/null 2>&1
		fi
		
		if [ -f "$dpath/live.cfg" ]; then
			echo -e "${COLOR_YELLOW}Copy ${COLOR_BLUE}live.cfg${COLOR_YELLOW} from ${COLOR_BLUE}$dpath${COLOR_YELLOW} to ${COLOR_BLUE}$livecd_dir/isolinux${COLOR_NONE}"
			sudo cp "$dpath/live.cfg" $livecd_dir/isolinux > /dev/null 2>&1
			sudo sed -i -E "s!<Version>!$ver!" $livecd_dir/isolinux/live.cfg > /dev/null 2>&1
			sudo sed -i -E "s!<Desktop>!$desk_title!" $livecd_dir/isolinux/live.cfg > /dev/null 2>&1
		fi
		
		if [ -f "$dpath/memtest2.cfg" ]; then
			echo -e "${COLOR_YELLOW}Copy ${COLOR_BLUE}memtest2.cfg${COLOR_YELLOW} from ${COLOR_BLUE}$dpath${COLOR_YELLOW} to ${COLOR_BLUE}$livecd_dir/isolinux/memtest.cfg${COLOR_NONE}"
			sudo cp "$dpath/memtest2.cfg" $livecd_dir/isolinux/memtest.cfg > /dev/null 2>&1
		fi
		
		if [ -f "$dpath/utilities.cfg" ]; then
			echo -e "${COLOR_YELLOW}Copy ${COLOR_BLUE}utilities.cfg${COLOR_YELLOW} from ${COLOR_BLUE}$dpath${COLOR_YELLOW} to ${COLOR_BLUE}$livecd_dir/isolinux${COLOR_NONE}"
			sudo cp "$dpath/utilities.cfg" $livecd_dir/isolinux > /dev/null 2>&1
		fi
	fi
}

build_iso_efi ()
{
    sudo xorriso -as mkisofs \
        -r \
        -V "$2" \
        -cache-inodes  \
        -J \
        -joliet-long \
        -l \
        -o "$1" \
        -isohybrid-mbr $temp_dir/isohdpfx.bin \
        -c isolinux/boot.cat \
        -b isolinux/isolinux.bin \
         -no-emul-boot \
         -boot-load-size 4 \
         -boot-info-table \
        -eltorito-alt-boot \
         -e efi.img \
         -no-emul-boot -isohybrid-gpt-basdat -isohybrid-apm-hfsplus \
        $livecd_dir 2>&1 | tee -a $tmp_file | ( ! grep -q -e '^Err:' -e '^[WE]:' )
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

build_iso ()
{
    sudo xorriso -as mkisofs \
        -r \
        -V "$2" \
        -cache-inodes  \
        -J \
        -joliet-long \
        -l \
        -o "$1" \
        -isohybrid-mbr $temp_dir/isohdpfx.bin \
        -c isolinux/boot.cat \
        -b isolinux/isolinux.bin \
         -no-emul-boot \
         -boot-load-size 4 \
         -boot-info-table \
        $livecd_dir 2>&1 | tee -a $tmp_file | ( ! grep -q -e '^Err:' -e '^[WE]:' )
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
