import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Usuario con sesión iniciada, o null; cualquier pantalla puede escucharlo
/// con un ValueListenableBuilder/StreamBuilder (ver authStateChanges).
Stream<User?> get authStateChanges => FirebaseAuth.instance.authStateChanges();

User? get currentUser => FirebaseAuth.instance.currentUser;

final _google = GoogleSignIn.instance;
bool _googleReady = false;

/// Abre el selector de cuentas de Google; null si el usuario lo cancela.
Future<UserCredential?> signInWithGoogle() async {
  if (!_googleReady) {
    await _google.initialize();
    _googleReady = true;
  }
  final GoogleSignInAccount account;
  try {
    account = await _google.authenticate();
  } on GoogleSignInException catch (e) {
    if (e.code == GoogleSignInExceptionCode.canceled) return null;
    rethrow;
  }
  final credential = GoogleAuthProvider.credential(
    idToken: account.authentication.idToken,
  );
  return FirebaseAuth.instance.signInWithCredential(credential);
}

/// Mensaje en español para los códigos de error más comunes de Firebase Auth.
String authErrorMessage(FirebaseAuthException e) => switch (e.code) {
  'invalid-email' => 'Ese correo no es válido.',
  'user-not-found' ||
  'invalid-credential' => 'Correo o contraseña incorrectos.',
  'wrong-password' => 'Correo o contraseña incorrectos.',
  'email-already-in-use' => 'Ya hay una cuenta con ese correo.',
  'weak-password' => 'La contraseña debe tener al menos 6 caracteres.',
  'network-request-failed' => 'Sin conexión: revisa tu internet.',
  'operation-not-allowed' =>
    'El inicio de sesión con correo no está activado en Firebase todavía '
        '(Authentication > Sign-in method > Correo electrónico/contraseña).',
  _ => 'No se pudo iniciar sesión: ${e.message}',
};

Future<UserCredential> signInWithEmail(String email, String password) =>
    FirebaseAuth.instance.signInWithEmailAndPassword(
      email: email,
      password: password,
    );

Future<UserCredential> registerWithEmail(String email, String password) =>
    FirebaseAuth.instance.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

Future<void> signOut() async {
  await FirebaseAuth.instance.signOut();
  // No falla si no había sesión de Google (p. ej. entró solo con correo).
  await _google.signOut().catchError((_) {});
}
