# MONEY MATE — แอปจัดการการเงินส่วนบุคคล

โปรเจกต์ Flutter สำหรับ Android/iOS/Web เชื่อมต่อ Supabase Auth และ PostgreSQL

## สถานะฐานข้อมูล

สร้าง Supabase project ใหม่ชื่อ `money-mate` (region: Singapore / ap-southeast-1) และติดตั้ง schema เรียบร้อยแล้ว

- Project URL: `https://svhorhubpznhxviuabep.supabase.co`
- Tables: `profiles`, `categories`, `transactions`, `budgets`, `savings_goals`
- RLS: เปิดใช้งานครบทั้ง 5 ตาราง
- Default categories: 10 รายการ
- Security check: ไม่พบ warning ระดับ warning/critical จาก Supabase security checks

แอปตั้งค่า URL และ Publishable Key ไว้ใน `lib/config/supabase_config.dart` แล้ว คีย์นี้เป็น publishable key สำหรับ client app เท่านั้น ห้ามนำ secret/service-role key มาใส่ในแอป

## ฟังก์ชันในแอป

- สมัครสมาชิก / เข้าสู่ระบบด้วยอีเมลและรหัสผ่าน
- สร้างโปรไฟล์ผู้ใช้เมื่อสมัครสมาชิก
- ส่งอีเมลรีเซ็ตรหัสผ่าน
- บันทึกรายรับและรายจ่าย พร้อมวันที่และหมายเหตุ
- แก้ไข / ลบรายการ
- ค้นหาและกรองรายการ
- สรุปรายรับ รายจ่าย และยอดคงเหลือ
- ตั้งงบประมาณ และจัดการเป้าหมายการออม
- แยกข้อมูลของแต่ละบัญชีด้วย Row Level Security (RLS)

## เริ่มต้นใช้งาน

ต้องติดตั้ง Flutter SDK, Android Studio และ Android SDK ให้เรียบร้อยก่อน

```bash
flutter doctor
flutter pub get
dart format lib test
flutter analyze
flutter test
```

## สร้าง APK

ค่าการเชื่อมต่อ Supabase ตั้งไว้ในแอปแล้ว สามารถ build ได้ด้วย:

```bash
flutter build apk --release
```

ไฟล์ APK จะอยู่ที่:

```text
build/app/outputs/flutter-apk/app-release.apk
```

หากต้องการเปลี่ยน Supabase project ให้กำหนดค่าตอน build:

```bash
flutter build apk --release \
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT_REF.supabase.co \
  --dart-define=SUPABASE_PUBLISHABLE_KEY=sb_publishable_YOUR_KEY
```

## ทดสอบก่อนใช้งานจริง

1. ติดตั้ง APK บนมือถือ Android
2. สมัครบัญชีทดสอบด้วยอีเมลที่ใช้งานได้
3. หากเปิด Email Confirmation ไว้ ให้ยืนยันอีเมลก่อนเข้าสู่ระบบ
4. ทดลองเพิ่ม แก้ไข ลบรายการรายรับ/รายจ่าย
5. ทดลองตั้งงบประมาณและสร้างเป้าหมายการออม
6. สมัครอีกบัญชีหนึ่งเพื่อตรวจสอบว่าไม่เห็นข้อมูลของบัญชีแรก

ตั้งค่า Email Confirmation, SMTP และ Redirect URLs ใน Supabase Auth ให้เหมาะกับการเผยแพร่จริงก่อนเปิดให้ผู้ใช้ทั่วไปสมัคร

## อัปโหลดขึ้น GitHub

สร้าง repository ใหม่ แล้วอัปโหลดเนื้อหาทั้งหมดในโฟลเดอร์โปรเจกต์นี้ (ไม่ต้องอัปโหลดไฟล์ `build/`, `.dart_tool/` หรือ `android/local.properties`)

ก่อนเผยแพร่ ให้ตั้งค่า signing key ของ Android สำหรับ release build และเก็บ keystore/password ไว้นอก GitHub หากจะส่งอัปเดต APK ให้ผู้ใช้เดิม ต้องใช้ signing key เดิมทุกครั้ง

## โครงสร้างฐานข้อมูล

ไฟล์ SQL สำหรับติดตั้ง schema อยู่ที่:

`supabase/migrations/202612180001_money_mate_schema.sql`

ไฟล์นี้ใช้สำหรับติดตั้งใน Supabase project ใหม่หรือสำรองโครงสร้างฐานข้อมูลเท่านั้น ไม่จำเป็นต้องรันซ้ำใน project ที่ตั้งค่าไว้แล้ว
