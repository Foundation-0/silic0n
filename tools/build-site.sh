#!/bin/sh
# Assemble the public site in _site/.
# It holds the pages from site/ and byte-for-byte copies of the certificate
# files those pages read, placed under data/ at their repository paths.
set -eu
cd "$(dirname "$0")/.."

out=_site
rm -rf "$out"
mkdir -p "$out"
cp -R site/. "$out/"

for f in \
  studies/conductive-medium-elmore-sram-certs/certificate.json \
  studies/conductive-medium-elmore-sram-certs/certificate.json.sha256 \
  certs/logic-circuits/boolean-sat-cdcl-resolution/data/php2.cnf \
  certs/logic-circuits/boolean-sat-cdcl-resolution/data/php2.res \
  certs/logic-circuits/boolean-sat-cdcl-resolution/data/php3.cnf \
  certs/logic-circuits/boolean-sat-cdcl-resolution/data/php3.res \
  certs/logic-circuits/boolean-sat-cdcl-resolution/data/php4.cnf \
  certs/logic-circuits/boolean-sat-cdcl-resolution/data/php4.res
do
  mkdir -p "$out/data/$(dirname "$f")"
  cp "$f" "$out/data/$f"
done

# Serve the files as they are, with no Jekyll processing.
: > "$out/.nojekyll"
echo "site written to $out/"
