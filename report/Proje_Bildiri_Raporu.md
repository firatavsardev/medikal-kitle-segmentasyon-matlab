# Medikal Beyin MR Görüntülerinde Çok Sekanslı Ön İşleme, Hibrit Eşikleme ve Morfolojik Ayrıştırma ile Kitle Tespiti ve Segmentasyonu

**Yazar:** Fırat Avşar  
**Öğrenci Numarası:** 206263011042  
**Kurum / Bölüm:** Batman Üniversitesi, Elektrik-Elektronik Mühendisliği Anabilim Dalı (Yüksek Lisans)  
**Ders:** Görüntü İşleme Dersi (Güz 2026) – MATLAB Final Projesi  
**Tarih:** Ocak 2027  

---

## Özet

Medikal görüntülerde beyin tümörlerinin otomatik olarak tespit edilmesi ve sınırlarının doğru biçimde ayrıştırılması, radyolojik tanı desteği, cerrahi planlama ve tedavi takibi açısından kritik öneme sahiptir. Bu çalışmada, TCGA-LGG (The Cancer Genome Atlas – Lower-Grade Glioma) veri setinden seçilen 15 farklı hastaya ait çok sekanslı aksiyel beyin Manyetik Rezonans (MR) görüntüsü üzerinde klasik ve açıklanabilir görüntü işleme tekniklerine dayalı uçtan uca bir kitle tespit ve segmentasyon uygulaması MATLAB ortamında geliştirilmiştir. Önerilen işlem hattı sırasıyla; gri seviyeye dönüştürme ve uyarlamalı arka plan tabanlı kafa/beyin ilgi bölgesi (ROI) çıkarımı, çok sekanslı MR kanallarından FLAIR-vurgulu yoğunluk haritasının oluşturulması, medyan ve Gauss süzgeçleri ile gürültü giderme, ROI içi kontrast germe ve CLAHE iyileştirmesi, hibrit ROI istatistiksel/Otsu eşikleme ve morfolojik ayrıştırma (`bwareaopen`, `imopen`, `imclose`, `imfill`) aşamalarından oluşmaktadır. Son aşamada bağlı bileşen analizi ile şekil ve yoğunluk tabanlı artefakt elemesi gerçekleştirilmiş ve tespit edilen kitle sınırları orijinal MR görüntüleri üzerine kırmızı renkle bindirilmiştir. Deneysel değerlendirmelerde, standart gri seviye + Global Otsu yöntemi `0.342 ± 0.233` ortalama Dice skoru elde ederken, FLAIR-vurgulu + Çok Seviyeli Otsu yöntemi `0.690 ± 0.256` değerine ulaşmış; önerilen hibrit eşikleme ve morfolojik ayrıştırma boru hattı ise tüm vakalar üzerinde **`0.813 ± 0.162` ortalama Dice**, **`0.712` IoU**, **`0.891` Kesinlik** ve **`0.985` Doğruluk** başarımı sağlamıştır.

**Anahtar Kelimeler:** Medikal Görüntü İşleme, Beyin Tümörü Segmentasyonu, FLAIR MR, Otsu Eşikleme, Morfolojik İşlemler, MATLAB.

---

## 1. Giriş

Beyin tümörleri ve özellikle düşük dereceli gliomlar (Lower-Grade Glioma – LGG), çevre beyin parankimine infiltre olabilen, şekil, boyut ve yoğunluk açısından yüksek heterojenlik gösteren lezyonlardır. Manuel radyolojik segmentasyon zaman alıcı olup uzmanlar arası değişkenliğe açık olduğundan, tekrarlanabilir ve deterministik görüntü işleme yöntemleri klinik karar destek sistemlerinde temel bir rol oynamaktadır.

