% MAIN_PIPELINE Medikal Beyin MR Goruntulerinde Kitle Tespiti ve Segmentasyonu
%
% Bu betik, TCGA-LGG veri setinden alinan 15 gercek beyin MR kesiti uzerinde
% on isleme, esikleme, morfolojik ayristirma ve sinir gorsellestirme
% asamalarini calistirir; uc farkli esikleme yaklasimini nicel olarak karsilastirir.
%
% Calistirma:
%   MATLAB veya GNU Octave icinde proje kok dizininde `main_pipeline` yazin.

clear; clc; close all;

% 1. Ortam baslatma (Image Processing Toolbox / Octave uyumluluk katmani)
addpath('src');
init_environment();

% 2. Tum veri seti icin merkezi, sabit hiperparametreler (goruntuye ozel ayar yok)
params = struct();
params.bgThreshold             = 0.04;   % Kafa maskesi icin arka plan esigi
params.roiErodeRadius          = 10;     % Kafatasi halkasini dislamak icin erozyon yaricapi
params.medianKernel            = 3;      % Medyan filtre cekirdek boyutu (3x3)
params.gaussSigma              = 1.0;    % Gauss yumusatma standart sapmasi
params.claheClipLimit          = 0.015;  % Gri seviye CLAHE kontrast siniri
params.flairWeight             = 0.50;   % FLAIR baskinlik agirligi: G - 0.5*(R+B)
params.roiClipQuantile         = 0.998;  % ROI ust yuzdelik kontrast germe orani
params.statK                   = 1.10;   % Hibrit ROI esik katsayisi (mu + k*sigma)
params.minAbsThresh            = 0.14;   % Asiri dusuk esiklere karsi alt sinir
params.minAreaPre              = 25;     % Morfoloji oncesi min piksel alani
params.openRadius              = 2;      % Morfolojik acma disk yaricapi
params.closeRadius             = 4;      % Morfolojik kapama disk yaricapi
params.minAreaPost             = 80;     % Morfoloji sonrasi min tumor piksel alani
params.minSolidity             = 0.45;   % Cok ince cizgisel/kortikal artefakt filtresi
params.maxEccentricity         = 0.950;  % Asiri uzun ince artefakt filtresi
params.secondaryAreaRatio      = 0.35;   % Ikincil odak kabul alt alan orani
params.secondaryIntensityRatio = 0.85;   % Ikincil odak kabul alt yogunluk orani

% 3. Veri setini yukle (15 gercek hasta MR kesiti + gercek maskeler)
manifestPath = fullfile('data', 'manifest.csv');
dataset = load_medical_dataset(manifestPath);
nCases = numel(dataset);
fprintf('=========================================================================\n');
fprintf('  MEDIKAL GORUNTULERDE KITLE TESPITI VE SEGMENTASYONU (N = %d Vaka)\n', nCases);
fprintf('=========================================================================\n');

results = struct([]);

for i = 1:nCases
    item = dataset(i);

    % Adim 3: On Isleme (Gri seviye, ROI, gurultu giderme, kontrast iyilestirme)
    prep = preprocess_image(item.image, params);

    % Adim 4: Esikleme (Global Otsu, Multi-Otsu, Hibrit Onerilen Yontem)
    thresh = threshold_segmentation(prep, params);

    % Adim 5: Morfolojik Ayristirma (Tum uc yonteme ayni morfolojik adimlar)
    morphGlobal = morphological_refinement(thresh.global_otsu,     prep.gray_enhanced, prep.brainROI, params);
    morphMulti  = morphological_refinement(thresh.multi_otsu,      prep.enhanced,      prep.brainROI, params);
    morphHybrid = morphological_refinement(thresh.hybrid_proposed, prep.enhanced,      prep.brainROI, params);

    % Nicel Basarim Degerlendirmesi
    mGlobal = compute_metrics(morphGlobal.final_mask, item.gt_mask);
    mMulti  = compute_metrics(morphMulti.final_mask,  item.gt_mask);
    mHybrid = compute_metrics(morphHybrid.final_mask, item.gt_mask);

    results(i).id               = item.id;
    results(i).patient_id       = item.patient_id;
    results(i).original_file    = item.original_file;
    results(i).image            = item.image;
    results(i).gt_mask          = item.gt_mask;
    results(i).prep             = prep;
    results(i).thresh           = thresh;
    results(i).morph_global     = morphGlobal;
    results(i).morph_multi      = morphMulti;
    results(i).morph_proposed   = morphHybrid;
    results(i).metrics_global   = mGlobal;
    results(i).metrics_multi    = mMulti;
    results(i).metrics_proposed = mHybrid;

    fprintf('[%2d/%2d] %s | GlobalOtsu=%.3f | MultiOtsu=%.3f | Onerilen=%.3f (IoU=%.3f)\n', ...
            i, nCases, item.id, mGlobal.Dice, mMulti.Dice, mHybrid.Dice, mHybrid.IoU);
