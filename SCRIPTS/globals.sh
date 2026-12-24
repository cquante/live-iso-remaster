#! /bin/bash

# start time
strt_time=$SECONDS

# counters for errors and warnings
errors=0
warnings=0

# color definitions
COLOR_RED="\033[1;31m"						# light red
COLOR_GREEN="\033[1;32m"					# light green
COLOR_YELLOW="\033[1;33m"					# yellow
COLOR_BLUE="\033[1;34m"						# light blue
COLOR_NONE="\033[0m"						# normal color

# naming definitions
tmp_dir="temp"								# temp directory name

livecd="livecd"								# contents of "cd"
cd="cd"										# mount point for the original cd image
rootfs="rootfs"								# contents of the rootfs image (work directory)

# path definitions
livecd_dir="$tmp_dir/$livecd"				# contents of "cd"
cd_dir="$tmp_dir/$cd"						# mount point for the original cd image
root_dir="$tmp_dir/$rootfs"					# contents of the rootfs image (work directory)
isos="ISOs"									# directory for the new isos

tmp_file="$tmp_dir/inst_tmp.log"			# temp log file
log_file="$tmp_dir/install.log"				# install log file
err_file="$tmp_dir/error.log"				# error log file
info_file="$tmp_dir/cd_info.txt"			# cd info file
exec_file="$tmp_dir/exec_times.txt"			# execution time info file

# apt definitions
apt_opts="-o APT::Output-Version=0"			# classic messages ("E: ..." instead of "Error: ..."), needed for apt >= 3 (since Linux Mint 27)
											# (must follow the apt command, because apt is a wrapper script on Linux Mint)
apt_err_pattern='^E:'						# error messages of apt
apt_warn_pattern='^(Err:|W:)'				# warnings of apt

# packages of cinnamon, which are still installed after "apt remove cinnamon"
# (without cinnamon-desktop-data and libcinnamon-desktop4, because they are needed by xviewer)
cinnamon_pattern='^(cinnamon(-(common|control-center|dbg|l10n|session|settings-daemon).*)?|nemo.*|python-nemo|muffin.*|cjs|touchegg|libcinnamon-(control-center|menu).*|lib(cvc|muffin|nemo).*|libcjs(0|-dbg)|gir1\.2-(cinnamon|cmenu|cvc|meta-muffin|nemo).*)$'

user_name=$(id -un)
group_name=$(id -gn)