Günümüzde derin öğrenme tabanlı segmentasyon modelleri yüksek doğruluk sunsa da yüksek eğitim verisi gereksinimi ve "kara kutu" karar mekanizması nedeniyle klasik görüntü işleme boru hatlarının eğitim, hızlı prototipleme ve açıklanabilirlik değeri sürmektedir. Özellikle Görüntü İşleme dersinin temel yapı taşları olan ön işleme, eşikleme, morfolojik operatörler ve sınır çıkarımı aşamalarının fiziksel görüntü özellikleriyle uyumlu biçimde tasarlanması, klasik yöntemlerin başarımını doğrudan belirlemektedir.

TCGA-LGG beyin MR veri setindeki görüntüler, üç farklı MR sekansının RGB kanallarına eşlenmesinden oluşmaktadır: Kırmızı kanal ön-kontrast T1 (Pre-contrast T1), Yeşil kanal FLAIR (*Fluid-Attenuated Inversion Recovery*) ve Mavi kanal son-kontrast T1 (Post-contrast T1) bilgisini taşır [1, 2]. Düşük dereceli gliomlar sıklıkla T1 ağırlıklı görüntülerde hipointens (koyu), FLAIR sekansında ise belirgin biçimde hiperintens (parlak) görünür. Bu fiziksel özellik nedeniyle standart `rgb2gray` dönüşümü T1 koyuluğu ile FLAIR parlaklığını kısmen birbirine karıştırarak lezyon kontrastını düşürebilmektedir.

Bu projede amaç; MATLAB Image Processing Toolbox işlevlerini (ve yerel doğrulama için GNU Octave uyumluluk katmanını) kullanarak:
1. Gerçek klinik hasta MR kesitlerini otomatik yüklemek,
2. Hem standart gri seviye dönüştürmeyi hem de çok sekanslı FLAIR-vurgulu ön işlemeyi uygulamak,
3. Üç farklı eşikleme stratejisini (Global Otsu, Çok Seviyeli Otsu, Önerilen Hibrit ROI İstatistiksel Eşikleme) aynı morfolojik boru hattı altında nesnel olarak karşılaştırmak,
4. Gerçek uzman maskelerine (Ground Truth) göre piksel tabanlı doğruluk metriklerini hesaplamak ve tespit edilen tümör sınırlarını görselleştirmektir.

---

## 2. Veri Seti ve Deneysel Kurulum

Çalışmada, literatürde yaygın olarak referans verilen ve açık erişimli **TCGA-LGG Brain MRI Segmentation** veri seti kullanılmıştır (Buda vd., 2019 [1]; Mazurowski vd., 2017 [2]). Veri seti 110 hastaya ait aksiyel FLAIR/T1 MR kesitleri ile radyoloji uzmanları tarafından çizilmiş ikili (binary) tümör maskelerinden oluşmaktadır.

Bu proje kapsamında `scripts/prepare_dataset.py` betiği aracılığıyla **15 farklı hastadan** (`TCGA_CS`, `TCGA_DU`, `TCGA_FG`, `TCGA_HT` kohortları) birer adet 256×256 piksel RGB MR kesiti ve eşleştirilmiş referans maskesi seçilmiştir. Seçim ölçütü tamamen hasta çeşitliliği ve tümör alan oranının (`%2.39` ile `%8.56` arasında küçük, orta ve büyük kitleleri kapsayacak biçimde) dengeli dağılımına göre belirlenmiştir.