end

% 4. Cikti klasorlerini olustur ve CSV tablolarini kaydet
tablesDir  = fullfile('results', 'tables');
figuresDir = fullfile('results', 'figures');
if ~exist(tablesDir, 'dir'), mkdir(tablesDir); end
if ~exist(figuresDir, 'dir'), mkdir(figuresDir); end

perImageCsv = fullfile(tablesDir, 'metrics_per_image.csv');
fid = fopen(perImageCsv, 'w');
fprintf(fid, 'id,patient_id,gt_area_px,pred_area_px,T_otsu,T_multi2,T_hybrid,dice_global_otsu,dice_multi_otsu,dice_proposed,iou_proposed,sensitivity_proposed,specificity_proposed,precision_proposed,accuracy_proposed\n');
for i = 1:nCases
    r = results(i);
    fprintf(fid, '%s,%s,%d,%d,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f\n', ...
            r.id, r.patient_id, sum(r.gt_mask(:)), r.morph_proposed.area_px, ...
            r.thresh.T_otsu, r.thresh.T_multi(2), r.thresh.T_hybrid, ...
            r.metrics_global.Dice, r.metrics_multi.Dice, ...
            r.metrics_proposed.Dice, r.metrics_proposed.IoU, ...
            r.metrics_proposed.Sensitivity, r.metrics_proposed.Specificity, ...
            r.metrics_proposed.Precision, r.metrics_proposed.Accuracy);
end
fclose(fid);

% Yontem bazli ozet istatistikleri hesapla
methodSummary = summarize_methods(results);

methodCsv = fullfile(tablesDir, 'metrics_method_comparison.csv');
fidM = fopen(methodCsv, 'w');
fprintf(fidM, 'method,mean_dice,std_dice,mean_iou,mean_sensitivity,mean_specificity,mean_precision,mean_accuracy\n');
for mIdx = 1:numel(methodSummary)
    ms = methodSummary(mIdx);
    fprintf(fidM, '%s,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f\n', ...
            ms.display_name, ms.mean_Dice, ms.std_Dice, ms.mean_IoU, ...
            ms.mean_Sensitivity, ms.mean_Specificity, ms.mean_Precision, ms.mean_Accuracy);
end
fclose(fidM);

fprintf('\n-------------------------------------------------------------------------\n');
fprintf('  YONTEM KARSILASTIRMASI (Ortalama +- Std Sapma)\n');
fprintf('-------------------------------------------------------------------------\n');
for mIdx = 1:numel(methodSummary)
    ms = methodSummary(mIdx);
    fprintf('  %-34s | Dice=%.3f+-%.3f | IoU=%.3f | Sens=%.3f | Prec=%.3f\n', ...
            ms.display_name, ms.mean_Dice, ms.std_Dice, ms.mean_IoU, ...
            ms.mean_Sensitivity, ms.mean_Precision);
end
fprintf('-------------------------------------------------------------------------\n');

% 5. Sonuclari .mat ve yuksek cozunurluklu PNG figurler olarak kaydet
save(fullfile('results', 'segmentation_results.mat'), 'results', 'methodSummary', 'params');
fprintf('Figurler olusturuluyor...\n');
visualize_results(results, methodSummary, figuresDir);
fprintf('Tum sonuclar basariyla kaydedildi: %s\n', figuresDir);
