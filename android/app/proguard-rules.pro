# Razorpay Flutter official Proguard rules.
# Flutter release builds enable R8 shrinking. Without these rules the
# Razorpay checkout WebView bridge is stripped and Checkout opens blank.
-keepattributes *Annotation*
-dontwarn com.razorpay.**
-keep class com.razorpay.** {*;}
-optimizations !method/inlining/
-keepclasseswithmembers class * {
  public void onPayment*(...);
}

# google_mlkit_text_recognition references optional language script packs
# that are not bundled. Keep R8 from failing on these optional classes.
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**
