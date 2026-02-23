# Savely – Authentication & Onboarding Redesign Proposal

This document proposes the screen flow, data models, security model, and Flutter implementation approach for the extended auth and onboarding flow.

---

## 1. Screen Flow (Navigation Order)

```
                    ┌─────────────────┐
                    │   SplashScreen  │
                    └────────┬────────┘
                             │
              ┌──────────────┼──────────────┐
              │              │              │
              ▼              ▼              ▼
     [No account]    [Has account]   [Unlocked]
              │              │              │
              ▼              ▼              ▼
     ┌──────────────┐ ┌─────────────┐ ┌─────────────┐
     │ CreateAccount│ │ LoginScreen  │ │ HomeScreen  │
     │   Screen     │ │             │ │ (Welcome,   │
     └──────┬───────┘ └──────┬───────┘ │  Name)      │
            │                │         └─────────────┘
            │                │
            │    ┌───────────┼───────────┐
            │    │           │           │
            │    ▼           ▼           ▼
            │  [Unlock]  [Existing?]  [Reset]
            │    │           │           │
            │    │           ▼           ▼
            │    │    RestoreBackup   ResetMasterPassword
            │    │    Screen         Screen
            │    │           │           │
            └────┴───────────┴───────────┴──────────────► HomeScreen
```

### Detailed flow

| Step | Screen | Condition / Action |
|------|--------|-------------------|
| 1 | **Splash** | Decide: first time → Create Account; has account & locked → Login; unlocked → Home |
| 2 | **Create Account** | First-time only. Input: Full Name, Master Password. Store hash + encrypted name. → Home |
| 3 | **Login** | Has stored master hash. Input: Master Password. Option: "Existing user? Restore from backup". Option: "Reset Master Password". On success → Home |
| 4 | **Restore Backup** | From Login: "Existing user?" → Pick file → Enter Master Password → Decrypt & verify → Restore vault + optionally save account (hash + name from backup). → Home |
| 5 | **Reset Master Password** | From Login. Verify identity (old password / biometric / backup decryption) → Enter new password → Re-encrypt all vault data with new key; update stored hash. → Login or Home |
| 6 | **Home** | Show "Welcome back, {fullName}". Tabs: Passwords, Cards, Notes, Data. Settings: Export Encrypted Backup, Lock. |
| 7 | **Settings** (in-app) | Export Encrypted Backup (save/share file). Optionally: Change Master Password (same as Reset but from inside app). |

### Navigation summary

- **First launch**: Splash → **CreateAccountScreen** → Home.
- **Returning (locked)**: Splash → **LoginScreen** → Home (or Restore / Reset flows then Home).
- **Restore path**: LoginScreen → "Existing user?" → **RestoreBackupScreen** (pick file + password) → on success → Home.
- **Reset path**: LoginScreen → "Reset Master Password" → **ResetMasterPasswordScreen** (verify then new password) → LoginScreen.
- **Export**: Home → Settings (or Data Vault) → Export Encrypted Backup → system share/save.

---

## 2. Data Models

### 2.1 Stored in Flutter Secure Storage (local only)

| Key | Content | Notes |
|-----|---------|--------|
| `master_password_hash` | SHA-256 hash of Master Password | Never store plain text. |
| `user_full_name` | Encrypted full name (AES, session key) | Decrypt only when unlocked. Stored as base64. |
| `passwords` | Encrypted JSON array | Existing. |
| `notes` | Encrypted JSON array | Existing. |
| `cards` | Encrypted JSON array | Existing. |
| `files` | Encrypted JSON (paths + metadata) | Existing. |
| `biometric_enabled` | Optional: "true" / "false" | For future biometric unlock. |

### 2.2 In-memory (AppState / session)

| Data | Purpose |
|------|---------|
| `userFullName` | Display "Welcome back, {name}". Loaded after login; cleared on lock. |
| `passwords`, `notes`, `cards`, `files` | Already in AppState; cleared on lock. |

### 2.3 Backup file format (exported / restored)

Single encrypted blob, so that:

- **Integrity & identity**: Decryption with correct Master Password yields valid JSON with a magic header.
- **Restore**: Same format works for "Restore from backup" and "Export Encrypted Backup".

Proposed payload (before encryption):

```json
{
  "version": "savely_backup_v1",
  "createdAt": "ISO8601",
  "fullName": "User Full Name",
  "passwords": [...],
  "notes": [...],
  "cards": [...],
  "files": [...]
}
```

- **Encryption**: AES (same as in-app). Key/IV derived from **Master Password** (e.g. same KDF as `CryptoService`: SHA-256(password), SHA-256(password + salt) for IV).
- **File**: One file (e.g. `savely_backup_YYYYMMDD.dat` or `.savely`). Content = base64 ciphertext (or raw bytes) of the JSON above.
- **Restore**: User selects file → enters password → derive key/IV → decrypt → check `version == "savely_backup_v1"` → load `fullName`, `passwords`, `notes`, `cards`, `files` → persist to Secure Storage and in-memory, store new master hash and encrypted name.

---

## 3. Security Considerations

