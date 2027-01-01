"""
Build Conference-Paper-Style Academic Word Report (.docx) from verified CSVs and PNGs.

Reads:
  - data/manifest.csv
  - results/tables/metrics_method_comparison.csv
  - results/tables/metrics_per_image.csv
  - results/figures/*.png

Writes:
  - report/Proje_Bildiri_Raporu.docx
"""

import csv
from pathlib import Path
from typing import Dict, List

from docx import Document
from docx.enum.table import WD_ALIGN_VERTICAL, WD_TABLE_ALIGNMENT
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml import OxmlElement, parse_xml
from docx.oxml.ns import nsdecls, qn
from docx.shared import Inches, Pt, RGBColor


def set_cell_shading(cell, fill_hex: str) -> None:
    shading = parse_xml(f'<w:shd {nsdecls("w")} w:fill="{fill_hex}"/>')
    cell._tc.get_or_add_tcPr().append(shading)


def set_table_borders(table) -> None:
    tblPr = table._tbl.tblPr
    borders = parse_xml(
        f'<w:tblBorders {nsdecls("w")}>'
        '<w:top w:val="single" w:sz="6" w:space="0" w:color="4A607A"/>'
        '<w:bottom w:val="single" w:sz="8" w:space="0" w:color="1F3A5F"/>'
        '<w:insideH w:val="single" w:sz="4" w:space="0" w:color="D0D7DE"/>'
        '<w:left w:val="none"/>'
        '<w:right w:val="none"/>'
        '<w:insideV w:val="none"/>'
        '</w:tblBorders>'
    )
    tblPr.append(borders)


def add_page_number_footer(section) -> None:
    footer = section.footer
    p = footer.paragraphs[0]
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    run_pre = p.add_run("Fırat Avşar (206263011042)  |  Batman Üniversitesi EEM Yüksek Lisans  |  Sayfa ")
    run_pre.font.name = "Calibri"
    run_pre.font.size = Pt(9)
    run_pre.font.color.rgb = RGBColor(100, 110, 120)

    fldSimple = OxmlElement("w:fldSimple")
    fldSimple.set(qn("w:instr"), "PAGE")
    p._p.append(fldSimple)


def add_heading_styled(doc: Document, text: str, level: int = 1) -> None:
    p = doc.add_paragraph()
    p.paragraph_format.space_before = Pt(12 if level == 1 else 8)
    p.paragraph_format.space_after = Pt(4)
    p.paragraph_format.keep_with_next = True
    run = p.add_run(text)
    run.font.name = "Times New Roman"
    run.font.bold = True
    run.font.size = Pt(13 if level == 1 else 11)
    run.font.color.rgb = RGBColor(23, 54, 93) if level == 1 else RGBColor(45, 78, 118)


def add_body(doc: Document, text: str, bold_prefix: str = "", space_after: float = 5.0) -> None:
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY
    p.paragraph_format.space_after = Pt(space_after)
    p.paragraph_format.line_spacing = 1.15
    if bold_prefix:
        rb = p.add_run(bold_prefix)
        rb.font.name = "Times New Roman"
        rb.font.size = Pt(10.5)
        rb.font.bold = True
    r = p.add_run(text)
    r.font.name = "Times New Roman"
    r.font.size = Pt(10.5)


def add_bullet(doc: Document, bold_prefix: str, text: str) -> None:
    p = doc.add_paragraph(style="List Bullet")
    p.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY
    p.paragraph_format.space_after = Pt(3)
    p.paragraph_format.line_spacing = 1.12
    rb = p.add_run(bold_prefix)
    rb.font.name = "Times New Roman"
    rb.font.size = Pt(10.5)
    rb.font.bold = True
    r = p.add_run(text)
    r.font.name = "Times New Roman"
    r.font.size = Pt(10.5)


