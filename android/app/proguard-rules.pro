# Reglas conservadoras para R8 (minifyEnabled). Flutter y cada plugin de
# pub.dev traen sus propias "consumer rules" dentro del AAR, que Gradle
# aplica solas; esto cubre lo específico de esta app.

# MainActivity y CacheCleanerService ya se mantienen por estar declarados en
# el manifest (AGP los protege automáticamente); esta línea es un refuerzo
# explícito y barato por si ese comportamiento cambiara.
-keep class com.example.escaneo_red.** { *; }

# Las excepciones conservan su nombre de clase en el stack trace, útil al
# leerlo con build/symbols (--split-debug-info).
-keepnames class * extends java.lang.Throwable
