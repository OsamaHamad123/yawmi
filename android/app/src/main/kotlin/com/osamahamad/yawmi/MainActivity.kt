package com.osamahamad.yawmi

import io.flutter.embedding.android.FlutterFragmentActivity

// FlutterFragmentActivity (not FlutterActivity): local_auth shows the
// system BiometricPrompt, which is a Fragment and needs a FragmentActivity
// host. Behaviour is otherwise identical (same engine, intents, deep links).
class MainActivity : FlutterFragmentActivity()
