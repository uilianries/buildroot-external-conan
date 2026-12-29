################################################################################
#
# python-distro
#
################################################################################

# Buildroot only has the target variant of python-distro. This adds the host
# variant, which takes the version, source and license from Buildroot's
# package/python-distro.
$(eval $(host-python-package))

# Check the download with the hash file of Buildroot's package, which
# follows its version.
HOST_PYTHON_DISTRO_HASH_FILES = $(PYTHON_DISTRO_HASH_FILES)
