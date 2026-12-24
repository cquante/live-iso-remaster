#! /bin/bash

source SCRIPTS/globals.sh
source SCRIPTS/library.sh

check_user || exit 1

sudo echo -n ""

echo -e "${COLOR_YELLOW}Fix broken packages:${COLOR_NONE}"
fix_broken

finish_script "$0" "Done!" "$next_step_hint"
