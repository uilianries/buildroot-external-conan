################################################################################
#
# python-conan
#
################################################################################

PYTHON_CONAN_VERSION = 2.36.0
PYTHON_CONAN_SOURCE = conan-$(PYTHON_CONAN_VERSION).tar.gz
PYTHON_CONAN_SITE = https://files.pythonhosted.org/packages/source/c/conan
PYTHON_CONAN_SETUP_TYPE = setuptools
PYTHON_CONAN_LICENSE = MIT
PYTHON_CONAN_LICENSE_FILES = LICENSE.md

# Runtime requirements of Conan (conans/requirements.txt). truststore is
# only imported when core.net.http:trust_store is enabled, and
# python-dateutil only for Python < 3.11, so both are left out.
HOST_PYTHON_CONAN_DEPENDENCIES = \
	host-python-colorama \
	host-python-distro \
	host-python-fasteners \
	host-python-jinja2 \
	host-python-patch-ng \
	host-python-pyyaml \
	host-python-requests \
	host-python-urllib3

$(eval $(host-python-package))
