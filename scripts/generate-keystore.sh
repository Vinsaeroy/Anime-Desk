#!/bin/bash

# Generate production keystore untuk Android signing
# Usage: ./scripts/generate-keystore.sh <output-path> <password> <alias> <alias-password>

set -e

if [ $# -lt 4 ]; then
  echo "Usage: $0 <output-path> <password> <alias> <alias-password>"
  echo ""
  echo "Example:"
  echo "  $0 android/app/keystore.jks my-store-password release my-key-password"
  echo ""
  exit 1
fi

OUTPUT_PATH="$1"
STORE_PASSWORD="$2"
KEY_ALIAS="$3"
KEY_PASSWORD="$4"

# Create directory if not exists
mkdir -p "$(dirname "$OUTPUT_PATH")"

# Generate keystore (valid for 10 years)
keytool -genkey -v \
  -keystore "$OUTPUT_PATH" \
  -keyalg RSA \
  -keysize 4096 \
  -validity 3650 \
  -alias "$KEY_ALIAS" \
  -storepass "$STORE_PASSWORD" \
  -keypass "$KEY_PASSWORD" \
  -dname "CN=Nimora, O=Nimora, L=Jakarta, ST=DKI Jakarta, C=ID"

echo ""
echo "✅ Keystore generated: $OUTPUT_PATH"
echo ""
echo "Next steps:"
echo "1. Convert to base64:"
echo "   base64 -w 0 '$OUTPUT_PATH' | pbcopy"
echo ""
echo "2. Add to GitHub Secrets:"
echo "   - KEYSTORE_BASE64: (base64 output)"
echo "   - KEYSTORE_PASSWORD: $STORE_PASSWORD"
echo "   - KEY_ALIAS: $KEY_ALIAS"
echo "   - KEY_PASSWORD: $KEY_PASSWORD"
echo ""
echo "3. Push to trigger build:"
echo "   git push origin main"
echo ""
