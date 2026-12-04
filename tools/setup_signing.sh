#!/usr/bin/env bash
set -euo pipefail

SIGN_DIR="${HOME}/.crescent-command-signing"
BACKUP_DIR="${SIGN_DIR}/backup"
KEYSTORE="${SIGN_DIR}/game-release-key.jks"
ENV_FILE="${SIGN_DIR}/signing.env"
INFO_FILE="${SIGN_DIR}/RELEASE_SIGNING_INFO.txt"
ALIAS="game-release"

mkdir -p "$SIGN_DIR" "$BACKUP_DIR"
chmod 700 "$SIGN_DIR" "$BACKUP_DIR"

if [ -f "$KEYSTORE" ]; then
  echo "Existing release keystore preserved: $KEYSTORE"
  if [ ! -f "$ENV_FILE" ]; then
    echo "ERROR: keystore exists but signing.env is missing; cannot recover passwords." >&2
    exit 1
  fi
else
  echo "Generating new permanent release keystore (4096-bit RSA, 10000 days)..."
  STORE_PASS="$(openssl rand -base64 32 | tr -d '/+=' | cut -c1-32)"
  KEY_PASS="$STORE_PASS"
  BACKUP_PASS="$(openssl rand -base64 32 | tr -d '/+=' | cut -c1-32)"
  keytool -genkeypair -v \
    -keystore "$KEYSTORE" \
    -storetype JKS \
    -alias "$ALIAS" \
    -keyalg RSA -keysize 4096 -validity 10000 \
    -storepass "$STORE_PASS" -keypass "$KEY_PASS" \
    -dname "CN=Crescent Command Release, OU=Selene Workshop, O=Selene Workshop, L=Luna, ST=Frontier, C=US" >/dev/null
  cat > "$ENV_FILE" <<EOF
KEYSTORE_PATH="$KEYSTORE"
KEYSTORE_ALIAS="$ALIAS"
STORE_PASSWORD="$STORE_PASS"
KEY_PASSWORD="$KEY_PASS"
BACKUP_PASSWORD="$BACKUP_PASS"
KEY_GENERATED="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
EOF
  chmod 600 "$ENV_FILE"
fi

set -a
# shellcheck disable=SC1090
source "$ENV_FILE"
set +a

SHA256="$(keytool -list -v -keystore "$KEYSTORE" -alias "$ALIAS" -storepass "$STORE_PASSWORD" | grep -i 'SHA256:' | head -1 | sed 's/.*SHA256: *//' | tr -d ' ')"
SHA1="$(keytool -list -v -keystore "$KEYSTORE" -alias "$ALIAS" -storepass "$STORE_PASSWORD" | grep -i 'SHA1:' | head -1 | sed 's/.*SHA1: *//' | tr -d ' ')"

cat > "$INFO_FILE" <<EOF
CRESCENT COMMAND - PERMANENT ANDROID RELEASE SIGNING INFORMATION
================================================================
This file is secret. It is NOT committed to Git. Store a copy offline.

Keystore file:        $KEYSTORE_PATH
Keystore alias:       $KEYSTORE_ALIAS
Key algorithm:        RSA 4096 bits
Validity:             10000 days
Key generation date:  ${KEY_GENERATED:-unknown}
Store password:       $STORE_PASSWORD
Key password:         $KEY_PASSWORD

Certificate SHA-256:  $SHA256
Certificate SHA-1:    $SHA1

RECOVERY AND BACKUP
-------------------
Encrypted keystore backup: $BACKUP_DIR/game-release-key.jks.enc
Encrypted secrets backup:  $BACKUP_DIR/signing.env.enc
Encryption: AES-256-CBC with PBKDF2 (200000 iterations), password in signing.env
Restore keystore:
  openssl enc -d -aes-256-cbc -pbkdf2 -iter 200000 \\
    -in "$BACKUP_DIR/game-release-key.jks.enc" -out "$KEYSTORE_PATH" \\
    -pass pass:"\$BACKUP_PASSWORD"

VERIFY CERTIFICATE
------------------
keytool -list -v -keystore "$KEYSTORE_PATH" -alias "$KEYSTORE_ALIAS" -storepass "\$STORE_PASSWORD"

RELEASE BUILD
-------------
From the repository root:
  ./build-release.sh
The build script refuses to run if the keystore, credentials, or recorded
fingerprint are missing. It never regenerates or replaces this key.
Every future release MUST use this exact keystore and alias.
EOF
chmod 600 "$INFO_FILE"
printf '%s\n' "$SHA256" > "$SIGN_DIR/fingerprint.sha256"
printf '%s\n' "$SHA1" > "$SIGN_DIR/fingerprint.sha1"
chmod 600 "$SIGN_DIR/fingerprint.sha256" "$SIGN_DIR/fingerprint.sha1"

openssl enc -aes-256-cbc -pbkdf2 -iter 200000 -in "$KEYSTORE" \
  -out "$BACKUP_DIR/game-release-key.jks.enc" -pass pass:"$BACKUP_PASSWORD" -e
openssl enc -aes-256-cbc -pbkdf2 -iter 200000 -in "$ENV_FILE" \
  -out "$BACKUP_DIR/signing.env.enc" -pass pass:"$BACKUP_PASSWORD" -e
chmod 600 "$BACKUP_DIR"/*

echo "Keystore: $KEYSTORE"
echo "Alias: $ALIAS"
echo "SHA-256: $SHA256"
echo "SHA-1: $SHA1"
echo "Signing info: $INFO_FILE"
echo "Encrypted backup: $BACKUP_DIR"
