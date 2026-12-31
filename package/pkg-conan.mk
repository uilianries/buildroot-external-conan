################################################################################
#
# Conan infrastructure
#
# The commands shared by conan-packages and by packages whose dependencies
# come from Conan, and the conan-dependencies infrastructure.
#
################################################################################

# The Conan cache is kept with the other downloads, so that packages are
# downloaded once and can be built again without network access.
CONAN_INFRA_HOME = $(DL_DIR)/conan

CONAN_INFRA_ENV = \
	PATH=$(BR_PATH) \
	PYTHONNOUSERSITE=1 \
	CONAN_HOME=$(CONAN_INFRA_HOME)

CONAN_INFRA_CONAN = $(CONAN_INFRA_ENV) $(HOST_DIR)/bin/conan

CONAN_INFRA_PROFILES = \
	-pr:h $(HOST_DIR)/share/conan/profiles/host \
	-pr:b $(HOST_DIR)/share/conan/profiles/build

CONAN_INFRA_SUPPORT = $(BR2_EXTERNAL_CONAN_PATH)/support

CONAN_INFRA_REMOTE_URL = \
	$(call qstrip,$(BR2_PACKAGE_HOST_CONAN_PROFILES_REMOTE_URL))

CONAN_INFRA_BUILD_TYPE = \
	$(call qstrip,$(BR2_PACKAGE_HOST_CONAN_PROFILES_BUILD_TYPE))

# Command that resolves the dependency graph, with the arguments of
# conan-infra-fetch
conan-infra-graph = $(CONAN_INFRA_CONAN) graph info $(1) \
	$(CONAN_INFRA_PROFILES) $(3) --build=missing \
	-c:a tools.build:download_source=True \
	--lockfile-out=$(2)/conan.lock --format=json

# Resolve the dependency graph and fetch recipes, sources and binaries.
# Sources are fetched for every package, for legal-info. The cache is
# tried first, so that nothing is asked to a remote once all is there.
#  $(1): conanfile or its directory
#  $(2): working directory
#  $(3): more options for Conan
define conan-infra-fetch
	mkdir -p $(2)
	$(if $(CONAN_INFRA_REMOTE_URL),\
		$(CONAN_INFRA_CONAN) remote add buildroot \
			"$(CONAN_INFRA_REMOTE_URL)" --index 0 --force)
	$(call conan-infra-graph,$(1),$(2),$(3)) --no-remote \
		> $(2)/graph.json 2> $(2)/cache.log || \
	$(call conan-infra-graph,$(1),$(2),$(3)) > $(2)/graph.json
	$(CONAN_INFRA_ENV) $(HOST_DIR)/bin/python3 \
		$(CONAN_INFRA_SUPPORT)/download_binaries.py \
		$(HOST_DIR)/bin/conan $(2)/graph.json
	$(CONAN_INFRA_ENV) $(HOST_DIR)/bin/python3 \
		$(CONAN_INFRA_SUPPORT)/build_tools.py \
		$(HOST_DIR)/bin/conan $(2) $(CONAN_INFRA_PROFILES)
endef

# Build the missing binaries and deploy, without network access
#  Same arguments as conan-infra-fetch
define conan-infra-install
	rm -rf $(2)/deploy
	$(CONAN_INFRA_CONAN) install $(1) $(CONAN_INFRA_PROFILES) $(3) \
		--build=missing \
		--no-remote \
		--lockfile=$(2)/conan.lock \
		--output-folder=$(2) \
		--deployer=$(CONAN_INFRA_SUPPORT)/buildroot_deploy.py \
		--deployer-folder=$(2)/deploy
endef

# Add the Conan packages to legal-info
#  $(1): working directory
define conan-infra-legal-info
	$(CONAN_INFRA_ENV) $(HOST_DIR)/bin/python3 \
		$(CONAN_INFRA_SUPPORT)/legal_info.py \
		--conan $(HOST_DIR)/bin/conan \
		--packages $(1)/deploy/packages.json \
		--licenses $(LICENSE_FILES_DIR_TARGET) \
		--sources $(REDIST_SOURCES_DIR_TARGET) \
		--manifest $(LEGAL_MANIFEST_CSV_TARGET)
endef

# PATH with the programs of the tool requirements, from the build
# environment of Conan. Cross builds look for them there, such as flatc.
#  $(1): working directory
conan-infra-path = $$(PATH=$(BR_PATH); \
	. "$$(find $(1) -name conanbuild.sh | head -n 1)" >/dev/null \
	&& echo "$$PATH")

# Value of a variable set by the script of the AutotoolsDeps generator
#  $(1): working directory
#  $(2): variable
conan-infra-autotools-var = $$(unset $(2); \
	. "$$(find $(1) -name conanautotoolsdeps.sh | head -n 1)" >/dev/null \
	&& echo "$$$(2)")

################################################################################
# conan-dependencies -- the dependencies of a package are installed by
# Conan, from the conanfile of its sources. Call it before the package
# infrastructure, such as cmake-package or autotools-package.
#
#  <PKG>_CONAN_GENERATORS: Conan generators. CMakeToolchain and
#                          AutotoolsDeps are also passed to the build.
#  <PKG>_CONAN_OPTS: more options for Conan, such as -o
#  <PKG>_CONAN_DIR: where Conan writes the files of the generators
################################################################################

