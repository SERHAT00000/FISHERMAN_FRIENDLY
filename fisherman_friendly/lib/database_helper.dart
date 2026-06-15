import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class DatabaseHelper {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  String? get currentUserId => _auth.currentUser?.uid;

  Future<List<Map<String, dynamic>>> getFishes({int? caughtStatus}) async {
    if (caughtStatus == 1) {
      if (currentUserId == null) return [];
      QuerySnapshot snapshot = await _firestore
          .collection('users')
          .doc(currentUserId)
          .collection('history')
          .orderBy('timestamp', descending: true)
          .get();
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        data['docId'] = doc.id;
        return data;
      }).toList();
    } else {
      return _initialFishes;
    }
  }

  Future<void> addFishToHistory({
    required String name,
    required String info,
    required double confidence,
  }) async {
    if (currentUserId == null) return;
    await _firestore
        .collection('users')
        .doc(currentUserId)
        .collection('history')
        .add({
          'name': name,
          'info': info,
          'confidence': confidence,
          'timestamp': FieldValue.serverTimestamp(),
          'isCaught': 1,
        });
  }

  Map<String, dynamic>? getFishDetails(String name) {
    try {
      return _initialFishes.firstWhere(
        (fish) => fish['name'].toString().toUpperCase() == name.toUpperCase(),
      );
    } catch (e) {
      return null;
    }
  }

  Future<void> deleteFishFromHistory(String docId) async {
    if (currentUserId == null) return;
    await _firestore
        .collection('users')
        .doc(currentUserId)
        .collection('history')
        .doc(docId)
        .delete();
  }

  // Mevcut tarih için balığın av yasağında olup olmadığını kontrol eder
  bool isFishInBanSeason(String fishName) {
    final fish = getFishDetails(fishName);
    if (fish == null) return false;

    final List<Map<String, int>>? banPeriods =
        fish['banPeriods'] as List<Map<String, int>>?;
    if (banPeriods == null || banPeriods.isEmpty) return false;

    final now = DateTime.now();
    final currentDayOfYear = _dayOfYear(now);

    for (final period in banPeriods) {
      final start = period['startDay']!;
      final end = period['endDay']!;

      if (start <= end) {
        // Yıl içinde kesintisiz dönem (örn: 15 Nisan - 15 Haziran)
        if (currentDayOfYear >= start && currentDayOfYear <= end) return true;
      } else {
        // Yıl sonunu kapsayan dönem (örn: 15 Kasım - 15 Şubat)
        if (currentDayOfYear >= start || currentDayOfYear <= end) return true;
      }
    }
    return false;
  }

  // Bir tarihin yıl içindeki gün sırası (1–365)
  int _dayOfYear(DateTime date) {
    return date.difference(DateTime(date.year, 1, 1)).inDays + 1;
  }

  // Belirli bir ay ve gün için yıl içi gün sırasını hesaplar
  int _dayOfYearFromMonthDay(int month, int day) {
    return DateTime(2024, month, day).difference(DateTime(2024, 1, 1)).inDays +
        1;
  }

  final List<Map<String, dynamic>> _initialFishes = [
    {
      'name': 'ALABALIK',
      'info':
          'Tatlı suların serin bölgelerinde yaşayan, oksijen oranı yüksek, temiz ve soğuk akarsuları tercih eden bir türdür.',
      'details': {
        'family': 'Salmonidae (Somon Familyası)',
        'scientificName': 'Salmo trutta',
        'habitat': 'Tatlı su – soğuk ve oksijeni bol akarsular, dağ gölleri',
        'avgLength': '25–70 cm',
        'avgWeight': '0.3–3 kg (büyük örnekler 10 kg\'a ulaşabilir)',
        'lifespan': '5–8 yıl',
        'diet': 'Böcek larvaları, küçük balıklar, su üstü böcekleri',
        'behavior':
            'Yalnız yaşayan, bölgesel bir balıktır. Yumurtlama döneminde çakıllı dip bölgelerine göç eder.',
        'distribution':
            'Karadeniz havzası, Doğu Anadolu dağ dereleri, Avrupa ve Kuzey Amerika',
        'reproduction':
            'Ekim–Aralık arası; dişi çakıllı yuvaya 200–4000 yumurta bırakır',
        'conservationStatus':
            'Türkiye\'de bazı popülasyonlar baskı altında; belirli havzalarda koruma altında',
        'flavor': 'Hafif, narin; pembe etli türler omega-3 açısından zengin',
        'funFact':
            'Gökkuşağı alabalığı, tatlı sudan denize inerek \'steelhead\' formuna dönüşebilir',
      },
      'howToCatch':
          'Tatlı sularda, akarsu ve göllerde yaşar. Mepps, döner kaşık ve suni sinek (fly fishing) ile avcılığı popülerdir. Sabah erken ve akşamüzeri saat altın vakittir.',
      'imageAsset': 'assets/alabalik1.jpg',
      // Av yasağı: 15 Mart – 15 Haziran (iç sularda genel yasak)
      'banPeriods': [
        {'startDay': 74, 'endDay': 166}, // 15 Mar – 15 Haz
      ],
      'banSeasonText': '15 Mart – 15 Haziran',
      'legalMinLength': 25, // cm
    },
    {
      'name': 'BARBUN',
      'info':
          'Kırmızımsı-turuncu rengi ve bıyık şeklindeki duyarga çiftiyle tanınan, kumluk dip bölgelerinde yaşayan lezzetli bir balıktır.',
      'details': {
        'family': 'Mullidae (Tekir Familyası)',
        'scientificName': 'Mullus barbatus',
        'habitat': 'Deniz – 10–300 m derinlikte kumlu ve çamurlu dipler',
        'avgLength': '15–30 cm',
        'avgWeight': '100–500 g',
        'lifespan': '4–7 yıl',
        'diet': 'Küçük kabuklu deniz canlıları, solucanlar, küçük omurgasızlar',
        'behavior':
            'Dip bölgelerini duyargalarıyla tarar, kum içinde avlanır. Küçük sürüler hâlinde gezer.',
        'distribution': 'Akdeniz, Ege, Karadeniz kıyıları',
        'reproduction': 'Mayıs–Temmuz; yüzeye yakın açık sularda yumurtlar',
        'conservationStatus':
            'Aşırı avlanma baskısı altında; bazı bölgelerde stoklar azalmakta',
        'flavor':
            'Yoğun ve kendine has lezzeti; ızgarada en iyi şekilde değerlendirilir',
        'funFact':
            'Duyargaları sayesinde tam anlamıyla \'tatma\' yeteneğine sahiptir',
      },
      'howToCatch':
          'Kumluk dip bölgelerinde yaşar. Bedenli dip oltası ve yem olarak sülünez, karides veya boru kurdu kullanılır.',
      'imageAsset': 'assets/barbun1.jpg',
      // Av yasağı: 15 Nisan – 15 Haziran (Akdeniz ve Ege için)
      'banPeriods': [
        {'startDay': 105, 'endDay': 166}, // 15 Nis – 15 Haz
      ],
      'banSeasonText': '15 Nisan – 15 Haziran',
      'legalMinLength': 13, // cm
    },
    {
      'name': 'ÇİPURA',
      'info':
          'İki gözü arasındaki altın sarısı şeritle tanınan, Ege ve Akdeniz\'in gözde balığıdır. Hem doğal ortamda hem kültür balıkçılığında yetiştirilir.',
      'details': {
        'family': 'Sparidae (Çipura Familyası)',
        'scientificName': 'Sparus aurata',
        'habitat':
            'Deniz – kıyı kayalıkları, çayır yatakları, lagün alanları; 0–150 m',
        'avgLength': '20–50 cm',
        'avgWeight': '300 g – 2 kg',
        'lifespan': '11 yıla kadar',
        'diet': 'Yumuşakçalar, kabuklular, küçük balıklar, deniz yosunları',
        'behavior':
            'Hermafrodit: önce erkek, sonra dişiye dönüşür. Sonbaharda kışlık alanlara göç eder.',
        'distribution': 'Doğu Atlantik, Akdeniz, Ege, Karadeniz\'de nadir',
        'reproduction': 'Ekim–Aralık; açık denizde yumurtlar',
        'conservationStatus':
            'Kültür balıkçılığı yaygın; doğal stoklar izleme altında',
        'flavor':
            'Beyaz, hafif tatlı ve narin etli; en popüler restoran balıklarından',
        'funFact':
            '\'Aurata\' kelimesi Latince altın anlamına gelir – alın şeridinden adını almıştır',
      },
      'howToCatch':
          'Ege ve Akdeniz\'de kıyıdan veya tekneden bırakma oltayla tutulur. Yem olarak yengeç, madya veya sülünez sever.',
      'imageAsset': 'assets/cipura1.jpg',
      // Av yasağı: 15 Nisan – 15 Haziran
      'banPeriods': [
        {'startDay': 105, 'endDay': 166}, // 15 Nis – 15 Haz
      ],
      'banSeasonText': '15 Nisan – 15 Haziran',
      'legalMinLength': 18, // cm
    },
    {
      'name': 'İSTAVRİT',
      'info':
          'Hızlı yüzen, büyük sürüler hâlinde gezen pelajik bir türdür. Türkiye\'de en çok tüketilen balıklar arasında yer alır.',
      'details': {
        'family': 'Carangidae (İstavrit Familyası)',
        'scientificName': 'Trachurus trachurus',
        'habitat': 'Açık deniz ve kıyı pelajik; 0–500 m',
        'avgLength': '15–40 cm',
        'avgWeight': '100–600 g',
        'lifespan': '9 yıla kadar',
        'diet': 'Küçük balıklar, karideset benzeri kabuklu canlılar, plankton',
        'behavior':
            'Büyük sürüler hâlinde göç eder. Predatörlerden korunmak için sürü davranışı gösterir.',
        'distribution': 'Doğu Atlantik, Akdeniz, Karadeniz, Ege',
        'reproduction': 'İlkbahar–yaz; açık suda pelagik yumurtlama',
        'conservationStatus':
            'Geniş stoklar; Karadeniz\'de yoğun ticari baskı altında',
        'flavor':
            'Yağlı ve güçlü lezzetli; ızgara, tava ve fırın için uygundur',
        'funFact':
            'Vücudunun iki yanında uzanan sert pul sırası (skut) savunma işlevi görür',
      },
      'howToCatch':
          'Sürü hâlinde gezerler. Çaparilerle kıyıdan, iskeleden veya tekneden kolaylıkla avlanabilirler.',
      'imageAsset': 'assets/istavrit1.jpg',
      // Av yasağı: 15 Nisan – 15 Haziran
      'banPeriods': [
        {'startDay': 105, 'endDay': 166}, // 15 Nis – 15 Haz
      ],
      'banSeasonText': '15 Nisan – 15 Haziran',
      'legalMinLength': 13, // cm
    },
    {
      'name': 'KARADENİZ ÇAÇA',
      'info':
          'Karadeniz\'e özgü, hamsiye benzeyen küçük ve gümüş renkli bir pelajik balıktır. Bölge mutfağında önemli bir yer tutar.',
      'details': {
        'family': 'Clupeidae (Ringa Familyası)',
        'scientificName':
            'Alosa immaculata (Sprattus sprattus ile karıştırılır)',
        'habitat': 'Karadeniz kıyıları; yüzey suları, 0–70 m',
        'avgLength': '7–15 cm',
        'avgWeight': '10–40 g',
        'lifespan': '5–6 yıl',
        'diet': 'Zooplankton, küçük karides, fitoplankton',
        'behavior': 'Kalabalık sürüler hâlinde gezer; mevsimsel göç yapar.',
        'distribution': 'Karadeniz\'e özgü; Boğaz\'da nadiren görülür',
        'reproduction': 'Mayıs–Haziran; kıyıya yakın sığ sularda yumurtlar',
        'conservationStatus':
            'Karadeniz\'deki çevre sorunlarından etkilenen türler arasında',
        'flavor': 'Küçük ve yağlı; tava ve konserve olarak tüketilir',
        'funFact':
            'Karadeniz\'in kendine özgü tuzluluk ve sıcaklık koşullarına tam uyum sağlamıştır',
      },
      'howToCatch':
          'Hamsiye benzer, pelajik balıktır. Genellikle ince gözlü çaparilerle veya profesyonel ağlarla avlanır.',
      'imageAsset': 'assets/karadeniz_caca1.jpg',
      // Av yasağı: 15 Nisan – 15 Temmuz (Karadeniz için)
      'banPeriods': [
        {'startDay': 105, 'endDay': 196}, // 15 Nis – 15 Tem
      ],
      'banSeasonText': '15 Nisan – 15 Temmuz',
      'legalMinLength': 7, // cm
    },
    {
      'name': 'LEVREK',
      'info':
          'Avcı karakterli, hızlı ve çevik bir kıyı balığıdır. Beyaz ve lezzetli eti ile Türkiye\'nin en değerli deniz balıkları arasındadır.',
      'details': {
        'family': 'Moronidae (Levrek Familyası)',
        'scientificName': 'Dicentrarchus labrax',
        'habitat':
            'Kıyı sığ suları, haliçler, lagünler, kayalık kıyılar; 0–100 m',
        'avgLength': '30–80 cm',
        'avgWeight': '0.5–4 kg (büyük örnekler 12 kg)',
        'lifespan': '15 yıla kadar',
        'diet': 'Küçük balıklar, karides, mürekkepbalığı, yengeç',
        'behavior':
            'Yalnız veya küçük gruplar hâlinde avlanır. Dalgalı ve akıntılı sığ bölgeleri sever.',
        'distribution': 'Doğu Atlantik, Akdeniz, Ege, Karadeniz',
        'reproduction': 'Ocak–Nisan; açık suda pelagik yumurtlama',
        'conservationStatus':
            'Kültür balıkçılığı yaygın; doğal stoklar baskı altında',
        'flavor':
            'Beyaz, sıkı ve narin et; fırın, ızgara veya buharda pişirilir',
        'funFact':
            'Akıntı eşiğinde bekleyip geçen avlara saldırır – bu davranış spin avcılığı için idealdir',
      },
      'howToCatch':
          'Kıyılarda, dalgalı ve köpüklü sularda avcıdır. At-çek (spinning) yöntemiyle su üstü sahteler veya silikon yemlerle avlanır.',
      'imageAsset': 'assets/levrek1.jpg',
      // Av yasağı: 15 Ocak – 15 Mart
      'banPeriods': [
        {'startDay': 15, 'endDay': 74}, // 15 Oca – 15 Mar
      ],
      'banSeasonText': '15 Ocak – 15 Mart',
      'legalMinLength': 25, // cm
    },
    {
      'name': 'HAMSI',
      'info':
          'Karadeniz\'in simgesi hâline gelen, küçük ama son derece lezzetli pelajik bir balıktır. Türk mutfağında onlarca farklı yemekte kullanılır.',
      'details': {
        'family': 'Engraulidae (Hamsi Familyası)',
        'scientificName': 'Engraulis encrasicolus',
        'habitat': 'Açık deniz yüzey suları; 0–180 m',
        'avgLength': '9–20 cm',
        'avgWeight': '10–70 g',
        'lifespan': '3–4 yıl',
        'diet': 'Plankton, kopepodlar, küçük karides larvaları',
        'behavior':
            'Büyük, sıkı sürüler hâlinde gezer; geceleri yüzeye çıkar. Sonbahar–kış göçleri yapar.',
        'distribution': 'Akdeniz, Karadeniz, Doğu Atlantik',
        'reproduction': 'Mayıs–Ağustos; açık suda pelagik yumurtlama',
        'conservationStatus':
            'Karadeniz stokları yıldan yıla dalgalanıyor; izleme altında',
        'flavor':
            'Yağlı ve yoğun; tava, fırın, pilav, dolma ve konservede kullanılır',
        'funFact':
            'Kişi başına en yüksek omega-3 içeriğine sahip Türkiye balıkları arasındadır',
      },
      'howToCatch':
          'Pelajik bir balıktır. Gece ışıkla çekme, çapari veya fanyalı olta ile avlanır.',
      'imageAsset': 'assets/hamsi1.jpg',
      // Av yasağı: 15 Nisan – 1 Eylül (Karadeniz için)
      'banPeriods': [
        {'startDay': 105, 'endDay': 244}, // 15 Nis – 1 Eyl
      ],
      'banSeasonText': '15 Nisan – 1 Eylül',
      'legalMinLength': 9, // cm
    },
    {
      'name': 'PALAMUT',
      'info':
          'Torık\'ın genç hâli olan palamut, mevsimsel göç yapan hızlı bir pelajik balıktır. İstanbul Boğazı geçiş avı için sembolik öneme sahiptir.',
      'details': {
        'family': 'Scombridae (Uskumru Familyası)',
        'scientificName': 'Sarda sarda',
        'habitat': 'Açık deniz pelagik; 0–200 m',
        'avgLength': '30–60 cm (olgunlaşmış: torik 80+ cm)',
        'avgWeight': '0.5–3 kg',
        'lifespan': '9 yıla kadar',
        'diet': 'Küçük pelajik balıklar (hamsi, istavrit), karides',
        'behavior':
            'Sonbaharda Karadeniz\'den Ege\'ye göç eder. Hızlı ve kararlı bir avcıdır.',
        'distribution': 'Akdeniz, Karadeniz, Doğu Atlantik',
        'reproduction': 'İlkbahar–yaz; açık suda pelagik yumurtlama',
        'conservationStatus': 'Stok durumu izleme altında; ticari baskı yüksek',
        'flavor': 'Koyu, yağlı ve güçlü lezzetli; ızgara ve sarma için ideal',
        'funFact':
            'İstanbul\'da tarihi dut ağlı tekne avı yüzyıllarca sürdü; bugün çoğunlukla olta ile avlanır',
      },
      'howToCatch':
          'At-çek (spinning) yöntemiyle veya trol teknelerinin arkasına takılan sahtelerle avlanır.',
      'imageAsset': 'assets/palamut1.jpg',
      // Av yasağı: 15 Nisan – 1 Eylül
      'banPeriods': [
        {'startDay': 105, 'endDay': 244}, // 15 Nis – 1 Eyl
      ],
      'banSeasonText': '15 Nisan – 1 Eylül',
      'legalMinLength': 25, // cm
    },
    {
      'name': 'LÜFER',
      'info':
          'Göçmen ve son derece avcı yapılı olan lüfer, Türkiye\'nin en gözde spor balıklarından biridir. Boyutuna göre farklı isimler alır.',
      'details': {
        'family': 'Pomatomidae',
        'scientificName': 'Pomatomus saltatrix',
        'habitat': 'Kıyı ve açık deniz pelagik; 0–200 m',
        'avgLength': '20–80 cm',
        'avgWeight': '100 g – 5 kg',
        'lifespan': '9 yıla kadar',
        'diet': 'Küçük pelajik balıklar, mürekkepbalığı, karides',
        'behavior':
            'Büyük ve saldırgan sürüler hâlinde avlanır. Avını katleder; "cinayet balığı" lakabı buradan gelir.',
        'distribution':
            'Dünya genelinde ılıman ve tropikal denizler; Akdeniz, Karadeniz, Ege',
        'reproduction': 'İlkbahar–yaz; açık suda pelagik yumurtlama',
        'conservationStatus':
            'Popülasyonlar tarihsel düzeyin altında; kotalar uygulanıyor',
        'flavor':
            'Koyu, sıkı ve yağlı et; taze avlanmış ızgara lüfer rakipsizdir',
        'sizeNames':
            'Defne yaprağı (<20g) → çinekop (20–200g) → sarıkanat (200–400g) → lüfer (400g–1kg) → kofana (>1kg)',
        'funFact':
            'Avlanırken gereğinden fazla balığı öldürür; bu davranış aşırı avcılık (\'surplus killing\') olarak bilinir',
      },
      'howToCatch':
          'At-çek yöntemi ve sahtelerle kıyıdan veya tekneden avlanır. Sürü hâlinde gezerler.',
      'imageAsset': 'assets/lufer1.jpg',
      // Av yasağı: 15 Nisan – 1 Eylül
      'banPeriods': [
        {'startDay': 105, 'endDay': 244}, // 15 Nis – 1 Eyl
      ],
      'banSeasonText': '15 Nisan – 1 Eylül',
      'legalMinLength': 20, // cm
    },
    {
      'name': 'MERSİN',
      'info':
          'Dinozorlar çağından bu yana varlığını sürdüren, nesli kritik tehlike altındaki kadim bir tatlı su balığıdır. Avcılığı tamamen yasaktır.',
      'details': {
        'family': 'Acipenseridae (Mersin Familyası)',
        'scientificName':
            'Acipenser sturio / Huso huso (büyük mersin – beluga)',
        'habitat':
            'Büyük nehirler ve delta alanları; anadrom (deniz–nehir göçmeni)',
        'avgLength': '1–6 m (türe göre)',
        'avgWeight': '20 kg – 1000 kg+ (beluga)',
        'lifespan': '50–100+ yıl',
        'diet': 'Dip omurgasızları, küçük balıklar, kabuklular',
        'behavior':
            'Yavaş büyür, geç olgunlaşır. Yumurtlamak için nehirlere girer; açık denizde beslenir.',
        'distribution':
            'Karadeniz, Hazar Denizi, büyük nehir deltalar; Türkiye\'de kritik düzeyde azalmış',
        'reproduction':
            'İlkbahar; nehirlerde çakıllı tabanlar üzerine yumurtlar',
        'conservationStatus':
            'KRİTİK TEHLİKEDE – IUCN Kırmızı Liste. Türkiye\'de avcılığı kesinlikle yasaktır.',
        'flavor':
            'Havyarı dünyaca ünlü; kendisi de tarihi mutfaklarda değerlidir',
        'funFact':
            '200 milyon yılı aşkın evrimsel geçmişiyle "yaşayan fosil" olarak nitelendirilir',
      },
      'howToCatch':
          'Nesli tehlike altında olduğundan avcılığı kesinlikle yasaktır. Gözlemleme amaçlı su altı dalışlarında karşılaşılabilir.',
      'imageAsset': 'assets/mersin1.jpg',
      // Yıl boyu tam koruma altında
      'banPeriods': [
        {'startDay': 1, 'endDay': 365},
      ],
      'banSeasonText': 'Yıl boyu yasak – koruma altındaki tür',
      'legalMinLength': null, // Avlanamaz
      'fullyProtected': true,
    },
  ];
}
