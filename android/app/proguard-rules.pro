# The ads SDK pulls in WorkManager 2.7 with Room 2.2.5. Room creates
# WorkDatabase_Impl through reflection, but its bundled rule keeps only the
# class; R8 full mode (the default since AGP 8) then strips the constructor
# and the release build crashes on start. Newer Room versions ship this rule.
-keep class * extends androidx.room.RoomDatabase {
    <init>();
}