define inner-conan-dependencies

$(2)_DEPENDENCIES += host-conan-profiles
$(2)_CONAN_DIR = $$($(2)_DIR)/conan

# Only the programs needed at run time go to the target, not those of the
# libraries that the package requires to build
$(2)_CONAN_ALL_OPTS = \
	-c user.buildroot_conan:direct_programs=False \
	$$($(2)_CONAN_OPTS)

# "conan graph info" has no generators
$(2)_CONAN_INSTALL_OPTS = \
	$$(addprefix -g ,$$($(2)_CONAN_GENERATORS)) \
	$$($(2)_CONAN_ALL_OPTS)

define $(2)_CONAN_INSTALL
	$$(call conan-infra-fetch,$$($$(PKG)_SRCDIR),$$($$(PKG)_CONAN_DIR),$$($$(PKG)_CONAN_ALL_OPTS))
	$$(call conan-infra-install,$$($$(PKG)_SRCDIR),$$($$(PKG)_CONAN_DIR),$$($$(PKG)_CONAN_INSTALL_OPTS))
endef
$(2)_PRE_CONFIGURE_HOOKS += $(2)_CONAN_INSTALL

# The programs of the tool requirements, for configure, build and install
$(2)_CONF_ENV += PATH="$$(call conan-infra-path,$$($(2)_CONAN_DIR))"
$(2)_MAKE_ENV += PATH="$$(call conan-infra-path,$$($(2)_CONAN_DIR))"

# Conan's CMake toolchain chains the one of Buildroot. The last
# CMAKE_TOOLCHAIN_FILE given to CMake wins. Its path depends on the
# layout of the conanfile.
ifneq ($$(filter CMakeToolchain,$$($(2)_CONAN_GENERATORS)),)
$(2)_CONF_OPTS += \
	-DCMAKE_TOOLCHAIN_FILE="$$($(2)_CONAN_DIR)/buildroot_toolchain.cmake" \
	-DCMAKE_BUILD_TYPE=$$(CONAN_INFRA_BUILD_TYPE)

define $(2)_CONAN_CMAKE
	toolchain=$$$$(find $$($$(PKG)_CONAN_DIR) -name conan_toolchain.cmake \
		| head -n 1); \
	test -n "$$$$toolchain" && \
	printf 'include("%s")\n' "$$$$toolchain" \
		> $$($$(PKG)_CONAN_DIR)/buildroot_toolchain.cmake
endef
$(2)_PRE_CONFIGURE_HOOKS += $(2)_CONAN_CMAKE
endif

# configure gets the flags on its command line, so Conan's are added there
ifneq ($$(filter AutotoolsDeps,$$($(2)_CONAN_GENERATORS)),)
$(2)_CONF_ENV += \
	CPPFLAGS="$$(TARGET_CPPFLAGS) $$(call conan-infra-autotools-var,$$($(2)_CONAN_DIR),CPPFLAGS)" \
	CFLAGS="$$(TARGET_CFLAGS) $$(call conan-infra-autotools-var,$$($(2)_CONAN_DIR),CFLAGS)" \
	CXXFLAGS="$$(TARGET_CXXFLAGS) $$(call conan-infra-autotools-var,$$($(2)_CONAN_DIR),CXXFLAGS)" \
	LDFLAGS="$$(TARGET_LDFLAGS) $$(call conan-infra-autotools-var,$$($(2)_CONAN_DIR),LDFLAGS)" \
	LIBS="$$(call conan-infra-autotools-var,$$($(2)_CONAN_DIR),LIBS)"

define $(2)_CONAN_AUTOTOOLS
	test -n "$$$$(find $$($$(PKG)_CONAN_DIR) -name conanautotoolsdeps.sh)"
endef
$(2)_PRE_CONFIGURE_HOOKS += $(2)_CONAN_AUTOTOOLS
endif

# The shared libraries the package needs at run time
define $(2)_CONAN_INSTALL_TARGET
	cp -a $$($$(PKG)_CONAN_DIR)/deploy/target/. $$(TARGET_DIR)/
endef
$(2)_POST_INSTALL_TARGET_HOOKS += $(2)_CONAN_INSTALL_TARGET

define $(2)_CONAN_LEGAL_INFO
	$$(call conan-infra-legal-info,$$($$(PKG)_CONAN_DIR))
endef
$(2)_POST_LEGAL_INFO_HOOKS += $(2)_CONAN_LEGAL_INFO

# "make source" also fetches the Conan dependencies, which needs the
# sources of the package for their conanfile
$(1)-conan-source: $(1)-patch host-conan-profiles
	$$(call conan-infra-fetch,$$($(2)_SRCDIR),$$($(2)_CONAN_DIR),$$($(2)_CONAN_ALL_OPTS))

$(1)-all-source: $(1)-conan-source

# The license files are in the Conan packages, which exist once built
$(1)-legal-info: $(1)-build

endef

conan-dependencies = $(call inner-conan-dependencies,$(pkgname),$(call UPPERCASE,$(pkgname)))
