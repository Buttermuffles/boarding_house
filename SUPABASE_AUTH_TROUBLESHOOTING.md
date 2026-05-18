# Supabase Auth Troubleshooting

## Error: "No API key found in request"

This error occurs when the Supabase client is not including the API key (`apikey` header) in the authentication request.

### Root Causes:
1. **Stale Build Cache** - Flutter cached the old environment variables
2. **Invalid or Revoked API Key** - The key in `.env` is no longer valid
3. **SDK Version Issue** - Mismatch between Supabase SDK and Flutter version
4. **Environment Not Loaded** - The `.env` file isn't being read properly

### Solution Steps:

#### Step 1: Clean Flutter Build
```bash
flutter clean
rm pubspec.lock
flutter pub get
flutter pub upgrade
```

#### Step 2: Verify .env File
1. Check that `.env` file exists at project root (not in `lib/`)
2. Verify it contains both:
   - `SUPABASE_URL=https://csrindasxrgiodwtbrqo.supabase.co`
   - `SUPABASE_ANON_KEY=eyJ...` (the JWT token)
   - Optional: `SUPABASE_SERVICE_ROLE_KEY=<your_service_role_key>` for secure server-side or function use only
3. Ensure no trailing spaces or extra whitespace

#### Step 3: Regenerate Supabase Keys
If the key is old or suspicious:

1. Log in to [Supabase Console](https://supabase.com/dashboard)
2. Go to: **Settings → API** (left menu)
3. Under "Project API keys", find the **"anon"** key
4. Click the **reload icon** to regenerate it
5. Copy the new key and update `.env`:
   ```
   SUPABASE_ANON_KEY=<new_key_from_console>
   ```

#### Step 4: Verify SDK Version
Check `pubspec.yaml`:
```yaml
dependencies:
  supabase_flutter: ^2.3.0
  flutter_dotenv: ^5.0.0
```

If using older versions, run:
```bash
flutter pub upgrade supabase_flutter flutter_dotenv
```

#### Step 5: Test on Device/Emulator
- **Android**: Run `flutter run` and check Logcat for detailed error messages
- **iOS**: Run `flutter run` and check Xcode console
- **Web**: Open Chrome DevTools → Network tab and inspect the failed auth request

### Additional Diagnostics:

Check if credentials are being loaded properly by temporarily modifying `main.dart`:

```dart
await dotenv.load(fileName: '.env', isOptional: true);
print('URL: ${dotenv.env['SUPABASE_URL']}');
print('Key: ${dotenv.env['SUPABASE_ANON_KEY']}');
print('Service role: ${dotenv.env['SUPABASE_SERVICE_ROLE_KEY'] != null ? '[configured]' : '[not configured]'}');
```

Look for these in the console output. If they show `null`, the `.env` file isn't being loaded.

### If All Else Fails:

1. **Hardcode credentials temporarily** (for testing only):
   ```dart
   const String supabaseUrl = 'https://csrindasxrgiodwtbrqo.supabase.co';
   const String anonKey = 'YOUR_KEY_HERE';

   await Supabase.initialize(url: supabaseUrl, anonKey: anonKey);
   ```

2. **Check Supabase Status**: Visit https://status.supabase.com/ to ensure no service outages

3. **Reset Supabase Project**: As a last resort, regenerate all API keys in the Supabase console

### Related Issues:

- **"Invalid JWT"** - The key format is wrong or corrupted
- **"Unauthorized"** - The key is valid but expired or revoked
- **"CORS Error"** - Check your Supabase project allowed origins in Settings
