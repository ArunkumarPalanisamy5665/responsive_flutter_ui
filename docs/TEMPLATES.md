# Editable Screen Templates

`magic_adaptive_ui` ships 6 ready-to-copy, editable screen templates under `templates/`:

| Template | File | Key Features |
| :--- | :--- | :--- |
| `login` | `templates/login/login_screen.dart` | Email + password fields, validation, loading state, forgot password & sign-up callbacks, responsive card layout |
| `otp` | `templates/otp/otp_screen.dart` | 6-box `MGOtpField`, title/subtitle, resend & help actions, 320dp no-overflow, RTL & 2.0x text scale safe |
| `dashboard` | `templates/dashboard/dashboard_screen.dart` | Responsive metric cards (`MGGridView`), empty & error states, refresh callback |
| `list_detail` | `templates/list_detail/list_detail_screen.dart` | `MGMasterDetail` split view on tablet/desktop and stacked navigation on mobile, lazy `MGListView.builder`, loading/empty/error states |
| `profile` | `templates/profile/profile_screen.dart` | `MGAvatar`, user metadata, edit & sign-out actions, 2.0x text scale safe |
| `settings` | `templates/settings/settings_screen.dart` | Grouped `MGSwitchTile` preferences, dark mode & notification toggles |

## Installing Templates via CLI

List available templates:

```bash
dart run magic_adaptive_ui:template list
```

Copy a template into your app (`lib/screens/<name>/` by default):

```bash
dart run magic_adaptive_ui:template add login
dart run magic_adaptive_ui:template add otp --out lib/features/auth --force
```

## Verification

All 6 templates are verified by `test/templates_test.dart` (phone/tablet/desktop, light/dark, 2.0x text scale, RTL) and tested by copying into an external Flutter application via `dart run magic_adaptive_ui:template add <name>`.
