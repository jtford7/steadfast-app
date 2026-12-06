# Steadfast app: read before coding

Christian accountability and parental-protection app. It's an independent project, and this repo
holds everything: the code, the build guides, and the plan in `plan/`. Start with
`plan/README.md` for the why, and `plan/action-plan.md` for what's next.

1. Read `build-guides/ARCHITECTURE.md` (hard rules), `build-guides/PLATFORM-QUIRKS.md`, and
   `build-guides/CONVENTIONS.md` before writing code.
2. UI follows the Steadfast v2 brand in `plan/brand-notes.md`: palette C "Midnight & Dawn", Inter
   for the interface, Newsreader for Scripture only, light and dark. Tokens are in
   `lib/theme/brand.dart`; read colors from `Brand` (they follow the active theme). Never put the
   dawn accent as text on white, and keep red for "protection off" only.
3. Only flagged domains are ever stored or sent. Unflagged lookups are discarded in the VPN.
4. Record what you learn in `build-guides/DECISIONS.md` or `PLATFORM-QUIRKS.md` before finishing.

## Commands
- `flutter analyze && flutter test`: Dart checks and tests
- `cd android && JAVA_HOME=/opt/homebrew/opt/openjdk@17/libexec/openjdk.jdk/Contents/Home ./gradlew :app:testDebugUnitTest`: Kotlin tests (DNS parsing)
- `flutter run`: runs on the `steadfast_pixel` emulator or a plugged-in phone
