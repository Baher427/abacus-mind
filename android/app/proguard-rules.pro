# Flutter embedding & wrapper
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Keep MainActivity & platform MethodChannel bridge
-keep class com.abacusmind.app.MainActivity { *; }
-keep class com.abacusmind.app.ApkUpdateDownloadService { *; }
-keep class com.abacusmind.app.ApkVerifier { *; }
-keep class com.abacusmind.app.BuildConfig { *; }

# Firebase Core & Messaging (safe reflection & background isolate entrypoints)
-keep class com.google.firebase.** { *; }
-keep class com.google.firebase.messaging.** { *; }
-keep class io.flutter.plugins.firebase.** { *; }
-keep class com.google.android.gms.** { *; }
-dontwarn com.google.firebase.**
-dontwarn com.google.android.gms.**
-keepattributes *Annotation*,Signature,InnerClasses,EnclosingMethod,Exceptions

# Printing / PDF plugin (safe native PrintManager & FileProvider reflection)
-keep class net.nfet.flutter.printing.** { *; }
-dontwarn net.nfet.flutter.printing.**

# Play Core / deferred components optional warnings from Flutter
-dontwarn com.google.android.play.core.**

# Preserve readable crash stack traces (symbolicated with debug-info)
-keepattributes SourceFile,LineNumberTable
-renamesourcefileattribute SourceFile
