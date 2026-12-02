$xml = New-Object System.Xml.XmlDocument
$xml.PreserveWhitespace = $true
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
    $perm.SetAttribute('name', $p)
    $manifest.AppendChild($perm)
    $manifest.AppendChild($xml.CreateWhitespace("`n  "))
}

# Application
$app = $xml.CreateElement('application')
$app.SetAttribute('label', 'Rukiyah & Dzikir')
$app.SetAttribute('name', '${applicationName}')
$app.SetAttribute('icon', '@mipmap/ic_launcher')
$app.SetAttribute('largeHeap', 'true')
$manifest.AppendChild($manifest.CreateWhitespace("`n  "))
$manifest.AppendChild($app)
$app.AppendChild($app.CreateWhitespace("`n    "))

# MainActivity
$activity = $xml.CreateElement('activity')
$activity.SetAttribute('name', '.MainActivity')
$activity.SetAttribute('exported', 'true')
$activity.SetAttribute('launchMode', 'singleTop')
$activity.SetAttribute('taskAffinity', '')
$activity.SetAttribute('theme', '@style/LaunchTheme')
$activity.SetAttribute('configChanges', 'orientation|keyboardHidden|keyboard|screenSize|smallestScreenSize|locale|layoutDirection|fontScale|screenLayout|density|uiMode')
$activity.SetAttribute('hardwareAccelerated', 'true')
$activity.SetAttribute('windowSoftInputMode', 'adjustResize')
$app.AppendChild($activity)
$activity.AppendChild($activity.CreateWhitespace("`n      "))

# NormalTheme meta-data
$meta1 = $xml.CreateElement('meta-data')
$meta1.SetAttribute('name', 'io.flutter.embedding.android.NormalTheme')
$meta1.SetAttribute('resource', '@style/NormalTheme')
$activity.AppendChild($meta1)
$activity.AppendChild($activity.CreateWhitespace("`n      "))

# Intent filter for MainActivity
$intent1 = $xml.CreateElement('intent-filter')
$action1 = $xml.CreateElement('action')
$action1.SetAttribute('name', 'android.intent.action.MAIN')
$intent1.AppendChild($action1)
$cat1 = $xml.CreateElement('category')
$cat1.SetAttribute('name', 'android.intent.category.LAUNCHER')
$intent1.AppendChild($cat1)
$activity.AppendChild($intent1)
$activity.AppendChild($activity.CreateWhitespace("`n    "))

# flutterEmbedding meta-data
$meta2 = $xml.CreateElement('meta-data')
$meta2.SetAttribute('name', 'flutterEmbedding')
$meta2.SetAttribute('value', '2')
$app.AppendChild($meta2)
$app.AppendChild($app.CreateWhitespace("`n    "))

# PrayerPopupActivity
$activity2 = $xml.CreateElement('activity')
$activity2.SetAttribute('name', '.PrayerPopupActivity')
$activity2.SetAttribute('exported', 'false')
$activity2.SetAttribute('excludeFromRecents', 'true')
$activity2.SetAttribute('launchMode', 'singleTop')
$activity2.SetAttribute('showWhenLocked', 'true')
$activity2.SetAttribute('turnScreenOn', 'true')
$activity2.SetAttribute('theme', '@android:style/Theme.Translucent.NoTitleBar')
$app.AppendChild($activity2)
$app.AppendChild($app.CreateWhitespace("`n    "))

# PrayerAlarmReceiver
$receiver1 = $xml.CreateElement('receiver')
$receiver1.SetAttribute('name', '.PrayerAlarmReceiver')
$receiver1.SetAttribute('exported', 'false')
$app.AppendChild($receiver1)
$app.AppendChild($app.CreateWhitespace("`n    "))

# BootReceiver
$receiver2 = $xml.CreateElement('receiver')
$receiver2.SetAttribute('name', '.BootReceiver')
$receiver2.SetAttribute('exported', 'false')
$app.AppendChild($receiver2)
$receiver2.AppendChild($receiver2.CreateWhitespace("`n      "))

$intent2 = $xml.CreateElement('intent-filter')
$actions = @('android.intent.action.BOOT_COMPLETED', 'android.intent.action.MY_PACKAGE_REPLACED', 'android.app.action.SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED')
foreach ($a in $actions) {
    $act = $xml.CreateElement('action')
    $act.SetAttribute('name', $a)
    $intent2.AppendChild($act)
}
$receiver2.AppendChild($intent2)
$receiver2.AppendChild($receiver2.CreateWhitespace("`n    "))
$app.AppendChild($app.CreateWhitespace("`n  "))

# Queries
$queries = $xml.CreateElement('queries')
$manifest.AppendChild($queries)
$queries.AppendChild($queries.CreateWhitespace("`n    "))
$intent3 = $xml.CreateElement('intent')
$queries.AppendChild($intent3)
$intent3.AppendChild($intent3.CreateWhitespace("`n      "))
$action3 = $xml.CreateElement('action')
$action3.SetAttribute('name', 'android.intent.action.PROCESS_TEXT')
$intent3.AppendChild($action3)
$intent3.AppendChild($intent3.CreateWhitespace("`n      "))
$data = $xml.CreateElement('data')
$data.SetAttribute('mimeType', 'text/plain')
$intent3.AppendChild($data)
$intent3.AppendChild($intent3.CreateWhitespace("`n      "))
$queries.AppendChild($queries.CreateWhitespace("`n  "))

$manifest.AppendChild($manifest.CreateWhitespace("`n"))

$xml.Save('android/app/src/main/AndroidManifest.xml')
Write-Host 'AndroidManifest.xml generated successfully with formatting'