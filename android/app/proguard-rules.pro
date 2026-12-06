# R8 keep rules for release builds (minify + shrinkResources are on in
# build.gradle.kts). Flutter's own rules are added by the Flutter Gradle plugin;
# most plugins also ship consumer rules. These cover the reflection-heavy bits
# that have broken release builds in the wild.

# --- flutter_local_notifications -------------------------------------------
# Scheduled notifications are persisted as JSON with Gson. R8 strips the generic
# signatures Gson's TypeToken needs, which crashes rescheduling after a reboot
# ("Missing type parameter") only in release builds.
-keepattributes Signature
-keepattributes *Annotation*
-keepattributes EnclosingMethod,InnerClasses
-keep class com.dexterous.** { *; }
-keep class com.google.gson.reflect.TypeToken { *; }
-keep class * extends com.google.gson.reflect.TypeToken
-keep,allowobfuscation,allowshrinking class com.google.gson.reflect.TypeToken
-keep,allowobfuscation,allowshrinking class * extends com.google.gson.reflect.TypeToken
-keepclassmembers,allowobfuscation class * {
    @com.google.gson.annotations.SerializedName <fields>;
}
-dontwarn com.google.gson.**

# --- workmanager --------------------------------------------------------------
# WorkManager instantiates workers by class name via reflection.
-keep class dev.fluttercommunity.workmanager.** { *; }
-keep class * extends androidx.work.ListenableWorker {
    public <init>(android.content.Context, androidx.work.WorkerParameters);
}
-keep class * extends androidx.work.InputMerger { public <init>(); }

# --- home_widget ----------------------------------------------------------------
# AppWidgetProviders / receivers are referenced from the manifest (kept by AAPT
# rules automatically); keep the plugin's background callback classes too.
-keep class es.antonborri.home_widget.** { *; }
# Our widget providers: the manifest keeps them, but Dart also names them as
# strings (HomeWidgetGateway.providers → Class.forName in the plugin), so
# their names must never be obfuscated. Widget resources are all referenced
# through R / XML, so resource shrinking keeps them without res/raw/keep.xml.
-keep class com.osamahamad.yawmi.widget.** { *; }

# --- Flutter deferred components (Play Core) ------------------------------------
# The Flutter embedding references Play Core classes we don't ship.
-dontwarn com.google.android.play.core.**

# NOTE: resource shrinking can't see drawables loaded by *name* at runtime
# (e.g. a notification small icon passed as 'ic_stat_daab' from Dart). Those
# need a res/raw/keep.xml with tools:keep, not a ProGuard rule. See docs/TODO.md.
