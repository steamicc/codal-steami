.ONESHELL:
.DEFAULT_GOAL := build

# Réportoire de départ du build
ROOT_DIR := $(shell dirname $(realpath $(firstword $(MAKEFILE_LIST))))

# Definitions des groupes de dépôts
# BOARD_TARGET est la cible de la carte : elle fournit le modèle, l'application par défaut (Blink)
# et le dossier scripts/ (OpenOCD, SVD). codal-steami-samples est une cible qui s'appuie sur elle
# et qui contient les exemples.
BOARD_TARGET := codal-stm32-STEAM32_WB55RG
CODAL_TARGETS := $(BOARD_TARGET) codal-steami-samples
CODAL_LIBRARIES := codal-core codal-stm32 codal-jacdac
CODAL := codal
DEFAULT_CODAL_TARGET := $(BOARD_TARGET)

# Exemple à construire avec la cible codal-steami-samples
# (ex. make build_codal-steami-samples SAMPLE=LEDS_BOUTONS_SAMPLE).
# Vide : l'exemple par défaut de la cible.
SAMPLE ?=

# Références aux dépôts pour clonage et mise à jour
REPOS := $(CODAL) $(CODAL_LIBRARIES) $(CODAL_TARGETS)

# Les couches communes de CODAL sont dans l'organisation letssteam, ce qui est propre à la STeaMi
# est dans steamicc.
LETSSTEAM_URL := https://github.com/letssteam
STEAMICC_URL := https://github.com/steamicc
STEAMICC_REPOS := codal-stm32-STEAM32_WB55RG codal-steami-samples

# Macro pour obtenir l'adresse d'un dépôt à partir de son nom
define _get_repo_url
$(if $(filter $(STEAMICC_REPOS),$1),$(STEAMICC_URL),$(LETSSTEAM_URL))/$1
endef

# Macros utilitaires pour la gestion des fichiers et répertoires
define _remove_file_if_exist
	if [ -f $1 ] ; then
		echo "Remove $1"
		rm -f $1
	fi

endef

define _remove_directory_if_exist
	if [ -d $1 ] ; then
		echo "Remove directory $1"
		rm -Rf $1
	fi

endef

define _copy_directory_if_not_exist
	if [ -d $1 ] ; then
		if [ ! -d $2/$$(basename $1) ] ; then
			echo "Copy directory $1 in $2"
			cp -r $1 $2
		fi
	fi

endef


# Macro pour obtenir le chemin d'une target à partir de son nom
define _get_repo_path
$(if $(filter /%,$1),$1,$(if $(filter codal,$1),codal,$(if $(filter $(CODAL_TARGETS) $(CODAL_LIBRARIES),$1),codal/libraries/$1,$1)))
endef

# Macro pour récupérer le nom de la target actuellement configurée dans le fichier codal.json s'il existe
define _get_current_codal_target
$(shell TARGET=$$(jq -r .target.name $(value CODAL)/codal.json 2>/dev/null);  if [ -z $$TARGET ]; then echo $(value DEFAULT_CODAL_TARGET); else echo $$TARGET; fi )
endef

# Macro pour récupérer l'exemple actuellement configuré dans le fichier codal.json s'il existe
define _get_current_sample
$(shell jq -r '(.config // {}) | keys | .[0] // empty' $(value CODAL)/codal.json 2>/dev/null)
endef

# Macro pour la création du fichier codal.json d'une cible Codal spécifique
define _configure_current_codal_target
	echo "Configuring $1 as current target"

	# Création du fichier de configuration codal.json

	REPO_NAME="$(strip $1)"
	REPO_PATH="codal/libraries/$$REPO_NAME"
	REPO_URL="$(call _get_repo_url,$(strip $1))"

	# Les scripts d'OpenOCD et le fichier SVD viennent toujours de la cible de la carte
	$(call _copy_directory_if_not_exist,codal/libraries/$(BOARD_TARGET)/scripts,$(CODAL))

	CONFIG=""
	if [ -n "$(strip $(EFFECTIVE_SAMPLE))" ]; then
		CONFIG=", \"config\": { \"$(strip $(EFFECTIVE_SAMPLE))\": 1 }"
	fi

	echo \
	"{
	\"target\": {
		\"name\": \"$$REPO_NAME\",
		\"url\": \"$$REPO_URL\",
		\"branch\": \"main\",
		\"type\": \"git\",
		\"dev\": true
	}$$CONFIG
	}" > codal/codal.json

