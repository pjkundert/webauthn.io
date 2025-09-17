# Minimal Makefile for WebAuthn.io project with Nix and Python venv support
#

SHELL			:= /bin/bash

# Python detection - prioritize python3, fallback to python
export PYTHON		?= $(shell python3 --version >/dev/null 2>&1 && echo python3 || echo python )

# Project-specific variables
PROJECT_NAME		= webauthn-io
VENV			= $(CURDIR)/.venv

# Force export of variables that might be set from command line
export VENV_OPTS	?=
export NIX_OPTS		?=

# Docker and testing commands
export DOCKER_COMPOSE	?= docker compose
export TEST_MODULE	?= homepage.tests

.PHONY: help dev prod test update-prod clean venv install-deps nix-venv Makefile FORCE

help:
	@echo "WebAuthn.io Development Makefile"
	@echo ""
	@echo "Available targets:"
	@echo "  dev              Start development environment"
	@echo "  prod             Start production environment"
	@echo "  test             Run Django tests"
	@echo "  update-prod      Update production Django service"
	@echo "  clean            Clean up containers and volumes"
	@echo "  collectstatic    Collect static files"
	@echo ""
	@echo "Python Virtual Environment:"
	@echo "  venv             Create and activate Python virtual environment"
	@echo "  install-deps     Install Python dependencies via pipenv"
	@echo ""
	@echo "Nix Integration:"
	@echo "  nix-venv         Create pipenv venv within Nix shell environment"
	@echo "  nix-dev          Run dev target in Nix environment"
	@echo "  nix-test         Run tests in Nix environment"
	@echo ""
	@echo "Variables:"
	@echo "  PYTHON=$(PYTHON)"
	@echo "  VENV=$(VENV)"

# Development targets
dev:
	./start-dev.sh

prod:
	./start-prod.sh

test:
	./run-tests.sh

update-prod:
	./update-prod-django.sh

collectstatic:
	$(DOCKER_COMPOSE) run django ./manage.py collectstatic --no-input

clean:
	$(DOCKER_COMPOSE) down --remove-orphans
	$(DOCKER_COMPOSE) rm -f
	docker volume prune -f

# Python virtual environment targets
install-deps:		FORCE
	@export PIPENV_VENV_IN_PROJECT=1 && pipenv install --dev

install-deps-prod:	FORCE
	@export PIPENV_VENV_IN_PROJECT=1 && pipenv install

#
# Nix and VirtualEnv build, install and activate
#
#     Create, start and run commands in "interactive" shell with a python venv's activate init-file.
# Doesn't allow recursive creation of a venv with a venv-supplied python.  Alters the bin/activate
# to include the user's .bashrc (eg. Git prompts, aliases, ...).  Use to run Makefile targets in a
# proper context, for example to obtain a Nix environment containing the proper Python version,
# create a python venv with the current Python environment.
#
#     make nix-venv
#
nix-%:
	@if [ -r flake.nix ]; then \
	    echo "*** Using flake.nix for Nix environment"; \
	    nix develop $(NIX_OPTS) --command make $*; \
        elif [ -r shell.nix ]; then \
	    echo "*** Using shell.nix for Nix environment"; \
	    nix-shell $(NIX_OPTS) --run "make $*"; \
	else \
	    echo "*** No Nix configuration found (flake.nix or shell.nix)"; \
	    echo "*** Running target directly: make $*"; \
	    make $*; \
	fi

venv-%:			$(VENV)
	@echo; echo "*** Running in pipenv VirtualEnv: make $*"
	@pipenv run make $*

venv:			$(VENV)
	@echo; echo "*** Activating pipenv VirtualEnv for Interactive $(SHELL)"
	@pipenv shell

$(VENV):
	@echo; echo "*** Creating pipenv VirtualEnv at $@..."
	@export PIPENV_VENV_IN_PROJECT=1 && pipenv install --dev

# Utility targets
print-%:
	@echo $* = $($*)
	@echo $*\'s origin is $(origin $*)

FORCE:

# Docker convenience targets
django-shell:
	$(DOCKER_COMPOSE) run django ./manage.py shell

django-migrate:
	$(DOCKER_COMPOSE) run django ./manage.py migrate

django-makemigrations:
	$(DOCKER_COMPOSE) run django ./manage.py makemigrations

django-createsuperuser:
	$(DOCKER_COMPOSE) run django ./manage.py createsuperuser

# Development workflow shortcuts
setup: install-deps
	@echo "*** Development environment setup complete"
	@echo "*** Run 'make dev' to start the development server"
	@echo "*** Or run 'make venv' to enter the pipenv shell"

nix-setup: nix-venv
	@echo "*** Nix-based development environment setup complete"
	@echo "*** Run 'make nix-dev' to start the development server in Nix environment"