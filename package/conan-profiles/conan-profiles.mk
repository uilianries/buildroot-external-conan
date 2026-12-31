################################################################################
#
# conan-profiles
#
################################################################################

# The profiles come from the configuration, so the toolchain is not needed
# and downloading Conan packages does not build it
HOST_CONAN_PROFILES_DEPENDENCIES = host-python-conan

# Not named <PKG>_DIR, which Buildroot sets to the build directory
HOST_CONAN_PROFILES_INSTALL_DIR = $(HOST_DIR)/share/conan/profiles

# Conan 'arch' for each BR2_ARCH. 32-bit ARM is handled apart, as it
# depends on the architecture level and the float ABI. Big-endian ARM
# and the architectures without a Conan equivalent are not listed: set
# BR2_PACKAGE_HOST_CONAN_PROFILES_ARCH for them.
HOST_CONAN_PROFILES_ARCH_MAP = \
	aarch64:armv8 \
	i486:x86 i586:x86 i686:x86 \
	x86_64:x86_64 \
	loongarch64:loongarch64 \
	mips:mips mipsel:mips \
	mips64:mips64 mips64el:mips64 \
	powerpc:ppc32 powerpc64:ppc64 powerpc64le:ppc64le \
	riscv32:riscv32 riscv64:riscv64 \
	s390x:s390x \
	sparc:sparc sparc64:sparcv9

HOST_CONAN_PROFILES_BR_ARCH = $(call qstrip,$(BR2_ARCH))

ifneq ($(call qstrip,$(BR2_PACKAGE_HOST_CONAN_PROFILES_ARCH)),)
HOST_CONAN_PROFILES_ARCH = $(call qstrip,$(BR2_PACKAGE_HOST_CONAN_PROFILES_ARCH))
else ifeq ($(BR2_arm),y)
ifneq ($(BR2_ARM_CPU_ARMV7A)$(BR2_ARM_CPU_ARMV7M)$(BR2_ARM_CPU_ARMV8A)$(BR2_ARM_CPU_ARMV9A),)
HOST_CONAN_PROFILES_ARCH = $(if $(BR2_ARM_EABIHF),armv7hf,armv7)
else ifeq ($(BR2_ARM_CPU_ARMV6),y)
HOST_CONAN_PROFILES_ARCH = armv6
else ifeq ($(BR2_ARM_CPU_ARMV5),y)
HOST_CONAN_PROFILES_ARCH = $(if $(BR2_ARM_EABIHF),armv5hf,armv5el)
else ifeq ($(BR2_ARM_CPU_ARMV4),y)
HOST_CONAN_PROFILES_ARCH = armv4
endif
else
HOST_CONAN_PROFILES_ARCH = \
	$(patsubst $(HOST_CONAN_PROFILES_BR_ARCH):%,%,\
		$(filter $(HOST_CONAN_PROFILES_BR_ARCH):%,$(HOST_CONAN_PROFILES_ARCH_MAP)))
endif

# GCC major version, for the internal and the external toolchains
HOST_CONAN_PROFILES_GCC_VERSION = $(call qstrip,$(BR2_TOOLCHAIN_GCC_AT_LEAST))

# Paths relative to the host directory, which the profile computes from
# its own location when Conan loads it
HOST_CONAN_PROFILES_CC = $(patsubst $(HOST_DIR)/%,%,$(TARGET_CC))
HOST_CONAN_PROFILES_CXX = $(patsubst $(HOST_DIR)/%,%,$(TARGET_CXX))

ifeq ($(BR2_INSTALL_LIBSTDCPP),y)
HOST_CONAN_PROFILES_COMPILER_EXECUTABLES = {"c": "{{ host_dir }}/$(HOST_CONAN_PROFILES_CC)", "cpp": "{{ host_dir }}/$(HOST_CONAN_PROFILES_CXX)"}
else
HOST_CONAN_PROFILES_COMPILER_EXECUTABLES = {"c": "{{ host_dir }}/$(HOST_CONAN_PROFILES_CC)"}
# No C++ compiler: drop the C++ settings and variables
HOST_CONAN_PROFILES_SED_NO_CXX = \
	-e '/^compiler\.libcxx=/d' \
	-e '/^compiler\.cppstd=/d' \
	-e '/^CXX=/d'
endif

define HOST_CONAN_PROFILES_INSTALL_CMDS
	@if [ -z "$(HOST_CONAN_PROFILES_ARCH)" ]; then \
		echo "conan-profiles: no Conan arch for BR2_ARCH '$(HOST_CONAN_PROFILES_BR_ARCH)'." \
			"Set BR2_PACKAGE_HOST_CONAN_PROFILES_ARCH." >&2; \
		exit 1; \
	fi
	@if [ -z "$(HOST_CONAN_PROFILES_GCC_VERSION)" ]; then \
		echo "conan-profiles: cannot derive the GCC major version" \
			"from BR2_TOOLCHAIN_GCC_AT_LEAST." >&2; \
		exit 1; \
	fi
	mkdir -p $(HOST_CONAN_PROFILES_INSTALL_DIR)
	sed \
		-e 's#@@GNU_TARGET_NAME@@#$(GNU_TARGET_NAME)#g' \
		-e 's#@@ARCH@@#$(HOST_CONAN_PROFILES_ARCH)#' \
		-e 's#@@GCC_VERSION@@#$(HOST_CONAN_PROFILES_GCC_VERSION)#' \
		-e 's#@@CPPSTD@@#$(call qstrip,$(BR2_PACKAGE_HOST_CONAN_PROFILES_CPPSTD))#' \
		-e 's#@@BUILD_TYPE@@#$(call qstrip,$(BR2_PACKAGE_HOST_CONAN_PROFILES_BUILD_TYPE))#' \
		-e 's#@@STAGING_SUBDIR@@#$(STAGING_SUBDIR)#' \
		-e 's#@@COMPILER_EXECUTABLES@@#$(HOST_CONAN_PROFILES_COMPILER_EXECUTABLES)#' \
		-e 's#@@TARGET_CC@@#$(HOST_CONAN_PROFILES_CC)#' \
		-e 's#@@TARGET_CXX@@#$(HOST_CONAN_PROFILES_CXX)#' \
		$(HOST_CONAN_PROFILES_SED_NO_CXX) \
		$(HOST_CONAN_PROFILES_PKGDIR)/host.in \
		> $(HOST_CONAN_PROFILES_INSTALL_DIR)/host
	$(INSTALL) -m 0644 $(HOST_CONAN_PROFILES_PKGDIR)/build \
		$(HOST_CONAN_PROFILES_INSTALL_DIR)/build
endef

$(eval $(host-generic-package))