endef

# Macro pour configurer la target par défaut si le fichier codal.json n'existe pas

define _configure_default_codal_target
	if [ ! -f $1 ]; then
		echo "Configuring the default target: $(DEFAULT_CODAL_TARGET)"
		$(call _configure_current_codal_target,$(DEFAULT_CODAL_TARGET))
	fi

endef

# Macro pour la construction d'une cible Codal spécifique
define _build_codal_target
	# Nettoyage des anciens fichiers de configuration et exemples
	$(call _remove_directory_if_exist,codal/samples)
	$(call _remove_directory_if_exist,codal/source)
	$(call _remove_directory_if_exist,codal/scripts)

	# Garder l'ancienne configuration pour la comparer à la nouvelle
	if [ -f codal/codal.json ] ; then
		cp codal/codal.json codal/codal.json.previous
	fi
	$(call _remove_file_if_exist,codal/codal.json)

	# Création du fichier de configuration codal.json
	$(call _configure_current_codal_target,$1)

	# Un changement de cible ou d'exemple ne recompile pas les bibliothèques déjà construites :
	# sans ce nettoyage, des objets de la construction précédente restent à l'édition de liens.
	if [ -f codal/codal.json.previous ] && ! cmp -s codal/codal.json codal/codal.json.previous ; then
		echo "Target or sample changed"
		$(call _remove_directory_if_exist,codal/build)
	fi
	$(call _remove_file_if_exist,codal/codal.json.previous)

	# Lancer la construction
	$(call _build_current_codal_target)

endef

define _build_current_codal_target
	if [ -f $(CODAL)/codal.json ]; then
		echo "Building $(call _get_current_codal_target)"
		cd $(CODAL)
		./build.py -d
	else
		echo "$(CODAL)/codal.json does not exist ! Impossible to build"
		exit 1
	fi

endef

# Génère le fichier codal.json uniquement s'il n'existe pas déjà
$(CODAL)/codal.json:
	@$(call _configure_default_codal_target,$@)

# Cible de build de la cible actuelle (si aucune n'est définie c'est la cible par défaut qui sera construite)
.PHONY: build
build: EFFECTIVE_SAMPLE = $(or $(SAMPLE),$(call _get_current_sample))
build: $(foreach repo,$(REPOS),$(call _get_repo_path,$(repo))) $(CODAL)/codal.json
	@$(call _build_codal_target,$(call _get_current_codal_target))

# Création des cibles de build pour chaque target de Codal
define _build_codal_target_template
.PHONY: build_$1
build_$1: EFFECTIVE_SAMPLE = $$(SAMPLE)
build_$1: $(foreach repo,$(REPOS),$(call _get_repo_path,$(repo)))
	@$$(call _build_codal_target,$$(strip $$(subst build_,,$$@)))

endef

$(foreach target,$(CODAL_TARGETS),$(eval $(call _build_codal_target_template,$(target))))

# Build toutes les cibles
.PHONY:build_all
build_all: |$(foreach target,$(CODAL_TARGETS),build_$(target))

