# macro-onepager-config — דף "מדדי אג"ח" (אתר סטטי)

## מה זה עושה
דף web סטטי (`index.html`) שמציג מדדי אג"ח (ת"א-בונד, ת"א-ממשל, כל-בונד): תשואה, מח"מ, מרווח ודירוג ממוצע.
הנתונים ב-`data/bond_indices.json`, ונבנים ע"י `scripts/build_bond_indices.py` מאתר Bizportal (HTTP פשוט, ללא מפתחות).

## איך מפעילים במחשב
- לצפייה: פתחו `index.html` בדפדפן (או `python -m http.server` בתיקייה).
- לבנייה מחדש של הנתונים: `pip install requests beautifulsoup4` ואז `python scripts/build_bond_indices.py`.

## סודות
אין. (המאגר ציבורי – לא להכניס לכאן מפתחות.)

## ענן
- האתר מתארח ב-GitHub Pages: https://brodi1977.github.io/macro-onepager-config/
- `.github/workflows/bond_indices.yml`: הרצה ידנית בלבד (Actions → Run workflow). ההרצה המתוזמנת בוטלה ב-10/12/2026, כי Bizportal חוסם את GitHub. אם הריצה מצליחה, היא עושה commit אוטומטי ל-`data/bond_indices.json`.
- הרצה ידנית: GitHub → Actions → "Bond indices data" → Run workflow.
- עדכון הדף: ערכו `index.html`, commit ו-push ל-`main` – Pages מתעדכן אוטומטית.

## גיבוי מקומי (כש-Bizportal חוסם את GitHub)
Bizportal מחזיר 403 לשרתים של GitHub, ולכן הנתונים מתעדכנים ממשימה ב-Windows בשם `BondIndicesLocalFallback`. היא רצה בימים ב'–ו' (ימי המסחר בבורסה מ-2026) ב-21:00, ואם המחשב היה כבוי, ברגע שיידלק. המשימה בונה בכל יום, אלא אם הייתה באותו יום ריצה ידנית בענן שהצליחה.
- היא בודקת את הריצה האחרונה של ה-workflow בענן. אם היא הצליחה – לא עושה כלום. אם נכשלה – בונה את הנתונים במחשב, עושה commit ו-push.
- הסקריפט: `scripts/local_fallback.ps1` (דורש `gh` מחובר ל-GitHub, ו-Python עם `requests`/`beautifulsoup4`: משתמש ב-venv של `macro_onepager_project`). יומן: `%LOCALAPPDATA%\bond-indices-fallback.log`.
- הרצה ידנית: `powershell -File scripts\local_fallback.ps1` (או `-Force` לבנייה בלי קשר לענן, `-NoPush` בלי דחיפה).
- בלי המחשב הדלוק – המשימה לא תרוץ, וכשהענן נחסם הדף יציג נתונים ישנים. הדוח היומי לא מושפע.
- עמידות הסקריפט: אם עמוד רשימת המדדים חסום, נלקחת הרשימה מקובץ הנתונים האחרון. אם טבלת האג"ח חסומה, התשואה/מח"מ/מרווח נלקחים מעמודי ההרכב עצמם. עמוד הרכב שנכשל (Bizportal מחזיר לפעמים עמוד חלקי) מנוסה שוב כמה פעמים. מדד שעדיין נכשל שומר את הנתון הקודם ומסומן בדף ב-🕓 עם תאריך הנתון.
- אם 5 המדדים הראשונים מחזירים 403, הריצה בענן נעצרת מיד (במקום שעתיים של ניסיונות) והגיבוי המקומי משלים בערב. נכון ל-12/2026 Bizportal חוסם את GitHub לחלוטין, כך שבפועל הנתונים מתעדכנים רק מהגיבוי המקומי.
- ביטול: `Unregister-ScheduledTask BondIndicesLocalFallback -Confirm:$false`.
