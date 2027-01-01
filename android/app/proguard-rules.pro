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
