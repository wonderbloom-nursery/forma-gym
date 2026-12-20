/// Demo switches. Flip a value here to change how the app opens; nothing else
/// in the code needs to move.
class Flags {
  /// Opens straight into the demo member account so the app can be shown to the
  /// gym owner without a sign-in step. Set to false to bring the normal start
  /// screen and sign-in back.
  static const bool demoAutoLogin = true;

  /// The account the demo opens as.
  static const String demoPhone = '01000000001';
  static const String demoPassword = 'Member@2026';
}