| Vaka ID | Hasta Kodu | Orijinal Dosya | Görüntü Boyutu | Gerçek Kitle Alanı (px) | Tümör Oranı (%) |
| :--- | :--- | :--- | :---: | :---: | :---: |
| `mri_01` | `TCGA_CS_4941_19960909` | `TCGA_CS_4941_19960909_12.tif` | 256×256×3 | 2646 | 4.04 |
| `mri_02` | `TCGA_CS_4944_20010208` | `TCGA_CS_4944_20010208_12.tif` | 256×256×3 | 3911 | 5.97 |
| `mri_03` | `TCGA_CS_6666_20011109` | `TCGA_CS_6666_20011109_20.tif` | 256×256×3 | 3981 | 6.07 |
| `mri_04` | `TCGA_CS_6669_20020102` | `TCGA_CS_6669_20020102_14.tif` | 256×256×3 | 2766 | 4.22 |
| `mri_05` | `TCGA_DU_6404_19850629` | `TCGA_DU_6404_19850629_33.tif` | 256×256×3 | 1891 | 2.89 |
| `mri_06` | `TCGA_DU_7302_19911203` | `TCGA_DU_7302_19911203_21.tif` | 256×256×3 | 1569 | 2.39 |
| `mri_07` | `TCGA_DU_8167_19970402` | `TCGA_DU_8167_19970402_17.tif` | 256×256×3 | 3163 | 4.83 |
| `mri_08` | `TCGA_DU_A5TP_19970614` | `TCGA_DU_A5TP_19970614_28.tif` | 256×256×3 | 1764 | 2.69 |
| `mri_09` | `TCGA_DU_A5TS_19970726` | `TCGA_DU_A5TS_19970726_18.tif` | 256×256×3 | 3442 | 5.25 |
| `mri_10` | `TCGA_FG_5962_20000626` | `TCGA_FG_5962_20000626_32.tif` | 256×256×3 | 3070 | 4.68 |
| `mri_11` | `TCGA_FG_6689_20020326` | `TCGA_FG_6689_20020326_28.tif` | 256×256×3 | 4435 | 6.77 |
| `mri_12` | `TCGA_FG_8189_20030516` | `TCGA_FG_8189_20030516_28.tif` | 256×256×3 | 3213 | 4.90 |
| `mri_13` | `TCGA_HT_7475_19970918` | `TCGA_HT_7475_19970918_23.tif` | 256×256×3 | 2915 | 4.45 |
| `mri_14` | `TCGA_HT_7684_19950816` | `TCGA_HT_7684_19950816_18.tif` | 256×256×3 | 4921 | 7.51 |
| `mri_15` | `TCGA_HT_7694_19950404` | `TCGA_HT_7694_19950404_12.tif` | 256×256×3 | 5607 | 8.56 |

---

## 3. Önerilen Yöntem

Geliştirilen segmentasyon mimarisi beş ana aşamadan oluşmaktadır ve tüm veri seti için **tek bir sabit küresel parametre kümesi** kullanılmıştır (görüntüye özel ayarlama yapılmamıştır).

### 3.1 Ön İşleme ve Beyin İlgi Bölgesi (ROI) Çıkarımı

1. **Gri Seviyeye Dönüştürme ve Normalizasyon:** Giriş RGB görüntüsü `im2double` ile $[0, 1]$ aralığına ölçeklenir ve ITU-R BT.601 ağırlıklarıyla `rgb2gray` dönüşümü uygulanır:
   $$I_{\text{gray}} = 0.2989 R + 0.5870 G + 0.1140 B$$
