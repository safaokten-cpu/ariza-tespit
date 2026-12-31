import '../models/fault_guide.dart';

final List<FaultGuide> seedFaultGuides = [
  // ================= MOTOR & SÜRÜCÜ =================
  const FaultGuide(
    code: 'MTR-01',
    category: FaultCategory.motorDrive,
    title: '3 Faz Asenkron Motor (Yıldız/Üçgen) Çalışmıyor',
    summary:
        'Start verildiğinde motor dönmüyor, kontaktörler çekmiyor veya sadece uğultu sesi geliyor.',
    symptoms: [
      'start verince motor dönmüyor',
      'yıldız üçgen kontaktör çekmiyor',
      'a1 a2 bobin enerjilenmiyor',
      'motor uğulduyor dönmüyor',
    ],
    severity: FaultSeverity.high,
    voltageLevel: VoltageLevel.ac380,
    estimatedMinutes: 20,
    tools: ['Multimetre', 'Pens ampermetre', 'İzole tornavida', 'Kontrol kalemi'],
    safetyWarning:
        '400V AC pano içi çalışma! Faz kontrolü dışında tüm klemens ve bağlantı düzeltmelerinde ana şalteri kapatıp kilitleyin (LOTO).',
    steps: [
      DiagnosticStep(
        title: 'Ana şalter ve 3 faz giriş gerilimini ölç',
        instruction:
            'Sigorta/ana şalter çıkışında L1-L2, L2-L3 ve L1-L3 fazlar arası gerilimleri AC kademesinde ölç.',
        expectedValue: '380V – 415V AC (fazlar dengeli)',
        warning: 'Tek faz eksikse motor uğuldar ve yüksek akım çekerek yanabilir.',
      ),
      DiagnosticStep(
        title: 'Kumanda sigortası ve acil stop devresini kontrol et',
        instruction:
            'Kumanda sigortasının açık olduğunu, acil stop butonunun basılı olmadığını ve stop/termik NC (95-96) kontağının kapalı olduğunu kontrol et.',
        expectedValue: '95-96 uçları arası 0 Ω / iletim var',
      ),
      DiagnosticStep(
        title: 'Kontaktör A1–A2 bobin uçlarını kontrol et',
        instruction:
            'Start verili iken ana, yıldız ve üçgen kontaktörlerinin A1-A2 bobin uçlarında besleme gerilimini ölç. A2 nötr/dönüş hattı kopuksa veya klemens gevşekse düzelt.',
        expectedValue: 'Bobin etiket değerine göre 230V AC veya 24V DC',
      ),
      DiagnosticStep(
        title: 'Zaman rölesi ve yıldız-üçgen kilitlemesini kontrol et',
        instruction:
            'Zaman rölesinin enerjilendiğini, ayarlanan sürede (genelde 3–8 sn) yıldız kontaktörünü bırakıp üçgen kontaktörünü çektiğini izle. Elektriksel NC kilitleme uçlarını (21-22) kontrol et.',
        expectedValue: 'Yıldız → kısa gecikme → Üçgen geçişi temiz olmalı',
      ),
      DiagnosticStep(
        title: 'Klemens kutusu köprü/bağlantılarını doğrula',
        instruction:
            'Enerjiyi kes. Yıldız-üçgen sürücü için motor klemensinde sabit pirinç köprü OLMAMALI, 6 uç (U1-V1-W1-U2-V2-W2) panoya ayrı gelmelidir.',
        expectedValue: 'Köprüsüz 6 kablo bağlantısı, sıkı somunlar',
      ),
      DiagnosticStep(
        title: 'Sargı direnci ve gövde izolasyonunu ölç',
        instruction:
            'Motor kablolarını ayırarak U1-U2, V1-V2, W1-W2 sargı dirençlerinin birbirine yakın olduğunu ve gövdeye (PE) kaçak olmadığını ölç.',
        expectedValue: 'Sargılar arası fark < %5, gövdeye > 1 MΩ',
      ),
    ],
    causesAndFixes: [
      'A2 nötr veya kumanda kablosu kopuk/gevşek → klemensi yeniden sık, kopuk ucu yenile.',
      'Termik röle atmış (95-96 açık) → nedenini bulup resetle.',
      'Kontaktör bobini yanık → direnci ölç (açık devre ise kontaktör/bobin değiştir).',
      'Zaman rölesi veya NC kilitleme kontağı arızalı → değiştir.',
      'Eksik faz / sigorta atık → sigortayı değiştirip kontaktör güç kontaklarını kontrol et.',
    ],
    tags: ['motor', 'yıldız', 'üçgen', 'kontaktör', 'a1', 'a2', 'bobin', 'trifaze', '3 faz', 'termik'],
  ),
  const FaultGuide(
    code: 'MTR-02',
    category: FaultCategory.motorDrive,
    title: '3 Faz Motor Çok Amper Çekiyor / Termik Atıyor',
    summary:
        'Motor çalışıyor ancak etiket akımının (In) üzerinde akım çekiyor, ısınıyor veya termik röleyi attırıyor.',
    symptoms: [
      'çok amper çekiyor',
      'yüksek akım',
      'motor ısınıyor',
      'termik röle atıyor',
      'yıldız üçgen geçişi hatalı',
    ],
    severity: FaultSeverity.critical,
    voltageLevel: VoltageLevel.ac380,
    estimatedMinutes: 25,
    tools: ['Pens ampermetre', 'Multimetre', 'Termal kamera / IR termometre', 'Meger (varsa)'],
    safetyWarning:
        'Yüksek akım sargı izolasyonunu dakikalar içinde yakabilir. Akım ölçümünü izole pens ampermetre ile yapın.',
    steps: [
      DiagnosticStep(
        title: 'Her 3 fazın akımını pens ampermetre ile ölç',
        instruction:
            'Motor yükte çalışırken L1, L2 ve L3 kablolarını ayrı ayrı ölç ve motor etiketindeki nominal akımla (In) karşılaştır.',
        expectedValue: 'Her faz ≤ In ve fazlar arası dengesizlik < %10',
        warning: 'Bir faz 0A veya çok düşükse faz kaybı vardır — hemen durdur.',
      ),
      DiagnosticStep(
        title: 'Motor bağlantı tipini etiketle karşılaştır',
        instruction:
            'Şebeke 400V AC iken motor etiketi 230V Δ / 400V Y ise motor ÜÇGEN (Δ) bağlanamaz, mutlaka YILDIZ (Y) çalışmalıdır. 400V Δ / 690V Y motorlarda yıldız-üçgen yol verme yapılabilir.',
        expectedValue: 'Şebeke gerilimi = motor etiket gerilimi',
      ),
      DiagnosticStep(
        title: 'Yıldız-üçgen geçişini ve uç sırasını doğrula',
        instruction:
            'Yıldızda kalıp kalmadığını veya üçgen geçişinde U1-V1-W1 / U2-V2-W2 ters bağlanıp bağlanmadığını kontrol et. Geçiş süresi çok kısa veya uzun olmamalı.',
        expectedValue: 'Doğru faz sırası, geçişte aşırı darbe yok',
      ),
      DiagnosticStep(
        title: 'Mekanik sıkışma ve rulman kontrolü yap',
        instruction:
            'Enerjiyi kesip mili (veya kayış/kaplini söküp) elle çevir; sürtme, rulman sesi veya pompa/fan sıkışması olup olmadığına bak.',
        expectedValue: 'Mil pürüzsüz ve rahat dönmeli',
      ),
      DiagnosticStep(
        title: 'Faz gerilim dengesizliği ve kontaktör kontaklarını kontrol et',
        instruction:
            'Kontaktör giriş-çıkış faz gerilimlerini yük altında ölç. Yanık veya kararmış güç kontağı voltaj düşümüne ve dengesiz akıma yol açar.',
        expectedValue: 'Giriş-çıkış farkı < 2V AC',
      ),
      DiagnosticStep(
        title: 'Sargı ve izolasyon testi (kısa devre / kaçak)',
        instruction:
            'Kabloları söküp sargı dirençlerini ve gövde izolasyon direncini ölç. Siper/sargı arası kısa devre aşırı amper çektirir.',
        expectedValue: 'Dengeli Ω değerleri, izolasyon > 1 MΩ',
      ),
    ],
    causesAndFixes: [
      '400V şebekede 230Δ/400Y motoru üçgen bağlama → yıldız bağlantıya al veya uygun motor kullan.',
      'Faz kaybı / gevşek klemens / yanık kontaktör kontağı → klemens ve kontaktörü yenile.',
      'Mekanik aşırı yük veya sıkışmış rulman → mekanik kısmı serbestleştir / rulman değiştir.',
      'Termik röle ayarı yanlış veya soğutma fanı/kanalı tıkalı → In değerine göre ayarla, temizle.',
      'Sargı izolasyonu zayıflamış / kısmi kısa devre → motor sarımına gönder veya değiştir.',
    ],
    tags: ['motor', 'amper', 'aşırı akım', 'termik', 'ısınıyor', 'yıldız', 'üçgen', 'rulman', 'faz kaybı'],
  ),
  const FaultGuide(
    code: 'MTR-03',
    category: FaultCategory.motorDrive,
    title: 'Kontaktör Çekmiyor, Bırakıyor veya Zırıldıyor',
    summary:
        'Pano içindeki kontaktör hiç çekmiyor, sürekli tık-tık bırakıp çekiyor veya yüksek vızıltı/zırıltı sesi yapıyor.',
    symptoms: ['kontaktör zırıldıyor', 'kontaktör çekmiyor', 'bobin sesi', 'tık tık atıyor'],
    severity: FaultSeverity.medium,
    voltageLevel: VoltageLevel.mixed,
    estimatedMinutes: 15,
    tools: ['Multimetre', 'İzole tornavida'],
    safetyWarning: 'Bobin uçlarında 230V AC bulunabilir; ölçüm öncesi eldiven ve izole prob kullanın.',
    steps: [
      DiagnosticStep(
        title: 'A1–A2 bobin gerilimini yük altında ölç',
        instruction: 'Start basılıyken A1-A2 arasındaki gerilimi ölç ve kontaktör üzerindeki bobin etiketiyle karşılaştır.',
        expectedValue: 'Nominal gerilimin ±%10 aralığında (örn. 207–253V AC)',
      ),
      DiagnosticStep(
        title: 'A2 dönüş / nötr hattını ve klemensleri kontrol et',
        instruction: 'Gevşek yüksük, kırık kablo veya ortak nötr barasında oksitlenme olup olmadığını incele.',
        expectedValue: 'Sağlam mekanik bağlantı, ısı izi yok',
      ),
      DiagnosticStep(
        title: 'Bobin direncini (enerjisiz) ölç',
        instruction: 'A1-A2 uçlarından en az bir kabloyu söküp direnç kademesinde bobini ölç.',
        expectedValue: 'Açık devre (OL) veya 0 Ω olmamalı (bobin tipine göre onlarca–yüzlerce Ω)',
      ),
      DiagnosticStep(
        title: 'Nüve yüzeyi ve kısa devre halkasını incele',
        instruction: 'Zırıltı varsa kontaktör nüvesinde toz/pas veya kırık gölgeleme halkası (bakır halka) kontrolü yap.',
        expectedValue: 'Temiz, düzgün oturan nüve yüzeyi',
      ),
    ],
    causesAndFixes: [
      'Düşük kumanda gerilimi / zayıf nötr → trafoyu ve klemensleri kontrol et.',
      'Kirli veya kırık nüve → temizle veya kontaktörü değiştir.',
      'Yanık bobin → aynı gerilim sınıfında yeni bobin/kontaktör tak.',
    ],
    tags: ['kontaktör', 'a1', 'a2', 'zırıltı', 'bobin', 'pano', 'röle'],
  ),
  const FaultGuide(
    code: 'MTR-04',
    category: FaultCategory.motorDrive,
    title: 'VFD / İnverter Aşırı Akım (OC) veya Aşırı Gerilim (OV)',
    summary: 'Hız kontrol sürücüsü kalkışta OC, yavaşlamada/duruşta OV hatası verip motoru durduruyor.',
    symptoms: ['vfd oc', 'inverter ov', 'sürücü aşırı akım', 'sürücü hata veriyor'],
    severity: FaultSeverity.high,
    voltageLevel: VoltageLevel.ac380,
    estimatedMinutes: 25,
    tools: ['Multimetre', 'Pens ampermetre'],
    safetyWarning:
        'Sürücü enerjisi kesildikten sonra DC bara kondansatörleri yüksek gerilim (500–700V DC) tutar! En az 5–10 dk bekleyip DC+ / DC- arası < 20V olduğunu ölçün.',
    steps: [
      DiagnosticStep(
        title: 'Hata anını (kalkış / sabit hız / yavaşlama) belirle',
        instruction: 'Sürücü ekranındaki son hata kodunu ve oluştuğu anı not al.',
        expectedValue: 'Kalkışta OC = rampa/yük, yavaşlamada OV = rejeneratif enerji',
      ),
      DiagnosticStep(
        title: 'Hızlanma/yavaşlama rampasını kontrol et',
        instruction: 'Çok kısa hızlanma süresi OC, çok kısa yavaşlama süresi OV üretir. Parametreleri geçici olarak 2 katına çıkarıp gözlemle.',
        expectedValue: 'Ağır ataletli yüklerde daha uzun rampa',
      ),
      DiagnosticStep(
        title: 'Fren direnci bağlantısını ve direncini ölç',
        instruction: 'Enerjisiz ve deşarj olmuş sürücüde B+/B- (veya P/PB) fren direnci ohm değerini ölç.',
        expectedValue: 'Direnç etiketiyle uyumlu, açık devre değil',
      ),
      DiagnosticStep(
        title: 'Motor kablosu ve sargı izolasyonunu kontrol et',
        instruction: 'U-V-W uçlarını sürücüden ayırıp kablo ve motorda kısa devre/toprak kaçağı ölç.',
        expectedValue: 'Fazlar arası dengeli, gövdeye > 1 MΩ',
      ),
    ],
    causesAndFixes: [
      'Aşırı kısa kalkış/duruş rampası → hızlanma/yavaşlama süresini artır.',
      'Bozuk veya eksik fren direnci → uygun güç/ohm fren direnci ekle/değiştir.',
      'Motor kablosu hasarlı → kabloyu veya ek yerini yenile.',
    ],
    tags: ['vfd', 'inverter', 'sürücü', 'oc', 'ov', 'aşırı akım', 'fren direnci'],
  ),

  // ================= TESİSAT & PANO =================
  const FaultGuide(
    code: 'TSE-01',
    category: FaultCategory.wiringPanel,
    title: 'Kaçak Akım Rölesi (RCD / 30mA) Atıyor',
    summary: 'Pano ana kaçak akım rölesi hemen ya da belirli bir cihaz çalıştığında devreyi kesiyor.',
    symptoms: ['kaçak akım atıyor', 'rcd atıyor', '30ma', 'şalter atıyor'],
    severity: FaultSeverity.high,
    voltageLevel: VoltageLevel.ac220,
    estimatedMinutes: 20,
    tools: ['Multimetre', 'Pens ampermetre (kaçak)', 'İzolasyon test cihazı (meger)'],
    safetyWarning: 'Kaçak akım rölesini ASLA iptal edip köprülemeyin; hayat güvenliği elemanıdır.',
    steps: [
      DiagnosticStep(
        title: 'Tüm alt sigortaları (MCB) indirip RCD’yi kaldır',
        instruction: 'Tüm grup sigortalarını kapat. Kaçak akım rölesi tek başına tutuyorsa arıza alt hatlardan birindedir.',
        expectedValue: 'Tüm MCB kapalıyken RCD tutmalı',
      ),
      DiagnosticStep(
        title: 'Sigortaları tek tek kaldırarak hatalı hattı bul',
        instruction: 'MCB’leri sırayla açıp hangi linyede RCD’nin attığını tespit et.',
        expectedValue: 'Sadece arızalı linyede açma olur',
      ),
      DiagnosticStep(
        title: 'O linyedeki cihazların fişlerini çıkar',
        instruction: 'Rezistanslı cihazlar (kombi, şofben, fırın, çamaşır/bulaşık makinesi) ve nemli ortam prizlerini öncelikle ayır.',
        expectedValue: 'Bozuk cihaz çıkınca RCD tutar',
      ),
      DiagnosticStep(
        title: 'Nötr–toprak teması ve nem kontrolü yap',
        instruction: 'Enerjiyi kesip ilgili linyede nötr ile toprak arası süreklilik/direnç ölç; buat ve dış ortam prizlerinde su/nem ara.',
        expectedValue: 'N-PE arası açık devre / yüksek direnç (> 1 MΩ)',
      ),
    ],
    causesAndFixes: [
      'Rezistans/ısıtıcı izolasyon kaçağı → arızalı rezistansı değiştir.',
      'Nötr-toprak birleşmiş veya yanlış nötr barası → linyelerin nötrünü ayır.',
      'Nem/su almış buat veya dış priz → kurut, conta yenile veya IP65 kutu kullan.',
    ],
    tags: ['kaçak akım', 'rcd', '30ma', 'pano', 'sigorta', 'toprak', 'nötr'],
  ),
  const FaultGuide(
    code: 'TSE-02',
    category: FaultCategory.wiringPanel,
    title: 'Sigorta (MCB) Hemen veya Yükte Atıyor',
    summary: 'Sigorta kaldırıldığında anında atıyor (kısa devre) ya da bir süre çalıştıktan sonra atıyor (aşırı yük).',
    symptoms: ['sigorta atıyor', 'mcb atıyor', 'kısa devre', 'hemen atıyor'],
    severity: FaultSeverity.high,
    voltageLevel: VoltageLevel.ac220,
    estimatedMinutes: 15,
    tools: ['Multimetre', 'Pens ampermetre'],
    safetyWarning: 'Arka arkaya defalarca sigorta kaldırmayın; ark ve yangın riski oluşur.',
    steps: [
      DiagnosticStep(
        title: 'Atma tipini ayırt et: anında mı, gecikmeli mi?',
        instruction: 'Anında atıyorsa manyetik (kısa devre), birkaç dakika sonra atıyorsa termik (aşırı yük / gevşek bağlantı ısınması) tetikleme vardır.',
        expectedValue: 'Belirti tipi netleşmeli',
      ),
      DiagnosticStep(
        title: 'Enerjisiz faz–nötr ve faz–toprak kısa devre testi yap',
        instruction: 'Sigorta kapalıyken çıkıştan nötre ve toprağa direnç ölç.',
        expectedValue: 'Yükler ayrılmışken açık devre (OL)',
      ),
      DiagnosticStep(
        title: 'Hat akımını ve klemens sıcaklığını kontrol et',
        instruction: 'Sigorta tutuyorsa yük akımını pens ampermetreyle ölçüp sigorta amper değeriyle (B16, C16, C25 vb.) karşılaştır.',
        expectedValue: 'Akım ≤ sigorta nominal değeri, klemens soğuk',
      ),
    ],
    causesAndFixes: [
      'Faz-nötr kısa devre (ezilmiş kablo / yanık duy / cihaz içi) → hasarlı noktayı ayır ve onar.',
      'Aynı linyeye aşırı yük bindirilmiş → yükü farklı linyelere dağıt.',
      'Gevşek klemens nedeniyle ısınma → ucu kesip yeniden sık veya MCB’yi değiştir.',
    ],
    tags: ['sigorta', 'mcb', 'kısa devre', 'aşırı yük', 'pano', 'amper'],
  ),
  const FaultGuide(
    code: 'TSE-03',
    category: FaultCategory.wiringPanel,
    title: 'Nötr Kopması / Aşırı Gerilim ve Işık Dalgalanması',
    summary: 'Prizlerde voltaj 260V+ çıkıyor veya lambalar bazen kısılıp bazen aşırı parlıyor.',
    symptoms: ['voltaj yüksek', 'nötr kopuk', 'lambalar parlıyor', 'dalgalanma'],
    severity: FaultSeverity.critical,
    voltageLevel: VoltageLevel.ac380,
    estimatedMinutes: 15,
    tools: ['True-RMS Multimetre', 'Kontrol kalemi'],
    safetyWarning:
        'Kritik tehlike! Nötr kopması tek fazlı cihazlara 380V’a kadar gerilim verebilir. Derhal ana şalteri kapatın.',
    steps: [
      DiagnosticStep(
        title: 'Ana panoda her faz–nötr gerilimini ölç',
        instruction: 'L1-N, L2-N, L3-N gerilimlerini ayrı ayrı ölç ve farklara bak.',
        expectedValue: 'Hepsi 215V – 245V AC arasında dengeli',
      ),
      DiagnosticStep(
        title: 'Nötr barası ve ana giriş klemensini kontrol et',
        instruction: 'Enerjiyi kesip nötr barasındaki gevşek, kararmış veya erimiş bağlantıları gözle ve tornavida ile kontrol et.',
        expectedValue: 'Temiz, sıkı ve yanık izsiz bağlantı',
      ),
      DiagnosticStep(
        title: 'Nötr–toprak arası voltajı kontrol et',
        instruction: 'Düşük gerilim bile kötü nötr veya zayıf topraklamaya işaret edebilir.',
        expectedValue: 'Genellikle < 2–3V AC',
      ),
    ],
    causesAndFixes: [
      'Pano içi nötr barası gevşek/yanık → kabloyu temizleyip yeni yüksük/bara ile sık.',
      'Bina ana girişi veya şebeke nötr arızası → dağıtım şirketine bildir.',
    ],
    tags: ['nötr', 'yüksek voltaj', '380v', 'pano', 'lamba', 'dalgalanma'],
  ),

  // ================= GÜÇ KAYNAKLARI & SMPS =================
  const FaultGuide(
    code: 'PWR-01',
    category: FaultCategory.powerSupply,
    title: 'SMPS / Adaptör Çıkış Vermiyor (0V)',
    summary: '230V AC giriş var ama çıkışta (5V/12V/24V DC) hiç gerilim yok.',
    symptoms: ['çıkış yok', '0v', 'smps çalışmıyor', 'adaptör bozuk'],
    severity: FaultSeverity.high,
    voltageLevel: VoltageLevel.mixed,
    estimatedMinutes: 20,
    tools: ['Multimetre', 'Seri lamba test düzeneği', 'ESR metre (varsa)'],
    safetyWarning:
        'Primer ana filtre kondansatörü (400V) fiş çekildikten sonra bile şok verebilir! Deşarj edip ölçün.',
    steps: [
      DiagnosticStep(
        title: 'Giriş sigortası, NTC ve varistörü kontrol et',
        instruction: 'Enerjisizken giriş sigortasının sürekliliğini ve varistör/NTC üzerinde çatlak veya yanık izini incele.',
        expectedValue: 'Sigorta < 1 Ω, varistör açık devre (OL)',
      ),
      DiagnosticStep(
        title: 'Ana filtre kondansatöründe DC gerilim ölç',
        instruction: 'Seri lamba üzerinden enerji verip primer köprü diyot çıkışındaki büyük kondansatör bacaklarını DC kademesinde ölç.',
        expectedValue: '~310–330V DC (230V AC girişte)',
        warning: 'Bu bölge şebekeden izole değildir, dikkatli ölçün!',
      ),
      DiagnosticStep(
        title: 'Primer MOSFET ve köprü diyot kısa devre testi',
        instruction: 'Enerjisiz ve deşarj sonrası diyot kademesinde Drain–Source ve diyot uçlarını kontrol et.',
        expectedValue: 'Kısa devre (0.00V / bip) olmamalı',
      ),
      DiagnosticStep(
        title: 'Sekonder Schottky diyot ve çıkış kısa devresini ölç',
        instruction: 'Çıkış uçlarında ve doğrultma diyotlarında kısa devre olup olmadığına bak.',
        expectedValue: 'Diyot ileri yönde ~0.15–0.45V, ters yönde OL',
      ),
    ],
    causesAndFixes: [
      'Primer MOSFET + sigorta + akım algılama direnci yanmış → hepsini birlikte değiştir.',
      'Start-up direnci veya PWM entegresi besleme kondansatörü kurumuş → değiştir.',
      'Sekonder çıkışta kısa devre (Schottky diyot / yük) → kısa devreli parçayı yenile.',
    ],
    tags: ['smps', 'güç kaynağı', 'adaptör', '0v', 'mosfet', 'sigorta', '24v', '12v', '5v'],
  ),
  const FaultGuide(
    code: 'PWR-02',
    category: FaultCategory.powerSupply,
    title: 'SMPS Cızırdıyor / Voltaj Dalgalanıyor (Resetleme)',
    summary: 'Çıkış voltajı zıplıyor, cihaz açılıp kapanıyor veya trafodan tiz ıslık/tik sesi geliyor.',
    symptoms: ['cızırtı', 'ıslık sesi', 'resetliyor', 'voltaj dalgalanıyor'],
    severity: FaultSeverity.medium,
    voltageLevel: VoltageLevel.mixed,
    estimatedMinutes: 15,
    tools: ['Multimetre', 'ESR metre', 'Osiloskop (varsa)'],
    safetyWarning: 'Primer-sekonder arası izolasyon sınırına dikkat edin.',
    steps: [
      DiagnosticStep(
        title: 'Yüksüz ve yüklü çıkış voltajını ölç',
        instruction: 'Çıkış DC gerilimini yüksüz ve yük bağlıyken karşılaştır.',
        expectedValue: 'Etiket değerinin ±%5 içinde sabit kalmalı',
      ),
      DiagnosticStep(
        title: 'Çıkış elektrolitik kondansatörlerini incele',
        instruction: 'Şişmiş, sızıntılı veya yüksek ESR değerine sahip kondansatörleri tespit et.',
        expectedValue: 'Düz kapak, düşük ESR (< 0.5 Ω tipik)',
      ),
      DiagnosticStep(
        title: 'Geri besleme (TL431 + optokuplör) hattını kontrol et',
        instruction: 'TL431 referans ucunu ve optokuplör LED/transistör tarafını kontrol et.',
        expectedValue: 'TL431 ref ≈ 2.50V DC sabit',
      ),
    ],
    causesAndFixes: [
      'Kurumuş çıkış veya VCC besleme kondansatörü → aynı/düşük ESR kapasitörle değiştir.',
      'Aşırı yük / hıçkırık (hiccup) koruma modu → yükteki kısa devreyi bul.',
      'TL431 veya optokuplör zayıflamış → değiştir.',
    ],
    tags: ['smps', 'cızırtı', 'ıslık', 'kondansatör', 'esr', 'tl431', 'optokuplör'],
  ),

  // ================= PCB & ELEKTRONİK KART =================
  const FaultGuide(
    code: 'PCB-01',
    category: FaultCategory.pcbElectronics,
    title: 'PCB Besleme Hattında Kısa Devre',
    summary: 'Kartın 3.3V / 5V / 12V / 24V hattı GND ile kısa devre olmuş, besleme korumaya geçiyor.',
    symptoms: ['kısa devre', 'kart açılmıyor', 'aşırı ısınıyor', 'gnd kısa'],
    severity: FaultSeverity.medium,
    voltageLevel: VoltageLevel.lowDc,
    estimatedMinutes: 25,
    tools: ['Multimetre', 'Akım sınırlı DC güç kaynağı', 'Termal kamera / izopropil alkol'],
    safetyWarning: 'Voltaj enjeksiyonu yaparken ASLA hattın nominal gerilimini aşmayın.',
    steps: [
      DiagnosticStep(
        title: 'Besleme hatlarının GND’ye direncini ölç',
        instruction: 'Enerjisiz kartta her voltaj rayında GND’ye direnç ve diyot değerini not et.',
        expectedValue: 'Kısa devreli hat genelde < 5 Ω / 0.00–0.05V gösterir',
      ),
      DiagnosticStep(
        title: 'Gözle yanık ve SMD seramik çatlak kontrolü',
        instruction: 'Büyüteç altında kararmış TVS diyot, delik entegre veya çatlamış MLCC kondansatör ara.',
        expectedValue: 'Görsel hasar izi yok',
      ),
      DiagnosticStep(
        title: 'Akım sınırlı düşük voltaj enjeksiyonu ile ısınan parçayı bul',
        instruction: 'Güç kaynağını 0.8–1.0V (max 1A) ayarlayıp kısa devreli raya ver; termal kamera veya alkol buharlaşmasıyla en çok ısınan elemanı tespit et.',
        expectedValue: 'Arızalı parça hızla ısınır',
      ),
      DiagnosticStep(
        title: 'Şüpheli parçayı söküp hattı yeniden ölç',
        instruction: 'Isınan MLCC/TVS/entegreyi sökünce rayın GND direncinin yükselip yükselmediğini doğrula.',
        expectedValue: 'Kısa devre kalkmış olmalı',
      ),
    ],
    causesAndFixes: [
      'Kısa devreli SMD seramik kondansatör (MLCC) → sök ve aynı değer/gerilimle yenile.',
      'Yanmış TVS/ters polarite diyodu → değiştir ve giriş gerilimini doğrula.',
      'Arızalı regülatör veya MCU → söküp besleme rayını yeniden test et.',
    ],
    tags: ['pcb', 'kart', 'kısa devre', 'smd', 'mlcc', 'tvs', 'termal', 'gnd'],
  ),
  const FaultGuide(
    code: 'PCB-02',
    category: FaultCategory.pcbElectronics,
    title: 'Soğuk Lehim / Çatlak Yol / Aralıklı Temassızlık',
    summary: 'Kart vurunca, ısınınca veya bükülünce çalışıp tekrar kesiliyor.',
    symptoms: ['temassızlık', 'aralıklı çalışıyor', 'soğuk lehim', 'sallayınca düzeliyor'],
    severity: FaultSeverity.low,
    voltageLevel: VoltageLevel.lowDc,
    estimatedMinutes: 20,
    tools: ['Büyüteç / mikroskop', 'Multimetre', 'Havya + flux + lehim'],
    safetyWarning: 'Müdahale öncesi kartın tüm bağlantılarını ve kondansatörlerini deşarj edin.',
    steps: [
      DiagnosticStep(
        title: 'Ağır ve ısınan elemanların lehim halkalarını incele',
        instruction: 'Röle, trafo, soket, konnektör ve güç dirençlerinin lehimlerinde mat/çatlak halka ara.',
        expectedValue: 'Parlak, konik ve kesintisiz lehim yüzeyi',
      ),
      DiagnosticStep(
        title: 'Süreklilik testi ile yol ve via kontrolü yap',
        instruction: 'İki uç noktadan multimetre bip kademesinde ölçerken konektörü hafifçe esnet.',
        expectedValue: 'Kesintisiz 0 Ω / bip',
      ),
      DiagnosticStep(
        title: 'Flux ile taze lehim yap ve izopropil ile temizle',
        instruction: 'Şüpheli pinlerin eski lehimini tazeleyip temizle, ardından kartı tekrar test et.',
        expectedValue: 'Sarsıntıda kesilme olmamalı',
      ),
    ],
    causesAndFixes: [
      'Isı döngüsü / titreşim kaynaklı soğuk lehim → flux + taze lehim uygula.',
      'Kırık bakır yol → kazıyıp ince jumper teli ile köprüle ve UV maske/vernikle sabitle.',
    ],
    tags: ['pcb', 'soğuk lehim', 'çatlak yol', 'temassızlık', 'röle', 'konnektör'],
  ),

  // ================= BEYAZ EŞYA & KLİMA =================
  const FaultGuide(
    code: 'APP-01',
    category: FaultCategory.applianceHvac,
    title: 'NTC Sıcaklık Sensörü Hatası (Açık / Kısa Devre)',
    summary: 'Klima, kombi veya beyaz eşyada sıcaklık sensörü hata kodu veriyor ya da yanlış sıcaklık okuyor.',
    symptoms: ['ntc', 'sensör hatası', 'yanlış sıcaklık', 'kombi hata', 'klima sensör'],
    severity: FaultSeverity.medium,
    voltageLevel: VoltageLevel.lowDc,
    estimatedMinutes: 10,
    tools: ['Multimetre', 'Termometre'],
    safetyWarning: 'Sensör sökmeden önce cihazın fişini çekin.',
    steps: [
      DiagnosticStep(
        title: 'Sensör soketini karttan çıkar ve direncini ölç',
        instruction: 'Oda sıcaklığında (~25°C) sensör uçlarını ohm kademesinde ölç.',
        expectedValue: 'Yaygın olarak 25°C’de ~5kΩ, 10kΩ veya 15kΩ (modele göre)',
      ),
      DiagnosticStep(
        title: 'Avuç içinde ısıtarak tepki kontrolü yap',
        instruction: 'Sensörü ısıtırken direnç değerinin düzenli şekilde düştüğünü gözlemle.',
        expectedValue: 'Sıcaklık arttıkça Ω değeri düşmeli (NTC)',
      ),
      DiagnosticStep(
        title: 'Kablo ve soket oksitlenmesini incele',
        instruction: 'Kablo ucundan sokete kadar süreklilik ve gevşek pin kontrolü yap.',
        expectedValue: 'Sağlam, korozyonsuz temas',
      ),
    ],
    causesAndFixes: [
      '0 Ω (kısa devre) veya OL (açık devre) → aynı β/kΩ değerinde yeni NTC tak.',
      'Değer kaymış / tepkisiz → sensörü değiştir.',
      'Sokette oksit/gevşeklik → kontak spreyi ile temizle, pinleri sık.',
    ],
    tags: ['ntc', 'sensör', 'kombi', 'klima', 'beyaz eşya', 'sıcaklık'],
  ),

  // ================= SENSÖR & OTOMASYON =================
  const FaultGuide(
    code: 'AUT-01',
    category: FaultCategory.automationSensor,
    title: 'RS485 / Modbus Haberleşme Kopması',
    summary: 'PLC/HMI ile sürücü veya sensör arasında zaman aşımı (timeout) ya da CRC hataları oluşuyor.',
    symptoms: ['rs485', 'modbus', 'haberleşme yok', 'crc hatası', 'timeout'],
    severity: FaultSeverity.medium,
    voltageLevel: VoltageLevel.lowDc,
    estimatedMinutes: 20,
    tools: ['Multimetre', 'USB-RS485 dönüştürücü (varsa)'],
    safetyWarning: 'Haberleşme hattını enerji kablosuyla aynı kanaldan geçirmeyin.',
    steps: [
      DiagnosticStep(
        title: 'A (+) ve B (–) polaritesini ve ortak referansı kontrol et',
        instruction: 'Her cihazda A/B uçlarının aynı sırada bağlandığını doğrula.',
        expectedValue: 'Tutarlı A-A / B-B topolojisi (papatya dizimi)',
      ),
      DiagnosticStep(
        title: '120 Ω sonlandırma dirençlerini ölç',
        instruction: 'Enerjisiz hatta A–B arası toplam direnci ölç.',
        expectedValue: 'İki uçta 120 Ω bağlıysa yaklaşık 60 Ω',
      ),
      DiagnosticStep(
        title: 'Baud rate, parity ve slave adreslerini doğrula',
        instruction: 'Master ve tüm slave cihazlarda aynı hız (örn. 9600/19200), parity (N/E/O) ve benzersiz ID olduğunu kontrol et.',
        expectedValue: 'Aynı haberleşme ayarları, çakışan adres yok',
      ),
      DiagnosticStep(
        title: 'Ekran (shield) ve EMI parazit kaynağını incele',
        instruction: 'Kablo blendajının yalnızca tek uçtan topraklandığından emin ol.',
        expectedValue: 'Tek nokta topraklama, VFD kablosundan uzak',
      ),
    ],
    causesAndFixes: [
      'Ters A/B bağlantısı → uçları düzelt.',
      'Eksik/fazla 120 Ω sonlandırma → sadece hattın iki ucuna tak.',
      'VFD paraziti → ekranlı bükümlü kablo (twisted pair) kullan ve ayır.',
    ],
    tags: ['rs485', 'modbus', 'plc', 'haberleşme', 'sensör', 'emi', 'crc'],
  ),
  const FaultGuide(
    code: 'AUT-02',
    category: FaultCategory.automationSensor,
    title: 'PLC Dijital Giriş / 24V Sensör Sinyali Okunmuyor',
    summary: 'Endüktif/optik sensör LED’i yanıyor veya yanmıyor ama PLC girişi 1 olmuyor.',
    symptoms: ['plc', 'sensör okumuyor', '24v giriş', 'npn pnp'],
    severity: FaultSeverity.medium,
    voltageLevel: VoltageLevel.lowDc,
    estimatedMinutes: 15,
    tools: ['Multimetre', 'Küçük tornavida'],
    safetyWarning: '24V DC hattını 230V AC uçlarına temas ettirmeyin.',
    steps: [
      DiagnosticStep(
        title: 'Sensör beslemesini (Kahverengi +24V / Mavi 0V) ölç',
        instruction: 'Sensör soketinde DC gerilimi doğrula.',
        expectedValue: '21V – 27V DC sabit',
      ),
      DiagnosticStep(
        title: 'PNP / NPN tipinin PLC ortak ucuna (COM) uyumunu kontrol et',
        instruction: 'PNP (+ çıkışı) için PLC COM ucu 0V’a, NPN (– çıkışı) için +24V’a bağlı olmalıdır.',
        expectedValue: 'Sensör ve giriş kartı tipi uyumlu',
      ),
      DiagnosticStep(
        title: 'Sinyal ucunu (Siyah) tetikleme anında ölç',
        instruction: 'Cisim algılanırken Siyah kablo ile 0V arası voltajı ölç.',
        expectedValue: 'PNP aktifken ~24V DC, pasifken ~0V DC',
      ),
    ],
    causesAndFixes: [
      'Yanlış PNP/NPN seçimi → uyumlu sensör veya ara röle kullan.',
      'Kablo ezilmesi / 0V kopukluğu → kabloyu veya klemensi yenile.',
    ],
    tags: ['plc', 'sensör', '24v', 'pnp', 'npn', 'otomasyon', 'giriş'],
  ),
];
