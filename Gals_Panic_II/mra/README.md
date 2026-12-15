# Gals Panic II — MRA support status (Pocket P029 experimental preview)

**No release-qualified Pocket MRA is provided yet.** The public package is an experimental preview, with known issues. Use the installation instructions and ROM builder appropriate to that package in the [core README](../README.md).

The older P012–P024 source builder prepends an eight-byte board/region descriptor to the payload assembled from its MRA-like donor recipes. Its byte-pair swap convention differs from that of the standalone MRA tool. These operations can be represented in a new Pocket-specific MRA, but the donor recipes alone are not equivalent.

The current checked-in P029 metadata has a different core shortname and an additional diagnostic slot compared with the older builder's accepted installation metadata. Before offering an alternative MRA workflow, reconcile the exact packaged P029 ROM contract, regenerate the four variant recipes for that contract, verify byte-for-byte against the correct builder output with lawful local game archives, and qualify the preview package. Do not use the older donor recipes as installable Pocket MRA manifests. No game ROMs are included here.
