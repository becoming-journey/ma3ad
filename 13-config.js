// ============================================================
// إعدادات التطبيق — كل ما قد يتغيّر لاحقًا موجود هنا فقط
// لتغيير اسم التطبيق: عدّل BRAND_NAME فقط
// ============================================================
const APP_CONFIG = {
  BRAND_NAME: 'ميعاد',          // اسم التطبيق (placeholder — يتغيّر من هذا السطر فقط)
  SUPABASE_URL: 'https://ffwsfoorfdrmpjupdhee.supabase.co',
  SUPABASE_ANON_KEY: 'sb_publishable_IlSzZvxsRUmCxDPKC9xuCA_VdZtMRTa',
  BOOKING_DAYS_AHEAD: 28,                 // كم يوم قادم يظهر للحجز
  SLOT_STEP_MINUTES: 15,                  // دقة اختيار وقت البداية بالدقائق
  SW_CACHE_VERSION: 'v1',                 // يُرفع رقمه مع كل تعديل (انظر sw.js)
};
