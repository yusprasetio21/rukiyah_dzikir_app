// lib/data/app_data.dart

const List<Map<String, dynamic>> kRuqyah = [
  {"no": 1, "name": "Al-Fatihah", "surah": 1, "from": 1, "to": 7, "ref": "Al-Fatihah 1–7"},
  {"no": 2, "name": "Al-Baqarah", "surah": 2, "from": 1, "to": 5, "ref": "Al-Baqarah 1–5"},
  {"no": 3, "name": "Al-Baqarah", "surah": 2, "from": 102, "to": 102, "ref": "Al-Baqarah 102"},
  {"no": 4, "name": "Al-Baqarah", "surah": 2, "from": 137, "to": 137, "ref": "Al-Baqarah 137"},
  {"no": 5, "name": "Ayat Kursi", "surah": 2, "from": 255, "to": 255, "ref": "Al-Baqarah 255"},
  {"no": 6, "name": "Al-Baqarah", "surah": 2, "from": 284, "to": 286, "ref": "Al-Baqarah 284–286"},
  {"no": 7, "name": "Ali Imran", "surah": 3, "from": 3, "to": 5, "ref": "Ali Imran 3–5"},
  {"no": 8, "name": "Ali Imran", "surah": 3, "from": 85, "to": 85, "ref": "Ali Imran 85"},
  {"no": 9, "name": "Ali Imran", "surah": 3, "from": 173, "to": 174, "ref": "Ali Imran 173–174"},
  {"no": 10, "name": "Yunus", "surah": 10, "from": 107, "to": 107, "ref": "Yunus 107"},
  {"no": 11, "name": "Al-An'am", "surah": 6, "from": 17, "to": 17, "ref": "Al-An'am 17"},
  {"no": 12, "name": "Yunus", "surah": 10, "from": 79, "to": 82, "ref": "Yunus 79–82"},
  {"no": 13, "name": "Taha", "surah": 20, "from": 65, "to": 69, "ref": "Taha 65–69"},
  {"no": 14, "name": "Al-Mu'minun", "surah": 23, "from": 115, "to": 118, "ref": "Al-Mu'minun 115–118"},
  {"no": 15, "name": "Yasin", "surah": 36, "from": 1, "to": 9, "ref": "Yasin 1–9"},
  {"no": 16, "name": "Ash-Shaffat", "surah": 37, "from": 1, "to": 10, "ref": "Ash-Shaffat 1–10"},
  {"no": 17, "name": "Ghafir", "surah": 40, "from": 1, "to": 3, "ref": "Ghafir 1–3"},
  {"no": 18, "name": "Al-Ahqaf", "surah": 46, "from": 29, "to": 32, "ref": "Al-Ahqaf 29–32"},
  {"no": 19, "name": "Ar-Rahman", "surah": 55, "from": 33, "to": 35, "ref": "Ar-Rahman 33–35"},
  {"no": 20, "name": "Al-Hasyr", "surah": 59, "from": 21, "to": 21, "ref": "Al-Hasyr 21"},
  {"no": 21, "name": "Al-Jinn", "surah": 72, "from": 1, "to": 9, "ref": "Al-Jinn 1–9"},
  {"no": 22, "name": "Al-Ikhlas", "surah": 112, "from": 1, "to": 4, "ref": "Al-Ikhlas 1–4"},
  {"no": 23, "name": "Al-Falaq", "surah": 113, "from": 1, "to": 5, "ref": "Al-Falaq 1–5"},
  {"no": 24, "name": "An-Nas", "surah": 114, "from": 1, "to": 6, "ref": "An-Nas 1–6"},
];

// Data doa-doa ruqyah dari hadits (nomor 25-29) - versi default (Indonesia)
const List<Map<String, dynamic>> kDoaRuqyah = [
  {
    "no": 25,
    "name": "HR. Muslim no. 2186",
    "arab": "بِاسْمِ اللهِ أَرْقِيكَ، مِنْ كُلِّ شَيْءٍ يُؤْذِيكَ، مِنْ شَرِّ كُلِّ نَفْسٍ أَوْ عَيْنِ حَاسِدٍ، اللهُ يَشْفِيكَ بِاسْمِ اللهِ أَرْقِيكَ",
    "latin": "Bismillahi arqīka, min kulli shay'in yu'dhīka, min sharri kulli nafsin aw 'ayni hāsidin, Allāhu yashfīka bismillāhi arqīka",
    "tr": "Dengan nama Allah aku meruqyahmu, dari segala sesuatu yang menyakitimu, dari kejahatan setiap jiwa atau mata yang dengki, semoga Allah menyembuhkanmu, dengan nama Allah aku meruqyahmu",
  },
  {
    "no": 26,
    "name": "HR. Bukhari no. 5743 & Muslim no. 2191",
    "arab": "اللَّهُمَّ رَبَّ النَّاسِ أَذْهِبِ البَاسَ، اشْفِهِ وَأَنْتَ الشَّافِي، لاَ شِفَاءَ إِلَّا شِفَاؤُكَ، شِفَاءً لاَ يُغَادِرُ سَقَمًا",
    "latin": "Allāhumma rabba n-nāsi adhhibi l-ba'sa, ishfi wa anta sh-shāfī, lā shifā'a illā shifā'uka, shifā'an lā yughādiru saqaman",
    "tr": "Ya Allah, Rabb manusia, hilangkanlah penyakit ini, sembuhkanlah, Engkau Maha Penyembuh, tidak ada kesembuhan kecuali kesembuhan-Mu, kesembuhan yang tidak meninggalkan penyakit",
  },
  {
    "no": 27,
    "name": "HR. Muslim no. 2202",
    "arab": "بِسْمِ اللَّهِ (3×) أَعُوذُ بِاللَّهِ وَقُدْرَتِهِ مِنْ شَرِّ مَا أَجِدُ وَأُحَاذِرُ (7×)",
    "latin": "Bismillāh (3×) A'ūdhu billāhi wa qudratihi min sharri mā ajidu wa uhādhiru (7×)",
    "tr": "Dengan nama Allah (3×), aku berlindung kepada Allah dan kekuasaan-Nya dari kejahatan apa yang aku rasakan dan aku khawatirkan (7×)",
  },
  {
    "no": 28,
    "name": "HR. Bukhari no. 3371",
    "arab": "أَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّةِ، مِنْ كُلِّ شَيْطَانٍ وَهَامَّةٍ، وَمِنْ كُلِّ عَيْنٍ لاَمَّةٍ",
    "latin": "A'ūdhu bikalimāti llāhi t-tāmmāti, min kulli shaytānin wa hāmmatin, wa min kulli 'aynin lāmmah",
    "tr": "Aku berlindung dengan kalimat-kalimat Allah yang sempurna, dari setiap setan dan binatang berbisa, dan dari setiap mata yang jahat",
  },
  {
    "no": 29,
    "name": "HR. Bukhari no. 5745 & Muslim no. 2194",
    "arab": "بِسْمِ اللَّهِ، تُرْبَةُ أَرْضِنَا، بِرِيقَةِ بَعْضِنَا، يُشْفَى سَقِيمُنَا، بِإِذْنِ رَبِّنَا",
    "latin": "Bismillāhi, turbatu arḍinā, birīqati ba'ḍinā, yushfā saqīmunā, bi-idhni rabbinā",
    "tr": "Dengan nama Allah, tanah bumi kami, dengan ludah sebagian kami, disembuhkan orang sakit kami, dengan izin Rabb kami",
  },
];

