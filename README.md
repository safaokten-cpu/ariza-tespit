# ⚡ Arıza Tespit

[🇹🇷 Türkçe](#-türkçe) · [🇬🇧 English](#-english) · [🇪🇸 Español](#-español) · [🇫🇷 Français](#-français) · [🇩🇪 Deutsch](#-deutsch) · [🇷🇺 Русский](#-русский)

---

## 🇹🇷 Türkçe

Elektrik ve elektronik teknik arızalarını metin, görsel ve ses desteğiyle analiz etmeye ve adım adım gidermeye yardımcı olan **Flutter Android** uygulaması.

### Öne Çıkan Özellikler
* **Yapay zekâ destekli arıza analizi:** Metin, fotoğraf (üzerinde daire/ok işaretleme ile) veya ses kaydı ekleyerek Google Gemini üzerinden kontrol adımları oluşturma.
* **Çoklu dil desteği:** Türkçe, İngilizce, İspanyolca, Fransızca, Almanca ve Rusça arayüz, sesli okuma (TTS), PDF rapor ve Gemini AI yanıt dili desteği (ilk açılışta cihaz dili otomatik algılanır; *Ayarlar → Dil* bölümünden değiştirilebilir).
* **Çevrimdışı kullanım:** Kategori bazlı veri paketleri ve rehberler internetsiz çalışır *(hazır rehber metinleri şimdilik Türkçedir)*.
* **Kontrol listesi ve geçmiş:** Her adıma ölçüm/not ekleme, sorunlu adımı işaretleme, takip turları ve yerel kayıt geçmişi.
* **Eller serbest mod:** Kontrol adımlarının seçili dilde sesli okunması.
* **Saha araçları:** Motor akım, Ohm/güç, 4 bant direnç/SMD kod çözücü, gerilim düşümü hesaplayıcıları ve cep referans kartı.
* **Raporlama ve paylaşım:** Fotoğraflı PDF servis raporu oluşturma, metin paylaşımı ve ekip içi `.json` veri paketi aktarımı.

### Kurulum (Android)
1. [Releases](https://github.com/safaokten-cpu/ariza-tespit/releases/latest) sayfasından **`ariza-tespit.apk`** dosyasını indirip kurun.
2. Gerekirse Android ayarlarından *"Bilinmeyen kaynaklardan yükleme"* izni verin.

### Yapay Zekâ Anahtarı (Gemini API)
Online analiz için kendi **Google Gemini API** anahtarınızı **Ayarlar → Gemini Yapay Zeka** bölümünden ekleyebilirsiniz. Uygulama içinde adım adım anahtar alma rehberi yer alır.

### Güvenlik Uyarısı
Sonuçlar teknik ön teşhis ve kontrol listesi desteği sunar. Elektrik ve yüksek gerilim müdahaleleri yalnızca yetkili personel tarafından ve uygun KKD/LOTO prosedürleriyle yapılmalıdır.

---

## 🇬🇧 English

A **Flutter Android** app that helps diagnose and fix electrical and electronic faults step by step using text, annotated photos, and voice.

### Key Features
* **AI-powered fault analysis:** Submit text, photos (with circle/arrow markup), or audio recordings to generate actionable checklists via Google Gemini.
* **Multi-language support:** Interface, voice readout (TTS), PDF reports, and Gemini AI responses in Turkish, English, Spanish, French, German, and Russian (auto-detects device language on first launch; switch anytime in *Settings → Language*).
* **Offline mode:** Category-based data packs and guides work without internet *(built-in starter guides are currently in Turkish)*.
* **Checklist & history:** Add measurements/notes to steps, flag issues, run follow-up rounds, and keep local case history.
* **Hands-free mode:** Text-to-speech readout of checklist steps in the selected language.
* **Field tools:** Motor current, Ohm/power, 4-band resistor/SMD decoder, voltage drop calculators, and a pocket reference card.
* **Reports & sharing:** Generate PDF service reports with photos, share as text, and export/import team `.json` data packs.

### Installation (Android)
1. Download and install **`ariza-tespit.apk`** from the [Releases](https://github.com/safaokten-cpu/ariza-tespit/releases/latest) page.
2. Allow *"Install unknown apps"* in Android settings if prompted.

### AI API Key (Gemini)
Add your own **Google Gemini API** key under **Settings → Gemini AI** for online analysis. Step-by-step instructions are included inside the app.

### Safety Notice
Results provide preliminary technical diagnostics only. Electrical and high-voltage work must be performed solely by qualified personnel using proper PPE/LOTO procedures.

---

## 🇪🇸 Español

Aplicación **Flutter para Android** que ayuda a diagnosticar y reparar fallas eléctricas y electrónicas paso a paso mediante texto, fotos anotadas y voz.

### Características principales
* **Análisis con IA:** Envía texto, fotos (con círculos/flechas) o audio para generar listas de verificación con Google Gemini.
* **Soporte multilingüe:** Interfaz, lectura por voz (TTS), informes PDF y respuestas de IA en turco, inglés, español, francés, alemán y ruso (detección automática del idioma del dispositivo; cambiable en *Ajustes → Idioma*).
* **Uso sin conexión:** Paquetes de datos y guías por categoría disponibles sin internet *(las guías integradas están actualmente en turco)*.
* **Lista de control e historial:** Añade mediciones/notas, marca problemas, realiza rondas de seguimiento y guarda el historial localmente.
* **Modo manos libres:** Lectura por voz de los pasos en el idioma seleccionado.
* **Herramientas de campo:** Calculadoras de corriente de motor, Ohm/potencia, resistencias de 4 bandas/SMD, caída de tensión y tarjeta de bolsillo.
* **Informes y uso compartido:** Genera informes PDF con fotos, comparte texto e importa/exporta paquetes `.json` para tu equipo.

### Instalación (Android)
1. Descarga e instala **`ariza-tespit.apk`** desde [Releases](https://github.com/safaokten-cpu/ariza-tespit/releases/latest).
2. Permite *"Instalar aplicaciones desconocidas"* si Android lo solicita.

### Clave API (Gemini)
Añade tu propia clave de **Google Gemini API** en **Ajustes → Gemini IA** para el análisis en línea.

### Aviso de seguridad
Los resultados son orientativos. Los trabajos eléctricos solo deben ser realizados por personal cualificado con EPP/LOTO adecuados.

---

## 🇫🇷 Français

Application **Flutter Android** permettant de diagnostiquer et corriger les pannes électriques et électroniques étape par étape grâce au texte, aux photos annotées et à la voix.

### Fonctionnalités principales
* **Analyse par IA :** Ajoutez du texte, des photos (avec cercles/flèches) ou de l'audio pour générer une liste de contrôle via Google Gemini.
* **Support multilingue :** Interface, lecture vocale (TTS), rapports PDF et réponses IA en turc, anglais, espagnol, français, allemand et russe (détection automatique de la langue ; modifiable dans *Paramètres → Langue*).
* **Mode hors ligne :** Packs de données et guides par catégorie accessibles sans internet *(les guides intégrés sont actuellement en turc)*.
* **Liste de contrôle & historique :** Ajoutez des mesures/notes, signalez les défauts, effectuez des tours de suivi et conservez l'historique localement.
* **Mode mains libres :** Lecture vocale des étapes dans la langue sélectionnée.
* **Outils de terrain :** Calculateurs de courant moteur, Ohm/puissance, résistances 4 anneaux/SMD, chute de tension et carte mémoire.
* **Rapports & partage :** Générez des rapports PDF illustrés, partagez en texte et importez/exportez des packs `.json` d'équipe.

### Installation (Android)
1. Téléchargez et installez **`ariza-tespit.apk`** depuis la page [Releases](https://github.com/safaokten-cpu/ariza-tespit/releases/latest).
2. Autorisez *"Sources inconnues"* dans Android si nécessaire.

### Clé API (Gemini)
Ajoutez votre propre clé **Google Gemini API** dans **Paramètres → Gemini IA** pour l'analyse en ligne.

### Avertissement de sécurité
Les résultats fournissent un pré-diagnostic indicatif. Les interventions électriques doivent être réalisées uniquement par du personnel qualifié avec EPI/LOTO.

---

## 🇩🇪 Deutsch

Eine **Flutter-Android-App** zur schrittweisen Diagnose und Behebung von Elektro- und Elektronikfehlern mithilfe von Text, markierten Fotos und Sprache.

### Hauptfunktionen
* **KI-Fehleranalyse:** Text, Fotos (mit Kreisen/Pfeilen) oder Audio hochladen und über Google Gemini Checklisten erstellen lassen.
* **Mehrsprachige Unterstützung:** Oberfläche, Sprachausgabe (TTS), PDF-Berichte und KI-Antworten in Türkisch, Englisch, Spanisch, Französisch, Deutsch und Russisch (automatische Erkennung der Gerätesprache; änderbar unter *Einstellungen → Sprache*).
* **Offline-Nutzung:** Kategorie-Datenpakete und Anleitungen funktionieren ohne Internet *(integrierte Standardanleitungen sind derzeit auf Türkisch)*.
* **Checkliste & Verlauf:** Messwerte/Notizen hinzufügen, Fehler markieren, Nachverfolgungsrunden durchführen und lokalen Verlauf speichern.
* **Freihandmodus:** Vorlesen der Prüfschritte in der gewählten Sprache.
* **Feldwerkzeuge:** Motorstrom-, Ohm/Leistungs-, 4-Band-Widerstands-/SMD-, Spannungsfall-Rechner und Taschenkarte.
* **Berichte & Teilen:** PDF-Serviceberichte mit Fotos erstellen, als Text teilen und Team-`.json`-Pakete importieren/exportieren.

### Installation (Android)
1. **`ariza-tespit.apk`** von der Seite [Releases](https://github.com/safaokten-cpu/ariza-tespit/releases/latest) herunterladen und installieren.
2. Falls erforderlich, in den Android-Einstellungen *"Aus unbekannten Quellen installieren"* erlauben.

### KI-API-Schlüssel (Gemini)
Fügen Sie Ihren eigenen **Google Gemini API**-Schlüssel unter **Einstellungen → Gemini-KI** für die Online-Analyse hinzu.

### Sicherheitshinweis
Die Ergebnisse dienen nur der vorläufigen Orientierung. Elektrische Arbeiten dürfen ausschließlich von Fachpersonal mit geeigneter PSA/LOTO durchgeführt werden.

---

## 🇷🇺 Русский

Приложение **Flutter для Android**, помогающее пошагово диагностировать и устранять электрические и электронные неисправности с помощью текста, размеченных фото и голоса.

### Основные возможности
* **ИИ-анализ неисправностей:** Загружайте текст, фото (с кругами/стрелками) или аудио для создания чек-листов через Google Gemini.
* **Многоязычная поддержка:** Интерфейс, озвучка (TTS), PDF-отчёты и ответы ИИ на турецком, английском, испанском, французском, немецком и русском языках (автоопределение языка устройства; меняется в *Настройки → Язык*).
* **Офлайн-режим:** Пакеты данных по категориям работают без интернета *(встроенные справочники пока на турецком языке)*.
* **Чек-лист и история:** Добавление замеров и заметок, отметка проблемного шага, повторные раунды и локальная история.
* **Режим «Свободные руки»:** Озвучка шагов проверки на выбранном языке.
* **Полевые инструменты:** Калькуляторы тока двигателя, закона Ома/мощности, 4-полосных/SMD резисторов, падения напряжения и шпаргалка.
* **Отчёты и обмен:** Создание PDF-отчётов с фото, отправка текстом и экспорт/импорт командных `.json`-пакетов.

### Установка (Android)
1. Скачайте и установите **`ariza-tespit.apk`** со страницы [Releases](https://github.com/safaokten-cpu/ariza-tespit/releases/latest).
2. При необходимости разрешите установку из неизвестных источников в настройках Android.

### API-ключ ИИ (Gemini)
Добавьте собственный ключ **Google Gemini API** в разделе **Настройки → Gemini ИИ** для онлайн-анализа.

### Предупреждение о безопасности
Результаты носят предварительный справочный характер. Электротехнические работы должен выполнять только квалифицированный персонал с соблюдением правил СИЗ и LOTO.
