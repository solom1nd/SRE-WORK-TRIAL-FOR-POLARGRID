SHELL := /bin/bash

LOCATIONS := vancouver toronto london frankfurt singapore

setup:
	mkdir -p configs/state
	for loc in $(LOCATIONS); do \
		test -f configs/state/$$loc.current || printf "v1.0.0\n" > configs/state/$$loc.current; \
		test -f configs/state/$$loc.previous || printf "v1.0.0\n" > configs/state/$$loc.previous; \
	done
	docker compose build

deploy-all:
	test -n "$(VERSION)"
	for loc in $(LOCATIONS); do \
		LOCATION=$$loc VERSION=$(VERSION) bash scripts/deploy_location.sh; \
	done

deploy:
	test -n "$(LOCATION)"
	test -n "$(VERSION)"
	LOCATION=$(LOCATION) VERSION=$(VERSION) bash scripts/deploy_location.sh

status:
	bash scripts/status.sh

rollback:
	test -n "$(LOCATION)"
	LOCATION=$(LOCATION) bash scripts/rollback_location.sh

fail:
	test -n "$(LOCATION)"
	LOCATION=$(LOCATION) bash scripts/fail_location.sh

recover:
	test -n "$(LOCATION)"
	LOCATION=$(LOCATION) bash scripts/recover_location.sh

teardown:
	docker compose down -v --remove-orphans