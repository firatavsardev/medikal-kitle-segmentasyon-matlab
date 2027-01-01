# Medikal Görüntülerde Kitle Tespiti ve Segmentasyonu (MATLAB Final Projesi)

- **Öğrenci:** Fırat Avşar (`206263011042`)
- **Kurum / Bölüm:** Batman Üniversitesi – Elektrik-Elektronik Mühendisliği Anabilim Dalı (Yüksek Lisans)
- **Ders:** Görüntü İşleme Dersi (Güz 2026) – MATLAB Final Projesi

TCGA-LGG (*The Cancer Genome Atlas – Lower-Grade Glioma*, Buda vd., 2019) veri setinden seçilen **15 farklı hastaya ait** aksiyel beyin MR kesiti üzerinde ön işleme, eşikleme, morfolojik ayrıştırma ve sınır görselleştirme adımlarını gerçekleştiren modüler MATLAB uygulaması ve akademik bildiri raporu.

---

## Proje Raporu ve Temel Dosyalar

- **Bildiri Raporu (PDF):** [report/Proje_Bildiri_Raporu.pdf](report/Proje_Bildiri_Raporu.pdf)
- **Bildiri Raporu (Word):** [report/Proje_Bildiri_Raporu.docx](report/Proje_Bildiri_Raporu.docx)
- **Bildiri Raporu (Markdown):** [report/Proje_Bildiri_Raporu.md](report/Proje_Bildiri_Raporu.md)
- **Ana MATLAB Betiği:** [main_pipeline.m](main_pipeline.m)
- **Nicel Sonuç Tabloları:** [Yöntem Karşılaştırması](results/tables/metrics_method_comparison.csv) | [Vaka Bazlı Metrikler](results/tables/metrics_per_image.csv)

---

## Deneysel Sonuç Özeti (`N = 15` Gerçek Hasta MR Kesiti)

| Yöntem | Dice ± Std | IoU | Duyarlılık | Özgüllük | Kesinlik | Doğruluk |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| Gri Seviye + Global Otsu | 0.3424 ± 0.2330 | 0.2300 | 0.7490 | 0.8570 | 0.2646 | 0.8532 |
| FLAIR + Çok Seviyeli Otsu | 0.6903 ± 0.2562 | 0.5742 | 0.6045 | **0.9980** | 0.8665 | 0.9786 |
| **Önerilen Hibrit + Morfoloji** | **0.8131 ± 0.1617** | **0.7122** | **0.7731** | 0.9961 | **0.8912** | **0.9854** |

### Yöntem Karşılaştırma Grafiği ve 15 Vaka Segmentasyon Galerisi

![Segmentasyon Yöntemlerinin Nicel Karşılaştırması](results/figures/comparison_methods.png)

![Tüm 15 Hasta MR Kesitinde Tespit Edilen Kitle Sınırları](results/figures/summary_gallery.png)

---

## Proje Klasör Yapısı

- `main_pipeline.m` — Tüm 15 vakayı işleyen, üç eşikleme yöntemini karşılaştıran ve CSV/PNG çıktılarını üreten ana MATLAB betiği.
- `src/`
  - [init_environment.m](src/init_environment.m) — MATLAB (Image Processing Toolbox) veya GNU Octave ortamını hazırlar.
  - [load_medical_dataset.m](src/load_medical_dataset.m) — [data/manifest.csv](data/manifest.csv) üzerinden 15 MR görüntüsünü ve uzman referans maskelerini yükler.
  - [preprocess_image.m](src/preprocess_image.m) — `rgb2gray`, uyarlamalı beyin ROI çıkarımı (`imfill`, `imerode`), FLAIR-vurgulu harita, `medfilt2`, `imgaussfilt`, `adapthisteq` (CLAHE) ve `imadjust`.
  - [threshold_segmentation.m](src/threshold_segmentation.m) — Global Otsu (`graythresh`), 2-Seviyeli Otsu (`multithresh`) ve Önerilen Hibrit ROI İstatistiksel Eşikleme.
  - [morphological_refinement.m](src/morphological_refinement.m) — `bwareaopen`, `imopen`, `imclose`, `imfill` ve `regionprops` tabanlı bağlı bileşen analizi.
  - [compute_metrics.m](src/compute_metrics.m) — Dice, IoU (Jaccard), Duyarlılık, Özgüllük, Kesinlik ve Doğruluk metrikleri.
  - [summarize_methods.m](src/summarize_methods.m) & [visualize_results.m](src/visualize_results.m) — Özet istatistikler ve 200 DPI yayın kalitesinde grafik üretimi.
  - `compat/` — Yalnızca yerel ortamda eksik olan araç kutusu işlevleri için uyumluluk katmanı (`adapthisteq.m`, `multithresh.m`, `imoverlay.m`).
- `scripts/` — [prepare_dataset.py](scripts/prepare_dataset.py) (TCGA-LGG arşivinden 15 hasta kesitini ve uzman maskesini indiren Python betiği).
- `data/` — 15 gerçek MR kesiti (`images/`), uzman referans maskeleri (`masks/`) ve [manifest.csv](data/manifest.csv).
- `results/` — Nicel tablolar (`tables/*.csv`) ve görsel şekiller (`figures/*.png`).
- `report/` — Bildiri raporu ([Proje_Bildiri_Raporu.pdf](report/Proje_Bildiri_Raporu.pdf), [Proje_Bildiri_Raporu.docx](report/Proje_Bildiri_Raporu.docx), [Proje_Bildiri_Raporu.md](report/Proje_Bildiri_Raporu.md) ve [build_report_docx.py](report/build_report_docx.py)).

> **Not:** `results/segmentation_results.mat` dosyası (~126 MB) GitHub'ın 100 MB tekil dosya sınırını aştığı için `.gitignore` ile depo dışında tutulmuştur; `main_pipeline.m` çalıştırıldığında otomatik olarak yeniden üretilir.

---

## Çalıştırma Yönergeleri

### 1. MATLAB (Masaüstü veya MATLAB Online)
1. MATLAB içinde bu proje klasörünü geçerli çalışma dizini (`Current Folder`) yapın.
2. **Image Processing Toolbox** kurulu olduğundan emin olun (MATLAB Online'da doğrudan hazırdır).
3. Komut penceresinde çalıştırın:
   ```matlab
   main_pipeline
   ```

### 2. GNU Octave (Yerel Doğrulama)
GNU Octave (`image` paketi ile) ortamında çalıştırmak için:
```powershell
& "C:\Users\firat\AppData\Local\Programs\GNU Octave\Octave-11.3.0\mingw64\bin\octave-gui.exe" --no-window-system --eval "run('main_pipeline.m');"
```
