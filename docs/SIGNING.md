# Permanent Release Signing — Policy and Records

The release identity of Crescent Command is a single RSA-4096 JKS keypair created once on
2026-12-04. Every future release APK must be signed by it. There is no debug fallback and no
automatic regeneration path.

## Public certificate record

| Field | Value |
| --- | --- |
| Keystore filename | `game-release-key.jks` |
| Location | `~/.crescent-command-signing/game-release-key.jks` (outside the Git repository) |
| Alias | `game-release` |
| Algorithm | RSA 4096 bits, JKS, validity 10,000 days |
| Certificate SHA-256 | `7A:18:14:15:E2:E5:4E:29:0A:AF:EB:4C:5D:1C:1B:1A:3C:7F:19:75:D1:6B:16:99:CA:32:0F:06:63:73:B6:86` |
| Certificate SHA-1 | `8B:B2:7C:55:31:6C:7C:05:04:37:A0:A6:C7:54:E0:29:08:74:C1:15` |
| Owner | `CN=Crescent Command Release, OU=Selene Workshop, O=Selene Workshop, L=Luna, ST=Frontier, C=US` |

The store password and key password are **the same value**: Godot's apksigner integration
passes only one password. Both are stored in the secret file described below; they are never
committed or printed by the build script.

## Secret files (not in Git)

- `~/.crescent-command-signing/signing.env` — mode 0600; keystore path, alias, store/key and
  backup passwords, generation date.
- `~/.crescent-command-signing/RELEASE_SIGNING_INFO.txt` — mode 0600; complete signing and
  recovery instructions including credentials.
- `~/.crescent-command-signing/fingerprint.sha256` / `fingerprint.sha1` — recorded digests
  used by the build script.

`.gitignore` excludes `*.jks`, `*.keystore`, `signing.env`, `RELEASE_SIGNING_INFO.txt`,
`fingerprint.*`, `*.enc` and `.signing/`.

## Encrypted backup

```
~/.crescent-command-signing/backup/game-release-key.jks.enc
~/.crescent-command-signing/backup/signing.env.enc
```

AES-256-CBC with PBKDF2 (200,000 iterations). The backup passphrase is in `signing.env`.
Store a separate copy of the keystore, `signing.env` and the backup passphrase on offline
media in a physically secure location.

Restore:

```bash
source ~/.crescent-command-signing/signing.env
openssl enc -d -aes-256-cbc -pbkdf2 -iter 200000 \
  -in ~/.crescent-command-signing/backup/game-release-key.jks.enc \
  -out ~/.crescent-command-signing/game-release-key.jks \
  -pass pass:"$BACKUP_PASSWORD"
chmod 600 ~/.crescent-command-signing/game-release-key.jks
./tools/setup_signing.sh
```

## Safeguards

- `build-release.sh` aborts if the keystore or credentials are missing.
- It compares the keystore certificate digest with `fingerprint.sha256` before export.
- It compares the produced APK signer digest with the same recorded digest after export.
- `tools/setup_signing.sh` refuses to overwrite an existing keystore without its secrets.
- `tools/setup_signing.sh` never generates a debug key.

Verify manually at any time:

```bash
source ~/.crescent-command-signing/signing.env
keytool -list -v -keystore "$KEYSTORE_PATH" -alias "$KEYSTORE_ALIAS" -storepass "$STORE_PASSWORD"
apksigner verify --print-certs builds/release/CrescentCommand.apk
```

If a digest ever differs from the record, stop releasing and investigate; do not replace the
key with a new one unless you intentionally change the app's signing identity forever.