// Data doa-doa ruqyah multi-bahasa
const Map<String, List<Map<String, dynamic>>> kDoaRuqyahMultiLang = {
  'id.indonesian': [
    {
      "no": 25,
      "name": "HR. Muslim no. 2186",
      "arab": "بِاسْمِ اللهِ أَرْقِيكَ، مِنْ كُلِّ شَيْءٍ يُؤْذِيكَ، مِنْ شَرِّ كُلِّ نَفْسٍ أَوْ عَيْنِ حَاسِدٍ، اللهُ يَشْفِيكَ بِاسْمِ اللهِ أَرْقِيكَ",
      "latin": "Bismillahi arqīka, min kulli shay'in yu'dhīka, min sharri kulli nafsin aw 'ayni hāsidin, Allāhu yashfīka bismillāhi arqīka",
      "tr": "Dengan nama Allah aku meruqyahmu, dari segala sesuatu yang menyakitimu, dari kejahatan setiap jiwa atau mata yang dengki, semoga Allah menyembuhkanmu, dengan nama Allah aku meruqyahmu",
    },
    {
      "no": 26,
      "name": "HR. Bukhari no. 5743 & Muslim no. 2191",
      "arab": "اللَّهُمَّ رَبَّ النَّاسِ أَذْهِبِ البَاسَ، اشْفِهِ وَأَنْتَ الشَّافِي، لاَ شِفَاءَ إِلَّا شِفَاؤُكَ، شِفَاءً لاَ يُغَادِرُ سَقَمًا",
      "latin": "Allāhumma rabba n-nāsi adhhibi l-ba'sa, ishfi wa anta sh-shāfī, lā shifā'a illā shifā'uka, shifā'an lā yughādiru saqaman",
      "tr": "Ya Allah, Rabb manusia, hilangkanlah penyakit ini, sembuhkanlah, Engkau Maha Penyembuh, tidak ada kesembuhan kecuali kesembuhan-Mu, kesembuhan yang tidak meninggalkan penyakit",
    },
    {
      "no": 27,
      "name": "HR. Muslim no. 2202",
      "arab": "بِسْمِ اللَّهِ (3×) أَعُوذُ بِاللَّهِ وَقُدْرَتِهِ مِنْ شَرِّ مَا أَجِدُ وَأُحَاذِرُ (7×)",
      "latin": "Bismillāh (3×) A'ūdhu billāhi wa qudratihi min sharri mā ajidu wa uhādhiru (7×)",
      "tr": "Dengan nama Allah (3×), aku berlindung kepada Allah dan kekuasaan-Nya dari kejahatan apa yang aku rasakan dan aku khawatirkan (7×)",
    },
    {
      "no": 28,
      "name": "HR. Bukhari no. 3371",
      "arab": "أَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّةِ، مِنْ كُلِّ شَيْطَانٍ وَهَامَّةٍ، وَمِنْ كُلِّ عَيْنٍ لاَمَّةٍ",
      "latin": "A'ūdhu bikalimāti llāhi t-tāmmāti, min kulli shaytānin wa hāmmatin, wa min kulli 'aynin lāmmah",
      "tr": "Aku berlindung dengan kalimat-kalimat Allah yang sempurna, dari setiap setan dan binatang berbisa, dan dari setiap mata yang jahat",
    },
    {
      "no": 29,
      "name": "HR. Bukhari no. 5745 & Muslim no. 2194",
      "arab": "بِسْمِ اللَّهِ، تُرْبَةُ أَرْضِنَا، بِرِيقَةِ بَعْضِنَا، يُشْفَى سَقِيمُنَا، بِإِذْنِ رَبِّنَا",
      "latin": "Bismillāhi, turbatu arḍinā, birīqati ba'ḍinā, yushfā saqīmunā, bi-idhni rabbinā",
      "tr": "Dengan nama Allah, tanah bumi kami, dengan ludah sebagian kami, disembuhkan orang sakit kami, dengan izin Rabb kami",
    },
  ],
  'en.sahih': [
    {
      "no": 25,
      "name": "HR. Muslim no. 2186",
      "arab": "بِاسْمِ اللهِ أَرْقِيكَ، مِنْ كُلِّ شَيْءٍ يُؤْذِيكَ، مِنْ شَرِّ كُلِّ نَفْسٍ أَوْ عَيْنِ حَاسِدٍ، اللهُ يَشْفِيكَ بِاسْمِ اللهِ أَرْقِيكَ",
      "latin": "Bismillahi arqīka, min kulli shay'in yu'dhīka, min sharri kulli nafsin aw 'ayni hāsidin, Allāhu yashfīka bismillāhi arqīka",
      "tr": "In the name of Allah I perform ruqyah for you, from everything that harms you, from the evil of every soul or envious eye, may Allah heal you, in the name of Allah I perform ruqyah for you",
    },
    {
      "no": 26,
      "name": "HR. Bukhari no. 5743 & Muslim no. 2191",
      "arab": "اللَّهُمَّ رَبَّ النَّاسِ أَذْهِبِ البَاسَ، اشْفِهِ وَأَنْتَ الشَّافِي، لاَ شِفَاءَ إِلَّا شِفَاؤُكَ، شِفَاءً لاَ يُغَادِرُ سَقَمًا",
      "latin": "Allāhumma rabba n-nāsi adhhibi l-ba'sa, ishfi wa anta sh-shāfī, lā shifā'a illā shifā'uka, shifā'an lā yughādiru saqaman",
      "tr": "O Allah, Lord of mankind, remove the affliction, heal him, for You are the Healer, there is no healing except Your healing, a healing that leaves no disease",
    },
    {
      "no": 27,
      "name": "HR. Muslim no. 2202",
      "arab": "بِسْمِ اللَّهِ (3×) أَعُوذُ بِاللَّهِ وَقُدْرَتِهِ مِنْ شَرِّ مَا أَجِدُ وَأُحَاذِرُ (7×)",
      "latin": "Bismillāh (3×) A'ūdhu billāhi wa qudratihi min sharri mā ajidu wa uhādhiru (7×)",
      "tr": "In the name of Allah (3×), I seek refuge in Allah and His power from the evil of what I feel and fear (7×)",
    },
    {
      "no": 28,
      "name": "HR. Bukhari no. 3371",
      "arab": "أَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّةِ، مِنْ كُلِّ شَيْطَانٍ وَهَامَّةٍ، وَمِنْ كُلِّ عَيْنٍ لاَمَّةٍ",
      "latin": "A'ūdhu bikalimāti llāhi t-tāmmāti, min kulli shaytānin wa hāmmatin, wa min kulli 'aynin lāmmah",
      "tr": "I seek refuge in the perfect words of Allah, from every devil and poisonous creature, and from every evil eye",
    },
    {
      "no": 29,
      "name": "HR. Bukhari no. 5745 & Muslim no. 2194",
      "arab": "بِسْمِ اللَّهِ، تُرْبَةُ أَرْضِنَا، بِرِيقَةِ بَعْضِنَا، يُشْفَى سَقِيمُنَا، بِإِذْنِ رَبِّنَا",
      "latin": "Bismillāhi, turbatu arḍinā, birīqati ba'ḍinā, yushfā saqīmunā, bi-idhni rabbinā",
      "tr": "In the name of Allah, the dust of our land, with the saliva of some of us, may our sick be healed, by the permission of our Lord",
    },
  ],
  'ms.basmeih': [
    {
      "no": 25,
      "name": "HR. Muslim no. 2186",
      "arab": "بِاسْمِ اللهِ أَرْقِيكَ، مِنْ كُلِّ شَيْءٍ يُؤْذِيكَ، مِنْ شَرِّ كُلِّ نَفْسٍ أَوْ عَيْنِ حَاسِدٍ، اللهُ يَشْفِيكَ بِاسْمِ اللهِ أَرْقِيكَ",
      "latin": "Bismillahi arqīka, min kulli shay'in yu'dhīka, min sharri kulli nafsin aw 'ayni hāsidin, Allāhu yashfīka bismillāhi arqīka",
      "tr": "Dengan nama Allah aku meruqyahmu, dari segala sesuatu yang menyakitimu, dari kejahatan setiap jiwa atau mata yang dengki, semoga Allah menyembuhkanmu, dengan nama Allah aku meruqyahmu",
    },
    {
      "no": 26,
      "name": "HR. Bukhari no. 5743 & Muslim no. 2191",
      "arab": "اللَّهُمَّ رَبَّ النَّاسِ أَذْهِبِ البَاسَ، اشْفِهِ وَأَنْتَ الشَّافِي، لاَ شِفَاءَ إِلَّا شِفَاؤُكَ، شِفَاءً لاَ يُغَادِرُ سَقَمًا",
      "latin": "Allāhumma rabba n-nāsi adhhibi l-ba'sa, ishfi wa anta sh-shāfī, lā shifā'a illā shifā'uka, shifā'an lā yughādiru saqaman",
      "tr": "Ya Allah, Tuhan manusia, hilangkanlah penyakit ini, sembuhkanlah, Engkau Maha Penyembuh, tiada kesembuhan melainkan kesembuhan-Mu, kesembuhan yang tidak meninggalkan penyakit",
    },
    {
      "no": 27,
      "name": "HR. Muslim no. 2202",
      "arab": "بِسْمِ اللَّهِ (3×) أَعُوذُ بِاللَّهِ وَقُدْرَتِهِ مِنْ شَرِّ مَا أَجِدُ وَأُحَاذِرُ (7×)",
      "latin": "Bismillāh (3×) A'ūdhu billāhi wa qudratihi min sharri mā ajidu wa uhādhiru (7×)",
      "tr": "Dengan nama Allah (3×), aku berlindung kepada Allah dan kekuasaan-Nya dari kejahatan apa yang aku rasakan dan aku bimbangkan (7×)",
    },
    {
      "no": 28,
      "name": "HR. Bukhari no. 3371",
      "arab": "أَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّةِ، مِنْ كُلِّ شَيْطَانٍ وَهَامَّةٍ، وَمِنْ كُلِّ عَيْنٍ لاَمَّةٍ",
      "latin": "A'ūdhu bikalimāti llāhi t-tāmmāti, min kulli shaytānin wa hāmmatin, wa min kulli 'aynin lāmmah",
      "tr": "Aku berlindung dengan kalimat-kalimat Allah yang sempurna, dari setiap syaitan dan binatang berbisa, dan dari setiap mata yang jahat",
    },
    {
      "no": 29,
      "name": "HR. Bukhari no. 5745 & Muslim no. 2194",
      "arab": "بِسْمِ اللَّهِ، تُرْبَةُ أَرْضِنَا، بِرِيقَةِ بَعْضِنَا، يُشْفَى سَقِيمُنَا، بِإِذْنِ رَبِّنَا",
      "latin": "Bismillāhi, turbatu arḍinā, birīqati ba'ḍinā, yushfā saqīmunā, bi-idhni rabbinā",
      "tr": "Dengan nama Allah, tanah bumi kami, dengan ludah sebahagian kami, disembuhkan orang sakit kami, dengan izin Tuhan kami",
    },
  ],
};

