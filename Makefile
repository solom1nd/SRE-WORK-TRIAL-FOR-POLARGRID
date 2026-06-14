SHELL := /bin/bash

LOCATIONS := vancouver toronto london frankfurt singapore

setup:
	mkdir -p configs/state
	for loc in $(LOCATIONS); do test -f configs/state/$$loc.current || printf "v1.0.0\n" > configs/state/$$loc.current; \