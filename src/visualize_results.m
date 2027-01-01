function visualize_results(results, methodSummary, figDir)
% VISUALIZE_RESULTS Segmentasyon asamalarini ve karsilastirma grafiklerini kaydeder.
%
%   visualize_results(results, methodSummary, figDir)
%
%   Uretilen figurler:
%     1) pipeline_steps_<id>.png : Her goruntu icin 6 asamali (2x3) boru hatti grafigi
%     2) overlay_<id>.png        : Orijinal goruntude kirmizi sinir + GT karsilastirmasi
%     3) summary_gallery.png     : Tum 15 vaka icin ozet kitle siniri galerisi (3x5)
%     4) comparison_methods.png  : Yontemler arasi nicel metrik karsilastirma grafigi

if ~exist(figDir, 'dir')
    mkdir(figDir);
end

nCases = numel(results);
fontName = 'Arial';

% 1-2. Her vaka icin 6 asamali goruntu ve odakli sinir gorsellestirmesi
for i = 1:nCases
    res = results(i);
    generate_pipeline_figure(res, fullfile(figDir, sprintf('pipeline_steps_%s.png', res.id)), fontName);
    generate_overlay_figure(res, fullfile(figDir, sprintf('overlay_%s.png', res.id)), fontName);
end

% 3. Tum 15 vaka icin 3x5 ozet galeri
generate_summary_gallery(results, fullfile(figDir, 'summary_gallery.png'), fontName);

% 4. Yontem karsilastirma cubuk grafigi
generate_comparison_chart(methodSummary, fullfile(figDir, 'comparison_methods.png'), fontName);
end


function generate_pipeline_figure(res, outPath, fontName)
% GENERATE_PIPELINE_FIGURE 2x3 duzeninde 6 asamali islem hattini cizer.
fig = figure('Visible', 'off', 'Position', [50, 50, 1260, 780], 'Color', 'w');

subplot(2, 3, 1);
imshow(res.image);
title(sprintf('1. Orijinal MR (%s)', strrep(res.id, '_', '\_')), ...
      'FontName', fontName, 'FontSize', 10, 'FontWeight', 'bold');

subplot(2, 3, 2);
roiOverlay = imoverlay(res.prep.gray, bwperim(res.prep.brainROI), [0.1, 0.8, 1.0]);
imshow(roiOverlay);
title('2. Gri Seviye ve Beyin ROI', ...
      'FontName', fontName, 'FontSize', 10, 'FontWeight', 'bold');

subplot(2, 3, 3);
imshow(res.prep.enhanced, []);
title('3. Ön İşleme (FLAIR + Medyan + Gauss)', ...
      'FontName', fontName, 'FontSize', 10, 'FontWeight', 'bold');

subplot(2, 3, 4);
imshow(res.thresh.hybrid_proposed);
title(sprintf('4. Hibrit Eşikleme (T=%.3f)', res.thresh.T_hybrid), ...
      'FontName', fontName, 'FontSize', 10, 'FontWeight', 'bold');

subplot(2, 3, 5);
imshow(res.morph_proposed.final_mask);
title(sprintf('5. Morfolojik Ayrıştırma (%d px)', res.morph_proposed.area_px), ...
      'FontName', fontName, 'FontSize', 10, 'FontWeight', 'bold');

subplot(2, 3, 6);
imshow(res.image);
hold on;
draw_mask_boundaries(res.gt_mask, [0.15, 0.90, 0.25], 1.5, '--');
draw_mask_boundaries(res.morph_proposed.final_mask, [1.0, 0.15, 0.15], 2.0, '-');
hold off;
title(sprintf('6. Sınır (Kırmızı: Tespit, Yeşil: GT) | Dice=%.3f', res.metrics_proposed.Dice), ...
      'FontName', fontName, 'FontSize', 10, 'FontWeight', 'bold');

save_figure_png(fig, outPath);
close(fig);
end


function generate_overlay_figure(res, outPath, fontName)
% GENERATE_OVERLAY_FIGURE Orijinal goruntu uzerinde kirmizi tespit ve GT karsilastirmasi.
fig = figure('Visible', 'off', 'Position', [80, 80, 960, 440], 'Color', 'w');

subplot(1, 2, 1);
imshow(res.image);
hold on;
draw_mask_boundaries(res.morph_proposed.final_mask, [1.0, 0.12, 0.12], 2.2, '-');
hold off;
title(sprintf('%s - Tespit Edilen Kitle Sınırı', strrep(res.id, '_', '\_')), ...
      'FontName', fontName, 'FontSize', 11, 'FontWeight', 'bold');

subplot(1, 2, 2);
pred = res.morph_proposed.final_mask;
gt   = res.gt_mask;
compRgb = im2double(res.image);
if size(compRgb, 3) == 1
    compRgb = repmat(compRgb, [1, 1, 3]);
end
% Yarim saydam bolge renklendirmesi: TP=Sari/Yesil, FP=Kirmizi, FN=Mavi
tpMask = pred & gt;
fpMask = pred & ~gt;
fnMask = ~pred & gt;
compRgb = blend_mask_color(compRgb, tpMask, [0.1, 0.9, 0.2], 0.28);
compRgb = blend_mask_color(compRgb, fpMask, [1.0, 0.2, 0.2], 0.35);
compRgb = blend_mask_color(compRgb, fnMask, [0.2, 0.5, 1.0], 0.35);