// Daftar bahasa terjemahan resmi dari alquran.cloud
const List<Map<String, String>> kLangs = [
  {"code": "id", "id": "id.indonesian", "name": "Bahasa Indonesia"},
  {"code": "en", "id": "en.sahih", "name": "English – Sahih Intl."},
  {"code": "en", "id": "en.pickthall", "name": "English – Pickthall"},
  {"code": "ms", "id": "ms.basmeih", "name": "Melayu – Basmeih"},
  {"code": "de", "id": "de.aburida", "name": "Deutsch – German"},
  {"code": "ja", "id": "ja.japanese", "name": "日本語 – Japanese"},
  {"code": "ko", "id": "ko.korean", "name": "한국어 – Korean"},
  {"code": "zh", "id": "zh.jian", "name": "中文 (简体) – Chinese"},
  {"code": "fi", "id": "fi.finnish", "name": "Suomi – Finnish"},
  {"code": "en", "id": "en.canada", "name": "English – Canadian"},
  {"code": "es", "id": "es.garcia", "name": "Español (Latino) – Latin America"},
  {"code": "fr", "id": "fr.hamidullah", "name": "Français – French"},
  {"code": "it", "id": "it.piccardo", "name": "Italiano – Italian"},
  {"code": "nl", "id": "nl.keyzer", "name": "Nederlands – Dutch"},
  {"code": "sv", "id": "sv.bernstrom", "name": "Svenska – Swedish"},
  {"code": "no", "id": "no.norsk", "name": "Norsk – Norwegian"},
  {"code": "tr", "id": "tr.ates", "name": "Türkçe – Turkish"},
  {"code": "ru", "id": "ru.kuliev", "name": "Русский – Russian"},
  {"code": "pt", "id": "pt.elhayek", "name": "Português – Portuguese"},
  {"code": "ur", "id": "ur.jalandhry", "name": "اردو – Urdu"},
  {"code": "bn", "id": "bn.bengali", "name": "বাংলা – Bengali"},
  {"code": "hi", "id": "hi.hindi", "name": "हिंदी – Hindi"},
  {"code": "fa", "id": "fa.ayati", "name": "فارسی – Persian"},
  {"code": "th", "id": "th.thai", "name": "ภาษาไทย – Thai"},
  {"code": "ml", "id": "ml.abdulhameed", "name": "മലയാളം – Malayalam"},
  {"code": "ta", "id": "ta.tamil", "name": "தமிழ் – Tamil"},
  {"code": "so", "id": "so.abduh", "name": "Soomaali – Somali"},
  {"code": "ha", "id": "ha.gumi", "name": "Hausa – Hausa"},
];

const String kBismillah = 'بِسْمِ اللَّهِ الرَّحْمَنِ الرَّحِيمِ';
const String kAudzubillah = 'أَعُوذُ بِاللَّهِ مِنَ الشَّيْطَانِ الرَّجِيمِ';

// Angka Arab-Indic
const _arabDigits = ['٠','١','٢','٣','٤','٥','٦','٧','٨','٩'];
String toArabicNumeral(int n) =>
    n.toString().split('').map((c) => _arabDigits[int.parse(c)]).join();

// ─── DATA DZIKIR ──────────────────────────────────────────────────────────────

