# meluhlahimIDF · by Levy-Platform

פלטפורמה (אפליקציה + אתר) לדיווח בזמן אמת על מ"צ / רס"ר, כדי שחיילים יידעו אם האזור "נקי".
בנויה ב-**Flutter** (iOS · Android · Web) על גבי **Firebase**, בארכיטקטורת Clean Architecture.

## יכולות
- 🔐 הרשמה/התחברות (שם משתמש + אימייל + סיסמה)
- 📍 רישום לבסיסים / תחנות, צפייה בסטטוס בזמן אמת (נקי / מ"צ פעיל)
- 🗺️ מפה חיה עם סטטוס צבעוני לכל מיקום
- 🧭 אזורים בתוך כל מיקום ("שג צפון", "שג דרום"...)
- ⚡ דיווח ב-3 שלבים (מיקום→אזור→סוג) + דיווח אנונימי
- 👍 הצבעות שמאריכות/מקצרות את תוקף הדיווח (תוקף דינמי)
- 🔥 Heatmap היסטורי — מתי מ"צ הכי פעיל בכל מיקום
- 🏆 נקודות, דרגות, לוח מובילים, תג "מדווח מאומת"
- 🛠️ לוח ניהול (Web) לאישור בסיסים וניהול דיווחים
- 🔔 התראות Push למנויי מיקום (FCM)

## ארכיטקטורה
```
lib/
  core/        theme · router · DI providers · utils · errors
  shared/      domain (entities · repositories) · data (models · repos · datasources) · widgets
  features/    auth · home · map · locations · reports · heatmap · leaderboard · profile · admin
functions/     Cloud Functions (TypeScript): expiry · voting · points · heatmap · verified
```
- **State:** Riverpod · **Navigation:** GoRouter · **FP/Errors:** fpdart (`Either`)
- כל הלוגיקה הרגישה (נקודות, תוקף, סטטוס) מחושבת ב-Cloud Functions; הלקוח לא יכול לזייף ניקוד.

## הקמה ראשונית (חד-פעמי)

### 1. תלויות
```bash
flutter pub get
```

### 2. חיבור פרויקט Firebase אמיתי
הקבצים `lib/firebase_options.dart`, מפתחות Maps ו-`google-services.json` כרגע **placeholder**.
```bash
dart pub global activate flutterfire_cli
firebase login
flutterfire configure          # יוצר firebase_options.dart + google-services.json + GoogleService-Info.plist
```

### 3. מפתחות Google Maps
- **Web:** `web/index.html` → החלף `REPLACE_ME_MAPS_BROWSER_KEY`
- **Android:** `android/app/src/main/AndroidManifest.xml` → החלף `REPLACE_ME_MAPS_ANDROID_KEY`
- **iOS:** הוסף `GMSServices.provideAPIKey("...")` ל-`ios/Runner/AppDelegate.swift`

### 4. iOS (בפעם הראשונה)
ב-`ios/Podfile` קבע `platform :ios, '13.0'` (נדרש ל-Firebase), ואז `cd ios && pod install`.

## הרצה
```bash
flutter run -d chrome          # אתר
flutter run                    # מכשיר/אמולטור
```

## פיתוח מול אמולטור Firebase
```bash
cd functions && npm install && npm run build && cd ..
firebase emulators:start --only firestore,functions,auth
```

## פריסה
```bash
# חוקי אבטחה + אינדקסים + פונקציות
firebase deploy --only firestore:rules,firestore:indexes,functions
# אתר
flutter build web --release && firebase deploy --only hosting
```

## הרשאת אדמין
לוח הניהול (`/admin`) נגיש רק למשתמשים שקיים עבורם מסמך ב-`admins/{uid}`.
צור ידנית ב-Firestore: `admins/<uid>` עם `{ grantedAt, grantedBy }`.

## פרמטרים מתכווננים (Remote Config)
`max_report_age_minutes`, `upvote_bonus_minutes`, `downvote_penalty_minutes`,
`clean_report_threshold`, `verified_min_reports`, `verified_min_accuracy` — ניתן לשנות בלי עדכון אפליקציה.

---
© Levy-Platform