def add_styled_table(
    doc: Document,
    headers: List[str],
    rows: List[List[str]],
    col_widths_in: List[float],
    caption: str,
    highlight_last_row: bool = False,
) -> None:
    cap_p = doc.add_paragraph()
    cap_p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    cap_p.paragraph_format.space_before = Pt(6)
    cap_p.paragraph_format.space_after = Pt(3)
    cap_p.paragraph_format.keep_with_next = True
    rc = cap_p.add_run(caption)
    rc.font.name = "Times New Roman"
    rc.font.size = Pt(9.5)
    rc.font.bold = True
    rc.font.color.rgb = RGBColor(31, 58, 95)

    table = doc.add_table(rows=1 + len(rows), cols=len(headers))
    table.alignment = WD_TABLE_ALIGNMENT.CENTER
    table.autofit = False
    set_table_borders(table)

    # Header
    hdr_cells = table.rows[0].cells
    for idx, h_text in enumerate(headers):
        cell = hdr_cells[idx]
        cell.width = Inches(col_widths_in[idx])
        cell.vertical_alignment = WD_ALIGN_VERTICAL.CENTER
        set_cell_shading(cell, "1F3A5F")
        p = cell.paragraphs[0]
        p.alignment = WD_ALIGN_PARAGRAPH.CENTER
        p.paragraph_format.space_before = Pt(2)
        p.paragraph_format.space_after = Pt(2)
        run = p.add_run(h_text)
        run.font.name = "Calibri"
        run.font.size = Pt(8.5)
        run.font.bold = True
        run.font.color.rgb = RGBColor(255, 255, 255)

    # Data rows
    for r_idx, row_vals in enumerate(rows):
        row_cells = table.rows[r_idx + 1].cells
        is_last = highlight_last_row and (r_idx == len(rows) - 1)
        bg = "EAF2F8" if is_last else ("F7F9FB" if r_idx % 2 == 1 else "FFFFFF")
        for c_idx, val in enumerate(row_vals):
            cell = row_cells[c_idx]
            cell.width = Inches(col_widths_in[c_idx])
            cell.vertical_alignment = WD_ALIGN_VERTICAL.CENTER
            set_cell_shading(cell, bg)
            p = cell.paragraphs[0]
            p.alignment = WD_ALIGN_PARAGRAPH.LEFT if c_idx == 0 or (len(headers) > 8 and c_idx == 1) else WD_ALIGN_PARAGRAPH.CENTER
            p.paragraph_format.space_before = Pt(1.5)
            p.paragraph_format.space_after = Pt(1.5)
            run = p.add_run(val)
            run.font.name = "Calibri"
            run.font.size = Pt(8.5)
            if is_last:
                run.font.bold = True


def add_figure(doc: Document, img_path: Path, width_in: float, caption: str) -> None:
    if not img_path.exists():
        raise FileNotFoundError(f"Missing figure: {img_path}")
    p_img = doc.add_paragraph()
    p_img.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p_img.paragraph_format.space_before = Pt(6)
    p_img.paragraph_format.space_after = Pt(2)
    p_img.paragraph_format.keep_with_next = True
    p_img.add_run().add_picture(str(img_path), width=Inches(width_in))

    p_cap = doc.add_paragraph()
    p_cap.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p_cap.paragraph_format.space_after = Pt(8)
    rc = p_cap.add_run(caption)
    rc.font.name = "Times New Roman"
    rc.font.size = Pt(9.5)
    rc.font.italic = True
    rc.font.color.rgb = RGBColor(50, 50, 50)


def read_csv_dicts(path: Path) -> List[Dict[str, str]]:
    with open(path, "r", encoding="utf-8") as f:
        return list(csv.DictReader(f))