// Data Dzikir sederhana (hanya untuk kompatibilitas)
const Map<String, List<Map<String, String>>> kDzikir = {
  'pagi': [
    {
      'ar': 'أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ وَالْحَمْدُ لِلَّهِ لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ، اللَّهُمَّ أَسْأَلُكَ خَيْرَ مَا فِي هَذَا الْيَوْمِ وَخَيْرَ مَا بَعْدَهُ، وَأَعُوذُ بِكَ مِنْ شَرِّ مَا فِي هَذَا الْيَوْمِ وَشَرِّ مَا بَعْدَهُ، اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنَ الْكَسَلِ وَسُوءِ الْكِبَرِ، اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنْ عَذَابٍ فِي النَّارِ وَعَذَابٍ فِي الْقَبْرِ ١x',
      'latin': 'Ashbahnaa wa ashbahal-mulku lillaahi walhamdu lillaah, laa ilaaha illallaahu wahdahu laa syariika lah, lahul-mulku wa lahul-hamdu wa huwa alaa kulli syaiin qadiir. Allaahumma asaluka khaira maa fii haadzal-yaumi wa khaira maa badah, wa auudzu bika min syarri maa fii haadzal-yaumi wa syarri maa badah. Allaahumma innii auudzu bika minal-kasali wa suuil-kibar. Allaahumma innii auudzu bika min adzaabin fin-naari wa adzaabin fil-qabr.',
      'tr': 'Kami telah memasuki waktu pagi dan kerajaan hanya milik Allah, segala puji bagi Allah. Tidak ada Tuhan (yang berhak disembah) kecuali Allah Yang Maha Esa, tidak sekutu bagi-Nya. Bagi-Nya kerajaan dan bagi-Nya pujian. Dialah Yang Mahakuasa atas segala sesuatu. Ya Allah, aku mohon kepada-Mu kebaikan di hari ini dan kebaikan setelahnya. Aku berlindung kepada-Mu dari kejahatan hari ini dan kejahatan setelahnya. Ya Allah, aku berlindung kepada-Mu dari kemalasan dan kejelekan di hari tua. Ya Allah, aku berlindung kepada-Mu dari siksaan di neraka dan kubur.',
      'name': 'HR. Muslim 4/2088',
      'count': '×1'
    },
    {
      'ar': 'اللَّهُمَّ بِكَ أَصْبَحْنَا، وَبِكَ أَمْسَيْنَا، وَبِكَ نَحْيَا، وَبِكَ نَمُوتُ، وَإِلَيْكَ النُّشُورُ ١x',
      'latin': 'Allāhumma bika aṣbaḥnā, wa bika amsaynā, wa bika naḥyā, wa bika namūtu, wa ilaykan-nushūr.',
      'tr': 'Ya Allah, dengan-Mu kami memasuki waktu pagi, dengan-Mu kami memasuki waktu petang, dengan-Mu kami hidup dan mati, dan kepada-Mu kebangkitan.',
      'name': 'HR. Tirmidzi 5/466, \nShahih At Tirmidzi 3/142',
      'count': '×1'
    },
    {
      'ar': 'اَللَّهُمَّ أَنْتَ رَبِّيْ لَا إِلَـهَ إِلَّا أَنْتَ، خَلَقْتَنِيْ وَأَنَا عَبْدُكَ، وَأَنَا عَلَى عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ، أَعُوْذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ، أَبُوْءُ لَكَ بِنِعْمَتِكَ عَلَيَّ، وَأَبُوْءُ بِذَنْبِيْ فَاغْفِرْ لِيْ فَإِنَّهُ لَا يَغْفِرُ الذُّنُوْبَ إِلَّا أَنْتَ ١x',
      'latin': 'Allaahumma anta rabbii laa ilaaha illaa anta, khalaqtanii wa ana abduka, wa ana alaa ahdika wa wadika mastathatu, auudzu bika min syarri maa shanatu, abuu-u laka bini matika alayya, wa abuu-u bidzambii faghfir lii fa innahu laa yaghfirudz-dzunuuba illaa anta.',
      'tr': 'Ya Allah, Engkau adalah Rabbku, tidak ada ilah yang berhak disembah kecuali Engkau, Engkaulah yang menciptakanku. Aku adalah hamba-Mu. Aku akan setia pada perjanjianku pada-Mu (yaitu aku akan mentauhidkan-Mu) semampuku dan aku yakin akan janji-Mu (berupa surga untukku). Aku berlindung kepada-Mu dari kejelekan yang kuperbuat. Aku mengakui nikmat-Mu kepadaku dan aku mengakui dosaku. Oleh karena itu, ampunilah aku. Sesungguhnya tiada yang mengampuni dosa kecuali Engkau',
      'name': 'HR. Bukhari No. 6306',
      'count': '×1'
    },
    {
      'ar': 'اللَّهُمَّ إِنِّي أَصْبَحْتُ أُشْهِدُكَ، وَأُشْهِدُ حَمَلَةَ عَرْشِكَ، وَمَلَائِكَتَكَ، وَجَمِيعَ خَلْقِكَ، أَنَّكَ أَنْتَ اللَّهُ لَا إِلَٰهَ إِلَّا أَنْتَ وَحْدَكَ لَا شَرِيكَ لَكَ، وَأَنَّ مُحَمَّدًا عَبْدُكَ وَرَسُولُكَ ٤x',
      'latin': 'Allāhumma innī aṣbaḥtu ush-hiduka, wa ush-hidu ḥamalata \'arshika, wa malā\'ikataka, wa jamī\'a khalqika, annaka antallāhu lā ilāha illā anta waḥdaka lā sharīka lak, wa anna Muḥammadan \'abduka wa Rasūluk.',
      'tr': 'Ya Allah, sungguh aku memasuki waktu pagi dengan mempersaksikan Engkau, dan mempersaksikan para pemikul Arsy-Mu, malaikat-malaikat-Mu, dan seluruh makhluk-Mu, bahwa Engkau adalah Allah, tidak ada Tuhan selain Engkau semata, tidak ada sekutu bagi-Mu, dan bahwa Muhammad adalah hamba dan utusan-Mu.',
      'name': 'HR. Abu Daud No. 5069 ',
      'count': '×3'
    },
    {
      'ar': 'اَللَّهُمَّ إِنِّيْ أَسْأَلُكَ الْعَفْوَ وَالْعَافِيَةَ فِي الدُّنْيَا وَالْآخِرَةِ، اَللَّهُمَّ إِنِّيْ أَسْأَلُكَ الْعَفْوَ وَالْعَافِيَةَ فِي دِيْنِيْ وَدُنْيَايَ وَأَهْلِيْ وَمَالِيْ، اللَّهُمَّ اسْتُرْ عَوْرَاتِيْ وَآمِنْ رَوْعَاتِيْ، اَللَّهُمَّ احْفَظْنِيْ مِنْ بَيْنِ يَدَيَّ، وَمِنْ خَلْفِيْ، وَعَنْ يَمِيْنِيْ وَعَنْ شِمَالِيْ، وَمِنْ فَوْقِيْ، وَأَعُوذُ بِعَظَمَتِكَ أَنْ أُغْتَالَ مِنْ تَحْتِيْ ١x',
      'latin': 'Allaahumma innii asalukal-afwa wal-aafiyata fid-dunyaa wal-aakhirah, Allaahumma innii asalukal-afwa wal-aafiyata fii diinii wa dunyaaya wa ahlii wa maalii, Allaahummastur awraatii wa aamin raw aatii, Allaahummahfaznii min baina yadayya, wa min khalfii, wa an yamiinii wa an syimaalii, wa min fawqii, wa auudzu bi-azhamatika an ughtaala min tahtii.',
      'tr': 'Ya Allah, sesungguhnya aku memohon kebajikan dan keselamatan di dunia dan akhirat. Ya Allah, sesungguhnya aku memohon kebajikan dan keselamatan dalam agama, dunia, keluarga dan hartaku. Ya Allah, tutupilah auratku (aib dan sesuatu yang tidak layak dilihat orang) dan tenteramkanlah aku dari rasa takut. Ya Allah, peliharalah aku dari muka, belakang, kanan, kiri dan atasku. Aku berlindung dengan kebesaran-Mu, agar aku tidak disambar dari bawahku (oleh ular atau tenggelam dalam bumi dan lain-lain yang membuat aku jatuh)',
      'name': 'HR. Abu Daud No. 5074 & \nIbnu Majah No. 3871',
      'count': '×1'
    },
    {
      'ar': 'اَللَّهُمَّ عَالِمَ الْغَيْبِ وَالشَّهَادَةِ فَاطِرَ السَّمَاوَاتِ وَالْأَرْضِ، رَبَّ كُلِّ شَيْءٍ وَمَلِيكَهُ، أَشْهَدُ أَنْ لَا إِلَـهَ إِلَّا أَنْتَ، أَعُوذُ بِكَ مِنْ شَرِّ نَفْسِي، وَمِنْ شَرِّ الشَّيْطَانِ وَشِرْكِهِ، وَأَنْ أَقْتَرِفَ عَلَى نَفْسِي سُوءًا أَوْ أَجُرَّهُ إِلَى مُسْلِمٍ ١x',
      'latin': 'Allaahumma aalimal-ghaibi wasy-syahaadah, faathiras-samaawaati wal-ardh, rabba kulli syai-in wa maliikah, asyhadu an laa ilaaha illaa anta, auudzu bika min syarri nafsii, wa min syarris-syaithaani wa syirkihi, wa an aqtarifa alaa nafsii suu-an aw ajurrahuu ilaa muslim.',
      'tr': 'Ya Allah, Yang Maha Mengetahui yang ghaib dan yang nyata, wahai Rabb pencipta langit dan bumi, Rabb segala sesuatu dan yang merajainya. Aku bersaksi bahwa tidak ada ilah yang berhak disembah kecuali Engkau. Aku berlindung kepadaMu dari kejahatan diriku, setan dan balatentaranya (godaan untuk berbuat syirik pada Allah), dan aku (berlindung kepada-Mu) dari berbuat kejelekan terhadap diriku atau menyeretnya kepada seorang muslim.',
      'name': 'HR. Tirmidzi No. 3392 & \nAbu Daud No. 5067',
      'count': '×1'
    },
    {
      'ar': 'بِسْمِ اللَّهِ الَّذِي لَا يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الْأَرْضِ وَلَا فِي السَّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ ٣x',
      'latin': 'Bismillaahil-ladzii laa yadhurru ma as-mihi syai-un fil-ardhi wa laa fis-samaa-i wa huwas-samii-ul-aliim',
      'tr': 'Dengan nama Allah yang bila disebut, segala sesuatu di bumi dan langit tidak akan berbahaya, Dia-lah Yang Maha Mendengar lagi Maha Mengetahui.',
      'name': 'HR. Abu Daud no. 5088, 5089, \nTirmidzi no. 3388, Ibnu Majah no. 3869',
      'count': '×3'
      
    },
    {
      'ar': 'رَضِيْتُ بِاللهِ رَبًّا، وَبِاْلإِسْلَامِ دِيْنًا، وَبِمُحَمَّدٍ صَلَّى اللهُ عَلَيْهِ وَسَلَّمَ نَبِيًّا ٣x',
      'latin': 'Radhitu billaahi rabban, wa bil-islaami diinan, wa bi-Muhammadin shallallaahu alaihi wa sallama nabiyyan.',
      'tr': 'Aku ridha Allah sebagai Rabb, Islam sebagai agama dan Muhammad shallallahu ‘alaihi wa sallam sebagai nabi.',
      'name': 'HR. Abu Daud no. 5072, Tirmidzi no. 3389',
      'count': '×3'
    },
    {
      'ar': 'يَا حَيُّ يَا قَيُّومُ بِرَحْمَتِكَ أَسْتَغِيثُ، وَأَصْلِحْ لِي شَأْنِي كُلَّهُ وَلَا تَكِلْنِي إِلَى نَفْسِي طَرْفَةَ عَيْنٍ أَبَدًا ١x',
      'latin': 'Yaa Hayyu Yaa Qayyuum, bi rahmatika astaghiits, wa ashlih lii sya’nii kullahu wa laa takilnii ilaa nafsii tharfata ainin abadan',
      'tr': 'Wahai Rabb Yang Maha Hidup, wahai Rabb Yang Berdiri Sendiri (tidak butuh segala sesuatu), dengan rahmat-Mu aku minta pertolongan, perbaikilah segala urusanku dan jangan diserahkan kepadaku sekali pun sekejap mata (tanpa mendapat pertolongan dariMu)',
      'name': 'HR. Ibnu As Sunni ‘Amalul Yaum wal Lailah \nno. 46, An Nasai Al Kubro (381/ 570)',
      'count': '×1'
    },
    {
      'ar': 'أَصْبَحْنَا عَلَى فِطْرَةِ الْإِسْلَامِ وَعَلَى كَلِمَةِ الْإِخْلَاصِ، وَعَلَى دِينِ نَبِيِّنَا مُحَمَّدٍ صَلَّى اللَّهُ عَلَيْهِ وَسَلَّمَ، وَعَلَى مِلَّةِ أَبِينَا إِبْرَاهِيمَ، حَنِيفًا مُسْلِمًا وَمَا كَانَ مِنَ الْمُشْرِكِينَ ١x',
      'latin': 'Ashbahnaa alaa fithratil-islaami wa alaa kalimatil-ikhlaashi, wa alaa diini nabiyyinaa Muhammadin shallallaahu alaihi wa sallam, wa alaa millati abiinaa Ibraahiima, haniifan musliman wa maa kaana minal-musyrikiin.',
      'tr': 'Di waktu pagi kami memegang agama Islam, kalimat ikhlas (kalimat syahadat), agama Nabi kami Muhammad shallallahu ‘alaihi wa sallam, dan agama bapak kami Ibrahim, yang berdiri di atas jalan yang lurus, muslim dan tidak tergolong orang-orang musyrik.',
      'name': 'HR. Ahmad (3: 406)',
      'count': '×1'
    },
    {
      'ar': 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ ١٠٠x',
      'latin': 'Subḥānallāhi wa biḥamdih.',
      'tr': 'Maha Suci Allah dan dengan memuji-Nya.',
      'name': 'HR. Muslim No. 2692',
      'count': '×100'
    },
    {
      'ar': 'لَا إِلَٰهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ، وَهُوَ عَلَىٰ كُلِّ شَيْءٍ قَدِيرٌ ١٠x',
      'latin': 'Lā ilāha illallāhu waḥdahu lā sharīka lah, lahul-mulku wa lahul-ḥamd, wa huwa \'alā kulli shay\'in Qadīr.',
      'tr': 'Tidak ada Tuhan yang berhak disembah selain Allah semata, tidak ada sekutu bagi-Nya. Milik-Nya kerajaan dan milik-Nya segala pujian, dan Dia Maha Kuasa atas segala sesuatu.',
      'name': 'HR. An Nasai Al Kubra 6:10',
      'count': '×10'
    },
    
  ],
  'petang': [
     
    {
      'ar': 'أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ، وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ، رَبِّ أَسْأَلُكَ خَيْرَ مَا فِي هَذِهِ اللَّيْلَةِ وَخَيْرَ مَا بَعْدَهَا، وَأَعُوذُ بِكَ مِنْ شَرِّ مَا فِي هَذِهِ اللَّيْلَةِ وَشَرِّ مَا بَعْدَهَا، رَبِّ أَعُوذُ بِكَ مِنَ الْكَسَلِ وَسُوءِ الْكِبَرِ، رَبِّ أَعُوذُ بِكَ مِنْ عَذَابٍ فِي النَّارِ وَعَذَابٍ فِي الْقَبْرِ ١x',
      'latin': 'Amsainaa wa amsal-mulku lillaahi walhamdu lillaah, laa ilaaha illallaahu wahdahu laa syariika lah, lahul-mulku wa lahul-hamdu wa huwa alaa kulli syaiin qadiir. Rabbi as-aluka khaira maa fii haadzihil-lailati wa khaira maa badahaa, wa auudzu bika min syarri maa fii haadzihil-lailati wa syarri maa badahaa. Rabbi auudzu bika minal-kasali wa suu-il-kibar. Rabbi auudzu bika min adzaabin fin-naari wa adzaabin fil-qabr.',
      'tr': 'Kami telah memasuki waktu petang dan kerajaan hanya milik Allah, segala puji bagi Allah. Tidak ada ilah (yang berhak disembah) kecuali Allah semata, tiada sekutu bagi-Nya. Milik Allah kerajaan dan bagi-Nya pujian. Dia-lah Yang Mahakuasa atas segala sesuatu.Wahai Rabbku, aku mohon kepada-Mu kebaikan di malam ini dan kebaikan sesudahnya. Aku berlindung kepadaMu dari kejahatan malam ini dan kejahatan sesudahnya. Wahai Rabbku, aku berlindung kepadaMu dari kemalasan dan kejelekan di hari tua. Wahai Rabbku, aku berlindung kepada-Mu dari siksaan di neraka dan siksaan di kubur',
      'name': 'HR. Muslim no. 2723.',
      'count': '×1'
    },
    {
      'ar': 'اللَّهُمَّ بِكَ أَمْسَيْنَا، وَبِكَ أَصْبَحْنَا، وَبِكَ نَحْيَا، وَبِكَ نَمُوتُ، وَإِلَيْكَ النُّشُورُ',
      'latin': 'Allāhumma bika amsaynā, wa bika aṣbaḥnā, wa bika naḥyā, wa bika namūtu, wa ilaykan-nushūr.',
      'tr': 'Ya Allah, dengan-Mu kami memasuki waktu petang, dengan-Mu kami memasuki waktu pagi, dengan-Mu kami hidup dan mati, dan kepada-Mu kebangkitan.',
      'name': 'HR. Tirmidzi no. 3391 & Abu Daud no. 5068',
      'count': '×1'
    },
    {
      'ar': 'اَللَّهُمَّ أَنْتَ رَبِّيْ لَا إِلَـهَ إِلَّا أَنْتَ، خَلَقْتَنِيْ وَأَنَا عَبْدُكَ، وَأَنَا عَلَى عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ، أَعُوْذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ، أَبُوْءُ لَكَ بِنِعْمَتِكَ عَلَيَّ، وَأَبُوْءُ بِذَنْبِيْ فَاغْفِرْ لِيْ فَإِنَّهُ لَا يَغْفِرُ الذُّنُوْبَ إِلَّا أَنْتَ ١x',
      'latin': 'Allaahumma anta rabbii laa ilaaha illaa anta, khalaqtanii wa ana abduka, wa ana alaa ahdika wa wadika mastathatu, auudzu bika min syarri maa shanatu, abuu-u laka bini matika alayya, wa abuu-u bidzambii faghfir lii fa innahu laa yaghfirudz-dzunuuba illaa anta.',
      'tr': 'Ya Allah, Engkau adalah Rabbku, tidak ada ilah yang berhak disembah kecuali Engkau, Engkaulah yang menciptakanku. Aku adalah hamba-Mu. Aku akan setia pada perjanjianku pada-Mu (yaitu aku akan mentauhidkan-Mu) semampuku dan aku yakin akan janji-Mu (berupa surga untukku). Aku berlindung kepada-Mu dari kejelekan yang kuperbuat. Aku mengakui nikmat-Mu kepadaku dan aku mengakui dosaku. Oleh karena itu, ampunilah aku. Sesungguhnya tiada yang mengampuni dosa kecuali Engkau.',
      'name': 'HR. Bukhari no. 6306',
      'count': '×1'
    },
    {
      'ar': 'اللَّهُمَّ إِنِّي أَمْسَيْتُ أُشْهِدُكَ، وَأُشْهِدُ حَمَلَةَ عَرْشِكَ، وَمَلَائِكَتَكَ، وَجَمِيعَ خَلْقِكَ، أَنَّكَ أَنْتَ اللَّهُ لَا إِلَٰهَ إِلَّا أَنْتَ وَحْدَكَ لَا شَرِيكَ لَكَ، وَأَنَّ مُحَمَّدًا عَبْدُكَ وَرَسُولُكَ',
      'latin': 'Allāhumma innī amsaytu ush-hiduka, wa ush-hidu ḥamalata \'arshika, wa malā\'ikataka, wa jamī\'a khalqika, annaka antallāhu lā ilāha illā anta waḥdaka lā sharīka lak, wa anna Muḥammadan \'abduka wa Rasūluk.',
      'tr': 'Ya Allah, sungguh aku memasuki waktu petang dengan mempersaksikan Engkau, dan mempersaksikan para pemikul Arsy-Mu, malaikat-malaikat-Mu, dan seluruh makhluk-Mu, bahwa Engkau adalah Allah, tidak ada Tuhan selain Engkau semata, tidak ada sekutu bagi-Mu, dan bahwa Muhammad adalah hamba dan utusan-Mu.',
      'name': 'HR. Abu Daud no. 5069',
      'count': '×1'
    },
    {
      'ar': 'اَللَّهُمَّ إِنِّيْ أَسْأَلُكَ الْعَفْوَ وَالْعَافِيَةَ فِي الدُّنْيَا وَالْآخِرَةِ، اَللَّهُمَّ إِنِّيْ أَسْأَلُكَ الْعَفْوَ وَالْعَافِيَةَ فِي دِينِيْ وَدُنْيَايَ وَأَهْلِيْ وَمَالِيْ، اللَّهُمَّ اسْتُرْ عَوْرَاتِيْ وَآمِنْ رَوْعَاتِيْ، اَللَّهُمَّ احْفَظْنِيْ مِنْ بَيْنِ يَدَيَّ، وَمِنْ خَلْفِيْ، وَعَنْ يَمِينِيْ وَعَنْ شِمَالِيْ، وَمِنْ فَوْقِيْ، وَأَعُوذُ بِعَظَمَتِكَ أَنْ أُغْتَالَ مِنْ تَحْتِيْ ١x',
      'latin': 'Allaahumma innii as-alukal afwa wal aafiyata fid dunyaa wal aakhirah. Allaahumma innii as-alukal afwa wal aafiyata fii diinii wa dunyaaya wa ahlii wa maalii. Allaahummastur awraatii wa aamin rawaatii. Allaahummahfadhnii min bayni yadayya, wa min khalfii, wa an yamiinii, wa an syimaalii, wa min fawqii, wa auudzu bi azhamatika an ughtaala min tahtii.',
      'tr': 'Ya Allah, sesungguhnya aku memohon kebajikan dan keselamatan di dunia dan akhirat. Ya Allah, sesungguhnya aku memohon kebajikan dan keselamatan dalam agama, dunia, keluarga dan hartaku. Ya Allah, tutupilah auratku (aib dan sesuatu yang tidak layak dilihat orang) dan tenteramkanlah aku dari rasa takut. Ya Allah, peliharalah aku dari muka, belakang, kanan, kiri dan atasku. Aku berlindung dengan kebesaran-Mu, agar aku tidak disambar dari bawahku (oleh ular atau tenggelam dalam bumi dan lain-lain yang membuat aku jatuh).',
      'name': 'HR. Abu Daud no. 5074 & Ibnu Majah no. 3871',
      'count': '×1'
    },
    {
      'ar': 'اَللَّهُمَّ عَالِمَ الْغَيْبِ وَالشَّهَادَةِ فَاطِرَ السَّمَاوَاتِ وَالْأَرْضِ، رَبَّ كُلِّ شَيْءٍ وَمَلِيكَهُ، أَشْهَدُ أَنْ لَا إِلَـهَ إِلَّا أَنْتَ، أَعُوذُ بِكَ مِنْ شَرِّ نَفْسِيْ، وَمِنْ شَرِّ الشَّيْطَانِ وَشِرْكِهِ، وَأَنْ أَقْتَرِفَ عَلَى نَفْسِيْ سُوءًا أَوْ أَجُرَّهُ إِلَى مُسْلِمٍ ١x',
      'latin': 'Allaahumma aalimal-ghaibi wasy-syahaadah, faathiras-samaawaati wal-ardh, rabba kulli syaiin wa maliikahu, asyhadu an laa ilaaha illaa anta, auudzu bika min syarri nafsii, wa min syarrisy-syaithaani wa syirkihi, wa an aqtarifa alaa nafsii suu-an aw ajurrahuu ilaa muslim.',
      'tr': 'Ya Allah, Yang Maha Mengetahui yang ghaib dan yang nyata, wahai Rabb pencipta langit dan bumi, Rabb segala sesuatu dan yang merajainya. Aku bersaksi bahwa tidak ada ilah yang berhak disembah kecuali Engkau. Aku berlindung kepadaMu dari kejahatan diriku, setan dan balatentaranya (godaan untuk berbuat syirik pada Allah), dan aku (berlindung kepada-Mu) dari berbuat kejelekan terhadap diriku atau menyeretnya kepada seorang muslim',
      'name': 'HR. Tirmidzi no. 3392 & Abu Daud no. 5067',
      'count': '×1'
    },
    {
      'ar': 'بِسْمِ اللَّهِ الَّذِي لَا يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الْأَرْضِ وَلَا فِي السَّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ ٣x',
      'latin': 'Bismillaahil-ladzii laa yadhurru ma as-mihi syai-un fil-ardhi wa laa fis-samaa-i wa huwas-samii-ul-aliim',
      'tr': 'Dengan nama Allah yang bila disebut, segala sesuatu di bumi dan langit tidak akan berbahaya, Dia-lah Yang Maha Mendengar lagi Maha Mengetahui.',
      'name': 'HR. Abu Daud no. 5088, 5089, \nTirmidzi no. 3388, Ibnu Majah no. 3869',
      'count': '×3'
    },
    {
      'ar': 'رَضِيْتُ بِاللهِ رَبًّا، وَبِاْلإِسْلَامِ دِيْنًا، وَبِمُحَمَّدٍ صَلَّى اللهُ عَلَيْهِ وَسَلَّمَ نَبِيًّا ٣x',
      'latin': 'Radhitu billaahi rabban, wa bil-islaami diinan, wa bi-Muhammadin shallallaahu alaihi wa sallama nabiyyan.',
      'tr': 'Aku ridha Allah sebagai Rabb, Islam sebagai agama dan Muhammad shallallahu ‘alaihi wa sallam sebagai nabi.',
      'name': 'HR. Abu Daud no. 5072, Tirmidzi no. 3389',
      'count': '×3'
    },
    {
      'ar': 'يَا حَيُّ يَا قَيُّومُ بِرَحْمَتِكَ أَسْتَغِيثُ، وَأَصْلِحْ لِي شَأْنِي كُلَّهُ وَلَا تَكِلْنِي إِلَى نَفْسِي طَرْفَةَ عَيْنٍ أَبَدًا ١x',
      'latin': 'Yaa Hayyu Yaa Qayyuum, bi rahmatika astaghiits, wa ashlih lii sya’nii kullahu wa laa takilnii ilaa nafsii tharfata ainin abadan',
      'tr': 'Wahai Rabb Yang Maha Hidup, wahai Rabb Yang Berdiri Sendiri (tidak butuh segala sesuatu), dengan rahmat-Mu aku minta pertolongan, perbaikilah segala urusanku dan jangan diserahkan kepadaku sekali pun sekejap mata (tanpa mendapat pertolongan dariMu)',
      'name': 'HR. Ibnu As Sunni ‘Amalul Yaum wal Lailah \nno. 46, An Nasai Al Kubro (381/ 570)',
      'count': '×1'
    },
    {
      'ar': 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ ١٠٠x',
      'latin': 'Subḥānallāhi wa biḥamdih.',
      'tr': 'Maha Suci Allah dan dengan memuji-Nya.',
      'name': 'HR. Muslim No. 2692',
      'count': '×100'
    },
    {
      'ar': 'لَا إِلَٰهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ، وَهُوَ عَلَىٰ كُلِّ شَيْءٍ قَدِيرٌ ١٠x',
      'latin': 'Lā ilāha illallāhu waḥdahu lā sharīka lah, lahul-mulku wa lahul-ḥamd, wa huwa \'alā kulli shay\'in Qadīr.',
      'tr': 'Tidak ada Tuhan yang berhak disembah selain Allah semata, tidak ada sekutu bagi-Nya. Milik-Nya kerajaan dan milik-Nya segala pujian, dan Dia Maha Kuasa atas segala sesuatu.',
      'name': 'HR. An Nasai Al Kubra 6:10',
      'count': '×10'
    },

    {
      'ar': 'أَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّاتِ مِنْ شَرِّ مَا خَلَقَ ٣x',
      'latin': 'Auudzu bi kalimaatillaahit-taammaati min syarri maa khalaq.',
      'tr': 'Aku berlindung dengan kalimat-kalimat Allah yang sempurna dari kejahatan makhluk yang diciptakanNya.',
      'name': 'HR. Ahmad 2: 290',
      'count': '×3'
    },
    
  ],
  'bafta': [
    {
      'ar': 'أَسْتَغْفِرُ اللَّهَ',
      'latin': 'Astaghfirullāh.',
      'tr': 'Aku memohon ampun kepada Allah.',
      'name': 'HR. Muslim 591',
      'count': '×3',
    },
    {
      'ar': 'اللَّهُمَّ أَنْتَ السَّلَامُ، وَمِنْكَ السَّلَامُ، تَبَارَكْتَ يَا ذَا الْجَلَالِ وَالْإِكْرَامِ',
      'latin': 'Allāhumma antas-salām wa minkas-salām, tabārakta yā dzal-jalāli wal-ikrām.',
      'tr': 'Ya Allah, Engkaulah As-Salam (Zat yang memberi keselamatan) dan dari-Mu keselamatan. Mahasuci Engkau, wahai Zat yang memiliki keagungan dan kemuliaan.',
      'name': 'HR. Muslim 591 & 592',
      'count': '×1',
    },
    {
      'ar': 'لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ، اللَّهُمَّ لَا مَانِعَ لِمَا أَعْطَيْتَ، وَلَا مُعْطِيَ لِمَا مَنَعْتَ، وَلَا رَادَّ لِمَا قَضَيْتَ، وَلَا يَنْفَعُ ذَا الْجَدِّ مِنْكَ الْجَدُّ',
      'latin': 'Lā ilāha illallāhu wahdahu lā syarīka lah, lahul-mulku wa lahul-hamdu wa huwa \'alā kulli syai\'in qadīr. Allāhumma lā māni\'a limā a\'thaita, wa lā mu\'thiya limā mana\'ta, wa lā rādda limā qadhaita, wa lā yanfa\'u dzal-jaddi minkal-jadd.',
      'tr': 'Tidak ada tuhan selain Allah semata, tidak ada sekutu bagi-Nya. Milik-Nya segala kerajaan dan segala pujian, dan Dia Mahakuasa atas segala sesuatu. Ya Allah, tidak ada yang mencegah apa yang Engkau beri, tidak ada yang memberi apa yang Engkau cegah, tidak ada yang menolak ketetapan-Mu, dan tidak bermanfaat kekayaan/kedudukan bagi pemiliknya di sisi-Mu.',
      'name': 'HR. Bukhari 844 & 6615; Muslim 593',
      'count': '×1',
    },
    {
      'ar': 'اللَّهُمَّ أَعِنِّي عَلَى ذِكْرِكَ، وَشُكْرِكَ، وَحُسْنِ عِبَادَتِكَ',
      'latin': 'Allāhumma a\'innī \'alā dzikrika wa syukrika wa husni \'ibādatik.',
      'tr': 'Ya Allah, tolonglah aku untuk berdzikir kepada-Mu, bersyukur kepada-Mu, dan beribadah dengan baik kepada-Mu.',
      'name': 'HR. Abu Dawud 1522 (Sahih)',
      'count': '×1',
    },
    {
      'ar': 'لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ، يُحْيِي وَيُمِيتُ، وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ',
      'latin': 'Lā ilāha illallāhu wahdahu lā syarīka lah, lahul-mulku wa lahul-hamdu, yuhyī wa yumītu, wa huwa \'alā kulli syai\'in qadīr.',
      'tr': 'Tidak ada tuhan selain Allah semata, tidak ada sekutu bagi-Nya. Milik-Nya segala kerajaan dan segala pujian, Dia menghidupkan dan mematikan, dan Dia Mahakuasa atas segala sesuatu (dibaca setelah Subuh dan Maghrib sebelum mengubah posisi duduk/berbicara).',
      'name': 'HR. At-Tirmidzi 3474 & Ahmad',
      'count': '×10 (Subuh & Maghrib)',
    },
    {
      'ar': 'اللَّهُ لَا إِلَهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ ۚ لَا تَأْخُذُهُ سِنَةٌ وَلَا نَوْمٌ ۚ لَهُ مَا فِي السَّمَاوَاتِ وَمَا فِي الْأَرْضِ ۗ مَنْ ذَا الَّذِي يَشْفَعُ عِنْدَهُ إِلَّا بِإِذْنِهِ ۚ يَعْلَمُ مَا بَيْنَ أَيْدِيهِمْ وَمَا خَلْفَهُمْ ۖ وَلَا يُحِيطُونَ بِشَيْءٍ مِنْ عِلْمِهِ إِلَّا بِمَا شَاءَ ۚ وَسِعَ كُرْسِيُّهُ السَّمَاوَاتِ وَالْأَرْضَ ۖ وَلَا يَئُودُهُ حِفْظُهُمَا ۚ وَهُوَ الْعَلِيُّ الْعَظِيمُ',
      'latin': 'Allāhu lā ilāha illā huwal-hayyul-qayyūm, lā ta\'khudzuhū sinatuw wa lā naum, lahū mā fis-samāwāti wa mā fil-ardh, man dzalladzī yasyfa\'u \'indahū illā bi\'idznih, ya\'lamu mā baina aidīhim wa mā khalfahum, wa lā yuhīthūna bisyai\'im min \'ilmihī illā bimā syā\', wasi\'a kursiyyuhus-samāwāti wal-ardh, wa lā ya\'ūduhū hifzhuhumā, wa huwal-\'aliyyul-\'azhīm.',
      'tr': 'Allah, tidak ada tuhan selain Dia, Yang Mahahidup lagi terus-menerus mengurus makhluk-Nya. Tidak mengantuk dan tidak tidur. Milik-Nya apa yang ada di langit dan di bumi. Siapa yang dapat memberi syafaat di sisi-Nya tanpa izin-Nya? Dia mengetahui apa yang di hadapan dan di belakang mereka, dan mereka tidak mengetahui sesuatu apa pun dari ilmu-Nya melainkan apa yang Dia kehendaki. Kursi-Nya meliputi langit dan bumi, dan Dia tidak merasa berat memelihara keduanya, dan Dia Mahatinggi lagi Mahabesar.',
      'name': 'HR. An-Nasa\'i (Al-Kubra 9848)',
      'count': '×1',
    },
    {
      'ar': 'سُبْحَانَ اللَّهِ',
      'latin': 'Subḥānallāh.',
      'tr': 'Maha Suci Allah.',
      'name': 'HR. Muslim 597',
      'count': '×33'
    },
    {
      'ar': 'الْحَمْدُ لِلَّهِ',
      'latin': 'Al-ḥamdu lillāh.',
      'tr': 'Segala puji bagi Allah.',
      'name': 'HR. Muslim 597',
      'count': '×33'
    },
    {
      'ar': 'اللَّهُ أَكْبَرُ',
      'latin': 'Allāhu akbar.',
      'tr': 'Allah Maha Besar.',
      'name': 'HR. Muslim 597',
      'count': '×33'
    },
    {
      'ar': 'لَا إِلَٰهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ، وَهُوَ عَلَىٰ كُلِّ شَيْءٍ قَدِيرٌ',
      'latin': 'Lâ ilâha illallâhu waHdahu lâ shareeka lah, lahul-mulku wa lahul-Hamd, wa huwa alâ kulli shay in Qadeer.',
      'tr': 'Tidak ada sesembahan yang berhak disembah selain Allah semata, tidak ada sekutu bagi-Nya. Milik-Nya seluruh kerajaan dan segala puji. Dan Dia Maha Kuasa atas segala sesuatu.',
      'name': 'HR. Muslim 597',
      'count': '×1'
    },
  ],
};