# Macro pour préparer une nouvelle version d'une cible : une branche, avec target-locked.json à jour.
# « build.py -l » de CODAL pousse directement sur main, ce que les dépôts refusent : ici, rien n'est
# commité ni poussé, la version passe par une pull request.
define _prepare_codal_target_version
	set -e
	REPO_DIR=$(call _get_repo_path,$1)
	VERSION="$(strip $(VERSION))"
	BRANCH="chore/snapshot-$$(echo "$$VERSION" | tr . -)"

	if ! echo "$$VERSION" | grep -qxE 'v[0-9]+\.[0-9]+\.[0-9]+'; then
		echo "Give the new version, for example: make tag_$1 VERSION=v1.2.0"
		exit 1
	fi

	$(call _check_git_repository_is_clean,$1)

	cd $$REPO_DIR
	git fetch --tags origin main

	LAST=$$(git tag --list 'v*' | sort -V | tail -n 1)
	if [ "$$(printf '%s\n' "$$LAST" "$$VERSION" | sort -V | tail -n 1)" != "$$VERSION" ] || [ "$$LAST" = "$$VERSION" ]; then
		echo "$$VERSION must be higher than the last version, $$LAST"
		exit 1
	fi

	PREVIOUS=$$(git symbolic-ref --quiet --short HEAD || git rev-parse HEAD)
	git switch --no-track -c "$$BRANCH" origin/main
	if ! python3 scripts/snapshot.py "$$VERSION"; then
		git restore target-locked.json
		git switch "$$PREVIOUS" 2>/dev/null || git switch --detach "$$PREVIOUS"
		git branch -D "$$BRANCH"
		exit 1
	fi

	echo ""
	echo "$$VERSION is ready in $$REPO_DIR, on the branch $$BRANCH. Nothing is committed nor pushed."
	echo "The libraries are those of the server, not your local copies. Then:"
	echo "  1. check target-locked.json, commit it, push the branch and open a pull request;"
	echo "  2. once it is merged, put the tag $$VERSION on the merged commit and push the tag."

endef

# Préparation d'une version de chaque cible (ex. make tag_codal-stm32-STEAM32_WB55RG VERSION=v1.2.0).
# Pas de tag_all : chaque cible a son propre numéro de version.
define _tag_codal_target_template
.PHONY: tag_$1
tag_$1: $(call _get_repo_path,$1)
	@$$(call _prepare_codal_target_version,$1)

endef

$(foreach target,$(CODAL_TARGETS),$(eval $(call _tag_codal_target_template,$(target))))

# Pull des dépôts pour les mettre à jour
define _pull_repo
	REPO_DIR=$(call _get_repo_path,$1)
	cd $$REPO_DIR
	git pull --ff-only origin main
	cd $(ROOT_DIR)

endef

# Macro de définition des cibles de pull pour chaque dépôt
define _pull_codal_repo_template
.PHONY: pull_$1
pull_$1:$(call _get_repo_path,$1)
	@$$(call _pull_repo,$1)

endef

$(foreach repo,$(REPOS),$(eval $(call _pull_codal_repo_template,$(repo))))

.PHONY:pull_all
pull_all: |$(foreach repo,$(REPOS),pull_$(repo))

# Clonage des dépôts
define _clone_repo
	REPO_DIR=$(call _get_repo_path,$1)
	if [ -d "$$REPO_DIR" ]; then
		echo "Repository $1 already cloned in $$REPO_DIR"
	else
		echo "Cloning repository $1..."
		git clone -j8 $(call _get_repo_url,$1).git $$REPO_DIR
	fi

endef

# Cibles de clonage pour chaque dépôt
define _clone_codal_repo_template
.PHONY: clone_$1
clone_$1:$(call _get_repo_path,$1)

$(call _get_repo_path,$1):
	@$$(call _clone_repo,$1)

endef

$(foreach repo,$(REPOS),$(eval $(call _clone_codal_repo_template,$(repo))))

.PHONY:clone_all
clone_all: $(foreach repo,$(REPOS),clone_$(repo))

# Nettoyage des builds et fichiers temporaires
define _clean
	$(call _remove_directory_if_exist,codal/build)
	$(call _remove_directory_if_exist,codal/samples)
	$(call _remove_directory_if_exist,codal/source)
	$(call _remove_directory_if_exist,codal/scripts)

endef

.PHONY: clean
clean:
	@$(call _clean)