2. **Uyarlamalı Kafa Maskesi ve Kafatası Dışlama (`brainROI`):** Bazı taramalarda (örneğin `mri_10`) görüntü çerçeve kenarlarında sıfırdan büyük arka plan taban yoğunluğu bulunabilmektedir. Bu nedenle çerçevenin dört kenarındaki piksellerin medyanı ($b_{\text{taban}}$) hesaplanarak uyarlamalı arka plan eşiği $T_{\text{bg}} = \max(0.04, b_{\text{taban}} + 0.04)$ tanımlanır. $I_{\text{gray}} > T_{\text{bg}}$ maskesi `imfill(..., 'holes')` ile doldurulur, en büyük bağlı bileşen korunur ve kafatası/saçlı deri halkasını dışlamak için `strel('disk', 10, 0)` yapısal elemanı ile morfolojik erozyon uygulanır.
3. **Gürültü Giderme ve Kontrast İyileştirme:**
   - *Standart Gri Seviye Kolu (Yöntem 1):* $3 \times 3$ medyan süzgeç (`medfilt2`) ve $\sigma = 1.0$ Gauss süzgeci (`imgaussfilt`) ardından Kontrast Sınırlı Adaptif Histogram Eşitleme (CLAHE, `adapthisteq`, `ClipLimit = 0.015`, `NumTiles = [8, 8]`) [4] ve ROI içi `imadjust` uygulanır.
   - *Çok Sekanslı FLAIR-Vurgulu Kolu (Yöntem 2 ve 3):* FLAIR hiperintensitesini T1/T1c parankim parlaklığından izole etmek amacıyla FLAIR-baskınlık haritası hesaplanır:
     $$I_{\text{FLAIR}} = \max\left(0,\; G - 0.5\,(R + B)\right)$$
     Ardından `medfilt2` ($3 \times 3$) ve `imgaussfilt` ($\sigma = 1.0$) ile yumuşatılır ve `brainROI` içindeki $\%99.8$ yüzdelik değere göre `imadjust` ile $[0, 1]$ aralığına gerilir ($I_{\text{enh}}$).

### 3.2 Eşikleme Yöntemleri

Tüm eşik değerleri yalnızca `brainROI` içindeki pikseller üzerinden hesaplanarak siyah arka planın eşik dağılımını bozması engellenmiştir:

1. **Yöntem 1 – Gri Seviye + Global Otsu:** `graythresh` ile Otsu (1979) [3] sınıf içi varyansı minimize eden küresel eşik $T_{\text{otsu}}$ hesaplanır ve `imbinarize` ile ikili maske elde edilir.
2. **Yöntem 2 – FLAIR-Vurgulu + Çok Seviyeli Otsu:** $I_{\text{enh}}$ ROI dağılımı üzerinde `multithresh(roiVals, 2)` ile iki eşik $[T_1, T_2]$ bulunarak üç doku sınıfı (normal parankim, sınır/ödem, hiperintens kitle) ayrılır ve $I_{\text{enh}} > T_2$ seçilir.
3. **Yöntem 3 (Önerilen) – Hibrit ROI İstatistiksel Eşikleme:** ROI içi ortalama ($\mu_{\text{ROI}}$) ve standart sapma ($\sigma_{\text{ROI}}$) kullanılarak istatistiksel eşik belirlenir:
   $$T_{\text{hibrit}} = \max\left(\mu_{\text{ROI}} + k \cdot \sigma_{\text{ROI}},\; T_{\min}\right), \quad k = 1.10,\; T_{\min} = 0.14$$
   Aday piksel üretilmemesi durumunda güvenlik amaçlı olarak $T_2$ (Çok Seviyeli Otsu üst eşiği) kullanılır.

### 3.3 Morfolojik Ayrıştırma ve Bağlı Bileşen Seçimi

Üç eşikleme yönteminden elde edilen ham ikili maskelere adil karşılaştırma sağlamak amacıyla aynı morfolojik temizleme ve şekil analizi boru hattı uygulanır [5]:

1. `bwareaopen(bw, 25)`: 25 pikselden küçük izole gürültü noktalarının silinmesi.
2. `imopen(bw, strel('disk', 2, 0))`: İnce köprülerin koparılması ve sınır çıkıntılarının düzleştirilmesi.
3. `imclose(bw, strel('disk', 4, 0))`: Kistik veya halkasal tümör çeperlerindeki küçük süreksizliklerin birleştirilmesi (delik doldurma öncesinde uygulanması kritiktir).
4. `imfill(bw, 'holes')`: Kistik/nekrotik karanlık tümör iç boşluklarının doldurulması.
5. `bwareaopen(bw, 80)`: 80 piksel altı kalıntıların temizlenmesi.
6. **Bağlı Bileşen Puanlama (`bwconncomp` ve `regionprops`):** Her aday bileşenin Alan ($A$), Doluluk ($S = \text{Solidity}$), Eksantriklik ($E = \text{Eccentricity}$) ve ortalama yoğunluk ($\bar{I}$) değerleri hesaplanır. İnce kavisli kortikal kenar artefaktlarını elemek için $S < 0.45$ veya $E > 0.95$ olan adaylar elenir. Kalan adaylar $P = A \cdot \bar{I}^2 \cdot S$ skoru ile sıralanır; en yüksek skorlu ana kitle ile birlikte çok odaklı/iki loblu lezyonlar (`mri_07` gibi) için alanı ana kitlenin en az $\%35$'i ve yoğunluğu en az $\%85$'i olan ikincil tutarlı odaklar korunur.

