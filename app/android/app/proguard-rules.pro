# Aturan untuk build rilis (R8).
# flutter_local_notifications menyimpan pengingat terjadwal dengan Gson agar
# bisa dijadwalkan lagi setelah HP dihidupkan ulang. Gson membaca kelas lewat
# refleksi, jadi kelas-kelas itu tidak boleh dibuang atau diganti namanya.
# Sumber: README plugin dan contoh aturan di repositori Gson.

-keepattributes Signature
-keepattributes *Annotation*
-dontwarn sun.misc.**

-keep class * extends com.google.gson.TypeAdapter
-keep class * implements com.google.gson.TypeAdapterFactory
-keep class * implements com.google.gson.JsonSerializer
-keep class * implements com.google.gson.JsonDeserializer
-keepclassmembers,allowobfuscation class * {
  @com.google.gson.annotations.SerializedName <fields>;
}
-keep,allowobfuscation,allowshrinking class com.google.gson.reflect.TypeToken
-keep,allowobfuscation,allowshrinking class * extends com.google.gson.reflect.TypeToken

# Model notifikasi milik plugin yang disimpan dengan Gson.
-keep class com.dexterous.** { *; }
