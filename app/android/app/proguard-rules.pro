# ─── Flutter engine ──────────────────────────────────────────────────────────
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-keep class io.flutter.embedding.** { *; }
-dontwarn io.flutter.**

# ─── Play Core (referenciado internamente pelo Flutter engine) ────────────────
# O Flutter engine referencia classes do Play Core para deferred components,
# mas elas não precisam estar presentes se o app não usa esse recurso.
# Sem essas regras, o R8 falha com "Missing class" durante minifyRelease.
-dontwarn com.google.android.play.core.**
-dontwarn com.google.android.play.core.splitcompat.**
-dontwarn com.google.android.play.core.splitinstall.**
-dontwarn com.google.android.play.core.tasks.**
-keep class com.google.android.play.core.splitcompat.SplitCompatApplication { *; }
-keep class com.google.android.play.core.splitinstall.** { *; }
-keep class com.google.android.play.core.tasks.** { *; }

# ─── Kotlin / Coroutines ─────────────────────────────────────────────────────
-keep class kotlin.** { *; }
-keep class kotlin.Metadata { *; }
-keepclassmembers class kotlin.Metadata {
    public <methods>;
}
-dontwarn kotlin.**
-keepclassmembernames class kotlinx.** {
    volatile <fields>;
}

# ─── Dio / OkHttp ────────────────────────────────────────────────────────────
-dontwarn okhttp3.**
-dontwarn okio.**
-keepnames class okhttp3.internal.publicsuffix.PublicSuffixDatabase

# ─── flutter_secure_storage ──────────────────────────────────────────────────
-keep class androidx.security.crypto.** { *; }

# ─── flutter_local_notifications ─────────────────────────────────────────────
# As ProGuard rules do GSON são fornecidas automaticamente pela v19+
# via consumer rules do pacote. Mantemos apenas regras específicas.
-keep class com.dexterous.** { *; }
-dontwarn com.dexterous.**

# ─── Ícones / recursos de notificação ────────────────────────────────────────
# Impede que o R8 remova os ícones referenciados nas notificações
-keep class **.R$drawable { *; }
-keep class **.R$mipmap { *; }

# ─── Atributos para stack traces legíveis ────────────────────────────────────
-keepattributes SourceFile,LineNumberTable
-keepattributes Signature
-keepattributes Exceptions
-keepattributes InnerClasses
-keepattributes EnclosingMethod
