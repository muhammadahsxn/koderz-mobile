/// Runs a web page that was made from lesson or student code. The page is
/// locked in: it can't reach the app, the login or other pages. Never add
/// "allow-same-origin" to the sandbox.
///
/// Chrome and Android need different code for this, with the same class name.
library;

export 'sandbox_mobile.dart' if (dart.library.js_interop) 'sandbox_web.dart';