imshow(compRgb);
hold on;
draw_mask_boundaries(gt, [0.1, 0.95, 0.2], 1.6, '--');
draw_mask_boundaries(pred, [1.0, 0.15, 0.15], 2.0, '-');
hold off;
title(sprintf('Dice=%.3f | IoU=%.3f | Sens=%.3f | Prec=%.3f', ...
      res.metrics_proposed.Dice, res.metrics_proposed.IoU, ...
      res.metrics_proposed.Sensitivity, res.metrics_proposed.Precision), ...
      'FontName', fontName, 'FontSize', 10, 'FontWeight', 'bold');

save_figure_png(fig, outPath);
close(fig);
end


function generate_summary_gallery(results, outPath, fontName)
% GENERATE_SUMMARY_GALLERY Tum 15 vakanin kitle sinirlarini 3x5 izgarada gosterir.
nCases = numel(results);
nCols  = 5;
nRows  = ceil(nCases / nCols);

fig = figure('Visible', 'off', 'Position', [40, 40, 1500, 920], 'Color', 'w');

for i = 1:nCases
    res = results(i);
    subplot(nRows, nCols, i);
    imshow(res.image);
    hold on;
    draw_mask_boundaries(res.gt_mask, [0.15, 0.90, 0.25], 1.1, '--');
    draw_mask_boundaries(res.morph_proposed.final_mask, [1.0, 0.12, 0.12], 1.7, '-');
    hold off;
    title(sprintf('%s (Dice=%.3f)', strrep(res.id, '_', '\_'), res.metrics_proposed.Dice), ...
          'FontName', fontName, 'FontSize', 10, 'FontWeight', 'bold');
end

save_figure_png(fig, outPath);
close(fig);
end


function generate_comparison_chart(methodSummary, outPath, fontName)
% GENERATE_COMPARISON_CHART Yontemlerin ortalama metriklerini cubuk grafikte karsilastirir.
fig = figure('Visible', 'off', 'Position', [80, 80, 1080, 560], 'Color', 'w');

nMethods = numel(methodSummary);
metricMatrix = zeros(6, nMethods);
methodNames  = cell(1, nMethods);

for mIdx = 1:nMethods
    ms = methodSummary(mIdx);
    methodNames{mIdx}     = ms.display_name;
    metricMatrix(1, mIdx) = ms.mean_Dice;
    metricMatrix(2, mIdx) = ms.mean_IoU;
    metricMatrix(3, mIdx) = ms.mean_Sensitivity;
    metricMatrix(4, mIdx) = ms.mean_Precision;
    metricMatrix(5, mIdx) = ms.mean_Specificity;
    metricMatrix(6, mIdx) = ms.mean_Accuracy;
end

hb = bar(metricMatrix, 'grouped');
colors = [0.55, 0.60, 0.68; 0.22, 0.52, 0.78; 0.85, 0.25, 0.22];
for mIdx = 1:min(nMethods, size(colors, 1))
    set(hb(mIdx), 'FaceColor', colors(mIdx, :));
end

grid on;
ylim([0, 1.16]);
set(gca, 'XTick', 1:6, 'XTickLabel', ...
    {'Dice', 'IoU (Jaccard)', 'Duyarlılık', 'Kesinlik', 'Özgüllük', 'Doğruluk'}, ...
    'FontName', fontName, 'FontSize', 10);
ylabel('Ortalama Skor (0 - 1)', 'FontName', fontName, 'FontSize', 11, 'FontWeight', 'bold');
title('Segmentasyon Yöntemlerinin Nicel Performans Karşılaştırması (N = 15 Vaka)', ...
      'FontName', fontName, 'FontSize', 12, 'FontWeight', 'bold');
legend(methodNames, 'Location', 'northwest', 'FontName', fontName, 'FontSize', 8.5);

% Cubuk ustlerine sayisal deger yazdir
hold on;
offsets = [-0.267, 0.0, 0.267];
for xIdx = 1:6
    for mIdx = 1:min(nMethods, 3)
        val = metricMatrix(xIdx, mIdx);
        text(xIdx + offsets(mIdx), val + 0.022, sprintf('%.2f', val), ...
             'HorizontalAlignment', 'left', 'VerticalAlignment', 'middle', ...
             'FontName', fontName, 'FontSize', 8, 'Rotation', 90);
    end
end
hold off;

save_figure_png(fig, outPath);
close(fig);
end


function draw_mask_boundaries(mask, colorRgb, lineW, lineStyle)
% DRAW_MASK_BOUNDARIES Ikili maske sinirlarini mevcut eksen uzerine cizer.
if ~any(mask(:))
    return;
end
B = bwboundaries(mask, 8, 'noholes');
for k = 1:numel(B)
    boundary = B{k};
    if size(boundary, 1) >= 2
        plot(boundary(:, 2), boundary(:, 1), 'Color', colorRgb, ...
             'LineWidth', lineW, 'LineStyle', lineStyle);
    end
end
end


function rgbOut = blend_mask_color(rgbIn, mask, colorRgb, alphaVal)
% BLEND_MASK_COLOR RGB goruntuye belirli maske pikselleri icin saydam renk ekler.
rgbOut = rgbIn;
if ~any(mask(:))
    return;
end
for c = 1:3
    ch = rgbOut(:, :, c);
    ch(mask) = (1 - alphaVal) * ch(mask) + alphaVal * colorRgb(c);
    rgbOut(:, :, c) = ch;
end
end


function save_figure_png(fig, outPath)
% SAVE_FIGURE_PNG Figuru yuksek cozunurluklu PNG olarak kaydeder.
set(fig, 'PaperPositionMode', 'auto');
print(fig, outPath, '-dpng', '-r200');
end
