################################################################################
#
# conan-packages
#
################################################################################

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
CONAN_PACKAGES_CONAN_DIR = $(CONAN_PACKAGES_DIR)/conan
CONAN_PACKAGES_GRAPH_OPTS = \
	$(if $(CONAN_PACKAGES_LOCKFILE),--lockfile=$(CONAN_PACKAGES_LOCKFILE))

define CONAN_PACKAGES_DOWNLOAD_PACKAGES
	@if [ -z "$(CONAN_PACKAGES_CONANFILE)" ]; then \
		echo "conan-packages: set" \
			"BR2_PACKAGE_CONAN_PACKAGES_CONANFILE." >&2; \
		exit 1; \
	fi
	$(call conan-infra-fetch,$(CONAN_PACKAGES_CONANFILE),$(CONAN_PACKAGES_CONAN_DIR),$(CONAN_PACKAGES_GRAPH_OPTS))
endef
CONAN_PACKAGES_POST_DOWNLOAD_HOOKS += CONAN_PACKAGES_DOWNLOAD_PACKAGES

define CONAN_PACKAGES_BUILD_CMDS
	$(call conan-infra-install,$(CONAN_PACKAGES_CONANFILE),$(CONAN_PACKAGES_CONAN_DIR))
endef

define CONAN_PACKAGES_INSTALL_STAGING_CMDS
	cp -a $(CONAN_PACKAGES_CONAN_DIR)/deploy/staging/. $(STAGING_DIR)/
endef

define CONAN_PACKAGES_INSTALL_TARGET_CMDS
	cp -a $(CONAN_PACKAGES_CONAN_DIR)/deploy/target/. $(TARGET_DIR)/
endef

# Buildroot skips its own legal-info collection for packages without a
# source, so it is done in a hook
define CONAN_PACKAGES_COLLECT_LEGAL_INFO
	$(call conan-infra-legal-info,$(CONAN_PACKAGES_CONAN_DIR))
endef
CONAN_PACKAGES_POST_LEGAL_INFO_HOOKS += CONAN_PACKAGES_COLLECT_LEGAL_INFO

$(eval $(generic-package))

# The license files are in the Conan packages, which exist once built
conan-packages-legal-info: conan-packages-build
