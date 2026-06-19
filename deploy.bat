@echo off
echo ==========================================
echo   محاكي كأس العالم 2026 - النشر على Firebase
echo ==========================================
echo.

echo [1/4] تسجيل الدخول إلى Firebase...
call firebase login
if %errorlevel% neq 0 (
    echo فشل تسجيل الدخول! حاول مرة أخرى.
    pause
    exit /b 1
)
echo تم تسجيل الدخول بنجاح!
echo.

echo [2/4] تهيئة المشروع...
call flutterfire configure --project=world-cup-2026
if %errorlevel% neq 0 (
    echo فشل التهيئة! حاول مرة أخرى.
    pause
    exit /b 1
)
echo تم تهيئة المشروع بنجاح!
echo.

echo [3/4] بناء التطبيق للويب...
call flutter build web --release
if %errorlevel% neq 0 (
    echo فشل البناء! حاول مرة أخرى.
    pause
    exit /b 1
)
echo تم البناء بنجاح!
echo.

echo [4/4] النشر على Firebase Hosting...
call firebase deploy --only hosting
if %errorlevel% neq 0 (
    echo فشل النشر! حاول مرة أخرى.
    pause
    exit /b 1
)
echo.
echo ==========================================
echo   تم النشر بنجاح! 🎉
echo   افتح Firebase Console واخذ الرابط
echo ==========================================
pause
