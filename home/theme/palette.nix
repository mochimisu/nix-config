# Upstream ships the JSON in the source. Reading it here avoids building the
# target platform's theme hooks when evaluating an ARM home from another host.
{
  sources,
  flavor,
  ...
}:
(builtins.fromJSON (builtins.readFile "${sources.palette.src}/palette.json")).${flavor}.colors