def main() -> None:
    proj_root = Path(__file__).resolve().parent.parent
    manifest = read_csv_dicts(proj_root / "data" / "manifest.csv")
    method_rows = read_csv_dicts(proj_root / "results" / "tables" / "metrics_method_comparison.csv")
    per_img_rows = read_csv_dicts(proj_root / "results" / "tables" / "metrics_per_image.csv")
    fig_dir = proj_root / "results" / "figures"

    doc = Document()
    sec = doc.sections[0]
    sec.top_margin = Inches(0.75)
    sec.bottom_margin = Inches(0.75)
    sec.left_margin = Inches(0.75)
    sec.right_margin = Inches(0.75)
    add_page_number_footer(sec)

    # Title Block
    tp = doc.add_paragraph()
    tp.alignment = WD_ALIGN_PARAGRAPH.CENTER
    tp.paragraph_format.space_after = Pt(6)
    tr = tp.add_run(
        "Medikal Beyin MR Görüntülerinde Çok Sekanslı Ön İşleme, Hibrit Eşikleme ve "
        "Morfolojik Ayrıştırma ile Kitle Tespiti ve Segmentasyonu"
    )
    tr.font.name = "Times New Roman"
    tr.font.size = Pt(15)
    tr.font.bold = True
    tr.font.color.rgb = RGBColor(23, 54, 93)

    ap = doc.add_paragraph()
    ap.alignment = WD_ALIGN_PARAGRAPH.CENTER
    ap.paragraph_format.space_after = Pt(10)
    ar = ap.add_run(
        "Fırat Avşar  |  Öğrenci No: 206263011042\n"
        "Batman Üniversitesi, Elektrik-Elektronik Mühendisliği Anabilim Dalı (Yüksek Lisans)\n"
        "Görüntü İşleme Dersi (Güz 2026) – MATLAB Final Projesi Bildiri Raporu (Ocak 2027)"
    )
    ar.font.name = "Times New Roman"
    ar.font.size = Pt(10)
    ar.font.color.rgb = RGBColor(70, 80, 90)

    # Abstract
    prop = method_rows[2]
    g_otsu = method_rows[0]
    m_otsu = method_rows[1]

    add_heading_styled(doc, "Özet", level=1)
    add_body(
        doc,
        f"Medikal görüntülerde beyin tümörlerinin otomatik olarak tespit edilmesi ve sınırlarının doğru "
        f"biçimde ayrıştırılması, radyolojik tanı desteği ve tedavi planlaması açısından kritik öneme sahiptir. "
        f"Bu çalışmada, TCGA-LGG veri setinden seçilen 15 farklı hastaya ait çok sekanslı aksiyel beyin "
        f"Manyetik Rezonans (MR) görüntüsü üzerinde klasik ve açıklanabilir görüntü işleme tekniklerine dayalı "
        f"uçtan uca bir kitle tespit ve segmentasyon uygulaması MATLAB ortamında geliştirilmiştir. Önerilen işlem "
        f"hattı; gri seviyeye dönüştürme, uyarlamalı arka plan tabanlı beyin ilgi bölgesi (ROI) çıkarımı, "
        f"FLAIR-vurgulu yoğunluk haritası oluşturma, medyan ve Gauss süzgeçleri ile gürültü giderme, ROI içi "
        f"kontrast germe ve CLAHE iyileştirmesi, hibrit ROI istatistiksel/Otsu eşikleme ve morfolojik ayrıştırma "
        f"(bwareaopen, imopen, imclose, imfill) adımlarından oluşmaktadır. Bağlı bileşen şekil analizi sonrasında "
        f"tespit edilen sınırlar orijinal görüntüler üzerine kırmızı renkle bindirilmiştir. Deneysel sonuçlarda "
        f"standart Gri Seviye + Global Otsu yöntemi {float(g_otsu['mean_dice']):.3f}±{float(g_otsu['std_dice']):.3f}, "
        f"FLAIR + Çok Seviyeli Otsu yöntemi {float(m_otsu['mean_dice']):.3f}±{float(m_otsu['std_dice']):.3f} "
        f"ortalama Dice elde ederken; önerilen Hibrit + Morfoloji boru hattı {float(prop['mean_dice']):.3f}±"
        f"{float(prop['std_dice']):.3f} ortalama Dice, {float(prop['mean_iou']):.3f} IoU, "
        f"{float(prop['mean_precision']):.3f} Kesinlik ve {float(prop['mean_accuracy']):.3f} Doğruluk başarımına ulaşmıştır.",
    )
    add_body(
        doc,
        "Medikal Görüntü İşleme, Beyin Tümörü Segmentasyonu, FLAIR MR, Otsu Eşikleme, Morfolojik İşlemler, MATLAB.",
        bold_prefix="Anahtar Kelimeler: ",
        space_after=8,
    )

    # Section 1
    add_heading_styled(doc, "1. Giriş", level=1)
    add_body(
        doc,
        "Beyin tümörleri ve özellikle düşük dereceli gliomlar (LGG), çevre parankim dokusu içine sızabilen, "
        "boyut ve şekil bakımından geniş çeşitlilik gösteren lezyonlardır. Manuel sınır çizimi zaman alıcı ve "
        "uzmanlar arası değişkenliğe açık olduğundan, tekrarlanabilir ve deterministik segmentasyon algoritmaları "
        "büyük önem taşır. Derin öğrenme tabanlı yöntemlerin aksine klasik görüntü işleme yaklaşımları eğitim verisi "
        "gerektirmez, her adımı matematiksel olarak yorumlanabilir ve mühendislik açısından şeffaf bir analiz sunar.",
    )
    add_body(
        doc,
        "TCGA-LGG veri setindeki renkli MR kesitleri, üç farklı MR sekansının RGB kanallarına yerleştirilmesiyle "
        "oluşturulmuştur: Kırmızı kanal ön-kontrast T1, Yeşil kanal FLAIR ve Mavi kanal son-kontrast T1 bilgisini "
        "taşır [1, 2]. Düşük dereceli gliomlar FLAIR sekansında parlak (hiperintens) iken T1 sekansında koyu "
        "(hipointens) görünebilmektedir. Bu çalışmada hem standart gri seviye dönüşümü hem de FLAIR-vurgulu "
        "ön işleme karşılaştırmalı olarak ele alınarak tümör segmentasyon başarımı kapsamlı biçimde incelenmiştir.",
    )

    # Section 2
    add_heading_styled(doc, "2. Veri Seti ve Deneysel Kurulum", level=1)
    add_body(
        doc,
        "Deneylerde açık erişimli TCGA-LGG Brain MRI Segmentation veri seti (Buda vd., 2019 [1]) kullanılmıştır. "
        "Veri setindeki 110 hasta arasından hasta çeşitliliği ve tümör alan dağılımı (%2.39 – %8.56) gözetilerek "
        "15 farklı hastaya ait 256×256 boyutlu aksiyel MR kesiti ve uzman referans maskesi (Ground Truth) seçilmiştir. "
        "Seçilen vakalara ait özet bilgiler Tablo 1'de sunulmaktadır.",
    )

    t1_rows = []
    per_map = {r["id"]: r for r in per_img_rows}
    for m_row in manifest:
        cid = m_row["id"]
        gt_px = per_map[cid]["gt_area_px"]
        ratio_pct = f"{float(m_row['tumor_pixel_ratio']) * 100:.2f}%"
        t1_rows.append([cid, m_row["patient_id"], m_row["original_file"], "256×256×3", gt_px, ratio_pct])

    add_styled_table(
        doc,
        ["Vaka ID", "Hasta Kodu", "Orijinal Dosya", "Boyut", "GT Alan (px)", "Tümör Oranı"],
        t1_rows,
        [0.7, 1.85, 2.25, 0.85, 0.7, 0.65],
        "Tablo 1. Çalışmada Kullanılan 15 Gerçek TCGA-LGG Beyin MR Vakasının Özellikleri",
    )

    # Section 3
    add_heading_styled(doc, "3. Önerilen Yöntem", level=1)
    add_body(
        doc,
        "Tüm 15 görüntü üzerinde hiçbir görüntüye özel parametre ayarı yapılmaksızın tek bir küresel hiperparametre "
        "seti kullanılmıştır. İşlem hattı beş aşamadan oluşmaktadır:",
    )

    add_heading_styled(doc, "3.1 Ön İşleme ve Beyin İlgi Bölgesi (ROI) Çıkarımı", level=2)
    add_bullet(
        doc,
        "Gri Seviye ve Uyarlamalı Beyin ROI: ",
        "RGB görüntü im2double ile [0, 1] aralığına çekilip rgb2gray ile gri seviyeye dönüştürülür. "
        "Çerçeve kenarlarındaki taban yoğunluğunun medyanına göre uyarlamalı arka plan eşiği (T_bg = max(0.04, b_taban + 0.04)) "
        "hesaplanır; imfill(..., 'holes') ve en büyük bağlı bileşen seçimi sonrası kafatası halkasını bastırmak "
        "için r=10 piksellik disk erozyonu uygulanarak brainROI elde edilir.",
    )
    add_bullet(
        doc,
        "Gürültü Giderme ve Kontrast İyileştirme: ",
        "Standart gri seviye kolunda medfilt2 (3×3), imgaussfilt (sigma=1.0) ve adapthisteq (CLAHE, ClipLimit=0.015) "
        "uygulanır [4]. Önerilen FLAIR-vurgulu kolda ise I_FLAIR = max(0, G - 0.5*(R + B)) haritası çıkarılıp "
        "3×3 medyan ve sigma=1.0 Gauss süzgeçlerinden geçirildikten sonra ROI içi %99.8 yüzdeliğe göre imadjust ile normalize edilir.",
    )

    add_heading_styled(doc, "3.2 Eşikleme Yöntemleri", level=2)
    add_bullet(
        doc,
        "Yöntem 1 (Gri Seviye + Global Otsu): ",
        "Gri seviye CLAHE görüntüsünün brainROI pikselleri üzerinde graythresh ile Otsu [3] eşiği (T_otsu) hesaplanır ve imbinarize uygulanır.",
    )
    add_bullet(
        doc,
        "Yöntem 2 (FLAIR + Çok Seviyeli Otsu): ",
        "FLAIR-vurgulu haritada multithresh(..., 2) ile iki eşik [T1, T2] belirlenerek en parlak doku sınıfı (I_enh > T2) seçilir.",
    )
    add_bullet(
        doc,
        "Yöntem 3 (Önerilen Hibrit ROI İstatistiksel + Otsu): ",
        "ROI içi ortalama ve standart sapma kullanılarak T_hibrit = max(mu_ROI + 1.10 * sigma_ROI, 0.14) eşiği hesaplanır; "
        "boş çıktı oluşursa T2 eşiğine geri dönülür.",
    )

    add_heading_styled(doc, "3.3 Morfolojik Ayrıştırma ve Sınır Görselleştirme", level=2)
    add_body(
        doc,
        "Tüm üç eşikleme maskesi aynı morfolojik iyileştirme adımlarından geçirilir [5]: bwareaopen(25) ile mikro "
        "gürültü temizliği, imopen(disk, 2) ile ince uzantıların budanması, imclose(disk, 4) ile kistik çeper "
        "kopukluklarının birleştirilmesi, imfill('holes') ile nekrotik/kistik boşlukların doldurulması ve "
        "bwareaopen(80) ile küçük artıkların elenmesi. Ardından bwconncomp ve regionprops ile Solidity < 0.45 veya "
        "Eccentricity > 0.95 olan ince kortikal artefaktlar elenir; A * I_mean^2 * Solidity puanına göre ana "
        "tümör (ve çok odaklı lezyonlar için tutarlı ikincil loblar) seçilir. Sonuç sınırları bwboundaries(..., 8, 'noholes') "
        "ile kırmızı renkte orijinal MR üzerine çizilir.",
    )

    # Section 4
    add_heading_styled(doc, "4. MATLAB Kod Mimarisi", level=1)
    add_body(
        doc,
        "Proje modüler fonksiyonlar halinde yazılmış olup main_pipeline.m üzerinden tek adımda çalıştırılmaktadır. "
        "src/init_environment.m dosyası MATLAB Image Processing Toolbox varlığını kontrol eder; GNU Octave "
        "üzerinde çalıştırıldığında ise image paketini yükleyip eksik üç fonksiyon için (adapthisteq, multithresh, "
        "imoverlay) src/compat/ dizinini devreye alır. Başlıca modüller: load_medical_dataset.m, preprocess_image.m, "
        "threshold_segmentation.m, morphological_refinement.m, compute_metrics.m, summarize_methods.m ve visualize_results.m.",
    )

    # Section 5
    add_heading_styled(doc, "5. Deneysel Sonuçlar", level=1)
    add_body(
        doc,
        "Üç yöntemin 15 vaka üzerindeki ortalama performans karşılaştırması Tablo 2 ve Şekil 1'de, vaka bazlı "
        "ayrıntılı metrikler ise Tablo 3'te sunulmuştur.",
    )

    t2_rows = []
    for r in method_rows:
        t2_rows.append(
            [
                r["method"],
                f"{float(r['mean_dice']):.4f} ± {float(r['std_dice']):.4f}",
                f"{float(r['mean_iou']):.4f}",
                f"{float(r['mean_sensitivity']):.4f}",
                f"{float(r['mean_specificity']):.4f}",
                f"{float(r['mean_precision']):.4f}",
                f"{float(r['mean_accuracy']):.4f}",
            ]
        )

    add_styled_table(
        doc,
        ["Yöntem", "Dice ± Std", "IoU", "Duyarlılık", "Özgüllük", "Kesinlik", "Doğruluk"],
        t2_rows,
        [2.2, 1.25, 0.68, 0.72, 0.72, 0.72, 0.71],
        "Tablo 2. Segmentasyon Yöntemlerinin Ortalama Başarım Karşılaştırması (N = 15 Vaka)",
        highlight_last_row=True,
    )

    add_figure(
        doc,
        fig_dir / "comparison_methods.png",
        6.5,
        "Şekil 1. Üç segmentasyon yönteminin altı değerlendirme metriği üzerindeki ortalama performans grafiği.",
    )

    t3_rows = []
    for r in per_img_rows:
        t3_rows.append(
            [
                r["id"],
                r["gt_area_px"],
                r["pred_area_px"],
                f"{float(r['T_otsu']):.3f}",
                f"{float(r['T_multi2']):.3f}",
                f"{float(r['T_hybrid']):.3f}",
                f"{float(r['dice_global_otsu']):.3f}",
                f"{float(r['dice_multi_otsu']):.3f}",
                f"{float(r['dice_proposed']):.3f}",
                f"{float(r['iou_proposed']):.3f}",
                f"{float(r['sensitivity_proposed']):.3f}",
                f"{float(r['precision_proposed']):.3f}",
            ]
        )

    add_styled_table(
        doc,
        ["ID", "GT", "Tahmin", "T_otsu", "T_m2", "T_hib", "G.Otsu", "M.Otsu", "Önerilen", "IoU", "Duyar.", "Kesin."],
        t3_rows,
        [0.58, 0.48, 0.54, 0.54, 0.52, 0.52, 0.58, 0.58, 0.68, 0.50, 0.54, 0.54],
        "Tablo 3. 15 Hasta Kesiti İçin Vaka Bazlı Eşik Değerleri ve Segmentasyon Başarım Metrikleri",
    )

    add_figure(
        doc,
        fig_dir / "summary_gallery.png",
        6.7,
        "Şekil 2. Tüm 15 beyin MR kesitinde tespit edilen kitle sınırları (kırmızı) ve gerçek uzman sınırları (kesikli yeşil).",
    )

    add_figure(
        doc,
        fig_dir / "pipeline_steps_mri_10.png",
        6.5,
        "Şekil 3. mri_10 vakası üzerinde 6 aşamalı görüntü işleme ve morfolojik segmentasyon adımları (Dice = 0.956).",
    )

    add_figure(
        doc,
        fig_dir / "overlay_mri_14.png",
        6.2,
        "Şekil 4. En yüksek başarımlı vaka (mri_14) için tespit edilen kitle sınırı ve GT karşılaştırması (Dice = 0.963).",
    )

    # Section 6
    add_heading_styled(doc, "6. Tartışma ve Hata Analizi", level=1)
    add_body(
        doc,
        "Elde edilen deneysel sonuçlar, görüntüleme fiziğine uygun ön işlemenin önemini kanıtlamaktadır. "
        "Standart gri seviye + Global Otsu yaklaşımı, mri_04 ve mri_12 gibi T1-hipointens lezyonlarda normal "
        "beyin dokusunu tümörden ayıramadığı için 0.000 Dice değerinde kalmış ve ortalama 0.342 Dice skoruna "
        "ulaşabilmiştir. FLAIR-vurgulu harita sayesinde bu gizli tümör kontrastı ortaya çıkarılmış, önerilen "
        "hibrit istatistiksel eşik ise Çok Seviyeli Otsu'nun aşırı yüksek eşik seçtiği mri_04 (0.000 -> 0.768) "
        "ve mri_14 (0.551 -> 0.963) vakalarında belirgin üstünlük sağlamıştır.",
    )
    add_body(
        doc,
        "Öte yandan iki zorlu vaka grubu algoritmanın sınırlarını göstermektedir: (1) mri_03 (Dice = 0.471, "
        "Kesinlik = 0.806, Duyarlılık = 0.333) ve mri_11 (Dice = 0.677) vakaları büyük kistik boşluklara sahiptir. "
        "Şekil 5'te görüldüğü üzere alt solid tümör bölgesi başarıyla yakalanmasına rağmen, üstteki ince kistik "
        "çeperdeki kopukluk imclose(disk, 4) çapını aştığı için imfill tüm boşluğu dolduramamıştır. "
        "(2) mri_08 (Dice = 0.590) vakasında lezyon düşük kontrastlıdır; ancak Solidity >= 0.45 kısıtı kavisli "
        "kortikal artefaktı başarıyla eleyerek Çok Seviyeli Otsu'yu (0.575) geride bırakmıştır (Şekil 6).",
    )

    add_figure(
        doc,
        fig_dir / "overlay_mri_03.png",
        6.0,
        "Şekil 5. Kistik tümörlü mri_03 vakasında hata analizi: solid alt kısım doğru tespit edilirken kopuk kistik halka nedeniyle üst boşluk eksik kalmıştır.",
    )

    add_figure(
        doc,
        fig_dir / "pipeline_steps_mri_08.png",
        6.3,
        "Şekil 6. mri_08 vakasında Solidity >= 0.45 filtresinin kavisli kortikal artefaktı eleme süreci (Dice = 0.590).",
    )

    # Section 7
    add_heading_styled(doc, "7. Sonuç", level=1)
    add_body(
        doc,
        f"Bu çalışmada MATLAB ortamında gerçek TCGA-LGG beyin MR görüntüleri üzerinde kitle tespiti ve "
        f"segmentasyonu için modüler, açıklanabilir ve tekrarlanabilir bir görüntü işleme uygulaması geliştirilmiştir. "
        f"Önerilen yöntem 15 hasta üzerinde {float(prop['mean_dice']):.3f} ortalama Dice ve {float(prop['mean_iou']):.3f} "
        f"IoU başarımı elde ederek klasik gri seviye Otsu yöntemini (Dice = {float(g_otsu['mean_dice']):.3f}) "
        f"ve Çok Seviyeli Otsu yöntemini (Dice = {float(m_otsu['mean_dice']):.3f}) açık farkla geride bırakmıştır. "
        f"Gelecek çalışmalarda kistik çeperlerin tamamlanması için aktif kontur (Chan-Vese) veya 3B hacimsel "
        f"morfoloji entegrasyonu planlanmaktadır.",
    )

    # References
    add_heading_styled(doc, "Kaynakça", level=1)
    refs = [
        "[1] Buda, M., Saha, A., & Mazurowski, M. A. (2019). Association of genomic subtypes of lower-grade gliomas with shape features automatically extracted by a deep learning algorithm. Computers in Biology and Medicine, 109, 218–225.",
        "[2] Mazurowski, M. A., Clark, K., Czarnek, N. M., et al. (2017). Radiogenomics of lower-grade glioma: algorithmically-assessed tumor shape is associated with tumor genomic subtypes and patient outcomes. Journal of Neuro-Oncology, 133(1), 27–35.",
        "[3] Otsu, N. (1979). A threshold selection method from gray-level histograms. IEEE Transactions on Systems, Man, and Cybernetics, 9(1), 62–66.",
        "[4] Zuiderveld, K. (1994). Contrast limited adaptive histogram equalization. Graphics Gems IV, Academic Press, 474–485.",
        "[5] Gonzalez, R. C., & Woods, R. E. (2018). Digital Image Processing (4th ed.). Pearson.",
    ]
    for ref in refs:
        add_body(doc, ref, space_after=3)

    out_path = proj_root / "report" / "Proje_Bildiri_Raporu.docx"
    doc.save(out_path)
    print(f"Report saved successfully to: {out_path}")


if __name__ == "__main__":
    main()
