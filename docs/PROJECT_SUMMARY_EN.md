# Savely – Project Summary (Start to Finish)

## App Concept

**Savely** is a **100% offline** secure vault for storing:
- Passwords
- Card details
- Encrypted notes
- Files / images

**Principles:** No internet, no servers, no tracking; data belongs only to the user.

---

## Phase 1: Core Structure & Security

### What was built
- **Master Password**: Stored only as a **SHA-256 hash** in Flutter Secure Storage; never stored in plain text.
- **Encryption**: AES key derived from the master password (SHA-256 + salt for IV) in memory; cleared on lock.
- **AuthGuard**: On lock, the key and in-memory data are cleared (`CryptoService.clearKey()` + `AppState.clear()`).
- **Auth flow**: Splash → decide if user is unlocked → Login or Home.
- **Auto lock**: On app backgrounding (`AppLifecycleState.paused`) the app locks; on resume the user is sent back to Login.
- **Manual lock** button in each tab’s app bar.

### Vaults
- **Password Vault**: Service / username / password, show/hide, copy, search.
- **Cards Vault**: Bank, masked number (**** 1234), cardholder name.
- **Notes Vault**: Encrypted notes with search.
- **Data Vault**: Images from gallery, local storage, in-app backup.

### Tech stack
- Flutter, Dart  
- `flutter_secure_storage`, `encrypt` (AES), `crypto` (SHA-256)  
- `path_provider`, `image_picker`  
- Central state (`AppState`) + `IndexedStack` for tabs.

---

## Phase 2: Modern UI/UX

### Updates
- **New palette**: Dark blue/slate background, teal/emerald primary, subtle card borders.
- **Splash**: Gradient background, shield icon with scale + fade animation, Savely branding.
- **Login**: Same gradient, lock icon, password field with show/hide toggle.
- **Vault screens**: Styled search bars, rounded cards with borders, rounded icons.
- **Cards**: Card-style layout with accent circle and light shadow.
- **Empty states**: Icon in a bordered box, clear title and subtitle.
- **Custom bottom nav**: Pill-style highlight for the selected tab.
- **Material 3** and consistent theme (inputs, buttons, dialogs, SnackBar).

---

## Phase 3: Full Auth & Onboarding

### Screen flow

| Scenario              | Screen                 | Action |
|-----------------------|------------------------|--------|
| First time (no account) | **Create Account**  | Full name + Master Password → save hash + encrypted name → Home |
| Returning (account exists) | **Login**        | Enter Master Password → unlock → Home |
| Existing user (has backup) | **Restore Backup** | Pick backup file + password → decrypt & verify → restore all data & account → Home |
| Forgot / change password | **Reset Master Password** | Verify (old password or backup file) → new password → re-encrypt all data → Login |

### Screens added/updated

1. **Create Account**  
   - Full name + Master Password.  
   - Encrypted name + password hash stored.  
   - On success → Home.

2. **Login (updated)**  
   - Shown only when an account exists.  
   - Links: “Existing user? Restore from backup” and “Reset Master Password”.

3. **Restore Backup**  
   - Pick backup file (file_picker).  
   - Enter password used when creating the backup.  
   - Decrypt, verify version, restore data and save account (hash + name) → Home.

4. **Reset Master Password**  
   - Verify with current password or backup file.  
   - Enter new password → re-encrypt all data (no data loss).

5. **Home (updated)**  
   - Persistent greeting at top: **“Welcome back, {name}”**.  
   - Fifth tab: **Settings**.

6. **Settings**  
   - **Export Encrypted Backup**: Enter Master Password in a dialog → create encrypted backup file → share (share_plus) or save.

### Data model

- **Secure Storage**:  
  `master_password` (hash), `user_full_name` (encrypted), `passwords`, `notes`, `cards`, `files` (all encrypted).
- **Memory (AppState)**:  
  `userFullName` + vault lists; cleared on lock.
- **Backup file**:  
  Format `savely_backup_v1` with: `version`, `createdAt`, `fullName`, `passwords`, `notes`, `cards`, `files` → entire file encrypted with master password.

### Security in this phase

- Full name is encrypted and only shown after unlock.  
- Backup is protected by password; wrong password → decryption fails.  
- Backup validity checked via `version` field.  
- Reset password requires verification then re-encryption of all data (no data loss).

### Extra packages

- **file_picker**: Pick backup file (restore / reset).  
- **share_plus**: Share backup file after export.

---

## Project structure (main pieces)

```
lib/
├── main.dart
├── theme/           (colors, theme)
├── splash/          (splash + routing)
├── auth/            (create account, login, restore, reset password)
├── home/            (home screen + settings)
├── vault/           (passwords, cards, notes, data)
├── core/            (AppState, AuthGuard, CryptoService, StorageService, BackupService)
└── widgets/         (EmptyState, ScaleFade)
docs/
├── AUTH_ONBOARDING_PROPOSAL.md   (auth & onboarding design)
├── PROJECT_SUMMARY_AR.md         (Arabic summary)
└── PROJECT_SUMMARY_EN.md         (this file)
```

---

## Summary in bullets

1. **Savely** = offline secure vault (passwords, cards, notes, files).  
2. **Security**: Master password as hash only; AES encryption with key derived from password; auto and manual lock; key and data cleared from memory on lock.  
3. **UI**: Dark theme, teal accent, modern layout (Splash, Login, cards, search, welcome, settings).  
4. **Create account**: Full name + Master Password → secure storage → Home.  
5. **Welcome**: “Welcome back, {name}” at top of Home.  
6. **Restore from backup**: From Login → pick file + password → full restore.  
7. **Reset Master Password**: Verify (old password or backup) → new password → re-encrypt everything.  
8. **Export backup**: From Settings → enter password → create and share encrypted file.  
9. **All data is local and encrypted; no servers, no tracking.**

---

*Last updated: February 2025*
