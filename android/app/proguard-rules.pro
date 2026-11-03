# R8 rules for release builds.
#
# Flutter, Firebase and the other plugins ship their own consumer rules; Dart
# code is AOT-compiled and unaffected by R8. Add rules here only for native
# code that is reached via reflection.

# Keep line numbers for readable native stack traces in Crashlytics, while
# hiding the original source file names.
-keepattributes SourceFile,LineNumberTable
-renamesourcefileattribute SourceFile
