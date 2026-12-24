# Security notice: retired signing key

On 25 December 2026 the signing key used by earlier releases of this app was
found committed to this public repository, together with its passwords. It has
been removed and retired. This note records what happened so it stays traceable.

## What was exposed

- `app/android/app/forma-release.jks` - an Android keystore holding a private
  key for the certificate below.
- `app/android/key.properties` - the store password and key password for that
  keystore, in plain text, plus the key alias and store path.

Both files were part of the repository from its first import and were readable
without any login.

Certificate in the exposed keystore:

- Subject and issuer: `C=EG, ST=Cairo, L=Cairo, O=Forma Gym, OU=Mobile, CN=Forma Gym`
- SHA-256 fingerprint: `63:A0:3B:32:6D:C8:EE:04:B8:74:7D:E7:6A:95:D1:75:6B:8E:3F:D9:C3:A9:0E:49:EB:C4:79:60:6D:9F:3A:27`
- Validity: 19 December 2026 to 6 May 2054

This is the key that signed builds up to and including 2.2.8. It is not the key
used by the current release.

## Status: retired

The retired key must not be used again. Its alias and both passwords should be
treated as compromised and not reused anywhere.

The live release (2.3.0+20 and later) is signed with a different certificate:

- SHA-256 fingerprint: `98:1B:BB:AA:E1:27:11:47:7B:10:31:EA:75:BC:E1:FB:8B:35:BE:C7:42:07:DA:07:45:09:52:75:B2:78:28:00`

No build signed with the retired key is published. Anyone still running an
older build signed by it should uninstall and install the current release; the
signature change makes an in-place update impossible.

## What was done

- Both files were removed from the working tree and from every commit on every
  branch and tag, and the rewritten history was force-pushed on 25 December 2026.
- GitHub Pages was disabled for this repository, and the stale artifacts it
  served (`FormaGym.apk` 2.2.7 and `update.json` with versionCode 17) were also
  removed from the tree and from history.
- The signing key in use for current releases was not affected and was never in
  this repository.

## Known residual exposure

GitHub keeps objects that are no longer reachable from any branch. Two blobs may
still be readable through the API by their SHA until GitHub Support clears the
cached objects:

- keystore: `63308d98abf674efb36d982c8f9ad71748dcf0f1`
- `key.properties`: `446ce4161ba5e72d4669cf2c7ec91ee88738f936`

Anyone who recorded those hashes before 25 December 2026 can still retrieve the
old keystore and its passwords. That is another reason the key stays retired and
its passwords are not reused.