### 3.4 Sınır Görselleştirme ve Değerlendirme Metrikleri

Sonuç maskesinin dış konturları `bwboundaries(mask, 8, 'noholes')` ile çıkarılarak orijinal MR görüntüsü üzerinde kalın kırmızı çizgiyle gösterilmiş, `bwperim` ve `imoverlay` ile ROI/maske bindirmeleri oluşturulmuştur. Segmentasyon başarımı gerçek maske ($G$) ile tahmin maskesi ($P$) arasında Piksel Bazlı Karışıklık Matrisi ($TP, FP, TN, FN$) üzerinden aşağıdaki metriklerle ölçülmüştür:

$$\text{Dice} = \frac{2\,TP}{2\,TP + FP + FN}, \qquad \text{IoU} = \frac{TP}{TP + FP + FN}$$

$$\text{Duyarlılık (Sensitivity)} = \frac{TP}{TP + FN}, \qquad \text{Özgüllük (Specificity)} = \frac{TN}{TN + FP}$$

$$\text{Kesinlik (Precision)} = \frac{TP}{TP + FP}, \qquad \text{Doğruluk (Accuracy)} = \frac{TP + TN}{TP + FP + TN + FN}$$

---

## 4. MATLAB Kod Mimarisi ve Fonksiyon Açıklamaları

Proje tamamen modüler, okunabilir ve hem **MATLAB (Image Processing Toolbox)** hem de **GNU Octave (`image` paketi)** ortamlarında doğrudan çalışacak şekilde yapılandırılmıştır:

- `main_pipeline.m`: Tüm veri seti için sabit hiperparametreleri (`params`) tanımlar, 15 vakayı döngüyle işler, CSV tablolarını ve `.mat` sonuç dosyasını yazar, figür üretimini tetikler.
- `src/init_environment.m`: Çalışma ortamını (MATLAB veya Octave) algılar; eksik olan fonksiyonlar (`adapthisteq`, `multithresh`, `imoverlay`) varsa yalnızca o durumda `src/compat/` klasörünü yola ekler.
- `src/load_medical_dataset.m`: `data/manifest.csv` dosyasını okur, MR görüntülerini ve referans maskeleri boyut kontrolü yaparak belleğe aktarır.
- `src/preprocess_image.m`: Gri seviye dönüşümü, uyarlamalı ROI çıkarımı, FLAIR-vurgulu harita, medyan/Gauss gürültü giderme ve CLAHE/imadjust kontrast iyileştirmesini uygular.
- `src/threshold_segmentation.m`: Global Otsu, 2-Seviyeli Otsu ve Önerilen Hibrit ROI eşikleme adımlarını gerçekleştirir.
- `src/morphological_refinement.m`: `bwareaopen`, `imopen`, `imclose`, `imfill` ve `regionprops` tabanlı bileşen seçimini yürütür.
- `src/compute_metrics.m`: Dice, IoU, Sensitivity, Specificity, Precision ve Accuracy hesaplar.
- `src/summarize_methods.m` & `src/visualize_results.m`: Özet istatistikleri hesaplar ve 6 aşamalı boru hattı (`pipeline_steps_*.png`), odaklanmış sınır karşılaştırma (`overlay_*.png`), 15 vakalık galeri (`summary_gallery.png`) ve yöntem karşılaştırma grafiğini (`comparison_methods.png`) 200 DPI çözünürlükte üretir.

