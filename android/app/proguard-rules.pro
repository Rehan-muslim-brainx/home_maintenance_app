# Plugin entry points (local notifications).
-keep class com.dexterous.** { *; }

# Flutter embedding shrink rules are applied automatically via
# packages/flutter_tools/gradle/flutter_proguard_rules.pro.
# Avoid broad `-keep class io.flutter.**` rules: they pin
# PlayStoreDeferredComponentManager and require Play Core on the classpath
# even when deferred components are not used.
