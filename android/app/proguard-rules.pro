# Retain source positions for retracing release crashes with mapping.txt.
-keepattributes SourceFile,LineNumberTable

# Flutter's registrant has @Keep. Let each plugin supply its own consumer
# rules so R8 can still optimize and rename the remaining classes.
