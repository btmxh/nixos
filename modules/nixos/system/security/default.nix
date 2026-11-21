# The eMudhra (emSign) intermediate certificates were compromised in October
# 2026. Eight intermediates were issued with private keys of 4 to 237 bits, so
# the keys were recoverable by anyone, and a man-in-the-middle could mint
# certificates for any name they liked.
#
# Two roots in the Mozilla trust store anchor those chains: "emSign ECC Root
# CA - G3" for the TLS intermediates and "AAA Certificate Services" (the Comodo
# root) for the code-signing ones. Everything that reads the system trust
# store - curl, Python, Go, Rust, npm - accepted them, so the roots have to
# leave the store rather than rely on revocation, which most clients never
# check.
#
# The names below are the CA names from the NSS bundle, which is what the
# blacklist matches on. Mozilla dropped "emSign ECC Root CA - G3" from the store
# in NSS 3.131.1, and buildcatrust fails the build when the blocklist names a
# CA that is no longer in the store, so that entry is tied to the packaged NSS
# version and goes away together with the root.
{
  config,
  lib,
  pkgs,
  ...
}:
{
  config.security.pki.caCertificateBlacklist =
    (lib.optional (lib.versionOlder pkgs.cacert.version "3.131.1") "emSign ECC Root CA - G3")
    ++ [ "Comodo AAA Services root" ];
}
