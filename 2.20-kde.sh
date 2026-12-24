#! /bin/bash

source SCRIPTS/globals.sh
source SCRIPTS/library.sh

check_user || exit 1
check_file $info_file || exit 1

sudo echo -n ""

show_info_file

install_kde kde-standard

finish_script "$0" "Done!" "$next_step_hint"
