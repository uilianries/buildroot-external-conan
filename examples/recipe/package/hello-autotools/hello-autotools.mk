################################################################################
#
# hello-autotools
#
################################################################################

HELLO_AUTOTOOLS_VERSION = 0.1.0
HELLO_AUTOTOOLS_SITE = $(BR2_EXTERNAL_CONAN_EXAMPLE_PATH)/src-autotools
HELLO_AUTOTOOLS_SITE_METHOD = local
HELLO_AUTOTOOLS_LICENSE = MIT
HELLO_AUTOTOOLS_LICENSE_FILES = LICENSE
HELLO_AUTOTOOLS_AUTORECONF = YES
HELLO_AUTOTOOLS_CONAN_GENERATORS = AutotoolsDeps

$(eval $(conan-dependencies))
$(eval $(autotools-package))
