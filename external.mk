include $(BR2_EXTERNAL_CONAN_PATH)/package/pkg-conan.mk
include $(sort $(wildcard $(BR2_EXTERNAL_CONAN_PATH)/package/*/*.mk))

# Conan keeps its package cache in an sqlite3 database, but Buildroot
# builds the host Python with --disable-sqlite3. Build it with the
# module when Conan is enabled.
#
# This file is read after all the Buildroot packages. The configure
# options of host-python3 are expanded when its configure step runs, so
# they can still be changed here. Its rules were already created with
# its dependency list, so host-sqlite is also added as an order-only
# prerequisite of its configure step.
ifeq ($(BR2_PACKAGE_HOST_PYTHON_CONAN),y)
HOST_PYTHON3_CONF_OPTS := $(filter-out --disable-sqlite3,$(HOST_PYTHON3_CONF_OPTS))
HOST_PYTHON3_DEPENDENCIES += host-sqlite
$(HOST_PYTHON3_TARGET_CONFIGURE): | host-sqlite
endif

# pyproject.toml rejects setuptools >= 84.1 and Conan needs the host
# variant, through host-python-requests. Buildroot fixed it after
# 2026.11 by bumping to 3.5.3.
ifeq ($(PYTHON_CHARSET_NORMALIZER_VERSION),3.5.2)
HOST_PYTHON_CHARSET_NORMALIZER_BUILD_OPTS = $(PYTHON_CHARSET_NORMALIZER_BUILD_OPTS)
endif