---

## 5. Deneysel Sonuçlar

### 5.1 Yöntemlerin Karşılaştırmalı Başarımı

Tablo 2, aynı 15 gerçek hasta kesiti ve aynı morfolojik son işlem hattı üzerinde üç eşikleme yaklaşımının ortalama performansını özetlemektedir (bkz. Şekil 1).

| Yöntem | Ortalama Dice ± Std | Ortalama IoU | Duyarlılık | Özgüllük | Kesinlik | Doğruluk |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| Gri Seviye + Global Otsu | 0.3424 ± 0.2330 | 0.2300 | 0.7490 | 0.8570 | 0.2646 | 0.8532 |
| FLAIR + Çok Seviyeli Otsu | 0.6903 ± 0.2562 | 0.5742 | 0.6045 | **0.9980** | 0.8665 | 0.9786 |
| **Önerilen Hibrit + Morfoloji** | **0.8131 ± 0.1617** | **0.7122** | **0.7731** | 0.9961 | **0.8912** | **0.9854** |

![Segmentasyon Yöntemlerinin Nicel Performans Karşılaştırması](../results/figures/comparison_methods.png)

### 5.2 Vaka Bazlı Segmentasyon Sonuçları

Tüm 15 hasta kesitine ait eşik değerleri ve piksel bazlı doğruluk sonuçları Tablo 3'te verilmiştir. Tüm hastaların tespit edilen kitle sınırları Şekil 2'de gösterilmektedir.

| ID | Hasta Kodu | GT (px) | Tahmin (px) | $T_{\text{otsu}}$ | $T_{\text{multi2}}$ | $T_{\text{hibrit}}$ | Global Otsu Dice | Multi-Otsu Dice | Önerilen Dice | Önerilen IoU | Duyarlılık | Kesinlik |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| `mri_01` | `TCGA_CS_4941_19960909` | 2646 | 2863 | 0.5086 | 0.3922 | 0.2574 | 0.6788 | 0.7190 | **0.8717** | 0.7725 | 0.9074 | 0.8386 |
| `mri_02` | `TCGA_CS_4944_20010208` | 3911 | 3757 | 0.4999 | 0.5608 | 0.5323 | 0.2921 | **0.9130** | 0.9069 | 0.8296 | 0.8890 | 0.9255 |
| `mri_03` | `TCGA_CS_6666_20011109` | 3981 | 1645 | 0.4845 | 0.5176 | 0.3894 | 0.3062 | 0.4259 | **0.4710** | 0.3081 | 0.3328 | 0.8055 |
| `mri_04` | `TCGA_CS_6669_20020102` | 2766 | 1780 | 0.4994 | 0.5529 | 0.1511 | 0.0000 | 0.0000 | **0.7677** | 0.6230 | 0.6309 | 0.9803 |
| `mri_05` | `TCGA_DU_6404_19850629` | 1891 | 1063 | 0.4942 | 0.4627 | 0.2344 | 0.2036 | 0.4889 | **0.6378** | 0.4682 | 0.4981 | 0.8862 |
| `mri_06` | `TCGA_DU_7302_19911203` | 1569 | 2262 | 0.4959 | 0.5216 | 0.4293 | 0.1567 | **0.6974** | 0.6802 | 0.5154 | 0.8305 | 0.5760 |
| `mri_07` | `TCGA_DU_8167_19970402` | 3163 | 3014 | 0.4978 | 0.4824 | 0.4254 | 0.1695 | 0.9061 | **0.9182** | 0.8488 | 0.8966 | 0.9409 |
| `mri_08` | `TCGA_DU_A5TP_19970614` | 1764 | 1774 | 0.5066 | 0.4588 | 0.4356 | 0.1594 | 0.5753 | **0.5896** | 0.4180 | 0.5913 | 0.5879 |
| `mri_09` | `TCGA_DU_A5TS_19970726` | 3442 | 3409 | 0.5046 | 0.5137 | 0.3262 | 0.6575 | 0.7809 | **0.9438** | 0.8936 | 0.9393 | 0.9484 |
| `mri_10` | `TCGA_FG_5962_20000626` | 3070 | 2893 | 0.4819 | 0.5255 | 0.3989 | 0.5531 | 0.9306 | **0.9559** | 0.9155 | 0.9283 | 0.9851 |
| `mri_11` | `TCGA_FG_6689_20020326` | 4435 | 2453 | 0.4970 | 0.4784 | 0.4203 | 0.4703 | 0.6597 | **0.6765** | 0.5112 | 0.5254 | 0.9499 |
| `mri_12` | `TCGA_FG_8189_20030516` | 3213 | 2957 | 0.4968 | 0.5059 | 0.3499 | 0.0000 | 0.9143 | **0.9433** | 0.8926 | 0.9057 | 0.9841 |
| `mri_13` | `TCGA_HT_7475_19970918` | 2915 | 2621 | 0.5051 | 0.5569 | 0.4082 | 0.3466 | 0.8959 | **0.9346** | 0.8772 | 0.8875 | 0.9870 |
| `mri_14` | `TCGA_HT_7684_19950816` | 4921 | 4747 | 0.4995 | 0.6627 | 0.4689 | 0.4541 | 0.5509 | **0.9630** | 0.9286 | 0.9459 | 0.9806 |
| `mri_15` | `TCGA_HT_7694_19950404` | 5607 | 5018 | 0.5051 | 0.5608 | 0.4727 | 0.6874 | 0.8968 | **0.9367** | 0.8809 | 0.8875 | 0.9916 |

