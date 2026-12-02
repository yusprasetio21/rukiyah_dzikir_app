$xml = New-Object System.Xml.XmlDocument
$xml.AppendChild($xml.CreateXmlDeclaration('1.0', 'utf-8', $null))
$manifest = $xml.CreateElement('manifest', 'http://schemas.android.com/apk/res/android')
$xml.AppendChild($manifest)

# Permissions
$perms = @(
    'android.permission.INTERNET',
    'android.permission.ACCESS_COARSE_LOCATION',
    'android.permission.ACCESS_FINE_LOCATION',
    'android.permission.VIBRATE',
    'android.permission.WAKE_LOCK',
    'android.permission.RECEIVE_BOOT_COMPLETED',
    'android.permission.POST_NOTIFICATIONS',
    'android.permission.SCHEDULE_EXACT_ALARM',
    'android.permission.USE_EXACT_ALARM',
    'android.permission.USE_FULL_SCREEN_INTENT'
)
foreach ($p in $perms) {
    $perm = $xml.CreateElement('uses-permission', 'http://schemas.android.com/apk/res/android')
    $perm.SetAttribute('name', 'http://schemas.android.com/apk/res/android', $p)
    $manifest.AppendChild($perm)
}

# Application
$app = $xml.CreateElement('application', 'http://schemas.android.com/apk/res/android')
$app.SetAttribute('label', 'http://schemas.android.com/apk/res/android', 'Rukiyah & Dzikir')
$app.SetAttribute('name', 'http://schemas.android.com/apk/res/android', '${applicationName}')
$app.SetAttribute('icon', 'http://schemas.android.com/apk/res/android', '@mipmap/ic_launcher')
$app.SetAttribute('largeHeap', 'http://schemas.android.com/apk/res/android', 'true')
$manifest.AppendChild($app)

# MainActivity
$activity = $xml.CreateElement('activity', 'http://schemas.android.com/apk/res/android')
$activity.SetAttribute('name', 'http://schemas.android.com/apk/res/android', '.MainActivity')
$activity.SetAttribute('exported', 'http://schemas.android.com/apk/res/android', 'true')
$activity.SetAttribute('launchMode', 'http://schemas.android.com/apk/res/android', 'singleTop')
$activity.SetAttribute('taskAffinity', 'http://schemas.android.com/apk/res/android', '')
$activity.SetAttribute('theme', 'http://schemas.android.com/apk/res/android', '@style/LaunchTheme')
$activity.SetAttribute('configChanges', 'http://schemas.android.com/apk/res/android', 'orientation|keyboardHidden|keyboard|screenSize|smallestScreenSize|locale|layoutDirection|fontScale|screenLayout|density|uiMode')
$activity.SetAttribute('hardwareAccelerated', 'http://schemas.android.com/apk/res/android', 'true')
$activity.SetAttribute('windowSoftInputMode', 'http://schemas.android.com/apk/res/android', 'adjustResize')
$app.AppendChild($activity)

# NormalTheme meta-data
$meta1 = $xml.CreateElement('meta-data', 'http://schemas.android.com/apk/res/android')
$meta1.SetAttribute('name', 'http://schemas.android.com/apk/res/android', 'io.flutter.embedding.android.NormalTheme')
$meta1.SetAttribute('resource', 'http://schemas.android.com/apk/res/android', '@style/NormalTheme')
$activity.AppendChild($meta1)

# Intent filter for MainActivity
$intent1 = $xml.CreateElement('intent-filter', 'http://schemas.android.com/apk/res/android')
$action1 = $xml.CreateElement('action', 'http://schemas.android.com/apk/res/android')
$action1.SetAttribute('name', 'http://schemas.android.com/apk/res/android', 'android.intent.action.MAIN')
$intent1.AppendChild($action1)
$cat1 = $xml.CreateElement('category', 'http://schemas.android.com/apk/res/android')
$cat1.SetAttribute('name', 'http://schemas.android.com/apk/res/android', 'android.intent.category.LAUNCHER')
$intent1.AppendChild($cat1)
$activity.AppendChild($intent1)

# flutterEmbedding meta-data
$meta2 = $xml.CreateElement('meta-data', 'http://schemas.android.com/apk/res/android')
$meta2.SetAttribute('name', 'http://schemas.android.com/apk/res/android', 'flutterEmbedding')
$meta2.SetAttribute('value', 'http://schemas.android.com/apk/res/android', '2')
$app.AppendChild($meta2)

# PrayerPopupActivity
$activity2 = $xml.CreateElement('activity', 'http://schemas.android.com/apk/res/android')
$activity2.SetAttribute('name', 'http://schemas.android.com/apk/res/android', '.PrayerPopupActivity')
$activity2.SetAttribute('exported', 'http://schemas.android.com/apk/res/android', 'false')
$activity2.SetAttribute('excludeFromRecents', 'http://schemas.android.com/apk/res/android', 'true')
$activity2.SetAttribute('launchMode', 'http://schemas.android.com/apk/res/android', 'singleTop')
$activity2.SetAttribute('showWhenLocked', 'http://schemas.android.com/apk/res/android', 'true')
$activity2.SetAttribute('turnScreenOn', 'http://schemas.android.com/apk/res/android', 'true')
$activity2.SetAttribute('theme', 'http://schemas.android.com/apk/res/android', '@android:style/Theme.Translucent.NoTitleBar')
$app.AppendChild($activity2)

# PrayerAlarmReceiver
$receiver1 = $xml.CreateElement('receiver', 'http://schemas.android.com/apk/res/android')
$receiver1.SetAttribute('name', 'http://schemas.android.com/apk/res/android', '.PrayerAlarmReceiver')
$receiver1.SetAttribute('exported', 'http://schemas.android.com/apk/res/android', 'false')
$app.AppendChild($receiver1)

# BootReceiver
$receiver2 = $xml.CreateElement('receiver', 'http://schemas.android.com/apk/res/android')
$receiver2.SetAttribute('name', 'http://schemas.android.com/apk/res/android', '.BootReceiver')
$receiver2.SetAttribute('exported', 'http://schemas.android.com/apk/res/android', 'false')
$app.AppendChild($receiver2)

$intent2 = $xml.CreateElement('intent-filter', 'http://schemas.android.com/apk/res/android')
$actions = @('android.intent.action.BOOT_COMPLETED', 'android.intent.action.MY_PACKAGE_REPLACED', 'android.app.action.SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED')
foreach ($a in $actions) {
    $act = $xml.CreateElement('action', 'http://schemas.android.com/apk/res/android')
    $act.SetAttribute('name', 'http://schemas.android.com/apk/res/android', $a)
    $intent2.AppendChild($act)
}
$receiver2.AppendChild($intent2)

# Queries
$queries = $xml.CreateElement('queries', 'http://schemas.android.com/apk/res/android')
$manifest.AppendChild($queries)
$intent3 = $xml.CreateElement('intent', 'http://schemas.android.com/apk/res/android')
$queries.AppendChild($intent3)
$action3 = $xml.CreateElement('action', 'http://schemas.android.com/apk/res/android')
$action3.SetAttribute('name', 'http://schemas.android.com/apk/res/android', 'android.intent.action.PROCESS_TEXT')
$intent3.AppendChild($action3)
$data = $xml.CreateElement('data', 'http://schemas.android.com/apk/res/android')
$data.SetAttribute('mimeType', 'http://schemas.android.com/apk/res/android', 'text/plain')
$intent3.AppendChild($data)

$xml.Save('android/app/src/main/AndroidManifest.xml')
Write-Host 'AndroidManifest.xml generated successfully with proper namespaces'