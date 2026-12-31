################################################################################
#
# conan-packages
#
################################################################################

# The Conan cache is kept with the other downloads, so that packages are
# downloaded once and the build works offline.
CONAN_PACKAGES_CONAN_HOME = $(DL_DIR)/conan

CONAN_PACKAGES_INSTALL_STAGING = YES
CONAN_PACKAGES_DOWNLOAD_DEPENDENCIES = host-conan-profiles
CONAN_PACKAGES_DEPENDENCIES = \
	toolchain \
	host-conan-profiles \
	$(BR2_CMAKE_HOST_DEPENDENCY)

CONAN_PACKAGES_CONANFILE = \
	$(call qstrip,$(BR2_PACKAGE_CONAN_PACKAGES_CONANFILE))
CONAN_PACKAGES_LOCKFILE = \
	$(call qstrip,$(BR2_PACKAGE_CONAN_PACKAGES_LOCKFILE))
CONAN_PACKAGES_REMOTE_URL = \
	$(call qstrip,$(BR2_PACKAGE_CONAN_PACKAGES_REMOTE_URL))

CONAN_PACKAGES_ENV = \
	PATH=$(BR_PATH) \
	PYTHONNOUSERSITE=1 \
	CONAN_HOME=$(CONAN_PACKAGES_CONAN_HOME)

CONAN_PACKAGES_CONAN = $(CONAN_PACKAGES_ENV) $(HOST_DIR)/bin/conan

CONAN_PACKAGES_PROFILES = \
	-pr:h $(HOST_DIR)/share/conan/profiles/host \
	-pr:b $(HOST_DIR)/share/conan/profiles/build

# Resolve the dependency graph and fetch recipes, sources and binaries.
# Sources are fetched for every package, for legal-info.
define CONAN_PACKAGES_DOWNLOAD_PACKAGES
	@if [ -z "$(CONAN_PACKAGES_CONANFILE)" ]; then \
		echo "conan-packages: set" \
			"BR2_PACKAGE_CONAN_PACKAGES_CONANFILE." >&2; \
		exit 1; \
	fi
	mkdir -p $(CONAN_PACKAGES_DIR)
	$(if $(CONAN_PACKAGES_REMOTE_URL),\
		$(CONAN_PACKAGES_CONAN) remote add buildroot \
			"$(CONAN_PACKAGES_REMOTE_URL)" --index 0 --force)
	$(CONAN_PACKAGES_CONAN) graph info $(CONAN_PACKAGES_CONANFILE) \
		$(CONAN_PACKAGES_PROFILES) \
		--build=missing \
		-c:a tools.build:download_source=True \
		$(if $(CONAN_PACKAGES_LOCKFILE),\
			--lockfile=$(CONAN_PACKAGES_LOCKFILE)) \
		--lockfile-out=$(CONAN_PACKAGES_DIR)/conan.lock \
		--format=json > $(CONAN_PACKAGES_DIR)/graph.json
	$(CONAN_PACKAGES_ENV) $(HOST_DIR)/bin/python3 \
		$(CONAN_PACKAGES_PKGDIR)/download_binaries.py \
		$(HOST_DIR)/bin/conan $(CONAN_PACKAGES_DIR)/graph.json
endef
CONAN_PACKAGES_POST_DOWNLOAD_HOOKS += CONAN_PACKAGES_DOWNLOAD_PACKAGES

# Build the missing binaries and deploy, without network access
define CONAN_PACKAGES_BUILD_CMDS
	rm -rf $(@D)/deploy
	$(CONAN_PACKAGES_CONAN) install $(CONAN_PACKAGES_CONANFILE) \
		$(CONAN_PACKAGES_PROFILES) \
		--build=missing \
		--no-remote \
		--lockfile=$(@D)/conan.lock \
		--output-folder=$(@D)/conan \
		--deployer=$(CONAN_PACKAGES_PKGDIR)/buildroot_deploy.py \
		--deployer-folder=$(@D)/deploy
endef

define CONAN_PACKAGES_INSTALL_STAGING_CMDS
	cp -a $(@D)/deploy/staging/. $(STAGING_DIR)/
endef

define CONAN_PACKAGES_INSTALL_TARGET_CMDS
	cp -a $(@D)/deploy/target/. $(TARGET_DIR)/
endef

# The licenses and sources of the Conan packages. Buildroot skips its own
# collection for packages without a source, so it is done in a hook.
define CONAN_PACKAGES_COLLECT_LEGAL_INFO
	$(CONAN_PACKAGES_ENV) $(HOST_DIR)/bin/python3 \
		$(CONAN_PACKAGES_PKGDIR)/legal_info.py \
		--conan $(HOST_DIR)/bin/conan \
		--packages $(CONAN_PACKAGES_DIR)/deploy/packages.json \
		--licenses $(LICENSE_FILES_DIR_TARGET) \
		--sources $(REDIST_SOURCES_DIR_TARGET) \
		--manifest $(LEGAL_MANIFEST_CSV_TARGET)
endef
CONAN_PACKAGES_POST_LEGAL_INFO_HOOKS += CONAN_PACKAGES_COLLECT_LEGAL_INFO

$(eval $(generic-package))

# The license files are in the Conan packages, which exist once built
conan-packages-legal-info: conan-packages-build