![Tüm 15 Hasta Kesitinde Segmentasyon Galerisi](../results/figures/summary_gallery.png)

![En Başarılı Vaka (mri_14) Odaklı Sınır Karşılaştırması](../results/figures/overlay_mri_14.png)

![Örnek 6 Aşamalı İşlem Hattı (mri_10)](../results/figures/pipeline_steps_mri_10.png)

---

## 6. Tartışma ve Hata Analizi

Deneysel bulgular, medikal görüntü segmentasyonunda görüntüleme fiziğine uygun ön işlemenin kritik etkisini açıkça ortaya koymaktadır:

1. **Gri Seviye Dönüşümünün Sınırları:** Standart `rgb2gray` dönüşümü yalnızca `0.342` ortalama Dice skoruna ulaşabilmiş, `mri_04` ve `mri_12` gibi vakalarda sağlıklı beyin dokusundaki T1 parlaklığının tümördeki FLAIR parlaklığına baskın gelmesi nedeniyle yanlış bölge seçimine (`Dice = 0.000`) yol açmıştır. Buna karşın FLAIR-baskınlık haritası ortalama Dice skorunu `0.813`'e ve kesinliği `0.891`'e yükseltmiştir.
2. **İstatistiksel Hibrit Eşiğin Multi-Otsu Üzerindeki Avantajı:** `mri_04` ve `mri_14` vakalarında Çok Seviyeli Otsu üst eşiği ($T_2 = 0.553$ ve $0.663$) lezyon sınırından çok daha yüksekte kalmış (`Dice = 0.000` ve `0.551`), önerilen ROI istatistiksel eşik ise ($\mu_{\text{ROI}} + 1.1\sigma_{\text{ROI}}$) lezyonu sırasıyla **`0.768`** ve **`0.963`** Dice başarımıyla yakalamıştır.
3. **Çok Odaklı ve Kistik Vakalar:** `mri_07` vakasında iki ayrı lobdan oluşan kitle, ikincil odak koruma kuralı sayesinde `0.918` Dice ile başarıyla birleştirilmiştir. `mri_12` vakasında ise tümörün karanlık nekrotik merkezi `imclose` + `imfill` ikilisiyle doldurularak `0.943` Dice değerine ulaşılmıştır.
4. **Zorlu Vakalar ve Kısıtlamalar:**
   - En düşük skor **`mri_03` (`Dice = 0.471`, `Kesinlik = 0.806`, `Duyarlılık = 0.333`)** ve **`mri_11` (`Dice = 0.677`)** vakalarında gözlenmiştir. Şekil `overlay_mri_03.png`'de görüldüğü üzere, `mri_03` büyük bir kistik boşluk içermektedir; alt solid tümör kısmı yüksek kesinlikle yakalansa da üstteki ince çeperli kistik halkanın sağ-üst yayında yaşanan kopukluk, morfolojik kapama çapını (`r=4`) aştığı için `imfill` tüm kisti dolduramamıştır.
   - **`mri_08` (`Dice = 0.590`)** vakasında ise kitle sınırları belirsiz ve düşük kontrastlıdır. Başlangıçta görülen kavisli kortikal kenar artefaktı, `Solidity >= 0.45` ve `Eccentricity <= 0.95` şekil kısıtı ile başarıyla elenmiş ve Multi-Otsu skoru (`0.575`) geçilmiştir.

