# מדריך התקנה – מה שרק אתה יכול לעשות

כל הקוד, ה-workflows וההגדרות כבר מוכנים ב-repo. נשארו רק פעולות שדורשות חשבון, תשלום או אימות זהות שלך.
סה"כ: בערך שעה–שעה וחצי.

יש שני מסלולים:
- **🆓 מסלול חינמי** (מומלץ לבדיקות ולתיק עבודות): רץ על המחשב שלך, AI של Groq, מספר הבדיקה של Meta. אפס עלות, בלי כרטיס אשראי. [קפוץ למסלול החינמי ↓](#-מסלול-חינמי--על-המחשב-שלך)
- **🖥️ מסלול שרת** (ללקוח אמיתי, 24/7): שרת VPS + OpenAI. ממשיך כאן למטה.

---

## ✅ צ'קליסט

- [ ] 1. שרת VPS (15 דק')
- [ ] 2. דומיין שמצביע לשרת (5 דק')
- [ ] 3. מפתח OpenAI (5 דק')
- [ ] 4. אפליקציית Meta + וואטסאפ (20–30 דק')
- [ ] 5. התקנה בפקודה אחת (10 דק')
- [ ] 6. חיבור ה-webhook ב-Meta ובדיקה (5 דק')
- [ ] 7. (אופציונלי) תבנית תזכורת + טוקן קבוע

---

## 1. שרת VPS
- ספק: Hetzner / DigitalOcean / Vultr – מה שנוח.
- מפרט: Ubuntu 24.04, לפחות 2GB RAM.
- שמור את כתובת ה-IP ואת הסיסמה / מפתח ה-SSH.

## 2. דומיין
- **יש לך דומיין:** הוסף רשומת `A` – למשל `bot.yourdomain.com` → ה-IP של השרת.
- **אין לך:** היכנס ל-[duckdns.org](https://www.duckdns.org), התחבר עם גוגל, צור תת-דומיין (למשל `avraham-bot`) ושים בו את ה-IP. הדומיין יהיה `avraham-bot.duckdns.org`.
- חשוב שהדומיין יצביע לשרת **לפני** ההתקנה, אחרת תעודת ה-HTTPS לא תונפק.

## 3. מפתח OpenAI
1. [platform.openai.com](https://platform.openai.com) → Billing → הוסף קרדיט (כמה דולרים מספיקים לדמו).
2. API keys → Create new secret key → שמור אותו.

## 4. Meta + וואטסאפ
1. [developers.facebook.com](https://developers.facebook.com) → My Apps → **Create App** → סוג **Business**.
2. בתוך האפליקציה: Add product → **WhatsApp** → Set up.
3. במסך **API Setup** תקבל:
   - **Temporary access token** → זה `WA_ACCESS_TOKEN` (תקף 24 שעות – מספיק לבדיקה ראשונה, ראה שלב 7 לטוקן קבוע)
   - **Phone number ID** (של מספר הבדיקה שמטא נותנת) → זה `WA_PHONE_NUMBER_ID`
4. באותו מסך, תחת "To" → **הוסף את מספר הטלפון שלך** כנמען מאושר (מספר בדיקה יכול לשלוח רק לעד 5 מספרים מאושרים). אשר עם הקוד שתקבל בוואטסאפ.

> לדמו מספיק מספר הבדיקה של Meta. מספר אמיתי של לקוח מחברים אחר כך באותו מסך (Add phone number).

## 5. התקנה
```bash
ssh root@<IP>
git clone https://github.com/stato10/whatsapp-ai-agent.git
cd whatsapp-ai-agent
cp infra/.env.example infra/.env
nano infra/.env
```
מלא ב-`.env`:

| שדה | מה לשים |
|---|---|
| `DOMAIN` | הדומיין משלב 2 (בלי https) |
| `EMAIL` | האימייל שלך |
| `WA_ACCESS_TOKEN` | הטוקן משלב 4 |
| `WA_PHONE_NUMBER_ID` | ה-Phone number ID משלב 4 |
| `WA_VERIFY_TOKEN` | כל מחרוזת אקראית שתבחר (תצטרך אותה בשלב 6) |
| `OWNER_PHONE` | המספר שלך, בפורמט `9725XXXXXXXX` (בלי + ובלי 0) |
| `OPENAI_API_KEY` | המפתח משלב 3 |

שמור (Ctrl+O, Enter, Ctrl+X) והרץ:
```bash
sudo bash scripts/install.sh
```
הסקריפט מתקין הכל, מייבא את ה-workflows ומפעיל אותם. בסוף הוא מדפיס את כתובת ה-webhook וה-verify token.

## 6. חיבור ה-webhook ובדיקה
1. פתח `https://<הדומיין>` וצור משתמש מנהל ב-n8n.
2. ב-Meta: WhatsApp → **Configuration** → Webhook → Edit:
   - Callback URL: `https://<הדומיין>/webhook/whatsapp`
   - Verify token: מה ששמת ב-`WA_VERIFY_TOKEN`
   - Verify and save
3. באותו מסך, Webhook fields → **messages** → Subscribe.
4. שלח מהטלפון שלך הודעה למספר הבדיקה: "היי, יש תור פנוי מחר?" 🎉

אם אין תשובה: ב-n8n → Executions תראה בדיוק באיזה שלב זה נעצר.

## 7. אופציונלי – לפני שמראים ללקוח
**טוקן קבוע** (הזמני פג אחרי 24 שעות):
business.facebook.com → Settings → Users → **System users** → Add (Admin) → Assign assets → בחר את האפליקציה (Full control) → **Generate token** → Never expires → הרשאות `whatsapp_business_messaging` + `whatsapp_business_management`.
עדכן את `WA_ACCESS_TOKEN` ב-`.env` והרץ שוב `sudo bash scripts/install.sh`.

**תבנית לתזכורות** (וואטסאפ מאפשר הודעה חופשית רק עד 24 שעות אחרי ההודעה האחרונה של הלקוח; מעבר לזה – רק תבנית מאושרת):
WhatsApp Manager → Message templates → Create → קטגוריה **Utility** → שם `appointment_reminder` → שפה **Hebrew** → גוף ההודעה:
```
היי {{1}}, תזכורת לתור שלך ב-{{2}} בשעה {{3}}. אם צריך לשנות – פשוט תכתוב/י כאן 🙏
```

---

## 🆓 מסלול חינמי – על המחשב שלך

אותו בוט בדיוק, בלי שרת, בלי דומיין ובלי תשלום.
**ההבדלים:** הבוט עונה רק כשהמחשב דולק ו-Docker רץ, ולמודל החינמי יש מגבלת שימוש יומית (מספיקה לבדיקות ולהדגמות).

### א. Docker Desktop (10 דק')
- התקן מ-[docker.com/products/docker-desktop](https://www.docker.com/products/docker-desktop/) והפעל אותו.
- **Windows:** במהלך ההתקנה בחר WSL 2. אחר כך פתח את **Ubuntu** מתפריט התחל (אם אין: בטרמינל `wsl --install`, ואתחול) – כל הפקודות למטה רצות בחלון ה-Ubuntu.
- **Mac:** כל הפקודות רצות ב-Terminal.

### ב. מפתח Groq – AI חינמי (3 דק')
1. [console.groq.com](https://console.groq.com) → התחבר עם גוגל.
2. **API Keys** → Create API Key → שמור אותו.
3. בדוק ב-**Models** שהמודלים `llama-3.3-70b-versatile` (שיחה) ו-`whisper-large-v3` (הודעות קוליות) עדיין ברשימה. אם הוחלפו – קח את הדגם המקביל ועדכן בשלב ד.

### ג. Meta + וואטסאפ
בדיוק כמו [שלב 4](#4-meta--וואטסאפ) – מספר הבדיקה של Meta חינמי.

### ד. התקנה (10 דק')
```bash
git clone https://github.com/stato10/whatsapp-ai-agent.git
cd whatsapp-ai-agent
cp infra/.env.example infra/.env
nano infra/.env
```
מלא את אותם שדות כמו ב[שלב 5](#5-התקנה), **חוץ מ-`DOMAIN` ו-`EMAIL`** (לא צריך). ב-`OPENAI_API_KEY` שים את מפתח ה-Groq, ושנה את שלוש השורות האלה:
```
OPENAI_BASE_URL=https://api.groq.com/openai/v1
OPENAI_MODEL=llama-3.3-70b-versatile
OPENAI_TRANSCRIBE_MODEL=whisper-large-v3
```
שמור והרץ (בלי sudo):
```bash
bash scripts/install.sh --local
```
הסקריפט מעלה את המערכת וגם **מנהרה חינמית של Cloudflare** שנותנת כתובת HTTPS ציבורית (משהו כמו `https://xxx-yyy.trycloudflare.com`). בסוף הוא מדפיס את ה-Callback URL וה-Verify token.

### ה. חיבור ובדיקה
1. פתח `http://localhost:5678` וצור משתמש מנהל ב-n8n.
2. ב-Meta → WhatsApp → Configuration → Webhook: הדבק את ה-Callback URL וה-Verify token שהסקריפט הדפיס → Verify and save → Subscribe ל-**messages**.
3. שלח הודעה מהטלפון למספר הבדיקה 🎉

> ⚠️ **כתובת המנהרה משתנה** בכל פעם שהיא מופעלת מחדש (למשל אחרי אתחול המחשב). אז מריצים `bash scripts/tunnel-url.sh` ומדביקים את הכתובת החדשה ב-Meta (עם `/webhook/whatsapp` בסוף).

### מה עולה כסף אם ממשיכים לפרודקשן
- **שרת 24/7:** Oracle Cloud Always Free נותן שרת חינמי (דורש כרטיס אשראי לאימות בלבד), או VPS ב-~5$ לחודש → עוברים ל[מסלול השרת](#1-שרת-vps).
- **וואטסאפ:** מענה ללקוח שכתב לבוט – חינם. תזכורות/מעקב שנשלחים יותר מ-24 שעות אחרי ההודעה האחרונה של הלקוח – כמה אגורות להודעה (תבנית מאושרת).
- **AI:** ל-Groq יש מגבלת קצב. ללקוח עם הרבה פניות עדיף OpenAI (`gpt-5-mini` – זול מאוד, ומדויק יותר בעברית).

---

## התאמה ללקוח חדש
1. ערוך את `knowledge/business.md` – כל המידע על העסק (שעות, מחירים, שאלות נפוצות).
2. אם צריך – ערוך את `prompts/system-prompt.md` (טון, תהליך).
3. שעות התורים ואורך טיפול מוגדרים בכלים `check_availability` / `book_appointment` (08:00–18:15, כל 45 דק', ראשון–חמישי). לשינוי: `workflows/01-whatsapp-agent.json` או ישירות ב-n8n.
4. `sudo bash scripts/load-content.sh` – הבוט משתמש בטקסט החדש מההודעה הבאה.

## פקודות שימושיות
```bash
cd whatsapp-ai-agent
docker compose -f infra/docker-compose.yml --env-file infra/.env logs -f n8n   # לוגים
docker compose -f infra/docker-compose.yml --env-file infra/.env exec postgres psql -U bot -d bot   # מסד הנתונים
# לשחרר לקוח מ"מצב נציג" לפני שעברו 24 שעות:
#   UPDATE contacts SET takeover_at = NULL, status = 'qualified' WHERE phone = '9725XXXXXXXX';
```
