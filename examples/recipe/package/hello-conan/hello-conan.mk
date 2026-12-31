################################################################################
#
# hello-conan
#
################################################################################

HELLO_CONAN_VERSION = 0.1.0
HELLO_CONAN_SITE = $(BR2_EXTERNAL_CONAN_EXAMPLE_PATH)/src
HELLO_CONAN_SITE_METHOD = local
HELLO_CONAN_LICENSE = MIT
HELLO_CONAN_LICENSE_FILES = LICENSE

HELLO_CONAN_CONAN_GENERATORS = CMakeDeps CMakeToolchain

$(eval $(conan-dependencies))
$(eval $(cmake-package))