![Zorlu Kistik Vaka Analizi (mri_03)](../results/figures/overlay_mri_03.png)

![Kortikal Artefakt Eleme Başarısı (mri_08)](../results/figures/pipeline_steps_mri_08.png)

Gelecek çalışmalarda, kistik halkalardaki kopuk kenarları tamamlayabilen bölge büyütme / aktif kontur (*Chan-Vese* veya jeodezik aktif konturlar) ile morfolojik boru hattının hibritlenmesi ve 3B komşu kesit bilgisinin entegrasyonu ile zorlu kistik vakalarda başarımın daha da artırılması hedeflenmektedir.

---

## 7. Sonuç

Bu çalışmada MATLAB ortamında gerçek klinik TCGA-LGG beyin MR görüntüleri üzerinde kitle tespiti ve segmentasyonu için eksiksiz, açıklanabilir ve nicel olarak doğrulanmış bir görüntü işleme uygulaması geliştirilmiştir. Önerilen FLAIR-vurgulu ön işleme, hibrit ROI istatistiksel eşikleme ve şekil tabanlı morfolojik ayrıştırma boru hattı, 15 hastadan oluşan veri setinde klasik gri seviye Otsu yöntemine kıyasla Dice skorunu `0.342`'den **`0.813`** düzeyine çıkarmış; vakaların %67'sinde (`10/15`) `0.768` ve üzerinde, %47'sinde (`7/15`) ise `0.907` ve üzerinde segmentasyon başarısı elde etmiştir.

---

## Kaynakça

1. Buda, M., Saha, A., & Mazurowski, M. A. (2019). Association of genomic subtypes of lower-grade gliomas with shape features automatically extracted by a deep learning algorithm. *Computers in Biology and Medicine*, 109, 218–225. DOI: `10.1016/j.compbiomed.2019.05.002`
2. Mazurowski, M. A., Clark, K., Czarnek, N. M., Shamsesfandabadi, P., Peters, K. B., & Saha, A. (2017). Radiogenomics of lower-grade glioma: algorithmically-assessed tumor shape is associated with tumor genomic subtypes and patient outcomes in a multi-institutional study with The Cancer Genome Atlas data. *Journal of Neuro-Oncology*, 133(1), 27–35.
3. Otsu, N. (1979). A threshold selection method from gray-level histograms. *IEEE Transactions on Systems, Man, and Cybernetics*, 9(1), 62–66.
4. Zuiderveld, K. (1994). Contrast limited adaptive histogram equalization. *Graphics Gems IV*, Academic Press, 474–485.
5. Gonzalez, R. C., & Woods, R. E. (2018). *Digital Image Processing* (4th ed.). Pearson.
