################################################################################
#
# python-colorama
#
################################################################################

# Buildroot only has the target variant of python-colorama. This adds the host
# variant, which takes the version, source and license from Buildroot's
# package/python-colorama.
$(eval $(host-python-package))

# Check the download with the hash file of Buildroot's package, which
# follows its version.
HOST_PYTHON_COLORAMA_HASH_FILES = $(PYTHON_COLORAMA_HASH_FILES)
