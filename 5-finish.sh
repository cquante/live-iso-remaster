#! /bin/bash

source SCRIPTS/globals.sh
source SCRIPTS/library.sh

check_user || exit 1

sudo echo -n ""

echo -e "${COLOR_YELLOW}Remove mounts:${COLOR_NONE}"
unmount_l "$root_dir/proc" proc
unmount_l "$root_dir/sys" sys
unmount "$root_dir/dev/pts" dev/pts
unmount "$root_dir/dev" dev
unmount "$cd_dir" cd

check_unmount "$root_dir/proc" proc || exit 1
check_unmount "$root_dir/sys" sys || exit 1
check_unmount "$root_dir/dev/pts" dev/pts || exit 1
check_unmount "$root_dir/dev" dev || exit 1
check_unmount "$cd_dir" cd || exit 1

echo -e "${COLOR_YELLOW}Delete files and directories:${COLOR_NONE}"
remove_directory "$cd_dir"
remove_directory_sudo "$livecd_dir"
remove_directory_sudo "$root_dir"
remove_file_sudo "$tmp_dir/isohdpfx.bin"

time=$((SECONDS-strt_time))
echo "$0: $time sec" > $exec_file

echo ""
print_summary "Finished!"
printf "${COLOR_GREEN}Elepsed time: ${COLOR_BLUE}%02d:%02d${COLOR_NONE}\n\n" $((time/60)) $((time%60))

exit $((errors > 0))
