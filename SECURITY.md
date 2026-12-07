# Security policy

## Reporting a vulnerability
Please don't open a public issue. Use GitHub's
[private vulnerability reporting](https://github.com/OsamaHamad123/yawmi/security/advisories/new)
instead. I'll reply within a few days.

## Supported versions
Only the latest release gets fixes.

## How the project handles secrets
- No keys, keystores or personal data are committed: `env/*.json`,
  `*.jks` and `key.properties` are gitignored.
- CI runs gitleaks on every push; GitHub secret scanning and push protection
  are on.
- The app ships only a Supabase *publishable* key; every table is behind
  Row Level Security, so each user can read only their own rows.
- The local cache is AES-encrypted with a key held in the Android keystore.
