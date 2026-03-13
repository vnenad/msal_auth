# msal_auth example

Demonstrates all features of the `msal_auth` plugin on Android, iOS, and Web.

## Getting Started

The example app uses environment variables for configuration. Pass them via `--dart-define` when running:

### Android / iOS

```bash
flutter run \
  --dart-define=AAD_CLIENT_ID=your-client-id \
  --dart-define=AAD_ANDROID_REDIRECT_URI=your-android-redirect-uri \
  --dart-define=AAD_IOS_AUTHORITY=https://login.microsoftonline.com/common
```

### Web

```bash
flutter run -d chrome \
  --dart-define=AAD_CLIENT_ID=your-client-id \
  --dart-define=AAD_TENANT=your-tenant-id \
  --dart-define=WEB_REDIRECT_URI=http://localhost:PORT
```

> **Note:** The `WEB_REDIRECT_URI` must match a redirect URI registered as a **Single-page application** (SPA) in your Azure Portal app registration.

See the main [README](../README.md) for full setup instructions including Azure Portal configuration.