# Vérification de l'état des dépôts pour garantir qu'il n'y a pas de modifications non commitées
define _check_git_repository_is_clean
	REPO_DIR=$(call _get_repo_path,$1)

	if [ -d $$REPO_DIR ] ; then
		echo "Entering $$REPO_DIR"
		cd $$REPO_DIR

		git update-index -q --ignore-submodules --refresh

		if ! git diff-files --quiet --ignore-submodules; then
			echo "There are uncommitted changes in the repository $$REPO_DIR"
			exit 1
		fi

		if ! git diff-index --cached --quiet --ignore-submodules HEAD --; then
			echo "There are uncommitted changes in the repository $$REPO_DIR"
			exit 1
		fi

		cd $(ROOT_DIR)
	else
		echo "check-git-clean: $$REPO_DIR is not a directory."
	fi

endef

# Vérifie qu'un dépôt ne contient rien qui n'existe que sur cette machine : fichiers non suivis (hors
# .gitignore), commits absents du serveur (branches et HEAD détachée) et stashs.
# Les dépôts clonés dans codal/libraries sont des dossiers non suivis du dépôt codal : ils sont
# vérifiés à part.
define _check_git_repository_has_no_local_work
	REPO_DIR=$(call _get_repo_path,$1)

	if [ -d $$REPO_DIR ] ; then
		cd $$REPO_DIR

		FOUND=$$(git ls-files --others --exclude-standard | grep -vxE 'libraries/[^/]+/')
		if [ -n "$$FOUND" ]; then
			echo "There are untracked files in the repository $$REPO_DIR:"
			echo "$$FOUND"
			exit 1
		fi

		if ! FOUND=$$(git log --oneline --decorate HEAD --branches --not --remotes); then
			echo "Cannot read the commits of the repository $$REPO_DIR"
			exit 1
		fi
		if [ -n "$$FOUND" ]; then
			echo "There are unpushed commits in the repository $$REPO_DIR:"
			echo "$$FOUND"
			exit 1
		fi

		FOUND=$$(git stash list)
		if [ -n "$$FOUND" ]; then
			echo "There are stashes in the repository $$REPO_DIR:"
			echo "$$FOUND"
			exit 1
		fi

		cd $(ROOT_DIR)
	fi

endef

# Dépôts que CMake a clonés pendant une construction, sans passer par ce Makefile
# (arduino-steami-lib, à la version qu'épinglent les exemples)
KNOWN_PATHS := $(foreach repo,$(REPOS),$(call _get_repo_path,$(repo)))
OTHER_REPOS = $(filter-out $(KNOWN_PATHS),$(patsubst %/.git,%,$(wildcard codal/libraries/*/.git)))

# Macro pour vérifier tous les dépôts
define _check_git_repositories_are_clean
	$(foreach repo,$(REPOS) $(OTHER_REPOS),$(call _check_git_repository_is_clean,$(repo))$(call _check_git_repository_has_no_local_work,$(repo)))

endef

.PHONY:check-git-clean
check-git-clean:
	@$(call _check_git_repositories_are_clean)

# Nettoyage complet avec vérification préalable de l'état des dépôts
.PHONY: deepclean
deepclean:check-git-clean
	@$(call _remove_directory_if_exist,codal)

.PHONY: flash
flash:flash_pyocd

.PHONY: flash_openocd
flash_openocd:build
	cd $(CODAL)
	openocd -s /usr/share/openocd/scripts/ -s ./scripts/ -f openocd.cfg -c 'program build/STM32 verify reset exit'

.PHONY: flash_pyocd
flash_pyocd:build
	cd $(CODAL)
	pyocd flash build/STM32 --format elf

.PHONY : all
all : clean setup build

# Setup général incluant le clonage
.PHONY : setup
setup : clone_all

# Installation des hooks git (husky, commitlint). Demande Node.js sur la machine où l'on commite :
# l'image de la chaîne d'outils n'en contient pas.
.PHONY: prepare
prepare:
	npm ci

# Affiche toutes les cibles disponibles dans le Makefile
.PHONY: list
list:
	@LC_ALL=C $(MAKE) -pRrq -f $(firstword $(MAKEFILE_LIST)) : 2>/dev/null | awk -v RS= -F: '/(^|\n)# Files(\n|$$)/,/(^|\n)# Finished Make data base/ {if ($$1 !~ "^[#.]") {print $$1}}' | sort | grep -E -v -e '^[^[:alnum:]]' -e '^$@$$'