| Area | Measure |
|------|--------|
| **Master Password** | Stored only as SHA-256 hash. Never logged or sent. |
| **Key derivation** | AES key from SHA-256(masterPassword). IV from SHA-256(masterPassword + salt). Same for in-app and backup. |
| **Vault data** | Always encrypted at rest (Secure Storage + encrypted values). In memory only when unlocked. |
| **Backup** | Single file encrypted with Master Password. No plain text; wrong password → decryption fails or invalid JSON. |
| **Restore** | Verify payload with magic `version` after decryption. On failure, show generic "Wrong password or invalid file"; do not leak structure. |
| **Reset password** | Require verification (old password, or biometric if enabled, or successful backup decryption). Then re-encrypt all vault data with new key and update hash. No data loss. |
| **Full name** | Stored encrypted (same session key as vault). Exposed only when unlocked. |
| **Offline** | No backend; no telemetry; all data local and encrypted. |
| **Biometrics** | Optional; used only to unlock with existing key (e.g. after device unlock). Do not replace Master Password for backup/restore. |

---

## 4. Flutter Implementation Approach (High Level)

### 4.1 New / updated screens

| Screen | Responsibility |
|--------|----------------|
| **CreateAccountScreen** | Full Name + Master Password. Validate (e.g. name non-empty, password ≥ 6). Hash password, encrypt name, write to Secure Storage, set `CryptoService.setKeyFromPassword`, `AppState.loadAll()`, save name to AppState, `AuthGuard.unlock()`, navigate to Home. |
| **LoginScreen** | Shown when `master_password_hash` exists. Master Password field; "Unlock". Links: "Existing user? Restore from backup" → RestoreBackupScreen; "Reset Master Password" → ResetMasterPasswordScreen. On success: set key, load vault + full name, unlock, → Home. |
| **RestoreBackupScreen** | File picker (e.g. `file_picker`) → user selects backup file. Text field: Master Password. Button: "Restore". Derive key from password, decrypt file, check `version`, load data + fullName, persist to Secure Storage, store hash + encrypted name, set key, load AppState, unlock → Home. On error: show "Wrong password or invalid file". |
| **ResetMasterPasswordScreen** | Step 1: Verify (old password / biometric / restore from backup). Step 2: New password + confirm. Then: set key from **old** password, load all vault + name from Storage; set key from **new** password; re-save all vault + re-encrypt name; write new hash; clear key; navigate to Login. |

### 4.2 Core / services

| Component | Changes |
|-----------|--------|
| **StorageService** | Add `saveFullName(String)`, `loadFullName()` (encrypt/decrypt with CryptoService). Use key `user_full_name`. |
| **AppState** | Add `String? userFullName`; clear on lock. Load from StorageService after unlock. |
| **BackupService** | (1) **Export**: Build payload with `version`, `createdAt`, `fullName`, passwords, notes, cards, files; encrypt with current session key (same KDF as password); return file for share/save. (2) **Restore from file**: Accept file path + password; derive key from password; decrypt; validate `version`; return payload (or throw). Restore flow then writes to StorageService and sets hash + encrypted name. |
| **CryptoService** | Optional: add `encryptWithPassword(String password, String plainText)` and `decryptWithPassword(String password, String cipherText)` for backup encrypt/decrypt without setting session key (for restore flow before login). |
| **AuthGuard** | Unchanged; lock clears key and AppState (including full name). |

### 4.3 Splash logic

```text
if (no master_password_hash) → CreateAccountScreen
else if (AuthGuard.unlocked) → HomeScreen
else → LoginScreen
```

### 4.4 Home personalization

- After login/create account: load `userFullName` from StorageService (or from AppState if already loaded) and display at top: e.g. "Welcome back, {userFullName}".
- Store in AppState; clear on lock.

### 4.5 Dependencies

- **file_picker**: Select backup file for restore and choose location for export (or use `path_provider` + share).
- **share_plus** (optional): Share exported backup file.
- **local_auth**: Already present; use for optional biometric verification in Reset and for future "Unlock with biometric".

### 4.6 Settings surface

- Add a **Settings** tab or screen (or entry from Home/Data Vault) with:
  - **Export Encrypted Backup**: Create backup with current Master Password, then save/share (e.g. file_picker to pick directory or share_plus).
  - **Change Master Password**: Same flow as Reset (verify → new password → re-encrypt all).
  - **Lock now**: Existing behavior.

### 4.7 Implementation order (suggested)

1. Data: StorageService full name, AppState full name, BackupService versioned payload + decrypt with password.
2. CreateAccountScreen + Splash routing.
3. LoginScreen: "Existing user?" + "Reset" links; load and show name after unlock.
4. Home: "Welcome back, {name}".
5. RestoreBackupScreen (file picker + password + restore).
6. ResetMasterPasswordScreen (verify + new password + re-encrypt).
7. Export Encrypted Backup in Settings.
8. Optional: Biometric verification in Reset and unlock.

---

## 5. UX Notes (Instapay-style)

- **Create Account**: Single screen, clear fields (Full Name, Master Password, optional confirm password). Short copy: "Your data stays on this device and is encrypted."
- **Login**: One password field; primary "Unlock"; secondary links for "Existing user? Restore" and "Reset Master Password".
- **Restore**: "Select backup file" → file picker → "Enter the password used for this backup" → Restore. Success → Home.
- **Reset**: "Verify identity" (password or backup) → "New Master Password" + "Confirm" → Success → back to Login or Home.
- **Export**: "Export Encrypted Backup" → create file → "Save to…" or "Share". Explain: "Use this file and your Master Password to restore on another device or after reinstall."

This keeps the flow offline-first, secure, and consistent with a trusted financial-app style (clear steps, no unnecessary data, emphasis on user control and encryption).
