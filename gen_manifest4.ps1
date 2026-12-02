$xml = New-Object System.Xml.XmlDocument
$xml.AppendChild($xml.CreateXmlDeclaration('1.0', 'utf-8', $null))
$manifest = $xml.CreateElement('manifest')
$manifest.SetAttribute('xmlns:android', 'http://schemas.android.com/apk/res/android')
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
    $perm = $xml.CreateElement('uses-permission')
    $perm.SetAttribute('android:name', $p)
    $manifest.AppendChild($perm)
}

# Application
$app = $xml.CreateElement('application')
$app.SetAttribute('android:label', 'Rukiyah & Dzikir')
$app.SetAttribute('android:name', '${applicationName}')
$app.SetAttribute('android:icon', '@mipmap/ic_launcher')
$app.SetAttribute('android:largeHeap', 'true')
$manifest.AppendChild($app)

# MainActivity
$activity = $xml.CreateElement('activity')
$activity.SetAttribute('android:name', '.MainActivity')
$activity.SetAttribute('android:exported', 'true')
$activity.SetAttribute('android:launchMode', 'singleTop')
$activity.SetAttribute('android:taskAffinity', '')
$activity.SetAttribute('android:theme', '@style/LaunchTheme')
$activity.SetAttribute('android:configChanges', 'orientation|keyboardHidden|keyboard|screenSize|smallestScreenSize|locale|layoutDirection|fontScale|screenLayout|density|uiMode')
$activity.SetAttribute('android:hardwareAccelerated', 'true')
$activity.SetAttribute('android:windowSoftInputMode', 'adjustResize')
$app.AppendChild($activity)

# NormalTheme meta-data
$meta1 = $xml.CreateElement('meta-data')
$meta1.SetAttribute('android:name', 'io.flutter.embedding.android.NormalTheme')
$meta1.SetAttribute('android:resource', '@style/NormalTheme')
$activity.AppendChild($meta1)

# Intent filter for MainActivity
$intent1 = $xml.CreateElement('intent-filter')
$action1 = $xml.CreateElement('action')
$action1.SetAttribute('android:name', 'android.intent.action.MAIN')
$intent1.AppendChild($action1)
$cat1 = $xml.CreateElement('category')
$cat1.SetAttribute('android:name', 'android.intent.category.LAUNCHER')
$intent1.AppendChild($cat1)
$activity.AppendChild($intent1)

# flutterEmbedding meta-data
$meta2 = $xml.CreateElement('meta-data')
$meta2.SetAttribute('android:name', 'flutterEmbedding')
$meta2.SetAttribute('android:value', '2')
$app.AppendChild($meta2)

# PrayerPopupActivity
$activity2 = $xml.CreateElement('activity')
$activity2.SetAttribute('android:name', '.PrayerPopupActivity')
$activity2.SetAttribute('android:exported', 'false')
$activity2.SetAttribute('android:excludeFromRecents', 'true')
$activity2.SetAttribute('android:launchMode', 'singleTop')
$activity2.SetAttribute('android:showWhenLocked', 'true')
$activity2.SetAttribute('android:turnScreenOn', 'true')
$activity2.SetAttribute('android:theme', '@android:style/Theme.Translucent.NoTitleBar')
$app.AppendChild($activity2)

# PrayerAlarmReceiver
$receiver1 = $xml.CreateElement('receiver')
$receiver1.SetAttribute('android:name', '.PrayerAlarmReceiver')
$receiver1.SetAttribute('android:exported', 'false')
$app.AppendChild($receiver1)

# BootReceiver
$receiver2 = $xml.CreateElement('receiver')
$receiver2.SetAttribute('android:name', '.BootReceiver')
$receiver2.SetAttribute('android:exported', 'false')
$app.AppendChild($receiver2)

$intent2 = $xml.CreateElement('intent-filter')
$actions = @('android.intent.action.BOOT_COMPLETED', 'android.intent.action.MY_PACKAGE_REPLACED', 'android.app.action.SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED')
foreach ($a in $actions) {
    $act = $xml.CreateElement('action')
    $act.SetAttribute('android:name', $a)
    $intent2.AppendChild($act)
}
$receiver2.AppendChild($intent2)

# Queries
$queries = $xml.CreateElement('queries')
$manifest.AppendChild($queries)
$intent3 = $xml.CreateElement('intent')
$queries.AppendChild($intent3)
$action3 = $xml.CreateElement('action')
$action3.SetAttribute('android:name', 'android.intent.action.PROCESS_TEXT')
$intent3.AppendChild($action3)
$data = $xml.CreateElement('data')
$data.SetAttribute('android:mimeType', 'text/plain')
$intent3.AppendChild($data)

$xml.Save('android/app/src/main/AndroidManifest.xml')
Write-Host 'AndroidManifest.xml generated successfully with android: prefix'